class SalesRelease {
  final String deliveryMethod;
  final String receiverName;
  final DateTime dateReleased;
  final String releasedBy;
  final DateTime releasedAt;

  const SalesRelease({
    required this.deliveryMethod,
    required this.receiverName,
    required this.dateReleased,
    required this.releasedBy,
    required this.releasedAt,
  });
}
