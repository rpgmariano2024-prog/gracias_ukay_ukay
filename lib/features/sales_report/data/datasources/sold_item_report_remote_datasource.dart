import '../../../../core/config/api_client.dart';
import '../../domain/entities/sales_report_query.dart';
import '../models/sold_item_report_model.dart';

class SoldItemReportRemoteDatasource {
  const SoldItemReportRemoteDatasource();

  Future<SoldItemReportModel> getSoldItemReport(SalesReportQuery query) async {
    final response = await ApiClient.dio.post(
      '/rest/v1/rpc/get_owner_sold_item_report',
      data: <String, dynamic>{
        'p_date_from': query.dateFromParam,
        'p_date_to': query.dateToParam,
      },
    );

    final data = response.data;

    if (data is! Map) {
      throw const FormatException('Invalid sold item report response.');
    }

    final report = SoldItemReportModel.fromJson(
      Map<String, dynamic>.from(data),
    );

    if (report.dateFrom != query.dateFromParam ||
        report.dateTo != query.dateToParam) {
      throw const FormatException('Unexpected sold item report date range.');
    }

    return report;
  }
}

