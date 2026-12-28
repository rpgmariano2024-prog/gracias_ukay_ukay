import '../../domain/entities/sales_report_query.dart';
import '../../domain/entities/sold_item_report.dart';
import '../../domain/repositories/sold_item_report_repository.dart';

import '../datasources/sold_item_report_remote_datasource.dart';

class SoldItemReportRepositoryImpl implements SoldItemReportRepository {
  final SoldItemReportRemoteDatasource _datasource;

  const SoldItemReportRepositoryImpl(this._datasource);

  @override
  Future<SoldItemReport> getSoldItemReport(SalesReportQuery query) {
    return _datasource.getSoldItemReport(query);
  }
}
