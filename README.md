# MediScan AI

**MediScan AI** is an AI-powered medical prescription and medical report analyzer built with Flutter using a **GetX + MVVM** layered architecture.

At this initial development phase, the Flutter client communicates **directly with the Google Gemini REST API** (`gemini-3.5-flash-lite`) via Dio without an intermediate backend server.

---

## 1. FVM Setup Instructions

This project uses **FVM (Flutter Version Management)** pinned to the `stable` channel in `.fvmrc`. Do not modify global Flutter configuration.

```bash
fvm --version
fvm list
fvm use stable
fvm flutter --version
```

Always prefix Flutter and Dart commands with `fvm`:

```bash
fvm flutter <command>
fvm dart <command>
```

---

## 2. Dependency Installation & Code Generation

```bash
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter analyze
fvm flutter test
```

---

## 3. Architecture (GetX + MVVM)

MediScan AI enforces strict one-way layer dependencies:

```text
UI (Views & Widgets) → Controller (GetX) → Repository → AiService → Google Gemini REST API
```

- **UI (`features/*/views/`)**: Purely presentational `StatelessWidget` / `GetView` components. No business logic, no API calls, no direct repository/service access, and no `Get.find()` inside `build()`.
- **Controllers (`features/*/controllers/`)**: Manage reactive state (`AppStatus`, loading/success/empty/error), validate user inputs, handle interactions, and coordinate `MedicalReportRepository`.
- **Repository (`data/repositories/`)**: Validates medical files, coordinates `AiService` and `LocalReportService`, converts structured responses into typed `MedicalReportModel` objects, and persists analyzed reports locally in SQLite.
- **Services (`data/services/`, `core/services/`, `core/database/`)**: `AiService` handles direct HTTP communication with Google Gemini (`generateContent`); `AppDatabase` + `LocalReportService` manage local SQLite persistence and versioned migrations; `StorageService` and `NotificationService` handle preferences and notifications.
- **Models (`data/models/`)**: Strongly typed immutable classes with `json_serializable` support.

---

## 4. Folder Structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── bindings/
│   │   └── initial_binding.dart
│   ├── routes/
│   │   ├── app_pages.dart
│   │   └── app_routes.dart
│   └── theme/
│       ├── app_colors.dart
│       ├── app_dimensions.dart
│       ├── app_text_styles.dart
│       └── app_theme.dart
├── common/
│   ├── enums/
│   │   ├── app_status.dart
│   │   └── document_type.dart
│   └── widgets/
│       ├── common_app_bar.dart
│       ├── common_bottom_sheet.dart
│       ├── common_button.dart
│       ├── common_card.dart
│       ├── common_empty_widget.dart
│       ├── common_error_widget.dart
│       ├── common_image_picker.dart
│       ├── common_loader.dart
│       ├── common_text.dart
│       └── common_text_field.dart
├── core/
│   ├── config/
│   │   └── ai_config.dart
│   ├── constants/
│   │   ├── api_constants.dart
│   │   ├── app_constants.dart
│   │   ├── asset_constants.dart
│   │   └── medical_analysis_prompt.dart
│   ├── database/
│   │   ├── app_database.dart
│   │   ├── database_constants.dart
│   │   └── database_migrations.dart
│   ├── network/
│   │   ├── api_client.dart
│   │   ├── api_exceptions.dart
│   │   └── api_interceptor.dart
│   ├── services/
│   │   ├── notification_service.dart
│   │   └── storage_service.dart
│   └── utils/
│       ├── file_utils.dart
│       ├── logger.dart
│       └── validators.dart
├── data/
│   ├── models/
│   │   ├── ai_analysis_model.dart
│   │   ├── medical_report_model.dart
│   │   ├── medicine_model.dart
│   │   ├── patient_information_model.dart
│   │   └── test_result_model.dart
│   ├── repositories/
│   │   └── medical_report_repository.dart
│   └── services/
│       ├── ai_service.dart
│       └── local_report_service.dart
└── features/
    ├── analysis/
    ├── history/
    ├── home/
    ├── splash/
    └── upload/
```

---

## 5. Direct Gemini API Integration

- **Provider**: Google Gemini (`https://generativelanguage.googleapis.com`)
- **Endpoint**: `POST /v1beta/models/gemini-3.5-flash-lite:generateContent`
- **Authentication**: `x-goog-api-key` request header configured centrally in `lib/core/config/ai_config.dart`
- **Multimodal Input**: Images (`jpg`, `jpeg`, `png`, `webp`, `heic`) and `pdf` files (up to 15 MB) are Base64-encoded and sent via Gemini `inlineData` alongside the single centralized prompt in `lib/core/constants/medical_analysis_prompt.dart`.
- **Structured Output**: Requests `generationConfig.responseMimeType = "application/json"` returning:
  - `document_type`
  - `document_summary`
  - `patient_information`
  - `medicines`
  - `medical_findings`
  - `test_results`
  - `precautions`
  - `unclear_information`
  - `doctor_consultation_questions`

### Running with a Gemini API Key

Copy `lib/core/config/ai_secrets.example.dart` to `lib/core/config/ai_secrets.dart` (already gitignored) and set `geminiApiKey`, or pass your key at launch via `--dart-define`:

```bash
fvm flutter run --dart-define=GEMINI_API_KEY=your_gemini_api_key
```

Or create a gitignored `.env.json` file (`{ "GEMINI_API_KEY": "your_gemini_api_key" }`) and run:

```bash
fvm flutter run --dart-define-from-file=.env.json
```

---

## 6. Security & Privacy Notes

- **Production Warning**: Any API key embedded in a Flutter app (whether via Dart source or `--dart-define`) can be extracted from the compiled application binary. Direct Gemini integration is strictly for initial development and must be replaced with a backend-protected proxy before production release.
- **Never commit secrets**: `.env`, `.env.*`, `.env.json`, `*.secrets.dart`, and keystore/service files are excluded in `.gitignore`.
- **Logging & Data Privacy**: `ApiClient` and `PrettyDioLogger` never log `x-goog-api-key` headers or medical document payloads. Do not upload real patient medical records during development unless applicable privacy and data-use terms have been reviewed.
