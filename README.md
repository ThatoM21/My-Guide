# 🧭 MyGuide

## 🗄️ My Contribution — Database Team

As a database team member, I connected the PostgreSQL database to Django, ran database migrations, and edited the model definitions in [`tourism/models.py`](tourism/models.py) and [`trips/models.py`](trips/models.py).

## 📖 About the Project

MyGuide is a Flutter-based tourism and navigation application for visitors exploring Pretoria CBD. It helps users discover attractions, restaurants, historical sites, parks and museums, view useful information, and navigate the city.

The repository contains both the Flutter application and a Django REST API backed by PostgreSQL. Some catalogue content is still stored locally in `lib/data/`; having database models does not mean every screen is connected to an API.

## ✨ Main Features

- User registration, login and profile management
- Explore tourist attractions and places of interest
- Interactive maps and navigation
- Favourites, visited places, bucket lists and itineraries
- Safety information
- Landmark recognition and AI visitor guidance (requires additional services)

## 🛠️ Technologies Used

![Flutter](https://img.shields.io/badge/Flutter-Framework-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.12.1-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Python](https://img.shields.io/badge/Python-Backend-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Django](https://img.shields.io/badge/Django-6.1.2-092E20?style=for-the-badge&logo=django&logoColor=white)
![Django REST Framework](https://img.shields.io/badge/Django_REST_Framework-3.18.3-A30000?style=for-the-badge)
![Simple JWT](https://img.shields.io/badge/Simple_JWT-5.5.1-8A2BE2?style=for-the-badge&logo=jsonwebtokens&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Database-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)
![psycopg2](https://img.shields.io/badge/psycopg2-2.9.13-4169E1?style=for-the-badge)
![Google Cloud Vision](https://img.shields.io/badge/Google_Cloud-Vision-4285F4?style=for-the-badge&logo=googlecloud&logoColor=white)
![Ollama](https://img.shields.io/badge/Ollama-Local_Qwen-6B46C1?style=for-the-badge&logo=ollama&logoColor=white)
![Android Studio](https://img.shields.io/badge/Android_Studio-IDE-3DDC84?style=for-the-badge&logo=androidstudio&logoColor=white)
![Visual Studio Code](https://img.shields.io/badge/Visual_Studio_Code-Editor-007ACC?style=for-the-badge)

Versions shown reflect the declarations in `pubspec.yaml` and `requirements.txt`. Google Cloud Vision and Ollama are used for optional recognition and AI guidance.

## 📁 Project Structure

```text
My-Guide/
├── lib/                    # Flutter screens, widgets, theme, models and services
│   ├── main.dart
│   ├── data/               # Local catalogue data
│   └── services/           # API clients and API URL configuration
├── assets/images/          # Flutter image assets
├── mysite/                 # Django settings and root URL configuration
├── users/                  # Custom user model and authentication API
├── tourism/                # Place catalogue models and migrations
├── trips/                  # User travel data, itineraries and migrations
├── recognition/            # Landmark recognition and Qwen integration
├── database/myguide_db.sql # Alternative SQL-first schema/bootstrap script
├── manage.py               # Django management entry point
├── requirements.txt        # Python dependencies
├── pubspec.yaml            # Flutter dependencies and Dart SDK constraint
└── .env.example            # Example backend environment variables
```

## 🚀 Setup Instructions

Run the commands below from the repository root unless stated otherwise.

### 1. Prerequisites and clone

Install:

- Git and Python compatible with the Django version pinned in `requirements.txt`.
- PostgreSQL 13 or newer, with a running server and access to `psql` or pgAdmin. The schema uses PostgreSQL-specific features; SQLite is not a substitute.
- Flutter with a Dart SDK satisfying `^3.12.1`, as specified in `pubspec.yaml`.
- An Android emulator, connected device, or another supported Flutter target.

```bash
git clone https://github.com/ThatoM21/My-Guide.git
cd My-Guide
```

### 2. Create the Python environment

```bash
python -m venv .venv
```

Activate it on macOS/Linux:

```bash
source .venv/bin/activate
```

Or in Windows PowerShell:

```powershell
.\.venv\Scripts\Activate.ps1
```

Then install the backend dependencies:

```bash
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
```

`requirements.txt` contains exact pins, including `Django==6.1.2`. If installation reports that a pinned release is unavailable or incompatible with your Python version, confirm the intended dependency versions with the team; do not silently substitute other versions.

### 3. Configure the backend environment

Copy `.env.example` to `.env` and replace the placeholder secret and database credentials. On macOS/Linux:

```bash
cp .env.example .env
```

On Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

⚠️ **Django does not automatically load `.env` in this project.** `mysite/settings.py` reads the process environment with `os.environ`. Export the variables in the same terminal used to run Django, or configure your IDE to load them. For the supplied shell-compatible example file, macOS/Linux users can use:

```bash
set -a
source .env
set +a
```

Do not source an untrusted file. For values containing spaces or shell-special characters, use appropriate shell quoting. In PowerShell, set each variable explicitly, for example:

```powershell
$env:DJANGO_SECRET_KEY = 'replace-with-a-random-local-secret'
$env:DJANGO_DEBUG = 'True'
$env:DJANGO_ALLOWED_HOSTS = 'localhost,127.0.0.1,10.0.2.2'
$env:DB_NAME = 'myguide_dev_scratch'
$env:DB_USER = 'postgres'
$env:DB_PASSWORD = 'your-local-postgres-password'
$env:DB_HOST = 'localhost'
$env:DB_PORT = '5432'
```

For the setup below, set `DB_NAME` to **`myguide_dev_scratch`** in `.env` or your shell, rather than the example's `myguide_db`. Use your actual local PostgreSQL role and password. Keep `.env` and service credentials out of version control. `DJANGO_DEBUG=True` and the development server are for local use only.

### 4. Create a fresh database and apply migrations

⚠️ **Use a brand-new, disposable database.** The tourism/trips models and PostgreSQL contract migration contain draft/scratch-testing warnings. Do not apply this setup to the primary `myguide_db` or an existing populated database without a reviewed migration and backup plan.

Connect as a PostgreSQL administrator, for example:

```bash
psql -U postgres -h localhost
```

Create the database (adjust the owner if your `DB_USER` is not `postgres`):

```sql
CREATE DATABASE myguide_dev_scratch OWNER postgres;
```

Exit `psql` with `\q`. With the virtual environment active and the environment variables loaded, use the **Django-first** setup:

```bash
python manage.py check
python manage.py migrate --plan
python manage.py migrate
python manage.py showmigrations
```

The checked-in migrations create the user, catalogue and trips tables, apply PostgreSQL-specific contract operations, and seed catalogue data through `trips/0003_seed_catalogue.py`. You do not need to run `makemigrations` for a normal checkout.

⚠️ **Do not run `database/myguide_db.sql` after this.** It is an alternative SQL-first bootstrap, not an additional migration step. Its header documents the separate disposable-database workflow (`migrate users`, run the SQL once, then `migrate --fake-initial`). Do not mix the two setup paths.

When deliberately changing model definitions, generate and review migrations before applying them to a scratch database:

```bash
python manage.py makemigrations tourism trips
python manage.py migrate --plan
python manage.py migrate
```

### 5. Start the Django API

Optionally create an admin account:

```bash
python manage.py createsuperuser
```

Start the local development server:

```bash
python manage.py runserver 0.0.0.0:8000
```

Open `http://127.0.0.1:8000/` to see the API welcome response. The admin interface is at `http://127.0.0.1:8000/admin/`. Password-reset emails are printed in the Django terminal by the default development email backend.

### 6. Install and run the Flutter application

In a second terminal at the repository root:

```bash
flutter doctor
flutter pub get
flutter devices
```

API URLs are configured in `lib/services/api_config.dart` using the compile-time variables `MYGUIDE_AUTH_URL` and `MYGUIDE_RECOGNITION_URL`. Both default to `http://127.0.0.1:8000`.

For a client running on the same computer:

```bash
flutter run --dart-define=MYGUIDE_AUTH_URL=http://127.0.0.1:8000 --dart-define=MYGUIDE_RECOGNITION_URL=http://127.0.0.1:8000
```

For the standard Android emulator, use its host-computer address:

```bash
flutter run --dart-define=MYGUIDE_AUTH_URL=http://10.0.2.2:8000 --dart-define=MYGUIDE_RECOGNITION_URL=http://10.0.2.2:8000
```

For a physical device, use your computer's reachable LAN IP in both variables, add that IP to `DJANGO_ALLOWED_HOSTS`, and restart Django. Keep the device on the same network and allow port 8000 through your local firewall. A device's `127.0.0.1` refers to the device itself, not your computer.

### 7. Optional recognition and AI services

Basic backend setup does not configure external recognition services:

- For landmark recognition, enable Google Cloud Vision for your Google Cloud project and set `GOOGLE_APPLICATION_CREDENTIALS` to the path of a local service-account credentials file. Never commit that file.
- For local AI guidance, install and run Ollama and make the configured model available. `mysite/settings.py` defaults to `QWEN_BASE_URL=http://127.0.0.1:11434`, `QWEN_MODEL=qwen2.5vl:7b`, `QWEN_API=ollama`, and `QWEN_TIMEOUT=90`. Set these environment variables if your local service differs.

## ✅ Development Checks

With the backend environment configured:

```bash
python manage.py check
python manage.py makemigrations --check --dry-run
```

For Flutter:

```bash
flutter analyze
flutter test
```

Historical local database checks and integration limitations are recorded in [`DatabaseTestResults.md`](DatabaseTestResults.md). Those results describe earlier checks, not a guarantee that the current checkout has been tested end to end.

## 🎯 Project Purpose

MyGuide aims to give visitors a simple way to discover and navigate tourist destinations in Pretoria CBD from one application.
