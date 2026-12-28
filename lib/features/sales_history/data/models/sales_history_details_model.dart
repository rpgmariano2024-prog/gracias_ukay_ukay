import '../../domain/entities/sales_history_details.dart';
import 'sales_history_transaction_model.dart';

// ==================================================
// SALES HISTORY DETAILS MODEL
// ==================================================

class SalesHistoryDetailsModel extends SalesHistoryDetails {
  const SalesHistoryDetailsModel({
    required super.transaction,
    required super.items,
    super.payment,
    super.release,
    super.cancellation,
    required super.canViewPaymentDetails,
  });

  factory SalesHistoryDetailsModel.fromJson(Map<String, dynamic> json) {
    if (json['success'] != true) {
      throw const FormatException('Invalid sales history details response.');
    }

    final canViewPayment = json['can_view_payment_details'] == true;
    final rawItems = json['items'];

    if (rawItems is! List) {
      throw const FormatException('Invalid sales history items.');
    }

    return SalesHistoryDetailsModel(
      transaction: SalesHistoryTransactionModel.fromJson(
        _readObject(json['transaction']),
      ),
      items: List<SalesHistoryItem>.unmodifiable(
        rawItems.map((item) => _readItem(_readObject(item))),
      ),
      payment: canViewPayment && json['payment'] != null
          ? _readPayment(_readObject(json['payment']))
          : null,
      release: json['release'] != null
          ? _readRelease(_readObject(json['release']))
          : null,
      cancellation: canViewPayment && json['cancellation'] != null
          ? _readCancellation(_readObject(json['cancellation']))
          : null,
      canViewPaymentDetails: canViewPayment,
    );
  }

  // ==================================================
  // ITEM MAPPING
  // ==================================================

  static SalesHistoryItem _readItem(Map<String, dynamic> json) {
    return SalesHistoryItem(
      id: json['id'] as String,
      baleId: json['bale_id'] as String,
      brand: json['brand'] as String,
      matCode: json['mat_code'] as String,
      baleCode: json['bale_code'] as String,
      description: json['description'] as String,
      quantity: _readInt(json['quantity']),
      unitPrice: _readDouble(json['unit_price']),
      subtotal: _readDouble(json['subtotal']),
    );
  }

  // ==================================================
  // PAYMENT MAPPING
  // ==================================================

  static SalesHistoryPayment _readPayment(Map<String, dynamic> json) {
    return SalesHistoryPayment(
      id: json['id'] as String,
      invoiceNumber: json['invoice_number'] as String?,
      paymentMethod: json['payment_method'] as String,
      amountPaid: _readDouble(json['amount_paid']),
      cashReceived: _readNullableDouble(json['cash_received']),
      changeAmount: _readNullableDouble(json['change_amount']),
      referenceNumber: json['reference_number'] as String?,
      recordedByName: json['recorded_by_name'] as String?,
      paidAt: _readNullableDate(json['paid_at']),
    );
  }

  // ==================================================
  // RELEASE MAPPING
  // ==================================================

  static SalesHistoryRelease _readRelease(Map<String, dynamic> json) {
    return SalesHistoryRelease(
      deliveryMethod: json['delivery_method'] as String?,
      receiverName: json['receiver_name'] as String?,
      dateReleased: _readNullableDate(json['date_released']),
      releasedAt: _readNullableDate(json['released_at']),
      releasedByName: json['released_by_name'] as String?,
    );
  }

  // ==================================================
  // CANCELLATION MAPPING
  // ==================================================

  static SalesHistoryCancellation _readCancellation(Map<String, dynamic> json) {
    return SalesHistoryCancellation(
      cancellationReason: json['cancellation_reason'] as String?,
      cancelledAt: _readNullableDate(json['cancelled_at']),
      cancelledByName: json['cancelled_by_name'] as String?,
    );
  }

  // ==================================================
  // JSON VALUE HELPERS
  // ==================================================

  static Map<String, dynamic> _readObject(dynamic value) {
    if (value is! Map) {
      throw const FormatException('Invalid sales history object.');
    }

    return Map<String, dynamic>.from(value);
  }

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
      throw const FormatException('Invalid sales history amount.');
    }

    return result;
  }

  static double? _readNullableDouble(dynamic value) {
    return value == null ? null : _readDouble(value);
  }

  static DateTime? _readNullableDate(dynamic value) {
    return value == null ? null : DateTime.parse(value as String);
  }
}
