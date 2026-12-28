import '../../../../core/config/api_client.dart';

import '../../domain/entities/sales_report_query.dart';
import '../models/sales_report_model.dart';

class SalesReportRemoteDatasource {
  const SalesReportRemoteDatasource();

  Future<SalesReportModel> getSalesReport(SalesReportQuery query) async {
    final response = await ApiClient.dio.post(
      '/rest/v1/rpc/get_owner_sales_report',
      data: <String, dynamic>{
        'p_date_from': query.dateFromParam,
        'p_date_to': query.dateToParam,
      },
    );

    final data = response.data;

    if (data is! Map) {
      throw const FormatException('Invalid sales report response.');
    }

    final report = SalesReportModel.fromJson(Map<String, dynamic>.from(data));

    if (report.dateFrom != query.dateFromParam ||
        report.dateTo != query.dateToParam) {
      throw const FormatException('Unexpected sales report date range.');
    }

    return report;
  }
}
