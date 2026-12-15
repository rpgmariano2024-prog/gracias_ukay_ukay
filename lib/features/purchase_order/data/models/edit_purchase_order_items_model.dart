import '../../domain/entities/edit_purchase_order_items.dart';

class EditPurchaseOrderItemsModel {
  static Map<String, dynamic> toJson(EditPurchaseOrderItems order) {
    return {
      'p_request_id': order.requestId,
      'p_purchase_order_id': order.purchaseOrderId,
      'p_items': order.items.map((item) {
        return {
          'brand': item.brand.trim().toUpperCase(),
          'mat_code': item.matCode.trim().toUpperCase(),
          'description': item.description.trim(),
          'qty_ordered': item.qtyOrdered,
        };
      }).toList(),
      'p_reason': order.reason.trim(),
    };
  }
}
