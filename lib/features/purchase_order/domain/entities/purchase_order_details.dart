import 'purchase_order.dart';

class PurchaseOrderDetails {
  final PurchaseOrder order;
  final String createdBy;
  final bool hasReceivingHistory;
  final bool isComplete;
  final List<PurchaseOrderItemDetails> items;

  const PurchaseOrderDetails({
    required this.order,
    required this.createdBy,
    required this.hasReceivingHistory,
    required this.isComplete,
    required this.items,
  });
}

class PurchaseOrderItemDetails {
  final String id;
  final String productId;
  final String brand;
  final String matCode;
  final String description;
  final int? qtyOrdered;
  final int qtyReceived;

  const PurchaseOrderItemDetails({
    required this.id,
    required this.productId,
    required this.brand,
    required this.matCode,
    required this.description,
    required this.qtyOrdered,
    required this.qtyReceived,
  });
}
