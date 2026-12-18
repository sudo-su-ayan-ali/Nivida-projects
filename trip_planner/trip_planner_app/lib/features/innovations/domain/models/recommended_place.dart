import 'package:flutter/foundation.dart';

enum PlaceCategory {
  hotel,
  dhaba,
  restaurant,
  temple,
  attraction,
  other,
}

enum PartnerStatus {
  impaneledVerified, // Officially connected / KYC verified partner with confirmed tariffs
  nonImpaneledPublic, // Non-connected / public Google/web listing with unconfirmed pricing
}

@immutable
class RecommendedPlace {
  final String id;
  final String name;
  final PlaceCategory category;
  final double latitude;
  final double longitude;
  final String address;
  final String? rating;
  final String? reviewSource; // e.g. 'Verified Yatri Reviews' or 'Public Web / Google'
  final String? priceTier;
  final bool isPriceConfirmed; // true for impaneled, false for unconfirmed / public web estimates
  final PartnerStatus partnerStatus;
  final bool isSatvikOrPureVeg;
  final String? description;
  final String? inAppBusinessId; // For in-app enquiry routing if partner

  const RecommendedPlace({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.rating,
    this.reviewSource,
    this.priceTier,
    this.isPriceConfirmed = false,
    this.partnerStatus = PartnerStatus.nonImpaneledPublic,
    this.isSatvikOrPureVeg = false,
    this.description,
    this.inAppBusinessId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category.name,
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'rating': rating,
        'reviewSource': reviewSource,
        'priceTier': priceTier,
        'isPriceConfirmed': isPriceConfirmed,
        'partnerStatus': partnerStatus.name,
        'isSatvikOrPureVeg': isSatvikOrPureVeg,
        'description': description,
        'inAppBusinessId': inAppBusinessId,
      };

  factory RecommendedPlace.fromJson(Map<String, dynamic> json) {
    return RecommendedPlace(
      id: json['id'] as String? ?? 'place_${DateTime.now().millisecondsSinceEpoch}',
      name: json['name'] as String? ?? 'Recommended Place',
      category: PlaceCategory.values.firstWhere(
        (e) => e.name.toLowerCase() == (json['category'] as String? ?? '').toLowerCase(),
        orElse: () => PlaceCategory.other,
      ),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      address: json['address'] as String? ?? '',
      rating: json['rating'] as String?,
      reviewSource: json['reviewSource'] as String?,
      priceTier: json['priceTier'] as String?,
      isPriceConfirmed: json['isPriceConfirmed'] as bool? ?? false,
      partnerStatus: PartnerStatus.values.firstWhere(
        (e) => e.name == (json['partnerStatus'] as String? ?? ''),
        orElse: () => (json['inAppBusinessId'] != null)
            ? PartnerStatus.impaneledVerified
            : PartnerStatus.nonImpaneledPublic,
      ),
      isSatvikOrPureVeg: json['isSatvikOrPureVeg'] as bool? ?? false,
      description: json['description'] as String?,
      inAppBusinessId: json['inAppBusinessId'] as String?,
    );
  }
}
