import '../../domain/entities/sales_order_item.dart';
import '../../domain/entities/sales_payment.dart';
import '../../domain/entities/sales_transaction.dart';

class SalesTransactionModel extends SalesTransaction {
  const SalesTransactionModel({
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

  factory SalesTransactionModel.fromJson(Map<String, dynamic> json) {
    return SalesTransactionModel(
      id: json['id'] as String,
      transactionNumber: json['transaction_number'] as String,
      transactionDate: DateTime.parse(json['transaction_date'] as String),
      customerName: json['customer_name'] as String,
      contactNumber: json['contact_number'] as String?,
      createdByName: json['created_by_name'] as String,
      totalBales: (json['total_bales'] as num).toInt(),
      totalAmount: (json['total_amount'] as num).toDouble(),
      paymentStatus: json['payment_status'] as String,
      transactionStatus: json['transaction_status'] as String,
      invoiceNumber: json['invoice_number'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class SalesOrderItemModel extends SalesOrderItem {
  const SalesOrderItemModel({
    required super.baleId,
    required super.brand,
    required super.matCode,
    required super.baleCode,
    required super.description,
    required super.unitPrice,
  });

  factory SalesOrderItemModel.fromJson(Map<String, dynamic> json) {
    return SalesOrderItemModel(
      baleId: json['bale_id'] as String,
      brand: json['brand'] as String,
      matCode: json['mat_code'] as String,
      baleCode: json['bale_code'] as String,
      description: json['description'] as String,
      unitPrice: (json['unit_price'] as num).toDouble(),
    );
  }
}

class SalesPaymentModel extends SalesPayment {
  const SalesPaymentModel({
    required super.id,
    required super.invoiceNumber,
    required super.paymentMethod,
    required super.amountPaid,
    super.cashReceived,
    super.changeAmount,
    super.referenceNumber,
    required super.recordedBy,
    required super.recordedByName,
    required super.paidAt,
  });

  factory SalesPaymentModel.fromJson(Map<String, dynamic> json) {
    return SalesPaymentModel(
      id: json['id'] as String,
      invoiceNumber: json['invoice_number'] as String,
      paymentMethod: json['payment_method'] as String,
      amountPaid: (json['amount_paid'] as num).toDouble(),
      cashReceived: (json['cash_received'] as num?)?.toDouble(),
      changeAmount: (json['change_amount'] as num?)?.toDouble(),
      referenceNumber: json['reference_number'] as String?,
      recordedBy: json['recorded_by'] as String,
      recordedByName: json['recorded_by_name'] as String,
      paidAt: DateTime.parse(json['paid_at'] as String),
    );
  }
}

class SalesTransactionDetailsModel extends SalesTransactionDetails {
  const SalesTransactionDetailsModel({
    required super.transaction,
    required super.items,
    super.payment,
    required super.canRecordPayment,
    required super.canConfirmRelease,
  });

  factory SalesTransactionDetailsModel.fromJson(Map<String, dynamic> json) {
    if (json['success'] != true) {
      throw const FormatException('Unable to retrieve transaction details.');
    }

    final transactionJson = Map<String, dynamic>.from(
      json['transaction'] as Map,
    );

    final paymentJson = json['payment'];

    final payment = paymentJson == null
        ? null
        : SalesPaymentModel.fromJson(
            Map<String, dynamic>.from(paymentJson as Map),
          );

    transactionJson['total_bales'] = json['total_bales'];
    transactionJson['invoice_number'] = payment?.invoiceNumber;

    final items = (json['items'] as List<dynamic>)
        .map(
          (item) => SalesOrderItemModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList(growable: false);

    return SalesTransactionDetailsModel(
      transaction: SalesTransactionModel.fromJson(transactionJson),
      items: List<SalesOrderItem>.unmodifiable(items),
      payment: payment,
      canRecordPayment: json['can_record_payment'] as bool,
      canConfirmRelease: json['can_confirm_release'] as bool,
    );
  }
}

class SalesOperationResultModel extends SalesOperationResult {
  const SalesOperationResultModel({
    required super.transactionId,
    required super.transactionNumber,
    required super.totalBales,
    required super.totalAmount,
    required super.paymentStatus,
    required super.transactionStatus,
    super.invoiceNumber,
    super.transactionDate,
  });

  factory SalesOperationResultModel.fromJson(Map<String, dynamic> json) {
    if (json['success'] != true) {
      throw const FormatException('Sales operation was unsuccessful.');
    }

    return SalesOperationResultModel(
      transactionId: json['transaction_id'] as String,
      transactionNumber: json['transaction_number'] as String,
      totalBales: (json['total_bales'] as num).toInt(),
      totalAmount: (json['total_amount'] as num).toDouble(),
      paymentStatus: json['payment_status'] as String,
      transactionStatus: json['transaction_status'] as String,
      invoiceNumber: json['invoice_number'] as String?,
      transactionDate: json['transaction_date'] == null
          ? null
          : DateTime.parse(json['transaction_date'] as String),
    );
  }
}
