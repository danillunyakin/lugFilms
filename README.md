# Кінорейтинг — курсова робота (Flutter)

Застосунок для ведення персонального рейтингу фільмів і серіалів.
Дані зберігаються локально в базі даних **SQLite** (пакет `sqflite`).

## Функціонал

- Splash screen (нативний + анімований екран у застосунку)
- Унікальна іконка застосунку
- Реєстрація нового користувача (пароль зберігається як SHA-256 хеш)
- Авторизація (сесія запам'ятовується, повторно логінитися не треба)
- Видалення облікового запису (з підтвердженням паролем)
- Створення запису про фільм/серіал: постер (галерея або камера), назва, тип, рік, опис
- Оцінка від 1 до 10 (зірки) і її редагування прямо на екрані перегляду
- Редагування та видалення записів
- Пошук за назвою та описом
- Фільтр: усі / фільми / серіали
- Сортування: нові, за назвою, за рейтингом (↑/↓), за роком

## Як запустити в Android Studio

1. **File → New → New Flutter Project** → Flutter → назва проєкту **`movie_rating`** (саме так, бо на цю назву посилаються тести).
2. Скопіюйте з архіву у створений проєкт із заміною:
   - папку `lib/`
   - папку `assets/`
   - папку `test/`
   - файл `pubspec.yaml`
3. Відкрийте термінал в Android Studio (внизу вкладка **Terminal**) і виконайте:
   ```
   flutter pub get
   dart run flutter_launcher_icons
   dart run flutter_native_splash:create
   ```
   Перша команда встановлює бібліотеки, друга генерує іконку, третя — нативний splash screen.
4. Назва застосунку під іконкою: відкрийте `android/app/src/main/AndroidManifest.xml`
   і замініть `android:label="movie_rating"` на `android:label="Кінорейтинг"`.
5. Запустіть емулятор або підключіть телефон і натисніть **Run ▶**.

Якщо після генерації іконки/splash щось не оновилося — зробіть `flutter clean`, потім `flutter pub get` і запустіть знову.

## Структура проєкту

```
lib/
├── main.dart                     — точка входу, тема застосунку
├── models/
│   ├── user.dart                 — модель користувача
│   └── movie.dart                — модель фільму + варіанти сортування
├── db/
│   └── database_helper.dart      — робота з SQLite (CRUD)
├── services/
│   ├── auth_service.dart         — реєстрація, вхід, вихід, видалення акаунту
│   └── poster_service.dart       — вибір і збереження постерів
├── widgets/
│   ├── rating_stars.dart         — відображення рейтингу зірками
│   └── poster_image.dart         — постер або заглушка
└── screens/
    ├── splash_screen.dart        — splash screen
    ├── login_screen.dart         — авторизація
    ├── register_screen.dart      — реєстрація
    ├── home_screen.dart          — список, пошук, фільтр, сортування
    ├── movie_form_screen.dart    — додавання / редагування запису
    ├── movie_details_screen.dart — перегляд, зміна рейтингу, видалення
    └── delete_account_screen.dart — видалення облікового запису
assets/
├── icon/    — іконка застосунку
└── splash/  — логотип для splash screen
```

## База даних

**users**

| Поле | Тип | Опис |
|---|---|---|
| id | INTEGER PK | ідентифікатор |
| username | TEXT UNIQUE | логін |
| password_hash | TEXT | SHA-256 хеш пароля |
| created_at | TEXT | дата реєстрації |

**movies**

| Поле | Тип | Опис |
|---|---|---|
| id | INTEGER PK | ідентифікатор |
| user_id | INTEGER FK → users.id | власник запису (ON DELETE CASCADE) |
| title | TEXT | назва |
| type | TEXT | `film` або `series` |
| year | INTEGER | рік виходу (необов'язково) |
| description | TEXT | опис / враження |
| poster_path | TEXT | шлях до файлу постера на пристрої |
| rating | INTEGER | оцінка 1–10 |
| created_at | TEXT | дата додавання |

Постери копіюються в папку застосунку (`ApplicationDocumentsDirectory/posters`),
а в БД зберігається лише шлях до файлу.

## Використані пакети

| Пакет | Для чого |
|---|---|
| sqflite, path | локальна БД SQLite |
| path_provider | папка застосунку для збереження постерів |
| image_picker | вибір фото з галереї / камери |
| shared_preferences | збереження сесії (id поточного користувача) |
| crypto | хешування пароля |
| flutter_launcher_icons | генерація іконки |
| flutter_native_splash | генерація нативного splash screen |
