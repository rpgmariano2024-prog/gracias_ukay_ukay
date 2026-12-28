abstract class ChangePasswordRepository {
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

class ChangePasswordFailure implements Exception {
  final String message;

  const ChangePasswordFailure(this.message);
}
