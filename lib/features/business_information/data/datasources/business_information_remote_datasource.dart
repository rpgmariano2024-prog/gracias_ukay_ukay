import '../../../../core/config/api_client.dart';
import '../models/business_information_model.dart';

// ==================================================
// BUSINESS INFORMATION REMOTE DATASOURCE
// ==================================================

class BusinessInformationRemoteDatasource {
  const BusinessInformationRemoteDatasource();

  // ==================================================
  // GET BUSINESS INFORMATION
  // ==================================================

  Future<BusinessInformationModel> getBusinessInformation() async {
    final response = await ApiClient.dio.get(
      '/rest/v1/rpc/get_business_information',
    );

    return _parseResponse(response.data);
  }

  // ==================================================
  // UPDATE BUSINESS INFORMATION
  // ==================================================

  Future<BusinessInformationModel> updateBusinessInformation({
    required String businessName,
    required String businessAddress,
    String? contactNumber,
  }) async {
    final response = await ApiClient.dio.post(
      '/rest/v1/rpc/update_business_information',
      data: <String, dynamic>{
        'p_business_name': businessName,
        'p_business_address': businessAddress,
        'p_contact_number': contactNumber,
      },
    );

    return _parseResponse(response.data);
  }

  // ==================================================
  // RESPONSE MAPPING
  // ==================================================

  BusinessInformationModel _parseResponse(dynamic data) {
    if (data is! Map) {
      throw const FormatException('Invalid business information response.');
    }

    return BusinessInformationModel.fromJson(Map<String, dynamic>.from(data));
  }
}
