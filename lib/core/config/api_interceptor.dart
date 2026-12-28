import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_config.dart';
import '../errors/api_exception.dart';
import '../storage/session_refresh_service.dart';

class ApiInterceptor extends Interceptor {
  final SessionRefreshService? sessionRefreshService;

  ApiInterceptor({this.sessionRefreshService});
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (kDebugMode) {
      debugPrint('API Request: ${options.method}');
    }

    final refreshService = sessionRefreshService;
    options.followRedirects = false;
    options.maxRedirects = 0;
    final requestUri = options.uri;
    final trustedUri = Uri.parse(ApiConfig.baseUrl);

    if (requestUri.scheme != 'https' ||
        requestUri.origin != trustedUri.origin) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          error: const ApiException(message: 'Untrusted API destination.'),
        ),
      );

      return;
    }

    final isProtectedRequest =
    requestUri.path.startsWith('/rest/v1/') ||
    (requestUri.path == '/auth/v1/user' &&
        options.method.toUpperCase() == 'PUT');

    final hasAuthorization = options.headers.keys.any(
      (key) => key.toLowerCase() == 'authorization',
    );
    final isProfileRequest =
        requestUri.path == '/rest/v1/profiles' &&
        options.method.toUpperCase() == 'GET';

    if (isProtectedRequest && hasAuthorization && !isProfileRequest) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          error: const ApiException(
            message: 'Explicit authorization is not allowed.',
          ),
        ),
      );

      return;
    }
    if (!isProtectedRequest || hasAuthorization) {
      handler.next(options);
      return;
    }

    if (refreshService == null) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          error: const ApiException(
            message: 'Authentication service is unavailable.',
          ),
        ),
      );

      return;
    }

    try {
      final generation = refreshService.sessionGeneration;
      final accessToken = await refreshService.getValidAccessToken();
      if (refreshService.sessionGeneration != generation) {
        handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.cancel,
            error: const ApiException(message: 'Session has changed.'),
          ),
        );

        return;
      }

      options.headers['Authorization'] = 'Bearer $accessToken';

      handler.next(options);
    } catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
    }
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (kDebugMode) {
      debugPrint('API Response: ${response.statusCode}');
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint('API Error: ${err.type.name}');
      debugPrint('Status Code: ${err.response?.statusCode}');
    }

    handler.next(err.copyWith(error: ApiException.fromDioException(err)));
  }
}
