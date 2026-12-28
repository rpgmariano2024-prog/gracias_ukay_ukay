import '../../../../core/config/api_client.dart';
import '../models/sales_invoice_model.dart';

class SalesInvoiceRemoteDatasource {
  const SalesInvoiceRemoteDatasource();

  Future<SalesInvoiceModel> getSalesInvoice({
    required String transactionId,
  }) async {
    final response = await ApiClient.dio.post(
      '/rest/v1/rpc/get_sales_invoice',
      data: <String, dynamic>{'p_transaction_id': transactionId},
    );

    final data = response.data;

    if (data is! Map) {
      throw const FormatException('Invalid sales invoice response.');
    }

    return SalesInvoiceModel.fromJson(Map<String, dynamic>.from(data));
  }
}
