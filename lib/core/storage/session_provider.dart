import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session_manager.dart';

final sessionManagerProvider = Provider<SessionManager>((ref) {
  final sessionManager = SessionManager();

  ref.onDispose(sessionManager.clearSession);

  return sessionManager;
});
