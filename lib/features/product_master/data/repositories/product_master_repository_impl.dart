import '../../domain/entities/product_bale.dart';
import '../../domain/entities/product_pricing_details.dart';
import '../../domain/entities/set_selling_price.dart';
import '../../domain/repositories/product_master_repository.dart';
import '../datasources/product_master_remote_datasource.dart';

class ProductMasterRepositoryImpl
    implements ProductMasterRepository {
  final ProductMasterRemoteDatasource _datasource;

  ProductMasterRepositoryImpl(this._datasource);

  @override
  Future<List<ProductBale>> getProductBales({
    required bool isOwner,
  }) {
    return _datasource.getProductBales(
      isOwner: isOwner,
    );
  }

  @override
  Future<ProductPricingDetails> getPricingDetails({
    required String purchaseOrderId,
  }) {
    return _datasource.getPricingDetails(
      purchaseOrderId: purchaseOrderId,
    );
  }

  @override
  Future<void> setSellingPrice(
    SetSellingPrice pricing,
  ) {
    return _datasource.setSellingPrice(pricing);
  }
}