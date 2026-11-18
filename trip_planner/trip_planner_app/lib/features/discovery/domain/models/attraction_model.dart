import 'package:flutter/foundation.dart';

import 'darshan_timing.dart';

@immutable
class AttractionModel {
  final String id;
  final String destinationId;
  final String nameEn;
  final String nameHi;
  final String nameGu;
  final String category;
  final double latitude;
  final double longitude;
  final String? openingTime;
  final String? closingTime;
  final List<DarshanTiming> darshanTimings;
  final int stepCount;
  final bool wheelchairAccessible;
  final bool ropewayAvailable;
  final bool doliAvailable;
  final String? dressCodeEn;
  final String? dressCodeHi;
  final String? dressCodeGu;
  final String? photographyRulesEn;
  final String? officialPortalUrl;
  final String? heroImageUrl;
  final String? descriptionEn;
  final String? descriptionHi;
  final String? descriptionGu;
  final double entryFeeInr;
  final double? distanceKm;
  final String? bestSeason; // e.g. "Nov-Feb (Ideal)", "Peak Rush", "Year-round"
  final String? crowdStatus; // e.g. "moderate", "high", "low"
  final bool isBookmarked; // for Wishlist / Add to Plan
  final bool isLiveGoogleResult; // fetched on-the-fly via Google intelligence

  const AttractionModel({
    required this.id,
    required this.destinationId,
    required this.nameEn,
    required this.nameHi,
    required this.nameGu,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.openingTime,
    this.closingTime,
    this.darshanTimings = const [],
    this.stepCount = 0,
    this.wheelchairAccessible = false,
    this.ropewayAvailable = false,
    this.doliAvailable = false,
    this.dressCodeEn,
    this.dressCodeHi,
    this.dressCodeGu,
    this.photographyRulesEn,
    this.officialPortalUrl,
    this.heroImageUrl,
    this.descriptionEn,
    this.descriptionHi,
    this.descriptionGu,
    this.entryFeeInr = 0.0,
    this.distanceKm,
    this.bestSeason,
    this.crowdStatus,
    this.isBookmarked = false,
    this.isLiveGoogleResult = false,
  });

  factory AttractionModel.fromJson(Map<String, dynamic> json) {
    List<DarshanTiming> parseTimings(dynamic timingsData) {
      if (timingsData == null) return [];
      if (timingsData is List) {
        return timingsData
            .whereType<Map<String, dynamic>>()
            .map((item) => DarshanTiming.fromJson(item))
            .toList();
      }
      return [];
    }

    return AttractionModel(
      id: json['id'] as String,
      destinationId: json['destination_id'] as String? ?? '',
      nameEn: json['name_en'] as String? ?? '',
      nameHi: json['name_hi'] as String? ?? '',
      nameGu: json['name_gu'] as String? ?? '',
      category: json['category'] as String? ?? 'temple',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      openingTime: json['opening_time'] as String?,
      closingTime: json['closing_time'] as String?,
      darshanTimings: parseTimings(json['darshan_timings']),
      stepCount: (json['step_count'] as num?)?.toInt() ?? 0,
      wheelchairAccessible: (json['wheelchair_accessible'] as bool?) ?? false,
      ropewayAvailable: (json['ropeway_available'] as bool?) ?? false,
      doliAvailable: (json['doli_available'] as bool?) ?? false,
      dressCodeEn: json['dress_code_en'] as String?,
      dressCodeHi: json['dress_code_hi'] as String?,
      dressCodeGu: json['dress_code_gu'] as String?,
      photographyRulesEn: json['photography_rules_en'] as String?,
      officialPortalUrl: json['official_portal_url'] as String?,
      heroImageUrl: json['hero_image_url'] as String?,
      descriptionEn: json['description_en'] as String?,
      descriptionHi: json['description_hi'] as String?,
      descriptionGu: json['description_gu'] as String?,
      entryFeeInr: (json['entry_fee_inr'] as num?)?.toDouble() ?? 0.0,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      bestSeason: json['best_season'] as String?,
      crowdStatus: json['crowd_status'] as String?,
      isBookmarked: (json['is_bookmarked'] as bool?) ?? false,
      isLiveGoogleResult: (json['is_live_google_result'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'destination_id': destinationId,
      'name_en': nameEn,
      'name_hi': nameHi,
      'name_gu': nameGu,
      'category': category,
      'latitude': latitude,
      'longitude': longitude,
      'opening_time': openingTime,
      'closing_time': closingTime,
      'darshan_timings': darshanTimings.map((t) => t.toJson()).toList(),
      'step_count': stepCount,
      'wheelchair_accessible': wheelchairAccessible,
      'ropeway_available': ropewayAvailable,
      'doli_available': doliAvailable,
      'dress_code_en': dressCodeEn,
      'dress_code_hi': dressCodeHi,
      'dress_code_gu': dressCodeGu,
      'photography_rules_en': photographyRulesEn,
      'official_portal_url': officialPortalUrl,
      'hero_image_url': heroImageUrl,
      'description_en': descriptionEn,
      'description_hi': descriptionHi,
      'description_gu': descriptionGu,
      'entry_fee_inr': entryFeeInr,
      if (distanceKm != null) 'distance_km': distanceKm,
      if (bestSeason != null) 'best_season': bestSeason,
      if (crowdStatus != null) 'crowd_status': crowdStatus,
      'is_bookmarked': isBookmarked,
      'is_live_google_result': isLiveGoogleResult,
    };
  }

  String localizedName(String languageCode) {
    if (languageCode == 'hi' && nameHi.isNotEmpty) {
      return nameHi;
    }
    if (languageCode == 'gu' && nameGu.isNotEmpty) {
      return nameGu;
    }
    return nameEn;
  }

  String? localizedDescription(String languageCode) {
    if (languageCode == 'hi' &&
        descriptionHi != null &&
        descriptionHi!.isNotEmpty) {
      return descriptionHi;
    }
    if (languageCode == 'gu' &&
        descriptionGu != null &&
        descriptionGu!.isNotEmpty) {
      return descriptionGu;
    }
    return descriptionEn;
  }

  String? localizedDressCode(String languageCode) {
    if (languageCode == 'hi' &&
        dressCodeHi != null &&
        dressCodeHi!.isNotEmpty) {
      return dressCodeHi;
    }
    if (languageCode == 'gu' &&
        dressCodeGu != null &&
        dressCodeGu!.isNotEmpty) {
      return dressCodeGu;
    }
    return dressCodeEn;
  }

  bool get hasElderSupport =>
      wheelchairAccessible ||
      ropewayAvailable ||
      doliAvailable ||
      stepCount <= 30;

  AttractionModel copyWith({
    String? id,
    String? destinationId,
    String? nameEn,
    String? nameHi,
    String? nameGu,
    String? category,
    double? latitude,
    double? longitude,
    String? openingTime,
    String? closingTime,
    List<DarshanTiming>? darshanTimings,
    int? stepCount,
    bool? wheelchairAccessible,
    bool? ropewayAvailable,
    bool? doliAvailable,
    String? dressCodeEn,
    String? dressCodeHi,
    String? dressCodeGu,
    String? photographyRulesEn,
    String? officialPortalUrl,
    String? heroImageUrl,
    String? descriptionEn,
    String? descriptionHi,
    String? descriptionGu,
    double? entryFeeInr,
    double? distanceKm,
    String? bestSeason,
    String? crowdStatus,
    bool? isBookmarked,
    bool? isLiveGoogleResult,
  }) {
    return AttractionModel(
      id: id ?? this.id,
      destinationId: destinationId ?? this.destinationId,
      nameEn: nameEn ?? this.nameEn,
      nameHi: nameHi ?? this.nameHi,
      nameGu: nameGu ?? this.nameGu,
      category: category ?? this.category,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      openingTime: openingTime ?? this.openingTime,
      closingTime: closingTime ?? this.closingTime,
      darshanTimings: darshanTimings ?? this.darshanTimings,
      stepCount: stepCount ?? this.stepCount,
      wheelchairAccessible: wheelchairAccessible ?? this.wheelchairAccessible,
      ropewayAvailable: ropewayAvailable ?? this.ropewayAvailable,
      doliAvailable: doliAvailable ?? this.doliAvailable,
      dressCodeEn: dressCodeEn ?? this.dressCodeEn,
      dressCodeHi: dressCodeHi ?? this.dressCodeHi,
      dressCodeGu: dressCodeGu ?? this.dressCodeGu,
      photographyRulesEn: photographyRulesEn ?? this.photographyRulesEn,
      officialPortalUrl: officialPortalUrl ?? this.officialPortalUrl,
      heroImageUrl: heroImageUrl ?? this.heroImageUrl,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      descriptionHi: descriptionHi ?? this.descriptionHi,
      descriptionGu: descriptionGu ?? this.descriptionGu,
      entryFeeInr: entryFeeInr ?? this.entryFeeInr,
      distanceKm: distanceKm ?? this.distanceKm,
      bestSeason: bestSeason ?? this.bestSeason,
      crowdStatus: crowdStatus ?? this.crowdStatus,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      isLiveGoogleResult: isLiveGoogleResult ?? this.isLiveGoogleResult,
    );
  }
}
