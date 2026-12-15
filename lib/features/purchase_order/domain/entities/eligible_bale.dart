class EligibleBale {
  final String id;
  final String baleCode;
  final String status;
  final double? sellingPrice;

  const EligibleBale({
    required this.id,
    required this.baleCode,
    required this.status,
    this.sellingPrice,
  });
}
