import 'package:flutter/foundation.dart';

@immutable
class DestinationModel {
  final String id;
  final String nameEn;
  final String nameHi;
  final String nameGu;
  final String state;
  final String? descriptionEn;
  final String? descriptionHi;
  final String? descriptionGu;
  final String? heroImageUrl;
  final double? latitude;
  final double? longitude;
  final bool isActive;

  const DestinationModel({
    required this.id,
    required this.nameEn,
    required this.nameHi,
    required this.nameGu,
    required this.state,
    this.descriptionEn,
    this.descriptionHi,
    this.descriptionGu,
    this.heroImageUrl,
    this.latitude,
    this.longitude,
    this.isActive = true,
  });

  factory DestinationModel.fromJson(Map<String, dynamic> json) {
    return DestinationModel(
      id: json['id'] as String,
      nameEn: json['name_en'] as String? ?? '',
      nameHi: json['name_hi'] as String? ?? '',
      nameGu: json['name_gu'] as String? ?? '',
      state: json['state'] as String? ?? '',
      descriptionEn: json['description_en'] as String?,
      descriptionHi: json['description_hi'] as String?,
      descriptionGu: json['description_gu'] as String?,
      heroImageUrl: json['hero_image_url'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isActive: (json['is_active'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_en': nameEn,
      'name_hi': nameHi,
      'name_gu': nameGu,
      'state': state,
      'description_en': descriptionEn,
      'description_hi': descriptionHi,
      'description_gu': descriptionGu,
      'hero_image_url': heroImageUrl,
      'latitude': latitude,
      'longitude': longitude,
      'is_active': isActive,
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

  DestinationModel copyWith({
    String? id,
    String? nameEn,
    String? nameHi,
    String? nameGu,
    String? state,
    String? descriptionEn,
    String? descriptionHi,
    String? descriptionGu,
    String? heroImageUrl,
    double? latitude,
    double? longitude,
    bool? isActive,
  }) {
    return DestinationModel(
      id: id ?? this.id,
      nameEn: nameEn ?? this.nameEn,
      nameHi: nameHi ?? this.nameHi,
      nameGu: nameGu ?? this.nameGu,
      state: state ?? this.state,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      descriptionHi: descriptionHi ?? this.descriptionHi,
      descriptionGu: descriptionGu ?? this.descriptionGu,
      heroImageUrl: heroImageUrl ?? this.heroImageUrl,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isActive: isActive ?? this.isActive,
    );
  }
}
