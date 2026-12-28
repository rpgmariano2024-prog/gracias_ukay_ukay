import '../entities/business_information.dart';

// ==================================================
// BUSINESS INFORMATION REPOSITORY
// ==================================================

abstract class BusinessInformationRepository {
  Future<BusinessInformation> getBusinessInformation();

  Future<BusinessInformation> updateBusinessInformation({
    required String businessName,
    required String businessAddress,
    String? contactNumber,
  });
}
