import 'ai_secrets.dart';

/// Centralized Gemini AI configuration for direct client integration.
///
/// SECURITY WARNING:
/// Embedding or bundling a Gemini API key in a Flutter application binary is
/// ONLY acceptable for initial local development and prototyping. Any key stored
/// in client code or `--dart-define` can be extracted from the compiled app
/// binary. Before any production release, move Gemini API calls behind a
/// secure server-side backend proxy.
abstract final class AiConfig {
  static const String providerName = 'Google Gemini';

  /// Target Gemini model. Defaults to `gemini-3.5-flash-lite` (or override
  /// via `--dart-define=GEMINI_MODEL=...`).
  static const String modelName = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  /// Uses `--dart-define=GEMINI_API_KEY=...` when provided, otherwise falls back
  /// to the gitignored `AiSecrets.geminiApiKey` for local IDE runs.
  ///
  /// Never commit `ai_secrets.dart` to version control and never log this key.
  static const String apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: AiSecrets.geminiApiKey,
  );

  static bool get isConfigured => apiKey.trim().isNotEmpty;

  /// Resolves the active Gemini API key, preferring the key persisted inside
  /// encrypted [FlutterSecureStorage] before falling back to compile-time config.
  static String resolveApiKey(String? storedApiKey) {
    final stored = storedApiKey?.trim() ?? '';
    if (stored.isNotEmpty) {
      return stored;
    }
    return apiKey.trim();
  }
}
