import '../../domain/entities/business_information.dart';

// ==================================================
// BUSINESS INFORMATION MODEL
// ==================================================

class BusinessInformationModel extends BusinessInformation {
  const BusinessInformationModel({
    required super.businessName,
    super.businessAddress,
    super.contactNumber,
    required super.updatedAt,
    required super.isConfigured,
  });

  factory BusinessInformationModel.fromJson(Map<String, dynamic> json) {
    return BusinessInformationModel(
      businessName: json['business_name'] as String,
      businessAddress: json['business_address'] as String?,
      contactNumber: json['contact_number'] as String?,
      updatedAt: DateTime.parse(json['updated_at'] as String),
      isConfigured: json['is_configured'] as bool,
    );
  }
}
