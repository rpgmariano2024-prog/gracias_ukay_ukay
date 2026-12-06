import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'api_client.dart';

class ApiTest {
  ApiTest._();

  static Future<void> testConnection() async {
    try {
      final response = await ApiClient.dio.get<dynamic>(
        '/auth/v1/settings',
      );

      debugPrint('SUPABASE CONNECTION: SUCCESS');
      debugPrint('STATUS CODE: ${response.statusCode}');
    } on DioException catch (error) {
      debugPrint('SUPABASE CONNECTION: FAILED');
      debugPrint('ERROR: ${error.error}');
      debugPrint('STATUS CODE: ${error.response?.statusCode}');
    } catch (_) {
      debugPrint('SUPABASE CONFIGURATION ERROR');
    }
  }
}