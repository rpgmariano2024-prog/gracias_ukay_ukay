import '../../domain/entities/purchase_order_details.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/purchase_order_remote_datasource.dart';
import '../../data/repositories/purchase_order_repository_impl.dart';
import '../../domain/entities/purchase_order.dart';
import '../../domain/repositories/purchase_order_repository.dart';
import '../../domain/entities/eligible_bale.dart';

final purchaseOrderRemoteDataSourceProvider =
    Provider<PurchaseOrderRemoteDataSource>((ref) {
      return PurchaseOrderRemoteDataSource();
    });

final purchaseOrderRepositoryProvider = Provider<PurchaseOrderRepository>((
  ref,
) {
  return PurchaseOrderRepositoryImpl(
    remoteDataSource: ref.watch(purchaseOrderRemoteDataSourceProvider),
  );
});
final purchaseOrdersProvider = FutureProvider.autoDispose
    .family<List<PurchaseOrder>, bool>((ref, isOwner) async {
      final repository = ref.watch(purchaseOrderRepositoryProvider);

      return repository.getPurchaseOrders(isOwner: isOwner);
    });
final purchaseOrderDetailsProvider = FutureProvider.autoDispose
    .family<PurchaseOrderDetails, ({String purchaseOrderId, bool isOwner})>((
      ref,
      args,
    ) async {
      final repository = ref.watch(purchaseOrderRepositoryProvider);

      return repository.getPurchaseOrderDetails(
        purchaseOrderId: args.purchaseOrderId,
        isOwner: args.isOwner,
      );
    });
final eligibleBalesProvider = FutureProvider.autoDispose
    .family<List<EligibleBale>, String>((ref, purchaseOrderItemId) async {
      final repository = ref.watch(purchaseOrderRepositoryProvider);

      return repository.getEligibleBales(
        purchaseOrderItemId: purchaseOrderItemId,
      );
    });
