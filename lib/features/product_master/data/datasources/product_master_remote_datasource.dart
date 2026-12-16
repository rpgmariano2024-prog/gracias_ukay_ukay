import '../../../../core/config/api_client.dart';
import '../../domain/entities/product_bale.dart';
import '../../domain/entities/product_pricing_details.dart';
import '../../domain/entities/set_selling_price.dart';
import '../models/product_bale_model.dart';
import '../models/product_pricing_details_model.dart';
import '../models/set_selling_price_model.dart';

class ProductMasterRemoteDatasource {
  final _dio = ApiClient.dio;

  Future<List<Map<String, dynamic>>> _loadBales({
    required bool isOwner,
    String? purchaseOrderId,
  }) async {
    final records = <Map<String, dynamic>>[];
    const pageSize = 500;
    var offset = 0;

    while (true) {
      final query = <String, dynamic>{
        'order': 'bale_code.asc,id.asc',
        'limit': pageSize,
        'offset': offset,
      };

      if (!isOwner) {
        query['status'] = 'in.(AVAILABLE,FOR RELEASE)';
        query['selling_price'] = 'not.is.null';
      }

      if (purchaseOrderId != null) {
        query['purchase_order_id'] = 'eq.$purchaseOrderId';
      }

      final response = await _dio.get(
        '/rest/v1/rpc/get_product_master_bales',
        queryParameters: query,
      );

      final page = response.data as List<dynamic>;

      if (page.isEmpty) {
        break;
      }

      for (final item in page) {
        records.add(Map<String, dynamic>.from(item as Map));
      }

      offset += page.length;
    }

    return records;
  }

  Future<List<ProductBale>> getProductBales({required bool isOwner}) async {
    final records = await _loadBales(isOwner: isOwner);

    return records.map(ProductBaleModel.fromJson).toList();
  }

  Future<ProductPricingDetails> getPricingDetails({
    required String purchaseOrderId,
  }) async {
    final response = await _dio.get(
      '/rest/v1/purchase_orders',
      queryParameters: {
        'select':
            'id,po_number,supplier_name,order_date,'
            'purchase_order_costs(total_purchase_cost)',
        'id': 'eq.$purchaseOrderId',
        'limit': 1,
      },
    );

    final records = response.data as List<dynamic>;

    if (records.isEmpty) {
      throw const FormatException('Purchase order not found.');
    }

    final order = Map<String, dynamic>.from(records.first as Map);

    final cost = order['purchase_order_costs'];

    if (cost is! Map) {
      throw const FormatException('Purchase cost is unavailable.');
    }

    final bales = await _loadBales(
      isOwner: true,
      purchaseOrderId: purchaseOrderId,
    );

    return ProductPricingDetailsModel.fromJson({
      'purchase_order_id': order['id'],
      'po_number': order['po_number'],
      'supplier_name': order['supplier_name'],
      'order_date': order['order_date'],
      'total_purchase_cost': cost['total_purchase_cost'],
      'bales': bales,
    });
  }

  Future<void> setSellingPrice(SetSellingPrice pricing) async {
    final response = await _dio.post(
      '/rest/v1/rpc/set_bale_selling_price',
      data: SetSellingPriceModel.toJson(pricing),
    );

    final result = response.data;

    if (result is! Map ||
        result['success'] != true ||
        result['bale_id'] != pricing.baleId ||
        result['status'] != 'AVAILABLE') {
      throw const FormatException('Invalid selling price response.');
    }
  }
}
