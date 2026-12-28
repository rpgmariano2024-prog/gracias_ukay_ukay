import '../../domain/entities/sold_item_report.dart';

class SoldItemReportModel extends SoldItemReport {
  const SoldItemReportModel({
    required super.dateFrom,
    required super.dateTo,
    required super.summary,
    required super.items,
  });

  factory SoldItemReportModel.fromJson(Map<String, dynamic> json) {
    if (json['success'] != true) {
      throw const FormatException('Invalid sold item report response.');
    }

    final rawSummary = _readObject(json['summary']);
    final rawItems = json['items'];

    if (rawItems is! List) {
      throw const FormatException('Invalid sold item report items.');
    }

    final summary = SoldItemReportSummary(
      totalTransactions: _readInt(rawSummary['total_transactions']),
      totalBales: _readInt(rawSummary['total_bales']),
      totalQuantity: _readInt(rawSummary['total_quantity']),
      totalSalesAmount: _readDouble(rawSummary['total_sales_amount']),
      soldBales: _readInt(rawSummary['sold_bales']),
      cancelledBales: _readInt(rawSummary['cancelled_bales']),
      totalCancelledAmount: _readDouble(rawSummary['total_cancelled_amount']),
    );

    final items = List<SoldItemReportItem>.unmodifiable(
      rawItems.map((item) => _readItem(_readObject(item))),
    );

    final totalQuantity = items.fold<int>(
      0,
      (total, item) => total + item.quantity,
    );

    final soldBales = items
        .where((item) => item.transactionType == 'SALE')
        .length;

    final cancelledBales = items
        .where((item) => item.transactionType == 'CANCELLED')
        .length;

    if (soldBales != summary.soldBales ||
        cancelledBales != summary.cancelledBales ||
        items.length != summary.totalBales ||
        totalQuantity != summary.totalQuantity ||
        items.map((item) => item.transactionId).toSet().length !=
            summary.totalTransactions) {
      throw const FormatException('Incomplete sold item report.');
    }

    return SoldItemReportModel(
      dateFrom: json['date_from'] as String,
      dateTo: json['date_to'] as String,
      summary: summary,
      items: items,
    );
  }

  static SoldItemReportItem _readItem(Map<String, dynamic> json) {
    final transactionType = json['transaction_type'];

    if (transactionType != 'SALE' && transactionType != 'CANCELLED') {
      throw const FormatException('Invalid transaction type.');
    }

    return SoldItemReportItem(
      id: json['id'] as String,
      transactionId: json['transaction_id'] as String,
      transactionNumber: json['transaction_number'] as String,
      transactionDate: json['transaction_date'] as String,
      dateReleased: json['date_released'] as String?,
      transactionType: transactionType as String,
      invoiceNumber: json['invoice_number'] as String?,
      brand: json['brand'] as String,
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
      throw const FormatException('Invalid sold item report object.');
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
      throw const FormatException('Invalid sold item count.');
    }

    return result;
  }

  static double _readDouble(dynamic value) {
    final result = value is num
        ? value.toDouble()
        : double.parse(value.toString());

    if (!result.isFinite || result < 0) {
      throw const FormatException('Invalid sold item amount.');
    }

    return result;
  }
}
