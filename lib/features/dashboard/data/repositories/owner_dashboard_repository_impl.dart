import '../../domain/entities/owner_dashboard.dart';
import '../../domain/entities/owner_dashboard_query.dart';
import '../../domain/repositories/owner_dashboard_repository.dart';
import '../datasources/owner_dashboard_remote_datasource.dart';

class OwnerDashboardRepositoryImpl implements OwnerDashboardRepository {
  final OwnerDashboardRemoteDatasource _datasource;

  const OwnerDashboardRepositoryImpl(this._datasource);

  @override
  Future<OwnerDashboard> getDashboard(OwnerDashboardQuery query) {
    return _datasource.getDashboard(query);
  }
}