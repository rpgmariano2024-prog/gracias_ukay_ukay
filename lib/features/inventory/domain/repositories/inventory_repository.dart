import '../entities/inventory_bale.dart';

abstract class InventoryRepository {
  Future<List<InventoryBale>> getInventoryBales();
}
