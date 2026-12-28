import 'package:dio/dio.dart';

import '../../../../core/config/api_client.dart';
import '../../domain/repositories/change_password_repository.dart';

class ChangePasswordRemoteDatasource {
  const ChangePasswordRemoteDatasource();

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await ApiClient.dio.put(
        '/auth/v1/user',
        data: <String, dynamic>{
          'current_password': currentPassword,
          'password': newPassword,
        },
      );
    } on DioException catch (error) {
      final response = error.response;
      final data = response?.data;
      final code = data is Map ? data['error_code'] ?? data['code'] : null;

      if (code == 'current_password_mismatch' ||
          code == 'current_password_required') {
        throw const ChangePasswordFailure('Current password is incorrect.');
      }

      if (code == 'same_password') {
        throw const ChangePasswordFailure(
          'New password must be different from the current password.',
        );
      }

      if (code == 'weak_password') {
        throw const ChangePasswordFailure(
          'New password does not meet password security requirements.',
        );
      }

      if (code == 'reauthentication_needed' ||
          code == 'reauthentication_not_valid' ||
          response?.statusCode == 401) {
        throw const ChangePasswordFailure('Please sign in again and retry.');
      }

      if (response?.statusCode == 429) {
        throw const ChangePasswordFailure(
          'Too many requests. Please try again later.',
        );
      }

      if (response == null || (response.statusCode ?? 0) >= 500) {
        throw const ChangePasswordFailure(
          'Unable to confirm the password change. '
          'Sign in again to verify before retrying.',
        );
      }

      throw const ChangePasswordFailure(
        'Unable to change password. Check your credentials and try again.',
      );
    }
  }
}
