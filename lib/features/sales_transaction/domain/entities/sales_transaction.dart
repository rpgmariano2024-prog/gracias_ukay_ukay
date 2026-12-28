import 'sales_order_item.dart';
import 'sales_payment.dart';
import 'sales_release.dart';

class SalesTransaction {
  final String id;
  final String transactionNumber;
  final DateTime transactionDate;
  final String customerName;
  final String? contactNumber;
  final String createdByName;
  final int totalBales;
  final double totalAmount;
  final String paymentStatus;
  final String transactionStatus;
  final String? invoiceNumber;
  final DateTime createdAt;

  const SalesTransaction({
    required this.id,
    required this.transactionNumber,
    required this.transactionDate,
    required this.customerName,
    this.contactNumber,
    required this.createdByName,
    required this.totalBales,
    required this.totalAmount,
    required this.paymentStatus,
    required this.transactionStatus,
    this.invoiceNumber,
    required this.createdAt,
  });

  bool get isUnpaid => transactionStatus == 'UNPAID';

  bool get isPaid => paymentStatus == 'PAID';

  bool get isForRelease => transactionStatus == 'FOR RELEASE';

  bool get isReleased => transactionStatus == 'RELEASED';

  bool get isCancelled => transactionStatus == 'CANCELLED';

  bool get isResumable => isUnpaid || isForRelease;
}

class SalesTransactionDetails {
  final SalesTransaction transaction;
  final List<SalesOrderItem> items;
  final SalesPayment? payment;
  final SalesRelease? release;
  final bool canRecordPayment;
  final bool canConfirmRelease;

  const SalesTransactionDetails({
    required this.transaction,
    required this.items,
    this.payment,
    this.release,
    required this.canRecordPayment,
    required this.canConfirmRelease,
  });
}

class SalesOperationResult {
  final String transactionId;
  final String transactionNumber;
  final int totalBales;
  final double totalAmount;
  final String paymentStatus;
  final String transactionStatus;
  final String? invoiceNumber;
  final DateTime? transactionDate;

  const SalesOperationResult({
    required this.transactionId,
    required this.transactionNumber,
    required this.totalBales,
    required this.totalAmount,
    required this.paymentStatus,
    required this.transactionStatus,
    this.invoiceNumber,
    this.transactionDate,
  });
}
