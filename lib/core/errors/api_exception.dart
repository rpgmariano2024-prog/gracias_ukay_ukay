import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException({required this.message, this.statusCode});

  factory ApiException.fromDioException(DioException error) {
    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;

    if (responseData is Map<String, dynamic>) {
      final errorCode = responseData['error_code'];

      if (errorCode == 'invalid_credentials') {
        return const ApiException(
          message: 'Invalid email or password.',
          statusCode: 400,
        );
      }
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          message: 'Connection timed out. Please try again.',
        );

      case DioExceptionType.connectionError:
        return const ApiException(
          message: 'Unable to connect. Please check your internet connection.',
        );

      case DioExceptionType.badResponse:
        return ApiException(
          message: switch (statusCode) {
            400 => 'Invalid request.',
            401 => 'Authentication failed.',
            403 => 'You do not have permission.',
            404 => 'Requested resource not found.',
            409 => 'Record conflict. Please refresh and try again.',
            429 => 'Too many requests. Please try again later.',
            500 => 'Server error. Please try again later.',
            503 => 'Service temporarily unavailable.',
            _ => 'Request failed. Please try again.',
          },
          statusCode: statusCode,
        );

      case DioExceptionType.cancel:
        return const ApiException(message: 'Request cancelled.');

      default:
        return const ApiException(message: 'An unexpected error occurred.');
    }
  }

  @override
  String toString() => message;
}
