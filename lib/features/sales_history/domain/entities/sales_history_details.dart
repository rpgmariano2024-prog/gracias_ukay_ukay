import '../../../sales_transaction/domain/entities/sales_transaction.dart';

// ==================================================
// SALES HISTORY DETAILS
// ==================================================

class SalesHistoryDetails {
  final SalesTransaction transaction;
  final List<SalesHistoryItem> items;
  final SalesHistoryPayment? payment;
  final SalesHistoryRelease? release;
  final SalesHistoryCancellation? cancellation;
  final bool canViewPaymentDetails;

  const SalesHistoryDetails({
    required this.transaction,
    required this.items,
    this.payment,
    this.release,
    this.cancellation,
    required this.canViewPaymentDetails,
  });
}

// ==================================================
// SAVED BALE ITEM
// ==================================================

class SalesHistoryItem {
  final String id;
  final String baleId;
  final String brand;
  final String matCode;
  final String baleCode;
  final String description;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  const SalesHistoryItem({
    required this.id,
    required this.baleId,
    required this.brand,
    required this.matCode,
    required this.baleCode,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });
}

// ==================================================
// OWNER PAYMENT DETAILS
// ==================================================

class SalesHistoryPayment {
  final String id;
  final String? invoiceNumber;
  final String paymentMethod;
  final double amountPaid;
  final double? cashReceived;
  final double? changeAmount;
  final String? referenceNumber;
  final String? recordedByName;
  final DateTime? paidAt;

  const SalesHistoryPayment({
    required this.id,
    this.invoiceNumber,
    required this.paymentMethod,
    required this.amountPaid,
    this.cashReceived,
    this.changeAmount,
    this.referenceNumber,
    this.recordedByName,
    this.paidAt,
  });
}

// ==================================================
// RELEASE INFORMATION
// ==================================================

class SalesHistoryRelease {
  final String? deliveryMethod;
  final String? receiverName;
  final DateTime? dateReleased;
  final DateTime? releasedAt;
  final String? releasedByName;

  const SalesHistoryRelease({
    this.deliveryMethod,
    this.receiverName,
    this.dateReleased,
    this.releasedAt,
    this.releasedByName,
  });
}

// ==================================================
// OWNER CANCELLATION INFORMATION
// ==================================================

class SalesHistoryCancellation {
  final String? cancellationReason;
  final DateTime? cancelledAt;
  final String? cancelledByName;

  const SalesHistoryCancellation({
    this.cancellationReason,
    this.cancelledAt,
    this.cancelledByName,
  });
}
