<div align="center">
  <img src="assets/screenshots/app_logo_rounded.png" alt="MediVault AI Logo" width="84" height="84" />
  <h1>MediVault AI</h1>
  <p><strong>AI-powered medical prescription and lab report analyzer built with Flutter, GetX, and Google Gemini.</strong></p>
  <p>
    Upload prescriptions or diagnostic reports as images or PDFs to get structured clinical summaries, medicine explanations, body-risk warnings, multi-language translations, checkup calendar reminders, clinic call actions, and an offline SQLite report vault.
  </p>
  <p>
    <a href="https://nikhilxrstudio-ctrl.github.io/MediScan-AI-/"><strong>Live Showcase Website</strong></a>
    &nbsp;&bull;&nbsp;
    <a href="docs/downloads/MediScan-AI-v1.0.3.apk"><strong>Download Android APK (v1.0.3+4 &bull; 17.8 MB)</strong></a>
    &nbsp;&bull;&nbsp;
    <a href="CHANGELOG.md"><strong>Changelog</strong></a>
  </p>
</div>

---

## App Showcase

<p align="center">
  <img src="assets/screenshots/combined/app_showcase.png" alt="MediVault AI App Showcase" width="100%" />
</p>

## Screenshots

<table>
  <tr>
    <td align="center" width="20%">
      <img src="assets/screenshots/individual/01_home.png" alt="Home Dashboard" width="100%" /><br />
      <strong>Home Dashboard</strong><br />
      <sub>Quick upload, recent reports &amp; risk alerts</sub>
    </td>
    <td align="center" width="20%">
      <img src="assets/screenshots/individual/02_analysis_result.png" alt="Analysis Result & Reminders" width="100%" /><br />
      <strong>Analysis &amp; Follow-Up</strong><br />
      <sub>Structured breakdown, Set Reminder &amp; Call</sub>
    </td>
    <td align="center" width="20%">
      <img src="assets/screenshots/individual/03_multilingual_risk_alerts.png" alt="Multilingual Output & Risk Alerts" width="100%" /><br />
      <strong>Multilingual &amp; Risk AI</strong><br />
      <sub>Translated insights &amp; body-harm warnings</sub>
    </td>
    <td align="center" width="20%">
      <img src="assets/screenshots/individual/04_report_history.png" alt="Report History" width="100%" /><br />
      <strong>Report History</strong><br />
      <sub>Offline SQLite vault with smart titles</sub>
    </td>
    <td align="center" width="20%">
      <img src="assets/screenshots/individual/05_settings.png" alt="Settings & Controls" width="100%" /><br />
      <strong>Settings</strong><br />
      <sub>Language switcher &amp; live notification status</sub>
    </td>
  </tr>
</table>

---

## Features & Functionality

### 1. Multimodal AI Medical Document Analysis
- **Image & PDF Support**: Upload prescriptions, blood tests, discharge summaries, or radiology reports from **Camera**, **Gallery**, or **PDF files** (`jpg`, `jpeg`, `png`, `webp`, `heic`, `pdf` up to 15 MB).
- **Direct Gemini REST Analysis**: Sends encoded documents to Google Gemini (`gemini-3.5-flash-lite`) via Dio with strict structured JSON output.
- **Smart Report Titles**: Automatically generates meaningful clinical titles (`report_title`) for Recent Reports and History, with smart content-based fallbacks (medicines, test names, findings, or facility) instead of raw camera filenames.

### 2. Structured Clinical Breakdown
- **Overview & Patient Details**: Extracts document type (`prescription`, `lab_report`, `discharge_summary`, `radiology_report`, `other`), plain-language summary, patient name/age/gender, visit date, doctor name, hospital/facility, next checkup date, and clinic contact number.
- **Medicines & Safety Alerts**: Lists prescribed dosage, frequency, duration, general usage, common side effects, precautions, and instructions—plus prominent **`Body Risk Alert`** highlights when high-risk medicines or potential organ/body harms are detected.
- **Diagnostic Test Results**: Parses lab test values, units, reference ranges, and status flags (`normal`, `high`, `low`, `borderline`, `unknown`).
- **Actionable Guidance**: Surfaces medical findings, general precautions, unclear/handwritten sections to double-check, and suggested questions for your doctor.

### 3. Follow-Up Calendar Reminders & One-Tap Clinic Call
- **Checkup Date Extraction**: Automatically extracts explicit dates or resolves relative follow-up phrases (e.g., *"Review after 5 days"*).
- **Any Available Calendar App**: Tapping **Set Reminder** opens your phone's installed calendar app (Android `CalendarContract` intent / iOS EventKit) pre-filled with the follow-up title, date/time, doctor/clinic location, and notes—without locking to a single calendar vendor.
- **Direct Phone Dialer**: When a doctor or clinic phone number is detected, a sticky bottom bar displays both **Set Reminder** (`60%`) and **Call** (`40%`), or full width when only one is available, launching the external phone dialer in its own task.

### 4. Multi-Language Output Support
- Translates all descriptive explanations, medicine usage/side effects, precautions, unclear items, and doctor questions into any of **10 supported languages** while keeping dosages and test values intact:
  - **English**, **Gujarati (ગુજરાતી)**, **Hindi (हिन्दी)**, **Bengali (বাংলা)**, **Marathi (मराठी)**, **Tamil (தமிழ்)**, **Telugu (తెలుగు)**, **Kannada (ಕನ್ನಡ)**, **Punjabi (ਪੰਜਾਬੀ)**, and **Urdu (اردو)**.

### 5. Duplicate Document Detection
- Avoids redundant AI calls by checking existing reports in the active output language across multiple signals:
  1. Exact file **SHA-256 hash** match
  2. **On-device OCR text fingerprint** (`google_mlkit_text_recognition`)
  3. **Perceptual visual & recipe-region image hashes** (`image`) to detect retaken photos of the same prescription

### 6. Offline SQLite Vault, Notifications & Onboarding
- **Local SQLite Persistence**: Stores reports, medicines, and test results locally with incremental versioned migrations (`v1`–`v6`) so history loads offline anytime.
- **Notifications & Live OS Permission Sync**: Sends completion/error notifications via `awesome_notifications`, checks live OS permission status on every screen open/resume, and prompts an in-app bottom sheet when turned off.
- **Guided Onboarding**: Introduces core capabilities, lets first-time users pick their preferred report language, and requests notification permissions cleanly.

---

## Download & Release (`v1.0.3+4`)

Download the compact, R8-optimized Android release APK (`arm64-v8a`):

| Release Tag | Version | File | Size | SHA-256 |
| :---: | :---: | --- | :---: | --- |
| `v1.0.3+4` | `1.0.3+4` | [MediScan-AI-v1.0.3.apk](docs/downloads/MediScan-AI-v1.0.3.apk) | `17.8 MB` | `dd63ebf25052005c28ec8723a05e4409029a7895ebcf19f5731f464aeed45fe4` |

- **Website Direct Download:** `https://nikhilxrstudio-ctrl.github.io/MediScan-AI-/downloads/MediScan-AI-v1.0.3.apk`
- **Release Notes:** See [CHANGELOG.md](CHANGELOG.md) or the **Changelog** section on the showcase website.
- **Note:** On app launch, the configured Gemini API key is persisted in encrypted on-device storage (`FlutterSecureStorage`) without requiring any manual API key entry in Settings. Build from source with `--dart-define=GEMINI_API_KEY=...` or gitignored `lib/core/config/ai_secrets.dart` to supply your own key cleanly.

---

## Architecture & Project Structure

MediVault AI follows a strict **GetX + MVVM** one-way layered architecture:

```text
UI (Views & Widgets) → Controller (GetX) → Repository → Services (AiService / LocalReportService)
```

- **UI (`features/*/views/`)**: Stateless `GetView` screens and reusable components (`common/widgets/`).
- **Controllers (`features/*/controllers/`)**: Manage reactive `Rx` state, validation, lifecycle events, and repository coordination.
- **Repository (`data/repositories/`)**: Coordinates file validation, duplicate matching, Gemini API analysis, and SQLite persistence.
- **Services & Database (`data/services/`, `core/services/`, `core/database/`)**: Handles Gemini REST calls, ML Kit OCR extraction, SQLite migrations (`v1`–`v6`), native calendar/dialer platform channels, preferences, and local notifications.

```text
lib/
├── main.dart
├── app/
│   ├── bindings/
│   ├── routes/
│   └── theme/
├── common/
│   ├── enums/
│   └── widgets/
├── core/
│   ├── config/
│   ├── constants/
│   ├── database/
│   ├── network/
│   ├── services/
│   └── utils/
├── data/
│   ├── models/
│   ├── repositories/
│   └── services/
└── features/
    ├── analysis/
    ├── history/
    ├── home/
    ├── notification_permission/
    ├── onboarding/
    ├── settings/
    ├── splash/
    └── upload/
```

---

## Tech Stack

- **Framework**: Flutter (FVM `stable` channel) & Dart
- **State Management & Routing**: `get` (GetX + MVVM)
- **AI & OCR**: Google Gemini REST API (`gemini-3.5-flash-lite`), `google_mlkit_text_recognition`
- **Networking & Serialization**: `dio`, `pretty_dio_logger`, `json_annotation`, `json_serializable`
- **Local Storage**: `sqflite`, `shared_preferences`, `flutter_secure_storage`
- **Device & Media**: `image_picker`, `file_picker`, `image`, `crypto`, `awesome_notifications`, `permission_handler`, native Android (`MainActivity.kt`) & iOS (`AppDelegate.swift`) MethodChannel for Calendar & Dialer
- **UI**: `flutter_screenutil`, `flutter_svg`, `Poppins` & `KaushanScript`

---

## Getting Started (Clone & Run)

### 1. Clone the Repository

```bash
git clone https://github.com/nikhilxrstudio-ctrl/MediScan-AI-.git
cd MediScan-AI-
```

### 2. FVM & Dependencies Setup

This project uses **FVM (Flutter Version Management)** pinned in `.fvmrc`. Always prefix Flutter/Dart commands with `fvm`:

```bash
fvm use stable
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter analyze
fvm flutter test
```

### 3. Configure Gemini API Key & Launch

At this development stage, the app calls the Google Gemini REST API (`POST /v1beta/models/gemini-3.5-flash-lite:generateContent` with `x-goog-api-key`) directly via `lib/core/config/ai_config.dart`.

**Option A — Local Secrets File (Recommended for IDE Runs)**

Copy `lib/core/config/ai_secrets.example.dart` to `lib/core/config/ai_secrets.dart` (already gitignored) and set `geminiApiKey`:

```bash
cp lib/core/config/ai_secrets.example.dart lib/core/config/ai_secrets.dart
# Edit lib/core/config/ai_secrets.dart with your Gemini API key
fvm flutter run
```

**Option B — `--dart-define`**

```bash
fvm flutter run --dart-define=GEMINI_API_KEY=your_gemini_api_key
```

**Option C — `--dart-define-from-file`**

Create a gitignored `.env.json` file (`{ "GEMINI_API_KEY": "your_gemini_api_key" }`) and run:

```bash
fvm flutter run --dart-define-from-file=.env.json
```

### 4. Versioning, Release Tagging & Small APK Build

MediVault AI tracks app versions in `pubspec.yaml` using `MAJOR.MINOR.PATCH+BUILD` (starting at `1.0.0+1`, currently `1.0.3+4`) paired with Git tags (e.g., `v1.0.3+4`) and [CHANGELOG.md](CHANGELOG.md):

```bash
# Build compact arm64-v8a release APK (R8 shrunk, obfuscated, compressed native libs)
fvm flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/debug_symbols --dart-define=GEMINI_API_KEY=

# Tag and push a release
git tag -a v1.0.3+4 -m "Release v1.0.3+4"
git push origin v1.0.3+4
```

---

## Security & Privacy Notes

- **API Key Protection**: Any API key bundled into a client app (via Dart source or `--dart-define`) can be extracted from compiled binaries. Direct Gemini integration is for local development/prototyping only and should be moved behind a backend proxy before production release.
- **Gitignored Secrets**: `.env`, `.env.*`, `.env.json`, `*.secrets.dart`, and signing files are excluded in `.gitignore`.
- **No Sensitive Logging**: `ApiClient` and `PrettyDioLogger` never log `x-goog-api-key` headers or medical document payloads.
