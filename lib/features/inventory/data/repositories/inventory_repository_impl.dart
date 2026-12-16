import '../../domain/entities/inventory_bale.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../datasources/inventory_remote_datasource.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  final InventoryRemoteDatasource _remoteDatasource;

  InventoryRepositoryImpl(this._remoteDatasource);

  @override
  Future<List<InventoryBale>> getInventoryBales() async {
    return _remoteDatasource.getInventoryBales();
  }
}
