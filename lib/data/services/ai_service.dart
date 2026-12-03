import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../common/enums/report_language.dart';
import '../../core/config/ai_config.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/medical_analysis_prompt.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exceptions.dart';
import '../../core/utils/file_utils.dart';
import '../models/ai_analysis_model.dart';

/// Direct Google Gemini REST client for multimodal medical document analysis.
class AiService {
  AiService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  static const Set<String> _blockedFinishReasons = <String>{
    'SAFETY',
    'RECITATION',
    'PROHIBITED_CONTENT',
    'SPII',
    'BLOCKLIST',
  };

  /// Encodes a supported image or PDF file as Base64 `inlineData` and sends it
  /// directly to the Gemini `generateContent` endpoint with the medical prompt.
  Future<AiAnalysisModel> analyzeDocument({
    required String filePath,
    required String mimeType,
    ReportLanguage outputLanguage = ReportLanguage.english,
    String? apiKey,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final effectiveApiKey = AiConfig.resolveApiKey(apiKey);
    if (effectiveApiKey.isEmpty) {
      throw const ConfigurationException();
    }

    if (!FileUtils.isSupportedExtension(filePath)) {
      throw const UnsupportedFileException();
    }

    final bytes = await _readFileBytes(filePath);
    final base64Data = base64Encode(bytes);

    final requestBody = _buildGeminiRequestBody(
      mimeType: mimeType,
      base64Data: base64Data,
      outputLanguage: outputLanguage,
    );

    final response = await _apiClient.post(
      ApiConstants.generateContentPath(AiConfig.modelName),
      data: requestBody,
      headers: <String, dynamic>{
        'x-goog-api-key': effectiveApiKey,
      },
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );

    final responseJson = _extractStructuredJson(response.data);
    final analysis = _parseAnalysis(responseJson);

    if (analysis.isEmptyAnalysis) {
      throw const EmptyAiResponseException();
    }

    return analysis;
  }

  Future<List<int>> _readFileBytes(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw const BadRequestException(
        message: 'The selected document could not be found on this device.',
      );
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const UnreadableDocumentException(
        message: 'The selected file is empty and cannot be analyzed.',
      );
    }
    return bytes;
  }

  Map<String, dynamic> _buildGeminiRequestBody({
    required String mimeType,
    required String base64Data,
    required ReportLanguage outputLanguage,
  }) {
    return <String, dynamic>{
      'contents': <Map<String, dynamic>>[
        <String, dynamic>{
          'role': 'user',
          'parts': <Map<String, dynamic>>[
            <String, dynamic>{
              'inlineData': <String, dynamic>{
                'mimeType': mimeType,
                'data': base64Data,
              },
            },
            <String, dynamic>{
              'text': MedicalAnalysisPrompt.buildAnalyzePrompt(outputLanguage),
            },
          ],
        },
      ],
      'generationConfig': <String, dynamic>{
        'responseMimeType': 'application/json',
        'temperature': 0.1,
      },
    };
  }

  Map<String, dynamic> _extractStructuredJson(Object? rawResponse) {
    if (rawResponse is! Map<String, dynamic>) {
      throw const MalformedResponseException();
    }

    final promptFeedback = rawResponse['promptFeedback'];
    if (promptFeedback is Map<String, dynamic> &&
        promptFeedback['blockReason'] != null) {
      throw const AiContentBlockedException();
    }

    final candidates = rawResponse['candidates'];
    if (candidates is! List<dynamic> || candidates.isEmpty) {
      throw const EmptyAiResponseException();
    }

    final firstCandidate = candidates.first;
    if (firstCandidate is! Map<String, dynamic>) {
      throw const MalformedResponseException();
    }

    final finishReason = firstCandidate['finishReason'];
    if (finishReason is String &&
        _blockedFinishReasons.contains(finishReason.toUpperCase())) {
      throw const AiContentBlockedException();
    }

    final content = firstCandidate['content'];
    if (content is! Map<String, dynamic>) {
      throw const EmptyAiResponseException();
    }

    final parts = content['parts'];
    if (parts is! List<dynamic> || parts.isEmpty) {
      throw const EmptyAiResponseException();
    }

    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is Map<String, dynamic> && part['text'] is String) {
        buffer.write(part['text'] as String);
      }
    }

    final rawText = _stripMarkdownCodeFences(buffer.toString().trim());
    if (rawText.isEmpty) {
      throw const EmptyAiResponseException();
    }

    try {
      final decoded = jsonDecode(rawText);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const MalformedResponseException();
    } on FormatException {
      throw const MalformedResponseException();
    }
  }

  String _stripMarkdownCodeFences(String text) {
    var cleaned = text.trim();
    if (cleaned.startsWith('```')) {
      final firstNewline = cleaned.indexOf('\n');
      if (firstNewline != -1) {
        cleaned = cleaned.substring(firstNewline + 1);
      }
      if (cleaned.endsWith('```')) {
        cleaned = cleaned.substring(0, cleaned.length - 3);
      }
    }
    return cleaned.trim();
  }

  AiAnalysisModel _parseAnalysis(Map<String, dynamic> json) {
    try {
      return AiAnalysisModel.fromJson(json);
    } on FormatException {
      throw const MalformedResponseException();
    } on TypeError {
      throw const MalformedResponseException();
    }
  }
}
