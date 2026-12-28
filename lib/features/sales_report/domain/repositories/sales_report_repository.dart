import '../entities/sales_report.dart';
import '../entities/sales_report_query.dart';

abstract class SalesReportRepository {
  Future<SalesReport> getSalesReport(SalesReportQuery query);
}
