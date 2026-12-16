import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../data/datasources/product_master_remote_datasource.dart';
import '../../data/repositories/product_master_repository_impl.dart';
import '../../domain/entities/product_bale.dart';
import '../../domain/entities/product_pricing_details.dart';
import '../../domain/repositories/product_master_repository.dart';

final productMasterDatasourceProvider = Provider<ProductMasterRemoteDatasource>(
  (ref) {
    return ProductMasterRemoteDatasource();
  },
);

final productMasterRepositoryProvider = Provider<ProductMasterRepository>((
  ref,
) {
  final datasource = ref.watch(productMasterDatasourceProvider);

  return ProductMasterRepositoryImpl(datasource);
});

final productBalesProvider = FutureProvider.autoDispose
    .family<List<ProductBale>, bool>((ref, isOwner) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive) {
        throw StateError('Active session required.');
      }

      if (user.isOwner != isOwner) {
        throw StateError('Invalid user role.');
      }

      final repository = ref.watch(productMasterRepositoryProvider);

      return repository.getProductBales(isOwner: isOwner);
    });

final productPricingDetailsProvider = FutureProvider.autoDispose
    .family<ProductPricingDetails, String>((ref, purchaseOrderId) async {
      final authState = ref.watch(authProvider);
      final user = authState.asData?.value;

      if (user == null || !user.isActive || !user.isOwner) {
        throw StateError('Owner access required.');
      }

      final repository = ref.watch(productMasterRepositoryProvider);

      return repository.getPricingDetails(purchaseOrderId: purchaseOrderId);
    });
