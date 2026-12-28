import '../../domain/entities/sales_invoice.dart';

class SalesInvoiceModel extends SalesInvoice {
  const SalesInvoiceModel({
    required super.businessName,
    required super.businessAddress,
    super.businessContactNumber,
    required super.transactionId,
    required super.transactionNumber,
    required super.invoiceNumber,
    required super.invoiceDate,
    required super.customerName,
    super.customerContactNumber,
    required super.staffName,
    required super.totalBales,
    required super.totalAmount,
    required super.paymentMethod,
    required super.amountPaid,
    super.cashReceived,
    super.changeAmount,
    required super.paymentStatus,
    required super.transactionStatus,
    required super.items,
  });

  factory SalesInvoiceModel.fromJson(Map<String, dynamic> json) {
    if (json['success'] != true) {
      throw const FormatException('Invalid sales invoice response.');
    }

    final business = _readObject(json['business']);
    final invoice = _readObject(json['invoice']);
    final rawItems = json['items'];

    if (rawItems is! List || rawItems.isEmpty) {
      throw const FormatException('Invalid sales invoice items.');
    }

    return SalesInvoiceModel(
      businessName: business['business_name'] as String,
      businessAddress: business['business_address'] as String,
      businessContactNumber: business['contact_number'] as String?,
      transactionId: invoice['transaction_id'] as String,
      transactionNumber: invoice['transaction_number'] as String,
      invoiceNumber: invoice['invoice_number'] as String,
      invoiceDate: invoice['invoice_date'] as String,
      customerName: invoice['customer_name'] as String,
      customerContactNumber: invoice['contact_number'] as String?,
      staffName: invoice['staff_name'] as String,
      totalBales: _readInt(invoice['total_bales']),
      totalAmount: _readDouble(invoice['total_amount']),
      paymentMethod: invoice['payment_method'] as String,
      amountPaid: _readDouble(invoice['amount_paid']),
      cashReceived: _readNullableDouble(invoice['cash_received']),
      changeAmount: _readNullableDouble(invoice['change_amount']),
      paymentStatus: invoice['payment_status'] as String,
      transactionStatus: invoice['transaction_status'] as String,
      items: List<SalesInvoiceItem>.unmodifiable(
        rawItems.map((item) => _readItem(_readObject(item))),
      ),
    );
  }

  static SalesInvoiceItem _readItem(Map<String, dynamic> json) {
    return SalesInvoiceItem(
      matCode: json['mat_code'] as String,
      baleCode: json['bale_code'] as String,
      description: json['description'] as String,
      quantity: _readInt(json['quantity']),
      unitPrice: _readDouble(json['unit_price']),
      subtotal: _readDouble(json['subtotal']),
    );
  }

  static Map<String, dynamic> _readObject(dynamic value) {
    if (value is! Map) {
      throw const FormatException('Invalid sales invoice object.');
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
      throw const FormatException('Invalid invoice amount.');
    }

    return result;
  }

  static double? _readNullableDouble(dynamic value) {
    return value == null ? null : _readDouble(value);
  }
}
