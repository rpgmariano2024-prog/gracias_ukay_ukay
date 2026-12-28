import '../../domain/entities/sales_report.dart';
import '../../domain/entities/sales_report_query.dart';
import '../../domain/repositories/sales_report_repository.dart';

import '../datasources/sales_report_remote_datasource.dart';

class SalesReportRepositoryImpl implements SalesReportRepository {
  final SalesReportRemoteDatasource _datasource;

  const SalesReportRepositoryImpl(this._datasource);

  @override
  Future<SalesReport> getSalesReport(SalesReportQuery query) {
    return _datasource.getSalesReport(query);
  }
}
