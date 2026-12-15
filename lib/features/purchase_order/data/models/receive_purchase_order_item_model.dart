import '../../domain/entities/receive_purchase_order_item.dart';

class ReceivePurchaseOrderItemModel {
  static Map<String, dynamic> toJson(ReceivePurchaseOrderItem item) {
    return {
      'p_request_id': item.requestId,
      'p_purchase_order_item_id': item.purchaseOrderItemId,
      'p_qty_received': item.qtyReceived,
    };
  }
}
