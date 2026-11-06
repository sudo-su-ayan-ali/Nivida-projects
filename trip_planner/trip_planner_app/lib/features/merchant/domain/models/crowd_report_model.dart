import 'package:flutter/foundation.dart';

@immutable
class CrowdReportStatus {
  final String attractionId;
  final bool hasLiveData;
  final int waitTimeMinutes;
  final String crowdDensity; // 'low', 'moderate', 'heavy'
  final int reportCount;
  final DateTime? lastReportedAt;

  const CrowdReportStatus({
    required this.attractionId,
    this.hasLiveData = false,
    this.waitTimeMinutes = 15,
    this.crowdDensity = 'low',
    this.reportCount = 0,
    this.lastReportedAt,
  });

  factory CrowdReportStatus.fromJson(Map<String, dynamic> json, String attractionId) {
    return CrowdReportStatus(
      attractionId: attractionId,
      hasLiveData: (json['has_live_data'] as bool?) ?? false,
      waitTimeMinutes: (json['wait_time_minutes'] as num?)?.toInt() ?? 15,
      crowdDensity: json['crowd_density'] as String? ?? 'low',
      reportCount: (json['report_count'] as num?)?.toInt() ?? 0,
      lastReportedAt: json['last_reported_at'] != null
          ? DateTime.tryParse(json['last_reported_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'attraction_id': attractionId,
      'has_live_data': hasLiveData,
      'wait_time_minutes': waitTimeMinutes,
      'crowd_density': crowdDensity,
      'report_count': reportCount,
      if (lastReportedAt != null) 'last_reported_at': lastReportedAt!.toIso8601String(),
    };
  }

  String get densityLabel {
    switch (crowdDensity.toLowerCase()) {
      case 'heavy':
        return 'Heavy Crowd';
      case 'moderate':
        return 'Moderate Crowd';
      default:
        return 'Smooth / Low Crowd';
    }
  }
}
