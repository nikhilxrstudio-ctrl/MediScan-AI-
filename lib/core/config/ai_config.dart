import 'ai_secrets.dart';

/// Centralized Gemini AI configuration supporting both the secure server-side
/// Cloudflare Worker proxy (`AI_PROXY_URL`) and local development keys.
///
/// SECURITY NOTE:
/// For any public build or APK release, ALWAYS deploy the backend proxy in
/// `backend/cloudflare-worker/` so `GEMINI_API_KEY` stays server-side inside
/// `.dev.vars` / Cloudflare Encrypted Secrets, and pass `--dart-define=AI_PROXY_URL=...`
/// with `--dart-define=GEMINI_API_KEY=` (empty).
abstract final class AiConfig {
  static const String providerName = 'Google Gemini';

  /// Target Gemini model. Defaults to `gemini-3.5-flash-lite` (or override
  /// via `--dart-define=GEMINI_MODEL=...`).
  static const String modelName = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  /// Optional Cloudflare Worker / backend proxy URL configured via
  /// `--dart-define=AI_PROXY_URL=https://medivault-ai-proxy.<subdomain>.workers.dev`.
  /// When set, the app sends zero API keys from the mobile device.
  static const String proxyBaseUrl = String.fromEnvironment(
    'AI_PROXY_URL',
    defaultValue: '',
  );

  /// Uses `--dart-define=GEMINI_API_KEY=...` for local development when provided,
  /// otherwise falls back to gitignored `AiSecrets.geminiApiKey`.
  ///
  /// Keep `ai_secrets.dart` empty or use `--dart-define=GEMINI_API_KEY=` for
  /// any public APK build.
  static const String apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: AiSecrets.geminiApiKey,
  );

  static String normalizeProxyUrl(String? rawUrl) {
    final trimmed = (rawUrl ?? '').trim();
    if (trimmed.isEmpty) return '';
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  static String get normalizedProxyUrl => normalizeProxyUrl(proxyBaseUrl);

  static bool get usesProxy => normalizedProxyUrl.isNotEmpty;

  static bool get isConfigured => usesProxy || apiKey.trim().isNotEmpty;

  /// Resolves the active Gemini API key when direct calls are used (returns empty
  /// when running through the backend proxy).
  static String resolveApiKey(String? storedApiKey) {
    final stored = storedApiKey?.trim() ?? '';
    if (stored.isNotEmpty) {
      return stored;
    }
    return apiKey.trim();
  }
}
