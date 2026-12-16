import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/presentation/providers/permission_provider.dart';

import '../../data/datasources/inventory_remote_datasource.dart';
import '../../data/repositories/inventory_repository_impl.dart';
import '../../domain/entities/inventory_bale.dart';
import '../../domain/repositories/inventory_repository.dart';

final inventoryRemoteDatasourceProvider = Provider<InventoryRemoteDatasource>((
  ref,
) {
  return InventoryRemoteDatasource();
});

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  final datasource = ref.watch(inventoryRemoteDatasourceProvider);

  return InventoryRepositoryImpl(datasource);
});

final inventoryBalesProvider = FutureProvider.autoDispose<List<InventoryBale>>((
  ref,
) async {
  final authState = ref.watch(authProvider);
  final user = authState.asData?.value;

  if (user == null || !user.isActive) {
    throw StateError('Active session required.');
  }

  if (!user.isOwner) {
    final permissions = await ref.watch(permissionProvider.future);

    if (!permissions.contains('VIEW_INVENTORY')) {
      throw StateError('Inventory access required.');
    }
  }

  final repository = ref.watch(inventoryRepositoryProvider);

  return repository.getInventoryBales();
});
