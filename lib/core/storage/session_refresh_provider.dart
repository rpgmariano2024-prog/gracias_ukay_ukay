import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/data/datasources/auth_remote_datasource.dart';
import 'session_provider.dart';
import 'session_refresh_service.dart';

final sessionRefreshProvider = Provider<SessionRefreshService>((ref) {
  final sessionManager = ref.watch(sessionManagerProvider);
  final remoteDataSource = AuthRemoteDataSource();

  return SessionRefreshService(
    sessionManager,
    (refreshToken) =>
        remoteDataSource.refreshSession(refreshToken: refreshToken),
  );
});
