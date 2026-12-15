import '../../domain/entities/create_purchase_order.dart';

class CreatePurchaseOrderModel {
  static Map<String, dynamic> toJson(CreatePurchaseOrder order) {
    final date = order.orderDate;

    final formattedDate =
        '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    return {
      'p_request_id': order.requestId,
      'p_supplier_name': order.supplierName.trim(),
      'p_order_date': formattedDate,
      'p_total_purchase_cost': order.totalPurchaseCost,
      'p_items': order.items.map((item) {
        return {
          'brand': item.brand.trim().toUpperCase(),
          'mat_code': item.matCode.trim().toUpperCase(),
          'description': item.description.trim(),
          'qty_ordered': item.qtyOrdered,
        };
      }).toList(),
      'p_remarks': order.remarks?.trim(),
    };
  }
}
