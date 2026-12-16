import '../../domain/entities/product_bale.dart';

class ProductBaleModel extends ProductBale {
  const ProductBaleModel({
    required super.id,
    required super.purchaseOrderId,
    required super.poNumber,
    required super.brand,
    required super.matCode,
    required super.baleCode,
    required super.description,
    required super.sellingPrice,
    required super.status,
  });

  factory ProductBaleModel.fromJson(Map<String, dynamic> json) {
    return ProductBaleModel(
      id: json['id'] as String,
      purchaseOrderId: json['purchase_order_id'] as String,
      poNumber: json['po_number'] as String,
      brand: json['brand'] as String,
      matCode: json['mat_code'] as String,
      baleCode: json['bale_code'] as String,
      description: json['description'] as String,
      sellingPrice: (json['selling_price'] as num?)?.toDouble(),
      status: json['status'] as String,
    );
  }
}
