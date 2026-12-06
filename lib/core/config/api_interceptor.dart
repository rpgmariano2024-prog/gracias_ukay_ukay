import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../errors/api_exception.dart';

class ApiInterceptor extends Interceptor {
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    if (kDebugMode) {
      debugPrint('API Request: ${options.method}');
    }

    handler.next(options);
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
  void onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) {
    if (kDebugMode) {
      debugPrint('API Error: ${err.type.name}');
      debugPrint('Status Code: ${err.response?.statusCode}');
    }

        handler.next(
      err.copyWith(
        error: ApiException.fromDioException(err),
      ),
    );
  }
}