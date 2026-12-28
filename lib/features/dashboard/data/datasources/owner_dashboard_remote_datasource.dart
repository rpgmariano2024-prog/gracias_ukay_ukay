import '../../../../core/config/api_client.dart';
import '../../domain/entities/owner_dashboard_query.dart';
import '../models/owner_dashboard_model.dart';

class OwnerDashboardRemoteDatasource {
  const OwnerDashboardRemoteDatasource();

  Future<OwnerDashboardModel> getDashboard(OwnerDashboardQuery query) async {
    final response = await ApiClient.dio.post(
      '/rest/v1/rpc/get_owner_dashboard',
      data: <String, dynamic>{
        'p_date_from': query.dateFromParam,
        'p_date_to': query.dateToParam,
      },
    );

    final data = response.data;

    if (data is! Map) {
      throw const FormatException('Invalid dashboard response.');
    }

    final dashboard = OwnerDashboardModel.fromJson(
      Map<String, dynamic>.from(data),
    );

    if (dashboard.dateFrom != query.dateFromParam ||
        dashboard.dateTo != query.dateToParam) {
      throw const FormatException('Unexpected dashboard date range.');
    }

    return dashboard;
  }
}
