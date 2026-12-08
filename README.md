# Employee Management

A simple Employee Management application with a **PHP** backend, a **Flutter** frontend
and a **MySQL** database.

The app lists all employees. Employees who are **active** and have completed
**more than 5 years** with the organization are **highlighted in green**.

---

## 1. Specification

### Requirement

> Develop a simple Employee Management application using PHP (backend) and Flutter
> (frontend) with a database of your choice. The application should display all
> employees. Employees who are active and have completed more than 5 years with the
> organization should be highlighted in green.

### How it is met

| Requirement | Implementation |
|---|---|
| PHP backend | Plain PHP 8 + PDO API: `backend/api/employees.php` |
| Database | MySQL / MariaDB (XAMPP), database `employee_management`, table `employees` |
| Flutter frontend | `employee_management_app/` (Android) |
| Display all employees | The app loads every page from the API (`action=list`, 100 per page) and shows all of them |
| Green highlight | Backend returns `is_highlighted`; the app shows those employees with a green card, green avatar and a green experience badge |

### Highlight rule

```
is_highlighted = is_active AND joining_date < (today - 5 years)
```

- "More than 5 years" is **strict**: an employee whose 5-year anniversary is today is
  *not* highlighted until the next day.
- Inactive employees are never highlighted, however long their service.
- The rule is calculated on the **backend** (`fix_row()` in `backend/api/employees.php`),
  using the `Asia/Kolkata` timezone for "today". The app only reads the flag.

### App features

- Splash screen with logo, then the employee list
- Summary cards: Total, Active, 5+ years
- Search by name, role or department
- Filter tabs: All / 5+ years / Active / Inactive
- Each card shows name, designation, department, email, joining date, Active/Inactive
  status and experience (e.g. `9 yrs 2 mos`, `3 months`)
- Pull down to refresh; clear error screen with Retry if the server can't be reached

---

## 2. Tech stack

| Part | Technology | Version used |
|---|---|---|
| Backend | PHP (PDO) on Apache | PHP 8.5, Apache 2.4 (XAMPP) |
| Database | MariaDB / MySQL | MariaDB 10.11 (XAMPP) |
| Frontend | Flutter / Dart | Flutter 3.50 (stable), Dart SDK ^3.14 |
| Packages | `http`, `intl`, `material_ui` | see `pubspec.yaml` |

Any recent XAMPP (PHP 8.1 or newer) should work.

---

## 3. Project structure

```
Employee_management/
├── README.md
├── backend/                         PHP API (copy to C:\xampp\htdocs\backend)
│   ├── config/database.php          DB connection ($con), timezone
│   └── api/employees.php            Employees API + highlight rule
└── employee_management_app/         Flutter app
    ├── pubspec.yaml
    ├── assets/images/               bg.jpeg, splash_logo.png
    ├── lib/
    │   ├── main.dart                App entry, theme
    │   ├── app_colors.dart          All colours
    │   ├── models/employee.dart     Employee model + experience text
    │   ├── services/employee_service.dart   Calls the API (backend URL is here)
    │   ├── screens/splash_screen.dart
    │   ├── screens/employee_list_screen.dart
    │   └── widgets/employee_card.dart
    └── test/employee_list_test.dart Widget and unit tests
```

---

## 4. How to run

### Prerequisites

- [XAMPP](https://www.apachefriends.org/) (Apache + MySQL + PHP)
- [Flutter SDK](https://docs.flutter.dev/get-started/install) with Android SDK
- An Android phone (USB debugging on) or an Android emulator

### Step 1 – Start XAMPP

Open the XAMPP Control Panel and **Start** both **Apache** and **MySQL**.

### Step 2 – Create the database

Open http://localhost/phpmyadmin, click the **SQL** tab, paste the script below and
click **Go**. It creates the database, the table and 15 sample employees.

```sql
CREATE DATABASE IF NOT EXISTS employee_management
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE employee_management;

CREATE TABLE IF NOT EXISTS employees (
    id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    email         VARCHAR(150) NOT NULL UNIQUE,
    designation   VARCHAR(100) NOT NULL,
    department    VARCHAR(100) NOT NULL,
    joining_date  DATE         NOT NULL,
    is_active     TINYINT(1)   NOT NULL DEFAULT 1,
    created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO employees (name, email, designation, department, joining_date, is_active) VALUES
('Aarav Sharma',   'aarav.sharma@example.com',   'Engineering Manager', 'Engineering',     '2017-10-07', 1),
('Priya Nair',     'priya.nair@example.com',     'Senior Developer',    'Engineering',     '2019-07-07', 1),
('Rahul Verma',    'rahul.verma@example.com',    'HR Manager',          'Human Resources', '2014-12-07', 1),
('Sneha Iyer',     'sneha.iyer@example.com',     'Accountant',          'Finance',         '2020-12-06', 1),
('Karthik Raja',   'karthik.raja@example.com',   'DevOps Engineer',     'Engineering',     '2021-12-06', 1),
('Divya Menon',    'divya.menon@example.com',    'QA Engineer',         'Quality',         '2021-12-07', 1),
('Arjun Reddy',    'arjun.reddy@example.com',    'Developer',           'Engineering',     '2022-01-07', 1),
('Meera Pillai',   'meera.pillai@example.com',   'UI Designer',         'Design',          '2023-12-07', 1),
('Vikram Singh',   'vikram.singh@example.com',   'Sales Executive',     'Sales',           '2025-06-07', 1),
('Ananya Das',     'ananya.das@example.com',     'Intern',              'Engineering',     '2026-09-07', 1),
('Suresh Kumar',   'suresh.kumar@example.com',   'Senior Accountant',   'Finance',         '2016-12-07', 0),
('Lakshmi Prasad', 'lakshmi.prasad@example.com', 'Support Lead',        'Support',         '2018-08-07', 0),
('Rohan Gupta',    'rohan.gupta@example.com',    'Developer',           'Engineering',     '2024-12-07', 0),
('Fatima Sheikh',  'fatima.sheikh@example.com',  'Product Manager',     'Product',         '2020-04-07', 0),
('Gowri Shankar',  'gowri.shankar@example.com',  'Office Admin',        'Administration',  '2026-01-07', 0);
```

The sample data covers every case: active with more than 5 years (green), active with
less than 5 years, and inactive employees with long service (not green).

### Step 3 – Install the backend

Copy the `backend` folder into XAMPP's web folder so you have:

```
C:\xampp\htdocs\backend\config\database.php
C:\xampp\htdocs\backend\api\employees.php
```

The database settings in `config/database.php` match a default XAMPP install
(user `root`, no password, database `employee_management`). Change them there if yours differ.

**Check it works:** open http://localhost/backend/api/employees.php in a browser.
You should see:

```json
{"status":"error","message":"Invalid request."}
```

That is expected (the browser sends no `action`), and it means PHP and Apache are working.
To see real data, run this in a terminal:

```
curl -X POST -d "action=list" http://localhost/backend/api/employees.php
```

### Step 4 – Point the app to your backend

Open `employee_management_app/lib/services/employee_service.dart` and set
`defaultBaseUrl` for how you run the app:

```dart
static const String defaultBaseUrl = 'http://192.168.137.1/backend';
```

| Running on | Use |
|---|---|
| Android emulator | `http://10.0.2.2/backend` |
| Real phone (same Wi-Fi / PC hotspot as the PC) | `http://<your-PC-IP>/backend` – find the IP with `ipconfig` |

For a real phone, Windows Firewall must allow incoming connections to Apache (port 80).
To test, open `http://<your-PC-IP>/backend/api/employees.php` in the phone's browser –
you should see the same "Invalid request." message as above.

### Step 5 – Run the Flutter app

```
cd employee_management_app
flutter pub get
flutter run
```

Use a full restart (not hot reload) after changing `defaultBaseUrl`.

To build an installable APK instead:

```
flutter build apk --release
```

The APK is created at `build/app/outputs/flutter-apk/app-release.apk`.

---

## 5. API reference

**Endpoint:** `POST http://<host>/backend/api/employees.php`
**Body:** form fields (`application/x-www-form-urlencoded` or `multipart/form-data`)

| `action` | Other fields | Response |
|---|---|---|
| `list` | `page` (default 1), `limit` (default 20, max 100), `search`, `is_active` (0/1) | `{status, data: [Employee], meta: {page, limit, total, total_pages}}` |
| `get` | `id` | `{status, data: Employee}` |
| `create` | `name`, `email`, `designation`, `department`, `joining_date` (YYYY-MM-DD), `is_active` | `{status, message, id}` |
| `update` | `id` + same fields as create | `{status, message}` |
| `delete` | `id` | `{status, message}` |

Errors are returned as `{"status": "error", "message": "..."}`.
`create`/`update` validate all fields (required, max length, valid email, real date)
and reject duplicate emails.

**Employee object** (`years_of_service` and `is_highlighted` are calculated by the backend):

```json
{
  "id": 1,
  "name": "Aarav Sharma",
  "email": "aarav.sharma@example.com",
  "designation": "Engineering Manager",
  "department": "Engineering",
  "joining_date": "2017-10-07",
  "is_active": true,
  "created_at": "2026-12-07 21:53:26",
  "updated_at": "2026-12-07 21:53:26",
  "years_of_service": 9,
  "is_highlighted": true
}
```

---

## 6. Tests

```
cd employee_management_app
flutter test
```

The tests (no server needed – the API is mocked) check:

- only highlighted employees get the green card, and the summary counts are correct
- filter tabs and search narrow the list
- all pages are loaded so every employee is shown
- error screen and Retry when the API fails or returns non-JSON
- the splash screen opens the employee list
- experience text (`9 yrs 2 mos`, `5 years`, `3 months`, ...)

---

## 7. Troubleshooting

| Problem | Fix |
|---|---|
| App shows "Could not load employees" | Check Apache and MySQL are running, and `defaultBaseUrl` uses the right IP |
| Works in the PC browser but not on the phone | Phone not on the same network, or Windows Firewall is blocking port 80 |
| Empty reply / "not JSON" error | MySQL is stopped or the database/table doesn't exist – repeat Step 2 |
| Changed the URL but nothing changed | Do a full restart / reinstall, not hot reload |
