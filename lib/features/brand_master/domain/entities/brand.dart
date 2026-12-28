class BrandOption {
  final String id;
  final String brandName;
  final String brandPrefix;

  const BrandOption({
    required this.id,
    required this.brandName,
    required this.brandPrefix,
  });
}

class Brand extends BrandOption {
  final bool isActive;
  final bool canEditName;
  final bool canEditPrefix;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Brand({
    required super.id,
    required super.brandName,
    required super.brandPrefix,
    required this.isActive,
    required this.canEditName,
    required this.canEditPrefix,
    required this.createdAt,
    required this.updatedAt,
  });
}
