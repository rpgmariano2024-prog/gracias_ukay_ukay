class PurchaseOrder {
  final String id;
  final String poNumber;
  final String supplierName;
  final DateTime orderDate;
  final int? totalOrdered;
  final int totalReceived;
  final double? totalPurchaseCost;
  final String? remarks;

  const PurchaseOrder({
    required this.id,
    required this.poNumber,
    required this.supplierName,
    required this.orderDate,
    required this.totalOrdered,
    required this.totalReceived,
    this.totalPurchaseCost,
    this.remarks,
  });
}
