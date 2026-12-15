class CreatePurchaseOrderItem {
  final String brand;
  final String matCode;
  final String description;
  final int qtyOrdered;

  const CreatePurchaseOrderItem({
    required this.brand,
    required this.matCode,
    required this.description,
    required this.qtyOrdered,
  });
}

class CreatePurchaseOrder {
  final String requestId;
  final String supplierName;
  final DateTime orderDate;
  final double totalPurchaseCost;
  final List<CreatePurchaseOrderItem> items;
  final String? remarks;

  const CreatePurchaseOrder({
    required this.requestId,
    required this.supplierName,
    required this.orderDate,
    required this.totalPurchaseCost,
    required this.items,
    this.remarks,
  });

  int get totalQtyOrdered {
    return items.fold(0, (total, item) => total + item.qtyOrdered);
  }
}
