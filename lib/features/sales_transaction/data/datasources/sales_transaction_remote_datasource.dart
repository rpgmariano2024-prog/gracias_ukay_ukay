import '../../../../core/config/api_client.dart';
import '../models/sales_bale_model.dart';
import '../models/sales_transaction_model.dart';

class SalesTransactionRemoteDatasource {
  const SalesTransactionRemoteDatasource();

  static const int _pageSize = 500;

  // Convert API response into a JSON object.

  Map<String, dynamic> _asJson(dynamic data) {
    if (data is! Map) {
      throw const FormatException('Invalid sales API response.');
    }

    return Map<String, dynamic>.from(data);
  }

  // Retrieve paginated records from Supabase.

  Future<List<T>> _getPaginatedRecords<T>({
    required String functionName,
    required String order,
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    final records = <T>[];
    var offset = 0;

    while (true) {
      final response = await ApiClient.dio.get(
        '/rest/v1/rpc/$functionName',
        queryParameters: {'order': order, 'limit': _pageSize, 'offset': offset},
      );

      final data = response.data;

      if (data is! List) {
        throw const FormatException('Invalid sales records response.');
      }

      if (data.isEmpty) {
        break;
      }

      records.addAll(data.map((item) => fromJson(_asJson(item))));

      offset += data.length;
    }

    return records;
  }

  // Execute a sales mutation RPC.

  Future<SalesOperationResultModel> _executeOperation({
    required String functionName,
    required Map<String, dynamic> parameters,
  }) async {
    final response = await ApiClient.dio.post(
      '/rest/v1/rpc/$functionName',
      data: parameters,
    );

    return SalesOperationResultModel.fromJson(_asJson(response.data));
  }

  // 1. Available sales bales

  Future<List<SalesBaleModel>> getAvailableSalesBales() {
    return _getPaginatedRecords<SalesBaleModel>(
      functionName: 'get_available_sales_bales',
      order: 'bale_code.asc,id.asc',
      fromJson: SalesBaleModel.fromJson,
    );
  }

  // 2. Create unpaid sales order

  Future<SalesOperationResultModel> createSalesOrder({
    required String requestId,
    required String customerName,
    String? contactNumber,
    required List<String> baleIds,
  }) {
    return _executeOperation(
      functionName: 'create_sales_order',
      parameters: {
        'p_request_id': requestId,
        'p_customer_name': customerName,
        'p_contact_number': contactNumber,
        'p_bale_ids': baleIds,
      },
    );
  }

  // 3. Create combined paid sales order

  Future<SalesOperationResultModel> createPaidSalesOrder({
    required String orderRequestId,
    required String paymentRequestId,
    required String customerName,
    String? contactNumber,
    required List<String> baleIds,
    required String paymentMethod,
    double? cashReceived,
    String? referenceNumber,
  }) {
    return _executeOperation(
      functionName: 'create_paid_sales_order',
      parameters: {
        'p_order_request_id': orderRequestId,
        'p_payment_request_id': paymentRequestId,
        'p_customer_name': customerName,
        'p_contact_number': contactNumber,
        'p_bale_ids': baleIds,
        'p_payment_method': paymentMethod,
        'p_cash_received': cashReceived,
        'p_reference_number': referenceNumber,
      },
    );
  }

  // 4. Retrieve resumable transactions

  Future<List<SalesTransactionModel>> getResumableSalesTransactions() {
    return _getPaginatedRecords<SalesTransactionModel>(
      functionName: 'get_resumable_sales_transactions',
      order: 'created_at.desc,id.desc',
      fromJson: SalesTransactionModel.fromJson,
    );
  }

  // 5. Retrieve complete transaction details

  Future<SalesTransactionDetailsModel> getResumableSalesTransactionDetails({
    required String transactionId,
  }) async {
    final response = await ApiClient.dio.post(
      '/rest/v1/rpc/get_resumable_sales_transaction_details',
      data: {'p_transaction_id': transactionId},
    );

    return SalesTransactionDetailsModel.fromJson(_asJson(response.data));
  }

  // 6. Record payment

  Future<SalesOperationResultModel> recordSalesPayment({
    required String requestId,
    required String transactionId,
    required String paymentMethod,
    double? cashReceived,
    String? referenceNumber,
  }) {
    return _executeOperation(
      functionName: 'record_sales_payment',
      parameters: {
        'p_request_id': requestId,
        'p_transaction_id': transactionId,
        'p_payment_method': paymentMethod,
        'p_cash_received': cashReceived,
        'p_reference_number': referenceNumber,
      },
    );
  }

  // 7. Confirm release

  Future<SalesOperationResultModel> confirmSalesRelease({
    required String requestId,
    required String transactionId,
    required String deliveryMethod,
    required String receiverName,
    required DateTime dateReleased,
  }) {
    final year = dateReleased.year.toString().padLeft(4, '0');
    final month = dateReleased.month.toString().padLeft(2, '0');
    final day = dateReleased.day.toString().padLeft(2, '0');

    return _executeOperation(
      functionName: 'confirm_sales_release',
      parameters: {
        'p_request_id': requestId,
        'p_transaction_id': transactionId,
        'p_delivery_method': deliveryMethod,
        'p_receiver_name': receiverName,
        'p_date_released': '$year-$month-$day',
      },
    );
  }

  // 8. Cancel sales order

  Future<SalesOperationResultModel> cancelSalesOrder({
    required String requestId,
    required String transactionId,
    String? cancellationReason,
  }) {
    return _executeOperation(
      functionName: 'cancel_sales_order',
      parameters: {
        'p_request_id': requestId,
        'p_transaction_id': transactionId,
        'p_cancellation_reason': cancellationReason,
      },
    );
  }
}
