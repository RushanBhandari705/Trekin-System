# Offline Trek Check-in System (Sprint 1)

A mobile check-in and safety tracking system designed for Nepal trekking regions with weak or absent internet connectivity. Trekkers register their trek plans and receive check-in codes; checkpoint officers record check-ins offline; data synchronizes once network connectivity is restored; administrators monitor overdue treks.

Sprint 1 delivers the core authentication foundation, role-based access control, offline session caching, and brand assets.

---

## Table of Contents
1. [Prerequisites & System Setup](#1-prerequisites--system-setup)
2. [Database Setup (PostgreSQL)](#2-database-setup-postgresql)
3. [Backend Server Setup](#3-backend-server-setup)
4. [Running Backend Tests](#4-running-backend-tests)
5. [Running the Mobile App (Flutter / Android)](#5-running-the-mobile-app-flutter--android)
6. [Testing on a Physical Android Phone](#6-testing-on-a-physical-android-phone)
7. [Postman API Collection](#7-postman-api-collection)
8. [File Structure and File Descriptions](#8-file-structure-and-file-descriptions)
9. [Important Security Notes](#9-important-security-notes)

---

## 1. Prerequisites & System Setup

Ensure the following tools are installed on your Mac (tested on macOS Apple Silicon):
- **macOS** with `zsh` shell
- **Git** (`git --version`)
- **Node.js** v20+ and **npm** (`node -v`, `npm -v`)
- **PostgreSQL 16** (`psql --version`)
- **Flutter 3.50+** and **Android SDK 36+** (`flutter doctor`)
- **Android Emulator** (running instance, e.g., `emulator-5554`)

---

## 2. Database Setup (PostgreSQL)

The database used is named `trek_db`.

### 2.1 Start PostgreSQL Service (if not already running)
```zsh
brew services start postgresql@16
```

### 2.2 Apply Database Schema
Run the schema file against `trek_db` using `psql`. This creates the `role` and `users` tables, and seeds the 3 default system roles (`trekker`, `officer`, `admin`):
```zsh
psql -d trek_db -f backend/sql/schema.sql
```
*Note: The script uses `CREATE TABLE IF NOT EXISTS` and `ON CONFLICT DO NOTHING`, making it safe to execute multiple times.*

---

## 3. Backend Server Setup

### 3.1 Navigate to the Backend Directory
```zsh
cd backend
```

### 3.2 Install Dependencies
```zsh
npm install
```

### 3.3 Configure Environment Variables (.env)
Create `backend/.env` based on `backend/.env.example`:
```zsh
cp .env.example .env
```
Populate `.env` with your local database credentials and generate a secure random 32-byte JWT secret:
```zsh
# Generate JWT_SECRET automatically on macOS:
sed -i '' "s/JWT_SECRET=/JWT_SECRET=$(openssl rand -hex 32)/g" .env
```

Your `.env` should look like this:
```env
PORT=3000
DB_HOST=localhost
DB_PORT=5432
DB_USER=bombaclat
DB_PASSWORD=
DB_NAME=trek_db
JWT_SECRET=<your-generated-random-hex-secret>
JWT_EXPIRES_IN=7d
BCRYPT_ROUNDS=10
MAX_FAILED_ATTEMPTS=5
LOCK_MINUTES=15
RATE_LIMIT_LOGIN_MAX=50
```

### 3.4 Seed the Initial Administrator
Run the administrative seed script with command-line arguments.

> [!WARNING]
> These credentials (`Admin User`, `admin@trek.test`, `Admin1234`) are for **development and project defense only**. They must be changed before any real production deployment.

```zsh
node scripts/seedAdmin.js "Admin User" "admin@trek.test" "Admin1234"
```
Output:
```
Admin created successfully! User ID: 1, Email: admin@trek.test
```

### 3.5 Start the Backend Server
```zsh
npm start
```
The server will start listening on port `3000`:
- Health check: `http://localhost:3000/health`
- Auth routes: `http://localhost:3000/auth/register`, `http://localhost:3000/auth/login`, `http://localhost:3000/auth/me`

---

## 4. Running Backend Tests

In a new terminal window, with the backend server running on port 3000:
```zsh
cd backend
npm test
```

The test runner (`tests/auth.test.js`) verifies all 12 core requirements:
1. Registration with invalid email or weak password returns `400` with field errors.
2. Foreign trekker registration without passport returns `400`.
3. Valid registration returns `201`.
4. Duplicate email registration returns `409`.
5. Registration payload attempting to send `role: "admin"` still creates a `trekker`.
6. Wrong password and non-existent email return `401` with the exact same error message (timing-safe).
7. Valid login returns `200` with JWT and role `trekker`.
8. 5 consecutive wrong passwords lock the account (`423`), even if the correct password is provided afterwards.
9. `GET /auth/me` with valid token returns `200` with sliding session token; missing or invalid token returns `401`.
10. Role checking: Trekker token on `/test/admin-only` returns `403`; on `/test/trekker-only` returns `200`.
11. Seeded Admin account can access `/test/admin-only` (`200`).
12. Deactivated user (`is_active = false`) cannot log in (`401`) and existing tokens are rejected on `/auth/me` (`401`).

---

## 5. Running the Mobile App (Flutter / Android)

### 5.1 Navigate to the App Directory
```zsh
cd app
```

### 5.2 Install Flutter Dependencies
```zsh
flutter pub get
```

### 5.3 Verify Code Quality
```zsh
flutter analyze
```

### 5.4 Run on the Android Emulator
Make sure your Android emulator is running (`sdk gphone64 arm64`, id `emulator-5554`), then launch:
```zsh
flutter run -d emulator-5554
```

---

## 6. Testing on a Physical Android Phone

When testing on a real physical Android device connected via USB or Wi-Fi:
1. Connect your phone to the same Wi-Fi network as your Mac.
2. Find your Mac's local network IP address by running:
   ```zsh
   ipconfig getifaddr en0
   ```
   *(For example: `192.168.1.150`)*
3. Open `app/lib/config.dart` and update `baseUrl`:
   ```dart
   static const String baseUrl = 'http://192.168.1.150:3000';
   ```
4. Run the app on your physical device:
   ```zsh
   flutter run -d <your-device-id>
   ```

---

## 7. Postman API Collection

A complete Postman collection is included in the project root:
- `Trek_Checkin_API.postman_collection.json` (also mirrored in `backend/Trek_Checkin_API.postman_collection.json`)

To use:
1. Open Postman.
2. Click **Import** and select `Trek_Checkin_API.postman_collection.json`.
3. The collection includes pre-configured requests for Registration, Login (Trekker & Admin), `/auth/me` sliding session, and role check test routes.

---

## 8. File Structure and File Descriptions

```
trekin system/
├── README.md                                  # This documentation guide
├── Trek_Checkin_API.postman_collection.json   # Postman API test collection
├── .gitignore                                 # Git ignore rules
│
├── backend/                                   # Node.js Express backend
│   ├── .env.example                           # Template for environment variables (no secrets)
│   ├── .gitignore                             # Backend git ignore (ignores .env and node_modules)
│   ├── package.json                           # Node.js project manifest & scripts
│   ├── sql/
│   │   └── schema.sql                         # PostgreSQL schema (role and users tables + seed roles)
│   ├── scripts/
│   │   └── seedAdmin.js                       # CLI script to seed the first administrator
│   ├── src/
│   │   ├── app.js                             # Express app configuration, security middleware, error handler
│   │   ├── server.js                          # Server entrypoint with JWT_SECRET check
│   │   ├── config/
│   │   │   └── db.js                          # PostgreSQL connection pool using 'pg'
│   │   ├── controllers/
│   │   │   └── authController.js              # Handlers for register, login, and getMe (sliding session)
│   │   ├── middleware/
│   │   │   ├── auth.js                        # requireAuth (DB check) and requireRole middleware
│   │   │   └── rateLimiter.js                 # Login route rate limiter (express-rate-limit)
│   │   ├── routes/
│   │   │   ├── auth.js                        # Public & protected authentication endpoints
│   │   │   └── test.js                        # Role verification routes (/test/trekker-only, etc.)
│   │   └── utils/
│   │       └── validation.js                  # Validation functions matching mobile app rules
│   └── tests/
│       └── auth.test.js                       # 12-case comprehensive automated test suite
│
└── app/                                       # Flutter Android mobile application
    ├── pubspec.yaml                           # Flutter dependencies, assets, and launcher icon setup
    ├── analysis_options.yaml                  # Dart analysis and linter configuration
    ├── assets/
    │   └── images/                            # Original brand identity assets
    │       ├── logo_mark.svg                  # SVG mountain ridge + check pin emblem
    │       ├── logo_mark.png                  # 1024x1024 transparent logo mark
    │       ├── logo_full.svg                  # SVG full logo with typography
    │       ├── logo_full.png                  # 1024x1024 transparent full logo
    │       ├── logo_light.svg                 # SVG light version for dark backgrounds
    │       ├── logo_light.png                 # 1024x1024 transparent light version
    │       └── app_icon.png                   # 1024x1024 square app icon
    ├── test/
    │   └── widget_test.dart                   # Flutter smoke and UI widget tests
    └── lib/
        ├── main.dart                          # Application entry point with Provider wrapper
        ├── config.dart                        # Server URL and brand color palette
        ├── models/
        │   ├── user_model.dart                # User data model
        │   └── api_exception.dart             # Standardized API and network exception
        ├── services/
        │   ├── api_service.dart               # HTTP client with auto-Bearer, timeout, offline handler
        │   └── storage_service.dart           # Encrypted local storage using flutter_secure_storage
        ├── providers/
        │   └── auth_provider.dart             # Central auth state manager (offline JWT validation)
        ├── utils/
        │   └── validators.dart                # Client-side input validation matching backend rules
        ├── widgets/
        │   ├── custom_text_field.dart         # Reusable form field with show/hide password toggle
        │   ├── custom_button.dart             # Action button with loading spinner
        │   └── logout_dialog.dart             # Logout confirmation checking unsynced records
        └── screens/
            ├── auth_gate.dart                 # Reactive state gate routing based on AuthStatus and role
            ├── splash_screen.dart             # Launch splash checking saved offline session
            ├── login_screen.dart              # Login form with server error and lockout banners
            ├── register_screen.dart           # Trekker self-registration form with conditional passport
            ├── trekker_home_screen.dart       # Trekker home with offline badge & coming-soon features
            ├── officer_home_screen.dart       # Checkpoint officer home with coming-soon features
            ├── admin_home_screen.dart         # Administrator portal with coming-soon features
            └── must_change_password_screen.dart # Required password change placeholder screen
```

---

## 9. Important Security Notes

1. **Parameterised Queries Only**: Every database interaction uses `$1, $2` parameters via `pg.Pool.query()` to prevent SQL injection.
2. **Timing-Attack Resistance**: When an unrecognized email attempts login, the backend runs a dummy bcrypt comparison so response times do not leak whether an account exists.
3. **Encrypted Mobile Storage**: Authentication tokens and session metadata are stored strictly in `flutter_secure_storage` (Android Keystore / encrypted SharedPreferences), never plain SharedPreferences.
4. **Offline Resilience**: On application startup, the stored JWT is decoded and verified **locally on the phone** using `jwt_decoder`. The user is granted immediate access to their home screen without requiring an internet connection. Background synchronization refreshes the sliding 7-day token only when internet is available.
5. **No Firebase**: In accordance with project requirements, no Firebase services or libraries are included in this sprint.
