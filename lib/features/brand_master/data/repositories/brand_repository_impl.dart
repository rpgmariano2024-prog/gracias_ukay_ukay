import '../../domain/entities/brand.dart';
import '../../domain/repositories/brand_repository.dart';
import '../datasources/brand_remote_datasource.dart';

class BrandRepositoryImpl implements BrandRepository {
  final BrandRemoteDatasource datasource;

  const BrandRepositoryImpl(this.datasource);

  @override
  Future<List<Brand>> getBrandMasterList() {
    return datasource.getBrandMasterList();
  }

  @override
  Future<List<BrandOption>> getActiveBrands() {
    return datasource.getActiveBrands();
  }

  @override
  Future<Brand> createBrand({
    required String brandName,
    required String brandPrefix,
  }) {
    return datasource.createBrand(
      brandName: brandName,
      brandPrefix: brandPrefix,
    );
  }

  @override
  Future<Brand> updateBrand({
    required String brandId,
    required String brandName,
    required String brandPrefix,
    required bool isActive,
  }) {
    return datasource.updateBrand(
      brandId: brandId,
      brandName: brandName,
      brandPrefix: brandPrefix,
      isActive: isActive,
    );
  }
}
