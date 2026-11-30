# Лабораторна робота №19 (2 години)

**Тема:** Використання готових рішень — підключення сторонніх UI-бібліотек та плагінів через CDN (слайдери, іконки, анімації, сповіщення без складної збірки).

Інтернет-магазин "TechShop" отримує сучасний візуальний інтерфейс без використання збирачів проєктів: за допомогою CDN підключаються слайдер акційних товарів (`Swiper`), векторні іконки (`Lucide`), декларативні анімації появи елементів (`AOS`) та неблокуючі toast-сповіщення (`Toastify`), які замінюють стандартні `alert()` з попередньої роботи.

**Мета:** Навчитися підключати та налаштовувати сторонні UI-бібліотеки й плагіни через мережі доставки контенту (CDN), розуміти правильний порядок завантаження CSS та JS-ресурсів, інтегрувати зовнішні компоненти з динамічним DOM-рендерингом і CSS-змінними тем оформлення, а також забезпечувати безпечну ініціалізацію плагінів із перевіркою доступності (graceful degradation).

**Технологічний стек:** HTML5, CSS3 (CSS-змінні тем з ЛР №16), JavaScript (ES6+), CDN (jsDelivr / unpkg), Swiper.js v11, Lucide Icons, AOS (Animate On Scroll), Toastify.js, Chrome DevTools (Network, Console), Git / GitHub, Live Server.

## Завдання

### 1. Перелік завдань

- підготувати робочу копію проєкту "TechShop" з ЛР №18 (`web_lab_19` або гілка `lab-19`) та додати окремий модуль ініціалізації плагінів `assets/scripts/uiPlugins.js`;
- підключити через CDN стилі та скрипти чотирьох UI-бібліотек (`Swiper`, `Lucide Icons`, `AOS`, `Toastify.js`) у `index.html`, дотримуючись коректного порядку підключення CSS і JS;
- додати над каталогом товарів секцію акційних пропозицій («Хіти продажів») на базі `Swiper` із пагінацією, стрілками навігації, автопрокруткою та адаптивними брейкпоінтами;
- замінити текстові позначки й емодзі на кнопках інтерфейсу (кошик, «Улюблене», перемикач теми, очищення фільтрів, оформлення замовлення) на векторні іконки `Lucide` і забезпечити їх повторну ініціалізацію після динамічного рендерингу карток;
- підключити бібліотеку `AOS` для плавної появи секцій і карток каталогу при прокручуванні сторінки з викликом `AOS.refresh()` після фільтрації чи зміни сторінки;
- реалізувати обгортку `showToast(message, type)` на базі `Toastify.js` та замінити виклики `alert()` (з ЛР №18 при оформленні замовлення, додаванні в кошик і помилках) на стилізовані toast-сповіщення;
- адаптувати зовнішній вигляд слайдера та сповіщень під світлу й темну теми (ЛР №16) за допомогою CSS-змінних;
- перевірити завантаження CDN-ресурсів у DevTools (Network), протестувати сценарій відмови CDN (offline/блокування скрипта) та зафіксувати зміни у Git.

### 2. Додаткові завдання (для отримання максимальної оцінки)

- додати в `index.html` атрибути `integrity` (SRI — Subresource Integrity) та `crossorigin="anonymous"` для підключених CDN-ресурсів;
- реалізувати у слайдері `Swiper` інтерактивну кнопку «Додати в кошик» або «Перейти до товару» з прив'язкою до існуючого масиву `allProducts` через `data-product-id`;
- додати підтримку поваги до налаштувань користувача `prefers-reduced-motion: reduce` при ініціалізації `AOS` (вимикати анімації, якщо користувач у системі вимкнув рух);
- додати кнопку «Копіювати JSON DTO» (якщо вона реалізована з ЛР №18) з виведенням `showToast('DTO скопійовано в буфер обміну', 'info')`.

## Хід виконання роботи

### Крок 1. Підготовка проєкту та архітектура підключення CDN

Скопіюйте проєкт з ЛР №18 у нову папку `web_lab_19` (або створіть нову гілку `lab-19` у спільному репозиторії). Створіть новий файл `assets/scripts/uiPlugins.js`, у який буде винесено конфігурацію та безпечну ініціалізацію сторонніх UI-бібліотек:

```text
web_lab_19/
├── assets/
│   ├── css/
│   │   └── style.css          # існуючі стилі + кастомізація Swiper, AOS та Toastify під теми
│   └── scripts/
│       ├── orderService.js    # сервіс формування DTO з ЛР №18
│       ├── uiPlugins.js       # новий модуль ініціалізації Swiper, Lucide, AOS, Toastify
│       └── main.js            # основна логіка каталогу, кошика, URL-стану та форми
├── index.html                 # підключення CDN-ресурсів і розмітка промо-слайдера
└── readme.md                  # опис виконаної роботи
```

Перед підключенням бібліотек через CDN врахуйте три базові правила:
- порядок CSS - стилі сторонніх бібліотек (`swiper-bundle.min.css`, `aos.css`, `toastify.min.css`) мають підключатися у `<head>` **до** вашого `assets/css/style.css`, щоб ваші власні правила та CSS-змінні могли перевизначати стандартне оформлення плагінів;
- порядок JS - скрипти сторонніх бібліотек підключаються перед `uiPlugins.js` та `main.js`, щоб на момент виконання вашого коду глобальні об'єкти (`Swiper`, `lucide`, `AOS`, `Toastify`) уже були визначені;
- фіксація версій - у навчальних і бойових проєктах краще вказувати конкретну версію в URL (наприклад, `swiper@11`, `aos@2.3.4`), а не `@latest`, щоб несподіване оновлення бібліотеки на CDN не зламало інтерфейс.

---

### Крок 2. Підключення CDN-бібліотек у `index.html`

Відкрийте `index.html` і додайте у секцію `<head>` посилання на CSS-файли `Swiper`, `AOS` та `Toastify` (обов'язково перед `assets/css/style.css`):

```html
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>TechShop — Інтернет-магазин</title>

  <!-- ЛР №19: стилі сторонніх UI-бібліотек через CDN -->
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/swiper@11/swiper-bundle.min.css">
  <link rel="stylesheet" href="https://unpkg.com/aos@2.3.4/dist/aos.css">
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/toastify-js/src/toastify.min.css">

  <!-- Власні стилі підключаються після CDN, щоб мати вищий пріоритет -->
  <link rel="stylesheet" href="./assets/css/style.css">
</head>
```

Перед закриваючим тегом `</body>` підключіть JS-файли бібліотек, а потім ваші локальні модулі (`orderService.js`, `uiPlugins.js`, `main.js`):

```html
  <!-- ЛР №19: скрипти сторонніх UI-бібліотек через CDN -->
  <script src="https://cdn.jsdelivr.net/npm/swiper@11/swiper-bundle.min.js"></script>
  <script src="https://unpkg.com/aos@2.3.4/dist/aos.js"></script>
  <script src="https://cdn.jsdelivr.net/npm/toastify-js"></script>
  <script src="https://unpkg.com/lucide@0.460.0/dist/umd/lucide.min.js"></script>

  <!-- Локальні скрипти проєкту -->
  <script src="./assets/scripts/orderService.js"></script>
  <script src="./assets/scripts/uiPlugins.js"></script>
  <script src="./assets/scripts/main.js"></script>
</body>
```

---

### Крок 3. Створення слайдера акційних пропозицій (`Swiper.js`)

Додайте в `index.html` над панеллю фільтрів і сіткою товарів (`#products-grid`) нову секцію зі структурою класів, яку очікує `Swiper`: обов'язкова обгортка `.swiper`, контейнер слайдів `.swiper-wrapper` та окремі картки `.swiper-slide`.

```html
<!-- ЛР №19: промо-слайдер хітів продажів на базі Swiper -->
<section class="promo-section" data-aos="fade-down">
  <div class="section-header">
    <h2>Хіти продажів та акції</h2>
  </div>

  <div class="swiper promo-swiper" id="promoSwiper">
    <div class="swiper-wrapper">
      <div class="swiper-slide promo-card">
        <span class="promo-badge">-15%</span>
        <h3>Ноутбуки для навчання та розробки</h3>
        <p>Швидкі SSD, автономність до 12 годин та гарантія 24 місяці.</p>
      </div>
      <div class="swiper-slide promo-card">
        <span class="promo-badge">ХІТ</span>
        <h3>Бездротові навушники ANC</h3>
        <p>Активне шумозаглушення та до 40 годин музики без підзарядки.</p>
      </div>
      <div class="swiper-slide promo-card">
        <span class="promo-badge">NEW</span>
        <h3>Механічні клавіатури</h3>
        <p>Гаряча заміна перемикачів (Hot-Swap) та RGB-підсвічування.</p>
      </div>
      <div class="swiper-slide promo-card">
        <span class="promo-badge">0%</span>
        <h3>Оплата частинами без переплат</h3>
        <p>Оформлюйте замовлення онлайн за кілька кліків у "TechShop".</p>
      </div>
    </div>

    <!-- Елементи керування Swiper -->
    <div class="swiper-pagination"></div>
    <div class="swiper-button-prev" aria-label="Попередній слайд"></div>
    <div class="swiper-button-next" aria-label="Наступний слайд"></div>
  </div>
</section>
```

> [!NOTE]
> Атрибут `data-aos="fade-down"` на секції `.promo-section` одразу готує її до анімації появи через бібліотеку `AOS`.

---

### Крок 4. Впровадження векторних іконок (`Lucide Icons`)

Бібліотека `Lucide` автоматично замінює будь-який тег із атрибутом `data-lucide="назва-іконки"` на оптимізований `<svg>`. Оновіть кнопки інтерфейсу в `index.html` (кнопка кошика в `<header>`, кнопка закриття модального вікна, перемикач теми тощо):

```html
<!-- Приклад оновлених елементів інтерфейсу з іконками Lucide -->
<button class="btn-cart" id="openCartBtn">
  <i data-lucide="shopping-cart" class="ui-icon"></i>
  <span>Кошик</span>
</button>

<button class="theme-toggle-btn" id="themeToggleBtn" aria-label="Змінити тему">
  <i data-lucide="moon" class="ui-icon"></i>
  <span>Тема</span>
</button>
```

Аналогічно додайте `<i data-lucide="trash-2" class="ui-icon"></i>` у кнопку очищення фільтрів або видалення товару з кошика, `<i data-lucide="heart" class="ui-icon"></i>` для кнопки «Улюблене», а `<i data-lucide="check-circle" class="ui-icon"></i>` — у кнопку підтвердження замовлення.

> [!IMPORTANT]
> Оскільки картки товарів у `#products-grid` та позиції кошика у `#cartItemsContainer` створюються динамічно через JavaScript, одноразового виклику `lucide.createIcons()` при завантаженні сторінки недостатньо. Після кожного перемальовування DOM потрібно викликати функцію оновлення іконок.

---

### Крок 5. Модуль безпечної ініціалізації плагінів (`assets/scripts/uiPlugins.js`)

Створіть файл `assets/scripts/uiPlugins.js`. Для кожної бібліотеки реалізуйте перевірку її наявності (`typeof ... !== 'undefined'`), щоб у разі блокування CDN або відсутності інтернету решта функціоналу магазину (каталог, кошик, `OrderProcessingService`) продовжувала працювати без критичних помилок.

```javascript
// ===================== ЛР №19: ініціалізація CDN-плагінів =====================

/**
 * Безпечно ініціалізує або оновлює SVG-іконки Lucide у поточному DOM
 */
function refreshIcons() {
  if (typeof window.lucide !== 'undefined' && typeof window.lucide.createIcons === 'function') {
    window.lucide.createIcons();
  }
}

/**
 * Ініціалізує промо-слайдер Swiper з адаптивними брейкпоінтами
 */
function initPromoSlider() {
  const sliderEl = document.getElementById('promoSwiper');
  if (!sliderEl || typeof window.Swiper === 'undefined') {
    console.warn('ЛР №19: Swiper не завантажено або елемент #promoSwiper відсутній.');
    return null;
  }

  return new window.Swiper('#promoSwiper', {
    slidesPerView: 1,
    spaceBetween: 16,
    loop: true,
    autoplay: {
      delay: 4000,
      disableOnInteraction: false,
      pauseOnMouseEnter: true
    },
    pagination: {
      el: '.swiper-pagination',
      clickable: true
    },
    navigation: {
      nextEl: '.swiper-button-next',
      prevEl: '.swiper-button-prev'
    },
    breakpoints: {
      640: {
        slidesPerView: 2,
        spaceBetween: 20
      },
      1024: {
        slidesPerView: 3,
        spaceBetween: 24
      }
    }
  });
}

/**
 * Ініціалізує бібліотеку анімацій при прокрутці AOS
 */
function initScrollAnimations() {
  if (typeof window.AOS === 'undefined') {
    console.warn('ЛР №19: бібліотеку AOS не завантажено.');
    return;
  }

  window.AOS.init({
    duration: 550,
    easing: 'ease-out-cubic',
    once: true,
    offset: 40
  });
}

/**
 * Оновлює позиції елементів AOS після динамічної зміни каталогу
 */
function refreshScrollAnimations() {
  if (typeof window.AOS !== 'undefined' && typeof window.AOS.refresh === 'function') {
    window.AOS.refresh();
  }
}

/**
 * Показує неблокуюче toast-сповіщення через Toastify.js
 * @param {string} message - текст повідомлення
 * @param {'success'|'error'|'info'} type - тип сповіщення
 */
function showToast(message, type = 'info') {
  if (typeof window.Toastify !== 'function') {
    // Fallback на випадок, якщо CDN Toastify недоступний
    console.log(`[Toast ${type}]:`, message);
    return;
  }

  const backgroundByType = {
    success: 'linear-gradient(135deg, #16a34a, #15803d)',
    error: 'linear-gradient(135deg, #dc2626, #b91c1c)',
    info: 'linear-gradient(135deg, #2563eb, #1d4ed8)'
  };

  window.Toastify({
    text: message,
    duration: 3200,
    close: true,
    gravity: 'top',
    position: 'right',
    stopOnFocus: true,
    style: {
      background: backgroundByType[type] || backgroundByType.info,
      borderRadius: '8px',
      boxShadow: '0 8px 20px rgba(0, 0, 0, 0.18)',
      fontSize: '14px'
    }
  }).showToast();
}
```

---

### Крок 6. Інтеграція плагінів у `assets/scripts/main.js` та стилізація під теми

У файлі `assets/scripts/main.js` виконайте такі оновлення:

- ініціалізація при старті - після завантаження DOM (або на початку ініціалізації застосунку) викличте `initPromoSlider()`, `initScrollAnimations()` та `refreshIcons()`;
- підтримка динамічного рендерингу - у функції рендерингу карток товарів (наприклад, `renderProducts()`) додавайте карткам атрибути `data-aos="fade-up"` та `data-aos-delay`, а в кінці рендерингу каталогу і кошика викликайте `refreshIcons()` та `refreshScrollAnimations()`;
- заміна `alert()` на `showToast()` - у всіх обробниках додавання товару до кошика та в обробнику форми замовлення `#checkoutForm` з ЛР №18 замініть `alert(...)` на `showToast(...)`.

Приклад оновлення обробника замовлення з ЛР №18 у `main.js`:

```javascript
// ===================== ЛР №19: заміна alert() на Toastify та оновлення іконок =====================

document.addEventListener('DOMContentLoaded', () => {
  initPromoSlider();
  initScrollAnimations();
  refreshIcons();
});

// Фрагмент оновленого обробника #checkoutForm із ЛР №18:
// замість alert(result.confirmationMessage) використовуємо showToast()
if (result.success) {
  showToast(result.confirmationMessage, 'success');
  cart = [];
  saveCartToStorage();
  updateCartSummary();
  sessionStorage.removeItem('checkoutDraft');
  checkoutForm.reset();
  refreshIcons();
} else {
  showToast(result.error, 'error');
}

// У блоці catch (error):
// showToast(error.message, 'error');
```

Додайте в кінець файлу `assets/css/style.css` стилі для промо-слайдера, іконок і перевизначення CSS-змінних `Swiper`, щоб елементи плагінів органічно поєднувалися зі світлою і темною темами з ЛР №16:

```css
/* ===== ЛР №19: стилізація UI-бібліотек (Swiper, Lucide) ===== */
.promo-section {
  max-width: 1200px;
  margin: 20px auto;
  padding: 0 16px;
}

.promo-swiper {
  padding: 12px 4px 40px;
  --swiper-theme-color: var(--accent-color, #2563eb);
  --swiper-navigation-size: 24px;
}

.promo-card {
  position: relative;
  box-sizing: border-box;
  min-height: 150px;
  padding: 20px;
  border-radius: 12px;
  background-color: var(--card-bg, #ffffff);
  color: var(--text-main, #1f2937);
  border: 1px solid var(--border-color, #e5e7eb);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.06);
}

.promo-badge {
  display: inline-block;
  margin-bottom: 10px;
  padding: 4px 10px;
  font-size: 12px;
  font-weight: 700;
  border-radius: 999px;
  background-color: var(--accent-color, #2563eb);
  color: #ffffff;
}

.ui-icon {
  width: 18px;
  height: 18px;
  vertical-align: middle;
  flex-shrink: 0;
}

.btn-cart,
.theme-toggle-btn {
  display: inline-flex;
  align-items: center;
  gap: 6px;
}
```

---

### Крок 7. Тестування CDN-ресурсів, стійкості та фіксація у Git

Перевірте роботу оновленого інтерфейсу через Live Server і зафіксуйте результати у DevTools:
- вкладка Network - переконайтеся, що файли `swiper-bundle.min.css`, `swiper-bundle.min.js`, `aos.css`, `aos.js`, `toastify.min.css`, `toastify.js` та `lucide.min.js` завантажуються зі статусом `200` (або `304`) без помилок CORS чи MIME-type;
- тестування слайдера та анімацій - змініть ширину вікна браузера (мобільний, планшет, десктоп) і перевірте, що `Swiper` перемикає кількість видимих слайдів (`1 -> 2 -> 3`), а при фільтрації товарів нові картки отримують іконки `Lucide` і плавно з'являються через `AOS`;
- перевірка сповіщень і тем - перемкніть тему оформлення (світла/темна), додайте товар у кошик та оформіть замовлення через форму `#checkoutForm`, переконавшись, що замість `alert()` з'являються toast-сповіщення `Toastify`, а DTO з ЛР №18 формується коректно;
- симуляція відмови CDN - у DevTools → Network тимчасово заблокуйте запит до `unpkg.com` (правий клік → *Block request domain*) і перезавантажте сторінку; переконайтеся, що завдяки перевіркам у `uiPlugins.js` консоль не містить неперехоплених винятків `ReferenceError`, а каталог і кошик залишаються працездатними.

Зафіксуйте зміни в системі контролю версій:

```bash
git add .
git commit -m "Lab 19: integrate Swiper, Lucide, AOS and Toastify via CDN"
git push origin master
```

### Контрольні запитання

- що таке CDN (Content Delivery Network) і які переваги та ризики має підключення UI-бібліотек через публічні CDN порівняно з локальним зберіганням файлів?
- чому в URL CDN-посилань рекомендується явно фіксувати версію бібліотеки (наприклад, `@11` або `@2.3.4`), а не використовувати тег `@latest`?
- для чого призначені атрибути `integrity` (Subresource Integrity, SRI) та `crossorigin="anonymous"` у тегах `<link>` та `<script>`?
- чому CSS-файли сторонніх бібліотек потрібно підключати у `<head>` перед власним `style.css`, а JS-файли бібліотек — перед локальними скриптами `uiPlugins.js` і `main.js`?
- чому після динамічного оновлення списку товарів або кошика через `innerHTML` необхідно повторно викликати `lucide.createIcons()` та `AOS.refresh()`?
- навіщо обгортати ініціалізацію зовнішніх плагінів у перевірки на кшталт `typeof window.Swiper !== 'undefined'` (принцип graceful degradation)?
- у яких випадках доцільно використовувати готові рішення через CDN, а коли краще перейти на локальне встановлення пакетів через `npm` та збирач модулів?

### Вимоги до звіту

- посилання на GitHub-репозиторій з виконаною роботою (гілка `master` або `lab-19`) надіслати в Google Classroom;
- у файлі `lab19.md` у корені репозиторію навести фрагменти коду підключення CDN у `index.html`, функцій `initPromoSlider()`, `refreshIcons()` та `showToast()` із файлу `assets/scripts/uiPlugins.js` з короткими поясненнями;
- у файлі `lab19.md` розмістити скріншоти: оновленого інтерфейсу "TechShop" зі слайдером `Swiper` та іконками `Lucide` (у світлій і темній темах), toast-сповіщення `Toastify` після оформлення замовлення, а також вкладки Network у DevTools зі статусами завантаження CDN-бібліотек;
- у файлі `lab19.md` дати письмові відповіді на контрольні запитання;
- за виконання додаткових завдань — описати їх реалізацію окремим розділом звіту з прикладом коду та результатом перевірки.
