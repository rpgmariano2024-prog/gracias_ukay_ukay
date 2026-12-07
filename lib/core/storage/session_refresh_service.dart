import 'package:dio/dio.dart';

import '../errors/api_exception.dart';
import 'session_manager.dart';

typedef RefreshSessionRequest = Future<Map<String, dynamic>> Function(
  String refreshToken,
);

class SessionRefreshService {
  final SessionManager _sessionManager;
  final RefreshSessionRequest _refreshRequest;

  Future<String>? _refreshInProgress;
  int? _refreshGeneration;
  int get sessionGeneration => _sessionManager.generation;

  SessionRefreshService(this._sessionManager, this._refreshRequest);

  Future<String> getValidAccessToken() async {
    final accessToken = _sessionManager.accessToken;

    if (!_sessionManager.hasSession || accessToken == null) {
      throw StateError('No active session.');
    }

    if (!_sessionManager.isAccessTokenExpired) {
      return accessToken;
    }

    final generation = _sessionManager.generation;
    final existingRefresh = _refreshInProgress;

    if (existingRefresh != null && _refreshGeneration == generation) {
      return existingRefresh;
    }

    final refresh = _refreshSession();

    _refreshInProgress = refresh;
    _refreshGeneration = generation;

    try {
      return await refresh;
    } finally {
      if (identical(_refreshInProgress, refresh)) {
        _refreshInProgress = null;
        _refreshGeneration = null;
      }
    }
  }

  Future<String> _refreshSession() async {
    final generation = _sessionManager.generation;
    final refreshToken = _sessionManager.refreshToken;

    if (refreshToken == null) {
      throw StateError('No refresh token available.');
    }

    final Map<String, dynamic> response;

    try {
      response = await _refreshRequest(refreshToken);
    } on DioException catch (error) {
      final apiError = ApiException.fromDioException(error);

      if (apiError.isInvalidSession &&
          _sessionManager.generation == generation &&
          _sessionManager.refreshToken == refreshToken) {
        _sessionManager.invalidateSession();
      }

      throw apiError;
    }

    if (_sessionManager.generation != generation ||
        _sessionManager.refreshToken != refreshToken) {
      throw StateError('Session has changed.');
    }

    final accessToken = response['access_token'] as String;
    final newRefreshToken = response['refresh_token'] as String;
    final expiresIn = response['expires_in'] as int;

    _sessionManager.saveSession(
      accessToken: accessToken,
      refreshToken: newRefreshToken,
      expiresIn: expiresIn,
    );

    return accessToken;
  }
}
