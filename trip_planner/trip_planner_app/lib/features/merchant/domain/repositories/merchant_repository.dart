import '../models/business_model.dart';
import '../models/crowd_report_model.dart';
import '../models/enquiry_model.dart';

abstract class MerchantRepository {
  Future<List<BusinessModel>> getBusinesses({String? town, String? category});
  Future<BusinessModel?> getBusinessById(String id);
  Future<BusinessModel> registerBusiness({
    required String name,
    required BusinessCategory category,
    required String phone,
    required String operatingTown,
    String? address,
    String? description,
    String? baseRate,
  });
  Future<void> submitKycDocument({
    required String businessId,
    required String documentType,
    required String documentUrl,
  });
  Future<EnquiryModel> submitEnquiry({
    required String businessId,
    required DateTime tripDate,
    required int passengerCount,
    String? notes,
  });
  Future<List<EnquiryModel>> getMyEnquiries();
  Future<CrowdReportStatus> getAttractionCrowdStatus(String attractionId);
  Future<bool> submitCrowdReport({
    required String attractionId,
    required int waitTimeMinutes,
    required String crowdDensity,
    required double latitude,
    required double longitude,
  });
}
