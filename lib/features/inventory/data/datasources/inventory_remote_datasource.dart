import '../../../../core/config/api_client.dart';
import '../models/inventory_bale_model.dart';

class InventoryRemoteDatasource {
  final _dio = ApiClient.dio;

  Future<List<InventoryBaleModel>> getInventoryBales() async {
    final records = <InventoryBaleModel>[];

    const pageSize = 500;
    var offset = 0;

    while (true) {
      final response = await _dio.get(
        '/rest/v1/rpc/get_inventory_bales',
        queryParameters: {
          'order': 'bale_code.asc,id.asc',
          'limit': pageSize,
          'offset': offset,
        },
      );

      final page = response.data as List<dynamic>;

      if (page.isEmpty) {
        break;
      }

      for (final item in page) {
        records.add(
          InventoryBaleModel.fromJson(Map<String, dynamic>.from(item as Map)),
        );
      }

      offset += page.length;
    }

    return records;
  }
}
