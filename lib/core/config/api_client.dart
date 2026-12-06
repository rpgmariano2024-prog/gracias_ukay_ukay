import 'package:dio/dio.dart';
import 'api_config.dart';
import 'api_interceptor.dart';

class ApiClient {
  ApiClient._();

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'apikey': ApiConfig.publishableKey,
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
    )..interceptors.add(ApiInterceptor());
}