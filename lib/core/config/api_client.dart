import 'package:dio/dio.dart';

import 'api_config.dart';
import 'api_interceptor.dart';
import '../storage/session_refresh_service.dart';

class ApiClient {
  ApiClient._();

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      followRedirects: false,
      maxRedirects: 0,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'apikey': ApiConfig.publishableKey,
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  )..interceptors.add(ApiInterceptor());
  static void configureSession(SessionRefreshService refreshService) {
    dio.interceptors.removeWhere(
      (interceptor) => interceptor is ApiInterceptor,
    );

    dio.interceptors.add(ApiInterceptor(sessionRefreshService: refreshService));
  }
}
