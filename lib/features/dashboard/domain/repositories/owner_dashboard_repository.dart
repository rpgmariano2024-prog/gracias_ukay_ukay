import '../entities/owner_dashboard.dart';
import '../entities/owner_dashboard_query.dart';

abstract class OwnerDashboardRepository {
  Future<OwnerDashboard> getDashboard(OwnerDashboardQuery query);
}
