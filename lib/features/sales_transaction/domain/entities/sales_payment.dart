class SalesPayment {
  final String id;
  final String invoiceNumber;
  final String paymentMethod;
  final double amountPaid;
  final double? cashReceived;
  final double? changeAmount;
  final String? referenceNumber;
  final String recordedBy;
  final String recordedByName;
  final DateTime paidAt;

  const SalesPayment({
    required this.id,
    required this.invoiceNumber,
    required this.paymentMethod,
    required this.amountPaid,
    this.cashReceived,
    this.changeAmount,
    this.referenceNumber,
    required this.recordedBy,
    required this.recordedByName,
    required this.paidAt,
  });

  bool get isCash => paymentMethod == 'CASH';
}
