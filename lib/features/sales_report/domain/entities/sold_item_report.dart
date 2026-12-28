class SoldItemReport {
  final String dateFrom;
  final String dateTo;
  final SoldItemReportSummary summary;
  final List<SoldItemReportItem> items;

  const SoldItemReport({
    required this.dateFrom,
    required this.dateTo,
    required this.summary,
    required this.items,
  });

  bool get isEmpty => items.isEmpty;

  String get fileName => dateFrom == dateTo
      ? 'SOLD-ITEM-REPORT-$dateFrom.csv'
      : 'SOLD-ITEM-REPORT-${dateFrom}_to_$dateTo.csv';
}

class SoldItemReportSummary {
  final int totalTransactions;
  final int totalBales;
  final int totalQuantity;
  final double totalSalesAmount;
  final int soldBales;
  final int cancelledBales;
  final double totalCancelledAmount;

  const SoldItemReportSummary({
    required this.totalTransactions,
    required this.totalBales,
    required this.totalQuantity,
    required this.totalSalesAmount,
    required this.soldBales,
    required this.cancelledBales,
    required this.totalCancelledAmount,
  });
}

class SoldItemReportItem {
  final String id;
  final String transactionId;
  final String transactionNumber;
  final String transactionDate;
  final String? dateReleased;
  final String transactionType;
  final String? invoiceNumber;
  final String brand;
  final String matCode;
  final String baleCode;
  final String description;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  const SoldItemReportItem({
    required this.id,
    required this.transactionId,
    required this.transactionNumber,
    required this.transactionDate,
    this.dateReleased,
    required this.transactionType,
    this.invoiceNumber,
    required this.brand,
    required this.matCode,
    required this.baleCode,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });
}
