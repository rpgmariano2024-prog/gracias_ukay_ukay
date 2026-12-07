import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/data/datasources/auth_remote_datasource.dart';
import 'account_revalidation_service.dart';
import 'session_provider.dart';
import 'session_refresh_provider.dart';

final accountRevalidationProvider = Provider<AccountRevalidationService>((ref) {
  final sessionManager = ref.watch(sessionManagerProvider);

  final refreshService = ref.watch(sessionRefreshProvider);

  final remoteDataSource = AuthRemoteDataSource();

  return AccountRevalidationService(sessionManager, refreshService, (
    userId,
    accessToken,
  ) {
    return remoteDataSource.revalidateUserProfile(
      userId: userId,
      accessToken: accessToken,
    );
  });
});
