
import '../../features/authentication/domain/entities/app_user.dart';
import 'session_manager.dart';
import 'session_refresh_service.dart';

typedef AccountProfileRequest = Future<AppUser?> Function(
  String userId,
  String accessToken,
);

enum AccountRevalidationResult {
  valid,
  invalidated,
  skipped,
}

class AccountRevalidationService {
  final SessionManager _sessionManager;
  final SessionRefreshService _refreshService;
  final AccountProfileRequest _profileRequest;

  final Set<int> _activeChecks = {};

  AccountRevalidationService(
    this._sessionManager,
    this._refreshService,
    this._profileRequest,
  );

  Future<AccountRevalidationResult> revalidate(
    AppUser currentUser,
  ) async {
    if (!_sessionManager.hasSession) {
      return AccountRevalidationResult.skipped;
    }

    final generation = _sessionManager.generation;

    if (!_activeChecks.add(generation)) {
      return AccountRevalidationResult.skipped;
    }

    try {
      final accessToken =
          await _refreshService.getValidAccessToken();

      if (!_isCurrentSession(generation)) {
        return AccountRevalidationResult.skipped;
      }

      final latestUser = await _profileRequest(
        currentUser.id,
        accessToken,
      );

      if (!_isCurrentSession(generation)) {
        return AccountRevalidationResult.skipped;
      }

      final isValid =
          latestUser != null &&
          latestUser.id == currentUser.id &&
          latestUser.isActive &&
          (latestUser.isOwner || latestUser.isAdmin) &&
          latestUser.role == currentUser.role;

      if (!isValid) {
        _sessionManager.invalidateSession();

        return AccountRevalidationResult.invalidated;
      }

      return AccountRevalidationResult.valid;
    } finally {
      _activeChecks.remove(generation);
    }
  }

  bool _isCurrentSession(int generation) {
    return _sessionManager.hasSession &&
        _sessionManager.generation == generation;
  }
}
