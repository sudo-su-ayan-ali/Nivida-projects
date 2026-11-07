import 'package:flutter/foundation.dart';

@immutable
class EmergencyBeacon {
  final double latitude;
  final double longitude;
  final String nearestLandmark;
  final String reunionPoint;
  final String emergencyPoliceNumber;
  final String emergencyHospitalNumber;
  final String prefilledSmsText;

  const EmergencyBeacon({
    required this.latitude,
    required this.longitude,
    required this.nearestLandmark,
    required this.reunionPoint,
    required this.emergencyPoliceNumber,
    required this.emergencyHospitalNumber,
    required this.prefilledSmsText,
  });
}
