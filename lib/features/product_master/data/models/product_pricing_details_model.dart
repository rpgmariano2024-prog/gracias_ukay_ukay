import '../../domain/entities/product_pricing_details.dart';
import 'product_bale_model.dart';

class ProductPricingDetailsModel extends ProductPricingDetails {
  const ProductPricingDetailsModel({
    required super.purchaseOrderId,
    required super.poNumber,
    required super.supplierName,
    required super.orderDate,
    required super.totalPurchaseCost,
    required super.bales,
  });

  factory ProductPricingDetailsModel.fromJson(Map<String, dynamic> json) {
    final bales = (json['bales'] as List<dynamic>)
        .map(
          (item) =>
              ProductBaleModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();

    return ProductPricingDetailsModel(
      purchaseOrderId: json['purchase_order_id'] as String,
      poNumber: json['po_number'] as String,
      supplierName: json['supplier_name'] as String,
      orderDate: DateTime.parse(json['order_date'] as String),
      totalPurchaseCost: (json['total_purchase_cost'] as num).toDouble(),
      bales: bales,
    );
  }
}
