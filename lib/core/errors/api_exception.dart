import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;

  const ApiException({
    required this.message,
    this.statusCode,
    this.errorCode,
  });

  bool get isInvalidSession {
    return const {
      'refresh_token_not_found',
      'refresh_token_already_used',
      'session_not_found',
      'session_expired',
    }.contains(errorCode);
  }

  factory ApiException.fromDioException(DioException error) {
    if (error.error is ApiException) {
      return error.error as ApiException;
    }

    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;

    final errorCode = responseData is Map &&
            responseData['error_code'] is String
        ? responseData['error_code'] as String
        : null;

    if (errorCode == 'invalid_credentials') {
      return const ApiException(
        message: 'Invalid email or password.',
        statusCode: 400,
        errorCode: 'invalid_credentials',
      );
    }

    String message;

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        message = 'Connection timed out. Please try again.';
        break;

      case DioExceptionType.connectionError:
        message =
            'Unable to connect. Please check your internet connection.';
        break;

      case DioExceptionType.badResponse:
        switch (statusCode) {
          case 400:
            message = 'Invalid request.';
            break;

          case 401:
            message = 'Authentication failed.';
            break;

          case 403:
            message = 'You do not have permission.';
            break;

          case 404:
            message = 'Requested resource not found.';
            break;

          case 409:
            message =
                'Record conflict. Please refresh and try again.';
            break;

          case 429:
            message =
                'Too many requests. Please try again later.';
            break;

          case 500:
            message =
                'Server error. Please try again later.';
            break;

          case 503:
            message = 'Service temporarily unavailable.';
            break;

          default:
            message = 'Request failed. Please try again.';
        }
        break;

      case DioExceptionType.cancel:
        message = 'Request cancelled.';
        break;

      default:
        message = 'An unexpected error occurred.';
    }

    return ApiException(
      message: message,
      statusCode: statusCode,
      errorCode: errorCode,
    );
  }

  @override
  String toString() => message;
}
