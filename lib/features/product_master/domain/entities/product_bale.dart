class ProductBale {
  final String id;
  final String purchaseOrderId;
  final String poNumber;
  final String brand;
  final String matCode;
  final String baleCode;
  final String description;
  final double? sellingPrice;
  final String status;

  const ProductBale({
    required this.id,
    required this.purchaseOrderId,
    required this.poNumber,
    required this.brand,
    required this.matCode,
    required this.baleCode,
    required this.description,
    required this.sellingPrice,
    required this.status,
  });

  bool get isPriced => sellingPrice != null;

  bool get canEditPrice => status == 'UNPRICED' || status == 'AVAILABLE';
}
