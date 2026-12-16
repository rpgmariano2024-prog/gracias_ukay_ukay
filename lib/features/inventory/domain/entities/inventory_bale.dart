class InventoryBale {
  final String id;
  final String purchaseOrderId;
  final String poNumber;
  final DateTime dateReceived;
  final String brand;
  final String matCode;
  final String baleCode;
  final String description;
  final double? sellingPrice;
  final String status;

  const InventoryBale({
    required this.id,
    required this.purchaseOrderId,
    required this.poNumber,
    required this.dateReceived,
    required this.brand,
    required this.matCode,
    required this.baleCode,
    required this.description,
    required this.sellingPrice,
    required this.status,
  });

  bool get isAvailable => status == 'AVAILABLE';

  bool get isUnpriced => status == 'UNPRICED';

  bool get isUnpaid => status == 'UNPAID';

  bool get isForRelease => status == 'FOR RELEASE';

  bool get isReleased => status == 'RELEASED';

  bool get isWarehouseStock =>
      isAvailable || isUnpriced || isUnpaid || isForRelease;
}
