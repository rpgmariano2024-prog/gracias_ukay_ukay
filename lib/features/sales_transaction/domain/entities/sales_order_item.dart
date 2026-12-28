class SalesOrderItem {
  final String baleId;
  final String brand;
  final String matCode;
  final String baleCode;
  final String description;
  final double unitPrice;

  const SalesOrderItem({
    required this.baleId,
    required this.brand,
    required this.matCode,
    required this.baleCode,
    required this.description,
    required this.unitPrice,
  });

  int get quantity => 1;

  double get subtotal => unitPrice * quantity;
}
