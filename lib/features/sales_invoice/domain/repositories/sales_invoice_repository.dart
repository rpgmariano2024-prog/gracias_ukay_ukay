import '../entities/sales_invoice.dart';

abstract class SalesInvoiceRepository {
  Future<SalesInvoice> getSalesInvoice({required String transactionId});
}
