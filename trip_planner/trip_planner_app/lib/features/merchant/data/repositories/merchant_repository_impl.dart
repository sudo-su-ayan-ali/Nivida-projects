import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/networking/supabase_client.dart';
import '../../domain/models/business_model.dart';
import '../../domain/models/crowd_report_model.dart';
import '../../domain/models/enquiry_model.dart';
import '../../domain/repositories/merchant_repository.dart';

class MerchantRepositoryImpl implements MerchantRepository {
  final SupabaseClient? _client;
  final List<BusinessModel> _registeredBusinesses = [];
  final List<EnquiryModel> _userEnquiries = [];

  MerchantRepositoryImpl([this._client]);

  static final List<BusinessModel> _pilotBusinesses = [
    const BusinessModel(
      id: 'biz-mount-abu-taxi',
      ownerId: 'pilot-owner-taxi',
      destinationId: 'mount-abu',
      name: 'Mount Abu Hill Taxi Drivers Union',
      category: BusinessCategory.taxi,
      phone: '+91 94140 12345',
      operatingTown: 'mount_abu',
      description:
          'Official Mount Abu taxi association. Licensed commercial mountain drivers for Abu Road ghat pickup, Dilwara, Guru Shikhar, and cross-state Ambaji drop.',
      address: 'Near Old Bus Stand, Nakki Lake Road, Mount Abu, Rajasthan 307501',
      isVerified: true,
      kycStatus: KycStatus.verified,
      kycDocumentType: 'Commercial Taxi Permit & Driver Badge',
      pricingDetails: {
        'base_rate': 1800,
        'unit': 'per day sightseeing',
        'ghat_transfer': 1200,
      },
      rating: 4.8,
      reviewCount: 142,
    ),
    const BusinessModel(
      id: 'biz-ambaji-dharamshala',
      ownerId: 'pilot-owner-hotel',
      destinationId: 'ambaji',
      name: 'Ambaji Shakti Yatri Bhavan & Dharamshala',
      category: BusinessCategory.hotel,
      phone: '+91 98250 67890',
      operatingTown: 'ambaji',
      description:
          'Peaceful pilgrim stay located 200m from Ambaji Temple Gate 1. Senior citizen ground-floor rooms, hot water, and wheelchair assistance.',
      address: 'Opposite Ambaji Temple Gate No. 1, Ambaji, Banaskantha, Gujarat 385110',
      isVerified: true,
      kycStatus: KycStatus.verified,
      kycDocumentType: 'Trust Registration & Municipal Trade License',
      pricingDetails: {
        'base_rate': 650,
        'unit': 'per night (Double Bed AC)',
        'check_in': '11:00 AM',
      },
      rating: 4.7,
      reviewCount: 98,
    ),
    const BusinessModel(
      id: 'biz-dilwara-guides',
      ownerId: 'pilot-owner-guide',
      destinationId: 'mount-abu',
      name: 'Dilwara Heritage Certified Tour Guides',
      category: BusinessCategory.guide,
      phone: '+91 94145 78901',
      operatingTown: 'mount_abu',
      description:
          'Authorized RTDC / Department of Tourism heritage guides explaining 11th-century Dilwara marble carvings, history, and spiritual symbolism in Hindi, English, and Gujarati.',
      address: 'Dilwara Temple Entrance Booth, Mount Abu, Rajasthan',
      isVerified: true,
      kycStatus: KycStatus.verified,
      kycDocumentType: 'RTDC Official Guide ID Card',
      pricingDetails: {
        'base_rate': 400,
        'unit': 'per 2-hour temple guided tour',
      },
      rating: 4.9,
      reviewCount: 84,
    ),
    const BusinessModel(
      id: 'biz-arbuda-satvik',
      ownerId: 'pilot-owner-restaurant',
      destinationId: 'mount-abu',
      name: 'Arbuda Pure Satvik & Jain Bhojanalaya',
      category: BusinessCategory.restaurant,
      phone: '+91 94148 23456',
      operatingTown: 'mount_abu',
      description:
          'Authentic pure vegetarian Satvik and Jain thali prepared without onion or garlic. Clean RO filtered water and elderly-friendly seating.',
      address: 'Main Bazaar, Near Nakki Lake, Mount Abu, Rajasthan 307501',
      isVerified: true,
      kycStatus: KycStatus.verified,
      kycDocumentType: 'FSSAI Food Safety License',
      pricingDetails: {
        'base_rate': 180,
        'unit': 'per unlimited Satvik Thali',
      },
      rating: 4.8,
      reviewCount: 215,
    ),
  ];

  @override
  Future<List<BusinessModel>> getBusinesses({String? town, String? category}) async {
    if (_client != null) {
      try {
        var query = _client.from('businesses').select();
        if (town != null && town != 'all') {
          query = query.eq('operating_town', town);
        }
        if (category != null && category != 'all') {
          query = query.eq('category', category);
        }
        final res = await query.order('rating', ascending: false);
        final list = (res as List)
            .map((row) => BusinessModel.fromJson(row as Map<String, dynamic>))
            .toList();
        if (list.isNotEmpty) return list;
      } catch (_) {
        // Fallback to pilot businesses
      }
    }

    final combined = [..._registeredBusinesses, ..._pilotBusinesses];
    return combined.where((b) {
      if (town != null && town != 'all' && b.operatingTown != town) {
        return false;
      }
      if (category != null && category != 'all' && b.category.value != category) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<BusinessModel?> getBusinessById(String id) async {
    final all = await getBusinesses();
    try {
      return all.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<BusinessModel> registerBusiness({
    required String name,
    required BusinessCategory category,
    required String phone,
    required String operatingTown,
    String? address,
    String? description,
    String? baseRate,
  }) async {
    final userId = _client?.auth.currentUser?.id;
    String resolvedDestinationId =
        operatingTown == 'ambaji' ? 'ambaji' : 'mount-abu';

    if (_client != null && userId != null) {
      // Look up real destination UUID from Supabase
      final destRows = await _client
          .from('destinations')
          .select('id, name_en')
          .eq('is_active', true)
          .limit(20);
      final destList = List<Map<String, dynamic>>.from(destRows as List);
      if (destList.isNotEmpty) {
        final townLower = operatingTown.toLowerCase();
        final match = destList.firstWhere(
          (d) => (d['name_en'] as String? ?? '')
              .toLowerCase()
              .contains(townLower.replaceAll('-', ' ')),
          orElse: () => destList.first,
        );
        resolvedDestinationId = match['id'] as String;
      }

      final insertPayload = {
        'owner_id': userId,
        'destination_id': resolvedDestinationId,
        'name': name.trim(),
        'category': category.name,
        'phone': phone.trim(),
        'operating_town': operatingTown.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
        'is_verified': false,
        'kyc_status': 'pending',
        'pricing_details': {
          if (baseRate != null) 'base_rate': double.tryParse(baseRate) ?? 500,
          'unit': 'standard service rate',
        },
        'rating': 5.0,
        'review_count': 0,
      };

      final inserted = await _client
          .from('businesses')
          .insert(insertPayload)
          .select()
          .single();
      final created = BusinessModel.fromJson(
          Map<String, dynamic>.from(inserted as Map));
      _registeredBusinesses.add(created);
      return created;
    }

    final newBusiness = BusinessModel(
      id: 'biz_${DateTime.now().millisecondsSinceEpoch}',
      ownerId: userId ?? 'current_user',
      destinationId: resolvedDestinationId,
      name: name,
      category: category,
      phone: phone,
      operatingTown: operatingTown,
      address: address,
      description: description,
      isVerified: false,
      kycStatus: KycStatus.pending,
      pricingDetails: {
        if (baseRate != null) 'base_rate': double.tryParse(baseRate) ?? 500,
        'unit': 'standard service rate',
      },
      rating: 5.0,
      reviewCount: 0,
    );

    _registeredBusinesses.add(newBusiness);
    return newBusiness;
  }

  @override
  Future<void> submitKycDocument({
    required String businessId,
    required String documentType,
    required String documentUrl,
  }) async {
    if (_client != null) {
      await _client.from('businesses').update({
        'kyc_status': 'pending',
        'kyc_document_type': documentType,
        'kyc_document_url': documentUrl,
      }).eq('id', businessId);
    }
  }

  @override
  Future<EnquiryModel> submitEnquiry({
    required String businessId,
    required DateTime tripDate,
    required int passengerCount,
    String? notes,
  }) async {
    final business = await getBusinessById(businessId);
    final enquiry = EnquiryModel(
      id: 'enq_${DateTime.now().millisecondsSinceEpoch}',
      customerId: _client?.auth.currentUser?.id ?? 'cust_pilot',
      businessId: businessId,
      status: EnquiryStatus.pending,
      tripDate: tripDate,
      passengerCount: passengerCount,
      notes: notes,
      createdAt: DateTime.now(),
      businessName: business?.name ?? 'Local Service',
    );

    if (_client != null) {
      try {
        await _client.from('enquiries').insert({
          'business_id': businessId,
          'trip_date': tripDate.toIso8601String().split('T').first,
          'passenger_count': passengerCount,
          'status': 'pending',
        });
      } catch (_) {
        // Fallback store in memory
      }
    }

    _userEnquiries.add(enquiry);
    return enquiry;
  }

  @override
  Future<List<EnquiryModel>> getMyEnquiries() async {
    return List.unmodifiable(_userEnquiries);
  }

  @override
  Future<CrowdReportStatus> getAttractionCrowdStatus(String attractionId) async {
    if (_client != null) {
      try {
        final res = await _client.rpc<dynamic>(
          'get_attraction_crowd_status',
          params: {'p_attraction_id': attractionId},
        );
        if (res != null && res is Map<String, dynamic>) {
          return CrowdReportStatus.fromJson(res, attractionId);
        }
      } catch (_) {
        // Fallback status
      }
    }

    // Default status: Moderate Darshan wait time
    return CrowdReportStatus(
      attractionId: attractionId,
      hasLiveData: true,
      waitTimeMinutes: 20,
      crowdDensity: 'moderate',
      reportCount: 3,
      lastReportedAt: DateTime.now().subtract(const Duration(minutes: 25)),
    );
  }

  @override
  Future<bool> submitCrowdReport({
    required String attractionId,
    required int waitTimeMinutes,
    required String crowdDensity,
    required double latitude,
    required double longitude,
  }) async {
    if (_client != null) {
      try {
        final res = await _client.rpc<dynamic>(
          'submit_crowd_report',
          params: {
            'p_attraction_id': attractionId,
            'p_wait_time_minutes': waitTimeMinutes,
            'p_crowd_density': crowdDensity,
            'p_latitude': latitude,
            'p_longitude': longitude,
          },
        );
        if (res != null && res['success'] == true) {
          return true;
        }
      } catch (_) {
        return false;
      }
    }
    return true;
  }
}

final merchantRepositoryProvider = Provider<MerchantRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return MerchantRepositoryImpl(client);
});
