import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/presentation/providers/permission_provider.dart';

import '../../data/datasources/sales_history_remote_datasource.dart';
import '../../data/repositories/sales_history_repository_impl.dart';

import '../../domain/entities/sales_history_page.dart';
import '../../domain/entities/sales_history_query.dart';
import '../../domain/repositories/sales_history_repository.dart';
import '../../domain/entities/sales_history_details.dart';

// ==================================================
// REPOSITORY PROVIDER
// ==================================================

final salesHistoryRepositoryProvider = Provider<SalesHistoryRepository>((ref) {
  const datasource = SalesHistoryRemoteDatasource();

  return SalesHistoryRepositoryImpl(datasource);
});

// ==================================================
// SALES HISTORY PROVIDER
// ==================================================

final salesHistoryProvider = FutureProvider.autoDispose
    .family<SalesHistoryPage, SalesHistoryQuery>((ref, query) async {
      final authState = ref.watch(authProvider);

      final user = authState.asData?.value;

      if (user == null || !user.isActive) {
        throw StateError('Authentication required.');
      }

      final permissions = await ref.watch(permissionProvider.future);

      if (!permissions.contains('VIEW_SALES_HISTORY')) {
        throw StateError('Sales history access required.');
      }

      final repository = ref.watch(salesHistoryRepositoryProvider);

      return repository.getSalesHistory(query);
    });
// ==================================================
// SALES HISTORY DETAILS PROVIDER
// ==================================================

final salesHistoryDetailsProvider = FutureProvider.autoDispose
    .family<SalesHistoryDetails, String>((ref, transactionId) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive) {
        throw StateError('Authentication required.');
      }

      final repository = ref.watch(salesHistoryRepositoryProvider);
      final permissions = await ref.watch(permissionProvider.future);

      if (!permissions.contains('VIEW_SALES_HISTORY')) {
        throw StateError('Sales history access required.');
      }

      return repository.getSalesHistoryDetails(transactionId);
    });
