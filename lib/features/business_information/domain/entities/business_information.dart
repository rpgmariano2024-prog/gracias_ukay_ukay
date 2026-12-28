// ==================================================
// BUSINESS INFORMATION
// ==================================================

class BusinessInformation {
  final String businessName;
  final String? businessAddress;
  final String? contactNumber;
  final DateTime updatedAt;
  final bool isConfigured;

  const BusinessInformation({
    required this.businessName,
    this.businessAddress,
    this.contactNumber,
    required this.updatedAt,
    required this.isConfigured,
  });
}
