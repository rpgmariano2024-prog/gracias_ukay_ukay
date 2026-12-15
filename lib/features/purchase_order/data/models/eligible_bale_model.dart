import '../../domain/entities/eligible_bale.dart';

class EligibleBaleModel extends EligibleBale {
  const EligibleBaleModel({
    required super.id,
    required super.baleCode,
    required super.status,
    super.sellingPrice,
  });

  factory EligibleBaleModel.fromJson(Map<String, dynamic> json) {
    return EligibleBaleModel(
      id: json['id'] as String,
      baleCode: json['bale_code'] as String,
      status: json['status'] as String,
      sellingPrice: (json['selling_price'] as num?)?.toDouble(),
    );
  }
}
