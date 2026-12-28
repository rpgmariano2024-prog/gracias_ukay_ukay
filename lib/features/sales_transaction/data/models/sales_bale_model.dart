import '../../domain/entities/sales_bale.dart';

class SalesBaleModel extends SalesBale {
  const SalesBaleModel({
    required super.id,
    required super.brand,
    required super.matCode,
    required super.baleCode,
    required super.description,
    required super.sellingPrice,
  });

  factory SalesBaleModel.fromJson(Map<String, dynamic> json) {
    return SalesBaleModel(
      id: json['id'] as String,
      brand: json['brand'] as String,
      matCode: json['mat_code'] as String,
      baleCode: json['bale_code'] as String,
      description: json['description'] as String,
      sellingPrice: (json['selling_price'] as num).toDouble(),
    );
  }
}
