import '../../../sales_transaction/domain/entities/sales_transaction.dart';

// ==================================================
// SALES HISTORY TRANSACTION MODEL
// ==================================================

class SalesHistoryTransactionModel extends SalesTransaction {
  const SalesHistoryTransactionModel({
    required super.id,
    required super.transactionNumber,
    required super.transactionDate,
    required super.customerName,
    super.contactNumber,
    required super.createdByName,
    required super.totalBales,
    required super.totalAmount,
    required super.paymentStatus,
    required super.transactionStatus,
    super.invoiceNumber,
    required super.createdAt,
  });

  // ==================================================
  // JSON MAPPING
  // ==================================================

  factory SalesHistoryTransactionModel.fromJson(Map<String, dynamic> json) {
    return SalesHistoryTransactionModel(
      id: json['id'] as String,

      transactionNumber: json['transaction_number'] as String,

      transactionDate: DateTime.parse(json['transaction_date'] as String),

      customerName: json['customer_name'] as String,

      contactNumber: json['contact_number'] as String?,

      createdByName: json['created_by_name'] as String,

      totalBales: _readInt(json['total_bales']),

      totalAmount: _readDouble(json['total_amount']),

      paymentStatus: json['payment_status'] as String,

      transactionStatus: json['transaction_status'] as String,

      invoiceNumber: json['invoice_number'] as String?,

      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  // ==================================================
  // NUMBER CONVERSION
  // ==================================================

  static int _readInt(dynamic value) {
    if (value is int) return value;

    if (value is num && value.isFinite && value == value.round()) {
      return value.toInt();
    }

    return int.parse(value.toString());
  }

  static double _readDouble(dynamic value) {
    final result = value is num
        ? value.toDouble()
        : double.parse(value.toString());

    if (!result.isFinite) {
      throw const FormatException('Invalid sales amount.');
    }

    return result;
  }
}
