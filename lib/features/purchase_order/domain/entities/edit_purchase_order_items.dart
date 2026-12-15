import 'create_purchase_order.dart';

class EditPurchaseOrderItems {
  final String requestId;
  final String purchaseOrderId;
  final List<CreatePurchaseOrderItem> items;
  final String reason;

  const EditPurchaseOrderItems({
    required this.requestId,
    required this.purchaseOrderId,
    required this.items,
    required this.reason,
  });
}
