import '../../domain/entities/set_selling_price.dart';

class SetSellingPriceModel {
  static Map<String, dynamic> toJson(
    SetSellingPrice pricing,
  ) {
    return {
      'p_bale_id': pricing.baleId,
      'p_selling_price': pricing.sellingPrice,
    };
  }
}