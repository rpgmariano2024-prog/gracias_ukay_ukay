import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../data/datasources/owner_dashboard_remote_datasource.dart';
import '../../data/repositories/owner_dashboard_repository_impl.dart';
import '../../domain/entities/owner_dashboard.dart';
import '../../domain/entities/owner_dashboard_query.dart';
import '../../domain/repositories/owner_dashboard_repository.dart';

final ownerDashboardRepositoryProvider = Provider<OwnerDashboardRepository>((
  ref,
) {
  const datasource = OwnerDashboardRemoteDatasource();

  return OwnerDashboardRepositoryImpl(datasource);
});

final ownerDashboardProvider = FutureProvider.autoDispose
    .family<OwnerDashboard, OwnerDashboardQuery>((ref, query) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive || !user.isOwner) {
        throw StateError('Owner dashboard access required.');
      }

      final repository = ref.watch(ownerDashboardRepositoryProvider);

      return repository.getDashboard(query);
    });
