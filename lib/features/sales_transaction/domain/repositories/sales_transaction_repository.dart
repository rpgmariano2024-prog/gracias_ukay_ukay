import '../entities/sales_bale.dart';
import '../entities/sales_transaction.dart';

abstract class SalesTransactionRepository {
  Future<List<SalesBale>> getAvailableSalesBales();

  Future<SalesOperationResult> createSalesOrder({
    required String requestId,
    required String customerName,
    String? contactNumber,
    required List<String> baleIds,
  });

  Future<SalesOperationResult> createPaidSalesOrder({
    required String orderRequestId,
    required String paymentRequestId,
    required String customerName,
    String? contactNumber,
    required List<String> baleIds,
    required String paymentMethod,
    double? cashReceived,
    String? referenceNumber,
  });

  Future<List<SalesTransaction>> getResumableSalesTransactions();

  Future<SalesTransactionDetails> getResumableSalesTransactionDetails({
    required String transactionId,
  });

  Future<SalesOperationResult> recordSalesPayment({
    required String requestId,
    required String transactionId,
    required String paymentMethod,
    double? cashReceived,
    String? referenceNumber,
  });

  Future<SalesOperationResult> confirmSalesRelease({
    required String requestId,
    required String transactionId,
    required String deliveryMethod,
    required String receiverName,
    required DateTime dateReleased,
  });

  Future<SalesOperationResult> cancelSalesOrder({
    required String requestId,
    required String transactionId,
    String? cancellationReason,
  });
}
