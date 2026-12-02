import 'dart:io';

import 'package:dio/dio.dart';

/// Base exception for all Gemini API, network, and document-processing failures.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
  });

  final String message;
  final int? statusCode;
  final String? code;

  /// Converts a [DioException] into a domain-friendly [ApiException].
  factory ApiException.fromDioException(DioException exception) {
    if (exception.error is ApiException) {
      return exception.error! as ApiException;
    }

    switch (exception.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const RequestTimeoutException();
      case DioExceptionType.connectionError:
        return exception.error is SocketException
            ? const NoInternetException()
            : const NetworkConnectionException();
      case DioExceptionType.cancel:
        return const RequestCancelledException();
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'Secure connection to the Gemini API could not be verified.',
          code: 'BAD_CERTIFICATE',
        );
      case DioExceptionType.badResponse:
        return _fromStatusCode(
          exception.response?.statusCode,
          exception.response?.data,
        );
      case DioExceptionType.unknown:
        if (exception.error is SocketException) {
          return const NoInternetException();
        }
        return const ApiException(
          message: 'An unexpected network error occurred. Please try again.',
          code: 'UNKNOWN_NETWORK_ERROR',
        );
    }
  }

  static ApiException _fromStatusCode(int? statusCode, Object? data) {
    final errorDetails = _extractGeminiError(data);
    final serverMessage = errorDetails.$1;
    final serverStatus = errorDetails.$2;

    if (statusCode == 429 || serverStatus == 'RESOURCE_EXHAUSTED') {
      return const QuotaExceededException();
    }

    switch (statusCode) {
      case 400:
        if (serverMessage != null &&
            serverMessage.toLowerCase().contains('api key')) {
          return const UnauthorizedException(
            message: 'Invalid Gemini API key. Check your AI configuration.',
            statusCode: 400,
          );
        }
        return BadRequestException(
          message:
              serverMessage ??
              'The document could not be processed. Check the file format and try again.',
        );
      case 401:
      case 403:
        return UnauthorizedException(
          message:
              serverMessage ??
              'Gemini API authentication failed. Verify your API key and permissions.',
          statusCode: statusCode,
        );
      case 404:
        return ApiException(
          message:
              serverMessage ??
              'The configured Gemini model was not found or is unavailable.',
          statusCode: 404,
          code: 'MODEL_NOT_FOUND',
        );
      case 413:
        return const UnsupportedFileException(
          message: 'The uploaded document is too large for Gemini processing.',
          statusCode: 413,
        );
      case 415:
        return UnsupportedFileException(
          message:
              serverMessage ??
              'Unsupported file format. Please upload an image or PDF.',
          statusCode: 415,
        );
      case 422:
        return UnreadableDocumentException(
          message:
              serverMessage ??
              'The document could not be read clearly. Try a sharper copy.',
        );
      default:
        if (statusCode != null && statusCode >= 500) {
          return ServerException(
            message:
                serverMessage ??
                'Gemini AI service is temporarily unavailable. Please try again.',
            statusCode: statusCode,
          );
        }
        return ApiException(
          message:
              serverMessage ?? 'Request failed. Please check and try again.',
          statusCode: statusCode,
        );
    }
  }

  /// Extracts `(message, status)` from Google Gemini REST error payloads.
  static (String?, String?) _extractGeminiError(Object? data) {
    if (data is Map<String, dynamic>) {
      final errorObj = data['error'];
      if (errorObj is Map<String, dynamic>) {
        final message = errorObj['message'];
        final status = errorObj['status'];
        return (
          message is String && message.trim().isNotEmpty
              ? message.trim()
              : null,
          status is String && status.trim().isNotEmpty ? status.trim() : null,
        );
      }
      final rawMessage = data['message'];
      if (rawMessage is String && rawMessage.trim().isNotEmpty) {
        return (rawMessage.trim(), null);
      }
    }
    return (null, null);
  }

  @override
  String toString() => message;
}

class ConfigurationException extends ApiException {
  const ConfigurationException({
    super.message =
        'Gemini API key is missing. Configure GEMINI_API_KEY in AiConfig or via --dart-define.',
  }) : super(code: 'MISSING_API_KEY');
}

class NoInternetException extends ApiException {
  const NoInternetException({
    super.message =
        'No internet connection. Please check your network and try again.',
  }) : super(code: 'NO_INTERNET');
}

class NetworkConnectionException extends ApiException {
  const NetworkConnectionException({
    super.message =
        'Unable to reach the Gemini AI service. Check your connection and try again.',
  }) : super(code: 'CONNECTION_ERROR');
}

class RequestTimeoutException extends ApiException {
  const RequestTimeoutException({
    super.message = 'The AI analysis request timed out. Please try again.',
  }) : super(code: 'TIMEOUT');
}

class RequestCancelledException extends ApiException {
  const RequestCancelledException({
    super.message = 'The analysis request was cancelled.',
  }) : super(code: 'CANCELLED');
}

class BadRequestException extends ApiException {
  const BadRequestException({
    required super.message,
  }) : super(statusCode: 400, code: 'BAD_REQUEST');
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException({
    required super.message,
    super.statusCode,
  }) : super(code: 'UNAUTHORIZED');
}

class QuotaExceededException extends ApiException {
  const QuotaExceededException({
    super.message =
        'Gemini API rate limit or quota exceeded. Please wait and try again.',
  }) : super(statusCode: 429, code: 'QUOTA_EXCEEDED');
}

class UnsupportedFileException extends ApiException {
  const UnsupportedFileException({
    super.message =
        'Unsupported document format. Please upload a valid image or PDF.',
    super.statusCode,
  }) : super(code: 'UNSUPPORTED_FILE');
}

class UnreadableDocumentException extends ApiException {
  const UnreadableDocumentException({
    super.message =
        'The uploaded document appears unreadable or blurry. Please upload a clearer copy.',
  }) : super(statusCode: 422, code: 'UNREADABLE_DOCUMENT');
}

class EmptyAiResponseException extends ApiException {
  const EmptyAiResponseException({
    super.message =
        'Gemini returned an empty analysis. Please retry with a clearer document.',
  }) : super(code: 'EMPTY_AI_RESPONSE');
}

class AiContentBlockedException extends ApiException {
  const AiContentBlockedException({
    super.message =
        'The analysis response was blocked by Gemini safety filters. Ensure the document is a valid medical record.',
  }) : super(code: 'CONTENT_BLOCKED');
}

class MalformedResponseException extends ApiException {
  const MalformedResponseException({
    super.message =
        'Received an unexpected JSON response format from Gemini AI.',
  }) : super(code: 'MALFORMED_RESPONSE');
}

class ServerException extends ApiException {
  const ServerException({
    required super.message,
    super.statusCode,
  }) : super(code: 'SERVER_ERROR');
}
