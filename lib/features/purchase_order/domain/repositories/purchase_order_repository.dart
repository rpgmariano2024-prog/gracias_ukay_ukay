import '../entities/purchase_order.dart';
import '../entities/create_purchase_order.dart';
import '../entities/purchase_order_details.dart';
import '../entities/edit_purchase_order.dart';
import '../entities/edit_purchase_order_items.dart';
import '../entities/correct_receiving.dart';
import '../entities/eligible_bale.dart';
import '../entities/receive_purchase_order_item.dart';

abstract class PurchaseOrderRepository {
  Future<List<PurchaseOrder>> getPurchaseOrders({required bool isOwner});

  Future<String> createPurchaseOrder(CreatePurchaseOrder order);

  Future<void> editPurchaseOrder(EditPurchaseOrder order);

  Future<void> editPurchaseOrderItems(EditPurchaseOrderItems order);

  Future<void> correctReceiving(CorrectReceiving correction);

  Future<List<EligibleBale>> getEligibleBales({
    required String purchaseOrderItemId,
  });

  Future<void> receivePurchaseOrderItem(ReceivePurchaseOrderItem item);
  Future<PurchaseOrderDetails> getPurchaseOrderDetails({
    required String purchaseOrderId,
    required bool isOwner,
  });
}
