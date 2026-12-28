class SalesReport {
  final String businessName;
  final String businessAddress;
  final String? businessContactNumber;
  final String dateFrom;
  final String dateTo;
  final SalesReportSummary summary;
  final List<SalesReportTransaction> transactions;

  const SalesReport({
    required this.businessName,
    required this.businessAddress,
    this.businessContactNumber,
    required this.dateFrom,
    required this.dateTo,
    required this.summary,
    required this.transactions,
  });

  bool get isEmpty => transactions.isEmpty;

  String get fileName => dateFrom == dateTo
    ? 'SALE-TRANSACTION-REPORT-$dateFrom.csv'
    : 'SALE-TRANSACTION-REPORT-${dateFrom}_to_$dateTo.csv';
}

class SalesReportSummary {
  final int totalTransactions;
  final int paidTransactions;
  final int unpaidTransactions;
  final int cancelledTransactions;
  final int totalBales;
  final double paidAmount;
  final double unpaidAmount;
  final double cancelledAmount;

  const SalesReportSummary({
    required this.totalTransactions,
    required this.paidTransactions,
    required this.unpaidTransactions,
    required this.cancelledTransactions,
    required this.totalBales,
    required this.paidAmount,
    required this.unpaidAmount,
    required this.cancelledAmount,
  });
}

class SalesReportTransaction {
  final String id;
  final String transactionNumber;
  final String transactionDate;
  final String customerName;
  final String staffName;
  final int totalBales;
  final double totalAmount;
  final String paymentStatus;
  final String transactionStatus;
  final String? invoiceNumber;
  final String? paymentMethod;

  const SalesReportTransaction({
    required this.id,
    required this.transactionNumber,
    required this.transactionDate,
    required this.customerName,
    required this.staffName,
    required this.totalBales,
    required this.totalAmount,
    required this.paymentStatus,
    required this.transactionStatus,
    this.invoiceNumber,
    this.paymentMethod,
  });

  bool get isCancelled => transactionStatus == 'CANCELLED';
}
