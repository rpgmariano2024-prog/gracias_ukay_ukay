import '../entities/product_bale.dart';
import '../entities/product_pricing_details.dart';
import '../entities/set_selling_price.dart';

abstract class ProductMasterRepository {
  Future<List<ProductBale>> getProductBales({required bool isOwner});

  Future<ProductPricingDetails> getPricingDetails({
    required String purchaseOrderId,
  });

  Future<void> setSellingPrice(SetSellingPrice pricing);
}
