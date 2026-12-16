import 'product_bale.dart';

class ProductPricingDetails {
  final String purchaseOrderId;
  final String poNumber;
  final String supplierName;
  final DateTime orderDate;
  final double totalPurchaseCost;
  final List<ProductBale> bales;

  const ProductPricingDetails({
    required this.purchaseOrderId,
    required this.poNumber,
    required this.supplierName,
    required this.orderDate,
    required this.totalPurchaseCost,
    required this.bales,
  });

  List<ProductBale> get activeBales =>
      bales.where((bale) => bale.status != 'VOIDED').toList();

  int get totalReceived => activeBales.length;

  int get totalPriced => activeBales.where((bale) => bale.isPriced).length;

  int get totalUnpriced => totalReceived - totalPriced;

  double get totalSellingValue => activeBales.fold<double>(
    0,
    (total, bale) => total + (bale.sellingPrice ?? 0),
  );
}
