import '../../../../core/config/api_client.dart';
import '../models/brand_model.dart';

class BrandRemoteDatasource {
  const BrandRemoteDatasource();

  Future<List<BrandModel>> getBrandMasterList() async {
    final response = await ApiClient.dio.get(
      '/rest/v1/rpc/get_brand_master_list',
    );

    return List<BrandModel>.unmodifiable(
      _parseList(response.data).map(BrandModel.fromJson),
    );
  }

  Future<List<BrandOptionModel>> getActiveBrands() async {
    final response = await ApiClient.dio.get('/rest/v1/rpc/get_active_brands');

    return List<BrandOptionModel>.unmodifiable(
      _parseList(response.data).map(BrandOptionModel.fromJson),
    );
  }

  Future<BrandModel> createBrand({
    required String brandName,
    required String brandPrefix,
  }) async {
    final response = await ApiClient.dio.post(
      '/rest/v1/rpc/create_brand',
      data: <String, dynamic>{
        'p_brand_name': brandName,
        'p_brand_prefix': brandPrefix,
      },
    );

    return BrandModel.fromJson(_parseObject(response.data));
  }

  Future<BrandModel> updateBrand({
    required String brandId,
    required String brandName,
    required String brandPrefix,
    required bool isActive,
  }) async {
    final response = await ApiClient.dio.post(
      '/rest/v1/rpc/update_brand',
      data: <String, dynamic>{
        'p_brand_id': brandId,
        'p_brand_name': brandName,
        'p_brand_prefix': brandPrefix,
        'p_is_active': isActive,
      },
    );

    return BrandModel.fromJson(_parseObject(response.data));
  }

  List<Map<String, dynamic>> _parseList(dynamic data) {
    if (data is! List) {
      throw const FormatException('Invalid brand list response.');
    }

    return data.map(_parseObject).toList(growable: false);
  }

  Map<String, dynamic> _parseObject(dynamic data) {
    if (data is! Map) {
      throw const FormatException('Invalid brand response.');
    }

    return Map<String, dynamic>.from(data);
  }
}
