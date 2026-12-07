import 'package:dio/dio.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../../core/storage/session_manager.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SessionManager _sessionManager;

  AppUser? _currentUser;

  AuthRepositoryImpl(this._remoteDataSource, this._sessionManager);

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    String? newAccessToken;

    try {
      final response = await _remoteDataSource.signIn(
        email: email.trim(),
        password: password,
      );

      final accessToken = response['access_token'] as String;
      newAccessToken = accessToken;

      final refreshToken = response['refresh_token'] as String;
      final expiresIn = response['expires_in'] as int;

      final userData = response['user'] as Map<String, dynamic>;
      final userId = userData['id'] as String;

      final user = await _remoteDataSource.getUserProfile(
        userId: userId,
        accessToken: accessToken,
      );

      if (!user.isActive) {
        throw const ApiException(message: 'This account is inactive.');
      }

      if (!user.isOwner && !user.isAdmin) {
        throw const ApiException(message: 'Invalid user role.');
      }

      _sessionManager.startSession(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiresIn: expiresIn,
      );

      _currentUser = user;

      return user;
    } catch (error) {
      _clearSession();

      if (newAccessToken != null) {
        try {
          await _remoteDataSource.signOut(accessToken: newAccessToken);
        } catch (_) {
          // Local session remains cleared.
        }
      }

      if (error is ApiException) {
        rethrow;
      }

      if (error is DioException) {
        throw ApiException.fromDioException(error);
      }

      throw const ApiException(message: 'Unable to sign in. Please try again.');
    }
  }

  @override
  @override
  Future<void> signOut() async {
    final accessToken = _sessionManager.accessToken;

    _clearSession();

    try {
      if (accessToken != null) {
        await _remoteDataSource.signOut(accessToken: accessToken);
      }
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    if (!_sessionManager.hasSession) {
      _currentUser = null;
      return null;
    }

    return _currentUser;
  }

  bool get hasSession => _currentUser != null && _sessionManager.hasSession;

  void _clearSession() {
    _currentUser = null;
    _sessionManager.clearSession();
  }
}
