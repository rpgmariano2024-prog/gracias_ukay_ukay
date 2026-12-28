import '../../domain/entities/brand.dart';

class BrandOptionModel extends BrandOption {
  const BrandOptionModel({
    required super.id,
    required super.brandName,
    required super.brandPrefix,
  });

  factory BrandOptionModel.fromJson(Map<String, dynamic> json) {
    return BrandOptionModel(
      id: json['id'] as String,
      brandName: json['brand_name'] as String,
      brandPrefix: json['brand_prefix'] as String,
    );
  }
}

class BrandModel extends Brand {
  const BrandModel({
    required super.id,
    required super.brandName,
    required super.brandPrefix,
    required super.isActive,
    required super.canEditName,
    required super.canEditPrefix,
    required super.createdAt,
    required super.updatedAt,
  });

  factory BrandModel.fromJson(Map<String, dynamic> json) {
    return BrandModel(
      id: json['id'] as String,
      brandName: json['brand_name'] as String,
      brandPrefix: json['brand_prefix'] as String,
      isActive: json['is_active'] as bool,
      canEditName: json['can_edit_name'] as bool,
      canEditPrefix: json['can_edit_prefix'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
