import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';

import '../utils/logger.dart';
import 'api_exceptions.dart';

/// Dio interceptor that checks network connectivity, sets JSON headers,
/// and logs sanitized request metadata without exposing API keys or medical data.
class ApiInterceptor extends Interceptor {
  ApiInterceptor({
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final connectivityResults = await _connectivity.checkConnectivity();
    final hasConnection = connectivityResults.any(
      (result) => result != ConnectivityResult.none,
    );

    if (!hasConnection) {
      AppLogger.warning(
        'Blocked request ${options.method} ${options.path}: no connectivity',
        tag: 'Network',
      );
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: const NoInternetException(),
        ),
      );
      return;
    }

    options.headers['Accept'] = 'application/json';
    options.headers['Content-Type'] = 'application/json';

    AppLogger.debug(
      'Request -> ${options.method} ${options.path}',
      tag: 'Network',
    );
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    AppLogger.debug(
      'Response <- ${response.statusCode} ${response.requestOptions.path}',
      tag: 'Network',
    );
    handler.next(response);
  }

  @override
  void onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) {
    final mapped = ApiException.fromDioException(err);
    AppLogger.error(
      'HTTP Error ${err.requestOptions.method} ${err.requestOptions.path} '
      '(status=${err.response?.statusCode}, code=${mapped.code})',
      tag: 'Network',
      error: mapped,
    );
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: mapped,
      ),
    );
  }
}
