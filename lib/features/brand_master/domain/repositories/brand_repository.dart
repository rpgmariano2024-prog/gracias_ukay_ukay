import '../entities/brand.dart';

abstract class BrandRepository {
  Future<List<Brand>> getBrandMasterList();

  Future<List<BrandOption>> getActiveBrands();

  Future<Brand> createBrand({
    required String brandName,
    required String brandPrefix,
  });

  Future<Brand> updateBrand({
    required String brandId,
    required String brandName,
    required String brandPrefix,
    required bool isActive,
  });
}
