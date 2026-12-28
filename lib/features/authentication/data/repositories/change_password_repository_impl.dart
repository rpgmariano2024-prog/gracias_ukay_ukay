import '../../domain/repositories/change_password_repository.dart';
import '../datasources/change_password_remote_datasource.dart';

class ChangePasswordRepositoryImpl implements ChangePasswordRepository {
  final ChangePasswordRemoteDatasource _datasource;

  const ChangePasswordRepositoryImpl(this._datasource);

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    if (currentPassword.isEmpty) {
      throw const ChangePasswordFailure('Current password is required.');
    }

    if (newPassword.length < 8) {
      throw const ChangePasswordFailure(
        'New password must have at least 8 characters.',
      );
    }

    if (currentPassword == newPassword) {
      throw const ChangePasswordFailure(
        'New password must be different from the current password.',
      );
    }

    return _datasource.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}
