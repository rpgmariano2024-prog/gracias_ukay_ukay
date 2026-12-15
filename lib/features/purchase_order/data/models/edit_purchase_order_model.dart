import '../../domain/entities/edit_purchase_order.dart';

class EditPurchaseOrderModel {
  static Map<String, dynamic> toJson(EditPurchaseOrder order) {
    final date = order.orderDate;

    final formattedDate =
        '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    return {
      'p_request_id': order.requestId,
      'p_purchase_order_id': order.purchaseOrderId,
      'p_supplier_name': order.supplierName.trim(),
      'p_order_date': formattedDate,
      'p_total_purchase_cost': order.totalPurchaseCost,
      'p_remarks': order.remarks?.trim(),
      'p_reason': order.reason.trim(),
    };
  }
}
