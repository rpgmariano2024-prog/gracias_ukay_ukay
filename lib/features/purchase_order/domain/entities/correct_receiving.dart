class CorrectReceiving {
  final String requestId;
  final String purchaseOrderItemId;
  final int expectedQty;
  final int correctedQty;
  final List<String> voidBaleIds;
  final String reason;

  const CorrectReceiving({
    required this.requestId,
    required this.purchaseOrderItemId,
    required this.expectedQty,
    required this.correctedQty,
    this.voidBaleIds = const [],
    required this.reason,
  });
}
