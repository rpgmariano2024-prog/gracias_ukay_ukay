class SalesInvoice {
  final String businessName;
  final String businessAddress;
  final String? businessContactNumber;

  final String transactionId;
  final String transactionNumber;
  final String invoiceNumber;
  final String invoiceDate;
  final String customerName;
  final String? customerContactNumber;
  final String staffName;

  final int totalBales;
  final double totalAmount;
  final String paymentMethod;
  final double amountPaid;
  final double? cashReceived;
  final double? changeAmount;
  final String paymentStatus;
  final String transactionStatus;

  final List<SalesInvoiceItem> items;

  const SalesInvoice({
    required this.businessName,
    required this.businessAddress,
    this.businessContactNumber,
    required this.transactionId,
    required this.transactionNumber,
    required this.invoiceNumber,
    required this.invoiceDate,
    required this.customerName,
    this.customerContactNumber,
    required this.staffName,
    required this.totalBales,
    required this.totalAmount,
    required this.paymentMethod,
    required this.amountPaid,
    this.cashReceived,
    this.changeAmount,
    required this.paymentStatus,
    required this.transactionStatus,
    required this.items,
  });

  bool get isCash => paymentMethod.toUpperCase() == 'CASH';

  String get fileName => '$invoiceNumber-$invoiceDate.pdf';
}

class SalesInvoiceItem {
  final String matCode;
  final String baleCode;
  final String description;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  const SalesInvoiceItem({
    required this.matCode,
    required this.baleCode,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });
}
