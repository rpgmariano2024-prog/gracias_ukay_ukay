import '../../domain/entities/purchase_order.dart';

class PurchaseOrderModel extends PurchaseOrder {
  const PurchaseOrderModel({
    required super.id,
    required super.poNumber,
    required super.supplierName,
    required super.orderDate,
    required super.totalOrdered,
    required super.totalReceived,
    super.totalPurchaseCost,
    super.remarks,
  });

  factory PurchaseOrderModel.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderModel(
      id: json['id'] as String,
      poNumber: json['po_number'] as String,
      supplierName: json['supplier_name'] as String,
      orderDate: DateTime.parse(json['order_date'] as String),
      totalOrdered: (json['total_ordered'] as num?)?.toInt(),
      totalReceived: (json['total_received'] as num).toInt(),
      totalPurchaseCost: (json['total_purchase_cost'] as num?)?.toDouble(),
      remarks: json['remarks'] as String?,
    );
  }
}
