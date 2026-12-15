import '../../domain/entities/edit_purchase_order.dart';
import '../../domain/entities/purchase_order.dart';
import '../../domain/entities/create_purchase_order.dart';
import '../../domain/entities/purchase_order_details.dart';
import '../../domain/repositories/purchase_order_repository.dart';
import '../datasources/purchase_order_remote_datasource.dart';
import '../../domain/entities/edit_purchase_order_items.dart';
import '../../domain/entities/correct_receiving.dart';
import '../../domain/entities/eligible_bale.dart';
import '../../domain/entities/receive_purchase_order_item.dart';

class PurchaseOrderRepositoryImpl implements PurchaseOrderRepository {
  final PurchaseOrderRemoteDataSource remoteDataSource;

  PurchaseOrderRepositoryImpl({
    required this.remoteDataSource,
  });

  @override
  Future<List<PurchaseOrder>> getPurchaseOrders({
    required bool isOwner,
  }) {
    return remoteDataSource.getPurchaseOrders(
      isOwner: isOwner,
    );
  }

  @override
  Future<String> createPurchaseOrder(
    CreatePurchaseOrder order,
  ) {
    return remoteDataSource.createPurchaseOrder(order);
  }

  @override
  Future<void> editPurchaseOrder(
    EditPurchaseOrder order,
  ) {
    return remoteDataSource.editPurchaseOrder(order);
  }

  @override
  Future<void> editPurchaseOrderItems(
    EditPurchaseOrderItems order,
  ) {
    return remoteDataSource.editPurchaseOrderItems(order);
  }

  @override
  Future<void> correctReceiving(
    CorrectReceiving correction,
  ) {
    return remoteDataSource.correctReceiving(correction);
  }

  @override
  Future<List<EligibleBale>> getEligibleBales({
    required String purchaseOrderItemId,
  }) {
    return remoteDataSource.getEligibleBales(
      purchaseOrderItemId: purchaseOrderItemId,
    );
  }

  @override
  Future<PurchaseOrderDetails> getPurchaseOrderDetails({
    required String purchaseOrderId,
    required bool isOwner,
  }) {
    return remoteDataSource.getPurchaseOrderDetails(
      purchaseOrderId: purchaseOrderId,
      isOwner: isOwner,
    );
  }

  @override
  Future<void> receivePurchaseOrderItem(
    ReceivePurchaseOrderItem item,
  ) {
    return remoteDataSource.receivePurchaseOrderItem(item);
  }
}