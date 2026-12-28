import '../../domain/entities/sales_bale.dart';
import '../../domain/entities/sales_transaction.dart';
import '../../domain/repositories/sales_transaction_repository.dart';
import '../datasources/sales_transaction_remote_datasource.dart';

class SalesTransactionRepositoryImpl implements SalesTransactionRepository {
  final SalesTransactionRemoteDatasource _remoteDatasource;

  const SalesTransactionRepositoryImpl(this._remoteDatasource);

  @override
  Future<List<SalesBale>> getAvailableSalesBales() {
    return _remoteDatasource.getAvailableSalesBales();
  }

  @override
  Future<SalesOperationResult> createSalesOrder({
    required String requestId,
    required String customerName,
    String? contactNumber,
    required List<String> baleIds,
  }) {
    return _remoteDatasource.createSalesOrder(
      requestId: requestId,
      customerName: customerName,
      contactNumber: contactNumber,
      baleIds: baleIds,
    );
  }

  @override
  Future<SalesOperationResult> createPaidSalesOrder({
    required String orderRequestId,
    required String paymentRequestId,
    required String customerName,
    String? contactNumber,
    required List<String> baleIds,
    required String paymentMethod,
    double? cashReceived,
    String? referenceNumber,
  }) {
    return _remoteDatasource.createPaidSalesOrder(
      orderRequestId: orderRequestId,
      paymentRequestId: paymentRequestId,
      customerName: customerName,
      contactNumber: contactNumber,
      baleIds: baleIds,
      paymentMethod: paymentMethod,
      cashReceived: cashReceived,
      referenceNumber: referenceNumber,
    );
  }

  @override
  Future<List<SalesTransaction>> getResumableSalesTransactions() {
    return _remoteDatasource.getResumableSalesTransactions();
  }

  @override
  Future<SalesTransactionDetails> getResumableSalesTransactionDetails({
    required String transactionId,
  }) {
    return _remoteDatasource.getResumableSalesTransactionDetails(
      transactionId: transactionId,
    );
  }

  @override
  Future<SalesOperationResult> recordSalesPayment({
    required String requestId,
    required String transactionId,
    required String paymentMethod,
    double? cashReceived,
    String? referenceNumber,
  }) {
    return _remoteDatasource.recordSalesPayment(
      requestId: requestId,
      transactionId: transactionId,
      paymentMethod: paymentMethod,
      cashReceived: cashReceived,
      referenceNumber: referenceNumber,
    );
  }

  @override
  Future<SalesOperationResult> confirmSalesRelease({
    required String requestId,
    required String transactionId,
    required String deliveryMethod,
    required String receiverName,
    required DateTime dateReleased,
  }) {
    return _remoteDatasource.confirmSalesRelease(
      requestId: requestId,
      transactionId: transactionId,
      deliveryMethod: deliveryMethod,
      receiverName: receiverName,
      dateReleased: dateReleased,
    );
  }

  @override
  Future<SalesOperationResult> cancelSalesOrder({
    required String requestId,
    required String transactionId,
    String? cancellationReason,
  }) {
    return _remoteDatasource.cancelSalesOrder(
      requestId: requestId,
      transactionId: transactionId,
      cancellationReason: cancellationReason,
    );
  }
}
