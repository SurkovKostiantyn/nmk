param(
    [string]$FilePath = "",
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$sourceFolder = [IO.Path]::GetFullPath($PSScriptRoot)
$sourcePrefix = $sourceFolder.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
$pathComparison = if ([IO.Path]::DirectorySeparatorChar -eq '\') {
    [StringComparison]::OrdinalIgnoreCase
} else {
    [StringComparison]::Ordinal
}
$pdfFolder = Join-Path $sourceFolder 'pdf'
$configFile = Join-Path $sourceFolder 'pdf_config.js'
$excludedFolders = @('node_modules', '.git', '.gemini', 'pdf')

function Get-RepositoryRelativePath([string]$Path) {
    $fullPath = [IO.Path]::GetFullPath($Path)
    if ($fullPath.Equals($sourceFolder, $pathComparison)) {
        return ''
    }
    if (-not $fullPath.StartsWith($sourcePrefix, $pathComparison)) {
        throw "Шлях поза репозиторієм: $fullPath"
    }
    return $fullPath.Substring($sourcePrefix.Length)
}

function Assert-RepositoryPath([string]$Path) {
    $relativePath = Get-RepositoryRelativePath $Path
    $currentPath = $sourceFolder
    foreach ($part in ($relativePath -split '[/\\]')) {
        if (-not $part) { continue }
        $currentPath = Join-Path $currentPath $part
        if (Test-Path -LiteralPath $currentPath) {
            $item = Get-Item -LiteralPath $currentPath -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Шлях проходить через символічне посилання або точку з’єднання: $currentPath"
            }
        }
    }
}

function Get-MarkdownFiles([string]$Directory) {
    foreach ($item in (Get-ChildItem -LiteralPath $Directory)) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        if ($item.PSIsContainer) {
            if ($item.Name -notin $excludedFolders) {
                Get-MarkdownFiles $item.FullName
            }
        } elseif ($Directory -ne $sourceFolder -and $item.Extension -ieq '.md') {
            $item
        }
    }
}

try {
    $location = Get-Location
    if ($location.Provider.Name -ne 'FileSystem' -or
        -not (Test-Path -LiteralPath (Join-Path $sourceFolder '.git'))) {
        throw 'Запустіть скрипт із кореня цього Git-репозиторію або його підпапки.'
    }
    Assert-RepositoryPath $location.ProviderPath
    Assert-RepositoryPath $configFile
    Assert-RepositoryPath $pdfFolder

    if ($FilePath) {
        $targetPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($FilePath)
        Assert-RepositoryPath $targetPath
        $targetFile = Get-Item -LiteralPath $targetPath -Force
        if ($targetFile.PSIsContainer -or $targetFile.Extension -ine '.md') {
            throw "Вкажіть шлях до файлу .md: $FilePath"
        }
        $directory = Split-Path -Parent (Get-RepositoryRelativePath $targetFile.FullName)
        if (@($directory -split '[/\\]' | Where-Object { $_ -in $excludedFolders }).Count) {
            throw "Файл міститься в каталозі, який не входить до збірки: $FilePath"
        }
        $files = @($targetFile)
    } else {
        $files = @(Get-MarkdownFiles $sourceFolder)
    }

    $configItem = $null
    if (Test-Path -LiteralPath $configFile) {
        $configItem = Get-Item -LiteralPath $configFile
    }
} catch {
    Write-Host "Помилка: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

$convertedCount = 0
$skippedCount = 0
$emptyCount = 0
$failedCount = 0
$npx = $null
$node = $null

foreach ($file in $files) {
    $temporaryPdf = $null
    $temporaryConfig = $null
    try {
        Assert-RepositoryPath $file.FullName
        $file.Refresh()
        if (-not $file.Exists) { throw "Файл більше не існує: $($file.FullName)" }
        if ($file.Length -eq 0) {
            $emptyCount++
            continue
        }

        $relativePath = Get-RepositoryRelativePath $file.FullName
        $pdfRelativePath = [IO.Path]::ChangeExtension($relativePath, '.pdf')
        $targetPdf = Join-Path $pdfFolder $pdfRelativePath
        Assert-RepositoryPath $targetPdf

        if (-not $Force -and (Test-Path -LiteralPath $targetPdf -PathType Leaf)) {
            $pdfItem = Get-Item -LiteralPath $targetPdf
            if ($pdfItem.Length -gt 0 -and $file.LastWriteTimeUtc -le $pdfItem.LastWriteTimeUtc -and
                (-not $configItem -or $configItem.LastWriteTimeUtc -le $pdfItem.LastWriteTimeUtc)) {
                $skippedCount++
                continue
            }
        }

        if (-not $npx) {
            $npxName = if ([IO.Path]::DirectorySeparatorChar -eq '\') { 'npx.cmd' } else { 'npx' }
            $npx = (Get-Command $npxName -CommandType Application -TotalCount 1).Source
            $node = (Get-Command node -CommandType Application -TotalCount 1).Source
        }
        $targetDirectory = Split-Path -Parent $targetPdf
        [void][IO.Directory]::CreateDirectory($targetDirectory)

        $temporaryName = '.build-' + [guid]::NewGuid().ToString('N')
        $temporaryPdf = Join-Path $targetDirectory ($temporaryName + '.pdf')
        $temporaryConfig = Join-Path $targetDirectory ($temporaryName + '.json')
        $startedAt = [datetime]::UtcNow
        $configPath = if ($configItem) { $configFile } else { '-' }
        $prepareConfig = @'
const fs = require('node:fs');
const [configPath, output, configFile] = process.argv.slice(1);
const config = configPath === '-' ? {} : require(configPath);
fs.writeFileSync(configFile, JSON.stringify({ ...config, dest: output }), { flag: 'wx' });
'@
        & $node -e $prepareConfig $configPath $temporaryPdf $temporaryConfig
        if ($LASTEXITCODE -ne 0) { throw 'Не вдалося підготувати конфігурацію md-to-pdf.' }

        Write-Host "Конвертую: $relativePath -> pdf/$pdfRelativePath" -ForegroundColor Yellow
        & $npx --yes md-to-pdf $file.FullName --basedir $sourceFolder --config-file $temporaryConfig
        if ($LASTEXITCODE -ne 0) { throw "md-to-pdf завершився з кодом $LASTEXITCODE." }
        if (-not (Test-Path -LiteralPath $temporaryPdf -PathType Leaf) -or
            (Get-Item -LiteralPath $temporaryPdf).Length -eq 0) {
            throw 'Конвертер не створив PDF.'
        }
        [IO.File]::SetLastWriteTimeUtc($temporaryPdf, $startedAt)

        for ($attempt = 1; $attempt -le 5; $attempt++) {
            try {
                if ([IO.File]::Exists($targetPdf)) {
                    [IO.File]::Replace($temporaryPdf, $targetPdf, [NullString]::Value)
                } else {
                    [IO.File]::Move($temporaryPdf, $targetPdf)
                }
                break
            } catch [IO.IOException] {
                if ($attempt -eq 5) { throw }
                Start-Sleep -Milliseconds 500
            }
        }
        $convertedCount++
    } catch {
        $failedCount++
        Write-Host "Помилка для $($file.FullName): $($_.Exception.Message)" -ForegroundColor Red
    } finally {
        foreach ($temporaryFile in @($temporaryPdf, $temporaryConfig)) {
            if ($temporaryFile -and (Test-Path -LiteralPath $temporaryFile)) {
                Remove-Item -LiteralPath $temporaryFile -ErrorAction Continue
            }
        }
    }
}

Write-Host "Згенеровано: $convertedCount. Актуальні: $skippedCount. Порожні: $emptyCount. Помилки: $failedCount."
if ($failedCount -gt 0) { exit 1 }
exit 0
