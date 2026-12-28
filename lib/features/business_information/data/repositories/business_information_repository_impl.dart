import '../../domain/entities/business_information.dart';
import '../../domain/repositories/business_information_repository.dart';
import '../datasources/business_information_remote_datasource.dart';

// ==================================================
// BUSINESS INFORMATION REPOSITORY IMPLEMENTATION
// ==================================================

class BusinessInformationRepositoryImpl
    implements BusinessInformationRepository {
  final BusinessInformationRemoteDatasource datasource;

  const BusinessInformationRepositoryImpl(this.datasource);

  @override
  Future<BusinessInformation> getBusinessInformation() {
    return datasource.getBusinessInformation();
  }

  @override
  Future<BusinessInformation> updateBusinessInformation({
    required String businessName,
    required String businessAddress,
    String? contactNumber,
  }) {
    return datasource.updateBusinessInformation(
      businessName: businessName,
      businessAddress: businessAddress,
      contactNumber: contactNumber,
    );
  }
}
