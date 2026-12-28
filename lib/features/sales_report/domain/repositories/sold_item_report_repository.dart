import '../entities/sales_report_query.dart';
import '../entities/sold_item_report.dart';

abstract class SoldItemReportRepository {
  Future<SoldItemReport> getSoldItemReport(SalesReportQuery query);
}
