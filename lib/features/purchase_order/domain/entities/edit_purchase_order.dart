class EditPurchaseOrder {
  final String requestId;
  final String purchaseOrderId;
  final String supplierName;
  final DateTime orderDate;
  final double totalPurchaseCost;
  final String? remarks;
  final String reason;

  const EditPurchaseOrder({
    required this.requestId,
    required this.purchaseOrderId,
    required this.supplierName,
    required this.orderDate,
    required this.totalPurchaseCost,
    this.remarks,
    required this.reason,
  });
}
