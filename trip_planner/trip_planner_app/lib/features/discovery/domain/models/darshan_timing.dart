import 'package:flutter/foundation.dart';

@immutable
class DarshanTiming {
  final String nameEn;
  final String? nameHi;
  final String? nameGu;
  final String time;
  final String? descriptionEn;

  const DarshanTiming({
    required this.nameEn,
    this.nameHi,
    this.nameGu,
    required this.time,
    this.descriptionEn,
  });

  factory DarshanTiming.fromJson(Map<String, dynamic> json) {
    return DarshanTiming(
      nameEn: json['name_en'] as String? ?? '',
      nameHi: json['name_hi'] as String?,
      nameGu: json['name_gu'] as String?,
      time: json['time'] as String? ?? '',
      descriptionEn: json['description_en'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name_en': nameEn,
      if (nameHi != null) 'name_hi': nameHi,
      if (nameGu != null) 'name_gu': nameGu,
      'time': time,
      if (descriptionEn != null) 'description_en': descriptionEn,
    };
  }

  String localizedName(String languageCode) {
    if (languageCode == 'hi' && nameHi != null && nameHi!.isNotEmpty) {
      return nameHi!;
    }
    if (languageCode == 'gu' && nameGu != null && nameGu!.isNotEmpty) {
      return nameGu!;
    }
    return nameEn;
  }
}
