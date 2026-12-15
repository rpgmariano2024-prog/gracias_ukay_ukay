class ReceivePurchaseOrderItem {
  final String requestId;
  final String purchaseOrderItemId;
  final int qtyReceived;

  const ReceivePurchaseOrderItem({
    required this.requestId,
    required this.purchaseOrderItemId,
    required this.qtyReceived,
  });
}
