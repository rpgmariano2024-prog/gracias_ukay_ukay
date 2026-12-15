import '../../domain/entities/purchase_order_details.dart';
import 'purchase_order_model.dart';

class PurchaseOrderDetailsModel extends PurchaseOrderDetails {
  const PurchaseOrderDetailsModel({
    required super.order,
    required super.createdBy,
    required super.hasReceivingHistory,
    required super.isComplete,
    required super.items,
  });

  factory PurchaseOrderDetailsModel.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>)
        .map(
          (item) => PurchaseOrderItemDetailsModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();

    return PurchaseOrderDetailsModel(
      order: PurchaseOrderModel.fromJson(json),
      createdBy: json['created_by'] as String,
      hasReceivingHistory: json['has_receiving_history'] as bool,
      isComplete: json['is_complete'] as bool,
      items: items,
    );
  }
}

class PurchaseOrderItemDetailsModel extends PurchaseOrderItemDetails {
  const PurchaseOrderItemDetailsModel({
    required super.id,
    required super.productId,
    required super.brand,
    required super.matCode,
    required super.description,
    required super.qtyOrdered,
    required super.qtyReceived,
  });

  factory PurchaseOrderItemDetailsModel.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderItemDetailsModel(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      brand: json['brand'] as String,
      matCode: json['mat_code'] as String,
      description: json['description'] as String,
      qtyOrdered: (json['qty_ordered'] as num?)?.toInt(),
      qtyReceived: (json['qty_received'] as num).toInt(),
    );
  }
}
