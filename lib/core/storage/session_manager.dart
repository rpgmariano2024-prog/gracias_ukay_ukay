class SessionManager {
  String? _accessToken;
  String? _refreshToken;
  DateTime? _expiresAt;
  int _generation = 0;
  void Function()? onSessionInvalidated;

  int get generation => _generation;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  DateTime? get expiresAt => _expiresAt;

  bool get hasSession =>
      _accessToken != null && _refreshToken != null && _expiresAt != null;

  bool get isAccessTokenExpired {
    final expiresAt = _expiresAt;

    if (expiresAt == null) {
      return true;
    }

    return !DateTime.now().isBefore(
      expiresAt.subtract(const Duration(seconds: 60)),
    );
  }

  void startSession({
    required String accessToken,
    required String refreshToken,
    required int expiresIn,
  }) {
    _generation++;

    saveSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresIn: expiresIn,
    );
  }

  void saveSession({
    required String accessToken,
    required String refreshToken,
    required int expiresIn,
  }) {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _expiresAt = DateTime.now().add(Duration(seconds: expiresIn));
  }

  void invalidateSession() {
    clearSession();
    onSessionInvalidated?.call();
  }

  void clearSession() {
    _generation++;
    _accessToken = null;
    _refreshToken = null;
    _expiresAt = null;
  }
}
