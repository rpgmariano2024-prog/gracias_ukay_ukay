import '../../domain/entities/sales_report.dart';

class SalesReportModel extends SalesReport {
  const SalesReportModel({
    required super.businessName,
    required super.businessAddress,
    super.businessContactNumber,
    required super.dateFrom,
    required super.dateTo,
    required super.summary,
    required super.transactions,
  });

  factory SalesReportModel.fromJson(Map<String, dynamic> json) {
    if (json['success'] != true) {
      throw const FormatException('Invalid sales report response.');
    }

    final business = _readObject(json['business']);

    final summary = _readSummary(_readObject(json['summary']));

    final rawTransactions = json['transactions'];

    if (rawTransactions is! List) {
      throw const FormatException('Invalid sales report transactions.');
    }

    final transactions = List<SalesReportTransaction>.unmodifiable(
      rawTransactions.map((item) => _readTransaction(_readObject(item))),
    );

    if (transactions.length != summary.totalTransactions) {
      throw const FormatException('Incomplete sales report transactions.');
    }

    return SalesReportModel(
      businessName: business['business_name'] as String,
      businessAddress: business['business_address'] as String,
      businessContactNumber: business['contact_number'] as String?,
      dateFrom: json['date_from'] as String,
      dateTo: json['date_to'] as String,
      summary: summary,
      transactions: transactions,
    );
  }

  static SalesReportSummary _readSummary(Map<String, dynamic> json) {
    return SalesReportSummary(
      totalTransactions: _readInt(json['total_transactions']),
      paidTransactions: _readInt(json['paid_transactions']),
      unpaidTransactions: _readInt(json['unpaid_transactions']),
      cancelledTransactions: _readInt(json['cancelled_transactions']),
      totalBales: _readInt(json['total_bales']),
      paidAmount: _readDouble(json['paid_amount']),
      unpaidAmount: _readDouble(json['unpaid_amount']),
      cancelledAmount: _readDouble(json['cancelled_amount']),
    );
  }

  static SalesReportTransaction _readTransaction(Map<String, dynamic> json) {
    return SalesReportTransaction(
      id: json['id'] as String,
      transactionNumber: json['transaction_number'] as String,
      transactionDate: json['transaction_date'] as String,
      customerName: json['customer_name'] as String,
      staffName: json['staff_name'] as String,
      totalBales: _readInt(json['total_bales']),
      totalAmount: _readDouble(json['total_amount']),
      paymentStatus: json['payment_status'] as String,
      transactionStatus: json['transaction_status'] as String,
      invoiceNumber: json['invoice_number'] as String?,
      paymentMethod: json['payment_method'] as String?,
    );
  }

  static Map<String, dynamic> _readObject(dynamic value) {
    if (value is! Map) {
      throw const FormatException('Invalid sales report object.');
    }

    return Map<String, dynamic>.from(value);
  }

  static int _readInt(dynamic value) {
    final int result;

    if (value is int) {
      result = value;
    } else if (value is num && value.isFinite && value == value.round()) {
      result = value.toInt();
    } else {
      result = int.parse(value.toString());
    }

    if (result < 0) {
      throw const FormatException('Invalid sales report count.');
    }

    return result;
  }

  static double _readDouble(dynamic value) {
    final result = value is num
        ? value.toDouble()
        : double.parse(value.toString());

    if (!result.isFinite || result < 0) {
      throw const FormatException('Invalid sales report amount.');
    }

    return result;
  }
}
