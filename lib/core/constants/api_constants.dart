/// Official Google Gemini REST API constants.
///
/// Documentation: https://ai.google.dev/gemini-api/docs
abstract final class ApiConstants {
  /// Official Google Generative Language API base URL.
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com';

  static const String geminiApiVersion = 'v1beta';

  /// Builds the `generateContent` endpoint path for a given Gemini [model].
  static String generateContentPath(String model) =>
      '/$geminiApiVersion/models/$model:generateContent';

  /// Request timeout durations for Gemini multimodal requests.
  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 90);
  static const Duration sendTimeout = Duration(seconds: 60);
}
