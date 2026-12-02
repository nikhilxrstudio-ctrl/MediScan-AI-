import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../constants/api_constants.dart';
import '../utils/logger.dart';
import 'api_exceptions.dart';
import 'api_interceptor.dart';

/// Centralized Dio HTTP client configured for direct Google Gemini API calls.
class ApiClient {
  ApiClient({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ApiConstants.geminiBaseUrl,
              connectTimeout: ApiConstants.connectTimeout,
              receiveTimeout: ApiConstants.receiveTimeout,
              sendTimeout: ApiConstants.sendTimeout,
              responseType: ResponseType.json,
            ),
          ) {
    _dio.interceptors.add(ApiInterceptor());

    // Only log method/URL/status in debug mode. Headers and bodies remain
    // disabled so the Gemini API key and medical document payloads are never logged.
    if (kDebugMode) {
      _dio.interceptors.add(
        PrettyDioLogger(
          request: true,
          requestHeader: false,
          requestBody: false,
          responseHeader: false,
          responseBody: false,
          error: true,
          compact: true,
          logPrint: (object) => AppLogger.debug(
            object.toString(),
            tag: 'Dio',
          ),
        ),
      );
    }
  }

  final Dio _dio;

  Future<Response<dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? queryParameters,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.post<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
        options: headers != null ? Options(headers: headers) : null,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
