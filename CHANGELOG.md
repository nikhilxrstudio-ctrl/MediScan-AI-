# Changelog

All notable releases and changes to **MediVault AI** are documented in this file.

The format follows Semantic Versioning (`MAJOR.MINOR.PATCH+BUILD`), matching `pubspec.yaml` and Git release tags (`vMAJOR.MINOR.PATCH+BUILD`).

---

## [1.0.9+10] — 2026-12-03

**Tag:** `v1.0.9+10` | **Android APK:** [`MediVault-AI-v1.0.9.apk`](docs/downloads/MediVault-AI-v1.0.9.apk) (`26.9 MB`, `arm64-v8a`)

### Added & Improved
- **In-App Stripe Subscriptions (`StripeCheckoutSheet`, `PaywallScreen`):** Added custom card checkout & restore flow for **MediVault Plus** (`₹99/mo` / `₹999/yr`) and **MediVault Premium** (`₹199/mo` / `₹1,999/yr`), enforcing Yearly-only upgrades with zero downgrades when a plan is active.
- **Tier-Based Daily Scan Credits (`DailyUsageQuota`, `StorageService`):** Instantly upgrades daily scan limits when subscribed—**Plus** (`15` Medical Reports & `25` Medicine Packs per day) and **Premium** (`Unlimited` daily scans)—and reverts immediately on cancellation.
- **Dedicated Current Plan Screen (`ActivePlanScreen`):** Prefetches live Stripe period dates on app launch, shows Start & End dates, billing progress, account billing info, upgrade entry, and one-tap Stripe subscription cancellation.
- **Keyboard-Safe Checkout Sheet & Typography Polish:** Fixed bottom sheet height/keyboard scrolling behavior and aligned clean, compact typography across Home, Settings, and Current Plan.

---

## [1.0.8+9] — 2026-12-03

**Tag:** `v1.0.8+9` | **Android APK:** [`MediVault-AI-v1.0.8.apk`](docs/downloads/MediVault-AI-v1.0.8.apk) (`17.9 MB`, `arm64-v8a`)

### Added & Improved
- **Delete Confirmation Sheet (`DeleteReportBottomSheet`):** Added an in-app bottom sheet confirmation dialog when tapping the delete icon on saved reports in Report History so records are only deleted after explicit confirmation.
- **Smooth Ambient Splash Animation:** Removed the splash loading spinner, kept brand content centered, and introduced a fast (`1.6s`) smooth top-edge ambient light-color motion and staggered brand reveal.
- **Compact Recent Reports Risk Chip (`HistoryReportTile`):** Shortened the report tile badge label to `1 Risk` / `N Risks` (`riskBadgeLabel`) and added clean spacing from the trailing chevron arrow so titles have more breathing room.

---

## [1.0.7+8] — 2026-12-03

**Tag:** `v1.0.7+8` | **Android APK:** [`MediVault-AI-v1.0.7.apk`](docs/downloads/MediVault-AI-v1.0.7.apk) (`17.9 MB`, `arm64-v8a`)

### Improved
- **Pure In-App Self-Update Flow:** Simplified **App Updates** in Settings to display **All up to date** when running the latest release, automatically launch the **Update Available** bottom sheet without external browser links when an update exists, and fall back to GitHub Raw manifest lookup seamlessly.

---

## [1.0.6+7] — 2026-12-03

**Tag:** `v1.0.6+7` | **Android APK:** [`MediVault-AI-v1.0.6.apk`](docs/downloads/MediVault-AI-v1.0.6.apk) (`17.9 MB`, `arm64-v8a`)

### Added
- **In-App Check for Updates (`SettingsUpdateCard`):** Added an App Updates card in Settings that reads the native installed build (`getAppInfo`), checks [`docs/version.json`](docs/version.json) with live checking progress, and previews the latest hosted release.
- **Version Preview Sheet & Direct Android Update (`AppUpdateBottomSheet`):** Displays current vs. latest version name, release notes, APK size, live in-app download progress (`Dio.download` into app update cache), and triggers native Android `FileProvider` APK installation (`REQUEST_INSTALL_PACKAGES`) with Android 8+ Unknown Sources permission guidance.

---

## [1.0.5+6] — 2026-12-03

**Tag:** `v1.0.5+6` | **Android APK:** [`MediVault-AI-v1.0.5.apk`](docs/downloads/MediVault-AI-v1.0.5.apk) (`17.9 MB`, `arm64-v8a`)

### Added & Improved
- **Daily Scan Quotas & Auto-Refresh:** Enforced daily limits of **3 Medical Report scans** and **5 Medicine Pack scans** per local calendar day (`00:00` automatic reset), counting only newly generated non-duplicate reports and medicines.
- **Settings Progress & Upload Limit Sheet:** Added `SettingsDailyUsageCard` showing separate live progress bars + reset countdown in Settings and `DailyScanLimitBottomSheet` when a daily quota is reached on Upload.
- **Smooth Upload Tabs:** Added a sliding pill indicator (`AnimatedAlign`), directional horizontal content transitions (`AnimatedSwitcher`), and fixed single-line subtitles across both tabs.

---

## [1.0.4+5] — 2026-12-03

**Tag:** `v1.0.4+5` | **Android APK:** [`MediVault-AI-v1.0.4.apk`](docs/downloads/MediVault-AI-v1.0.4.apk) (`17.8 MB`, `arm64-v8a`)

### Changed & Secured
- **Rebranded to MediVault AI:** Updated the app name, Android/iOS manifests, showcase website, and docs to **MediVault AI**.
- **Cloudflare Worker Proxy Architecture (Zero Client API Keys):** Added [`backend/cloudflare-worker/`](backend/cloudflare-worker/README.md) (`https://medivault-ai-proxy.nikhilxrstudio.workers.dev`) storing `GEMINI_API_KEY` solely as a server-side encrypted secret so public APKs contain zero API keys and work seamlessly for all users.

---

## [1.0.3+4] — 2026-12-03

**Tag:** `v1.0.3+4` | **Android APK:** [`MediScan-AI-v1.0.3.apk`](docs/downloads/MediScan-AI-v1.0.3.apk) (`17.8 MB`, `arm64-v8a`)

### Changed
- **Encrypted Keystore Sync & Streamlined UX:** Persists the app's configured Gemini API key inside `FlutterSecureStorage` on startup (`StorageService.syncAndLoadGeminiApiKey`) and removes manual key prompts from Settings and Upload so users can scan reports and medicines directly.

---

## [1.0.2+3] — 2026-12-03

**Tag:** `v1.0.2+3` | **Android APK:** [`MediScan-AI-v1.0.2.apk`](docs/downloads/MediScan-AI-v1.0.2.apk) (`18.1 MB`, `arm64-v8a`)

### Added
- **Multi-Side Medicine Package Scan Flow:** Added a dedicated `Scan Medicine` flow on Home and a `Medicine Pack` mode in Upload requiring at least **2 side photos** (e.g., Front & Back, plus optional extra side angles up to 4 sides).
- **Comprehensive Medicine Details Card & SQLite `v7` Schema:** Analyzes all packaging sides together in one multimodal Gemini request to explain **Purpose (why used)**, **Used For (health issues)**, **Where to Use (body area/route)**, **How to Use**, **Active Ingredients**, **Side Effects**, and **Precautions** with full offline SQLite `v7` persistence and multi-language translation.

---

## [1.0.1+2] — 2026-12-03

**Tag:** `v1.0.1+2` | **Android APK:** [`MediScan-AI-v1.0.1.apk`](docs/downloads/MediScan-AI-v1.0.1.apk) (`18.1 MB`, `arm64-v8a`)

### Added
- **In-App Encrypted Gemini API Key Setup:** Public APK users can now enter and manage their own personal Google Gemini API key directly in Settings or automatically when scanning a report (`GeminiApiKeyBottomSheet` backed by `FlutterSecureStorage`).
- **Google AI Studio Shortcut & Auto-Resume Flow:** Added native browser launch for creating a free Gemini API key and automatic retry/resume of pending report analysis right after saving or updating a key, without exposing or bundling developer API keys in public builds.

---

## [1.0.0+1] — 2026-12-02

**Tag:** `v1.0.0+1` | **Android APK:** [`MediScan-AI-v1.0.0.apk`](docs/downloads/MediScan-AI-v1.0.0.apk) (`17.8 MB`, `arm64-v8a`)

### Added
- **Multimodal AI Document Analysis:** Analyze medical prescriptions, lab reports, discharge summaries, and radiology records from camera photos, gallery images, or PDFs (up to 15 MB) using Google Gemini (`gemini-3.5-flash-lite`).
- **Smart Report Titles:** Extracts descriptive `report_title` labels with content-based fallbacks (medicines, test names, findings, or facility) for Recent Reports and History.
- **Structured Clinical Breakdown & Body Risk Alerts:** Displays plain-language overviews, patient metadata, prescribed medicines, dosage/frequency/duration, `Body Risk Alert` warnings, lab test ranges/status flags, unclear handwriting notes, and suggested doctor questions.
- **10-Language Output Translation:** Supports English, Gujarati, Hindi, Bengali, Marathi, Tamil, Telugu, Kannada, Punjabi, and Urdu.
- **Follow-Up Calendar Reminders & One-Tap Clinic Call:** Extracts next checkup dates (including relative phrases) to save into any installed calendar app via native Android/iOS channels, plus direct phone dialing for extracted clinic numbers.
- **Duplicate Document Detection:** Detects previously analyzed reports using file SHA-256 hashes, on-device ML Kit OCR text fingerprints, and perceptual/recipe-region image hashing.
- **Offline SQLite Vault (`v1`–`v6`) & Live Notification Sync:** Local SQLite persistence across migrations (`v1`–`v6`), guided onboarding, local notifications, and live OS notification permission prompts.
- **Small Release APK & GitHub Pages Showcase:** Added R8 shrinking + native library compression (`useLegacyPackaging = true`), `arm64-v8a` split APK (`17.8 MB`), and product showcase website under `docs/`.
