import '../../domain/entities/sales_invoice.dart';
import '../../domain/repositories/sales_invoice_repository.dart';
import '../datasources/sales_invoice_remote_datasource.dart';

class SalesInvoiceRepositoryImpl implements SalesInvoiceRepository {
  final SalesInvoiceRemoteDatasource _datasource;

  const SalesInvoiceRepositoryImpl(this._datasource);

  @override
  Future<SalesInvoice> getSalesInvoice({required String transactionId}) {
    return _datasource.getSalesInvoice(transactionId: transactionId);
  }
}
