import 'package:flutter/foundation.dart';

enum BusinessCategory {
  taxi('taxi', 'Taxis & Ghat Transit'),
  hotel('hotel', 'Hotels & Dharamshalas'),
  guide('guide', 'Certified Tour Guides'),
  restaurant('restaurant', 'Satvik & Pure Veg Dining');

  final String value;
  final String displayName;
  const BusinessCategory(this.value, this.displayName);

  static BusinessCategory fromString(String val) {
    return BusinessCategory.values.firstWhere(
      (c) => c.value == val.toLowerCase(),
      orElse: () => BusinessCategory.taxi,
    );
  }
}

enum KycStatus {
  notSubmitted('not_submitted', 'Not Submitted'),
  pending('pending', 'Under Review'),
  verified('verified', 'Verified Partner'),
  rejected('rejected', 'Action Required');

  final String value;
  final String displayName;
  const KycStatus(this.value, this.displayName);

  static KycStatus fromString(String val) {
    return KycStatus.values.firstWhere(
      (k) => k.value == val.toLowerCase(),
      orElse: () => KycStatus.notSubmitted,
    );
  }
}

@immutable
class BusinessModel {
  final String id;
  final String ownerId;
  final String destinationId;
  final String name;
  final BusinessCategory category;
  final String phone;
  final String operatingTown; // 'mount_abu' or 'ambaji'
  final String? description;
  final String? address;
  final bool isVerified;
  final KycStatus kycStatus;
  final String? kycDocumentType;
  final String? kycDocumentUrl;
  final Map<String, dynamic> pricingDetails;
  final double rating;
  final int reviewCount;
  final String? heroImageUrl;

  const BusinessModel({
    required this.id,
    required this.ownerId,
    required this.destinationId,
    required this.name,
    required this.category,
    required this.phone,
    required this.operatingTown,
    this.description,
    this.address,
    this.isVerified = false,
    this.kycStatus = KycStatus.notSubmitted,
    this.kycDocumentType,
    this.kycDocumentUrl,
    this.pricingDetails = const {},
    this.rating = 5.0,
    this.reviewCount = 0,
    this.heroImageUrl,
  });

  factory BusinessModel.fromJson(Map<String, dynamic> json) {
    return BusinessModel(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String? ?? '',
      destinationId: json['destination_id'] as String? ?? '',
      name: json['name'] as String? ?? 'Local Merchant',
      category: BusinessCategory.fromString(json['category'] as String? ?? 'taxi'),
      phone: json['phone'] as String? ?? '',
      operatingTown: json['operating_town'] as String? ?? 'mount_abu',
      description: json['description'] as String?,
      address: json['address'] as String?,
      isVerified: (json['is_verified'] as bool?) ?? false,
      kycStatus: KycStatus.fromString(json['kyc_status'] as String? ?? 'not_submitted'),
      kycDocumentType: json['kyc_document_type'] as String?,
      kycDocumentUrl: json['kyc_document_url'] as String?,
      pricingDetails: json['pricing_details'] is Map<String, dynamic>
          ? json['pricing_details'] as Map<String, dynamic>
          : const {},
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
      heroImageUrl: json['hero_image_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_id': ownerId,
      'destination_id': destinationId,
      'name': name,
      'category': category.value,
      'phone': phone,
      'operating_town': operatingTown,
      'description': description,
      'address': address,
      'is_verified': isVerified,
      'kyc_status': kycStatus.value,
      'kyc_document_type': kycDocumentType,
      'kyc_document_url': kycDocumentUrl,
      'pricing_details': pricingDetails,
      'rating': rating,
      'review_count': reviewCount,
      'hero_image_url': heroImageUrl,
    };
  }

  BusinessModel copyWith({
    String? id,
    String? ownerId,
    String? destinationId,
    String? name,
    BusinessCategory? category,
    String? phone,
    String? operatingTown,
    String? description,
    String? address,
    bool? isVerified,
    KycStatus? kycStatus,
    String? kycDocumentType,
    String? kycDocumentUrl,
    Map<String, dynamic>? pricingDetails,
    double? rating,
    int? reviewCount,
    String? heroImageUrl,
  }) {
    return BusinessModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      destinationId: destinationId ?? this.destinationId,
      name: name ?? this.name,
      category: category ?? this.category,
      phone: phone ?? this.phone,
      operatingTown: operatingTown ?? this.operatingTown,
      description: description ?? this.description,
      address: address ?? this.address,
      isVerified: isVerified ?? this.isVerified,
      kycStatus: kycStatus ?? this.kycStatus,
      kycDocumentType: kycDocumentType ?? this.kycDocumentType,
      kycDocumentUrl: kycDocumentUrl ?? this.kycDocumentUrl,
      pricingDetails: pricingDetails ?? this.pricingDetails,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      heroImageUrl: heroImageUrl ?? this.heroImageUrl,
    );
  }
}
