import 'package:flutter/foundation.dart';

@immutable
class AccessibilityProfile {
  final String attractionId;
  final String attractionName;
  final int totalStairs;
  final bool hasRopeway;
  final String ropewayDetails;
  final bool hasDoliService;
  final double doliApprovedRate; // Statutory government ceiling rate in INR
  final bool hasWheelchairAccess;
  final List<String> medicalStations;
  final String elderGuidanceNotes;

  const AccessibilityProfile({
    required this.attractionId,
    required this.attractionName,
    required this.totalStairs,
    this.hasRopeway = false,
    this.ropewayDetails = '',
    this.hasDoliService = false,
    this.doliApprovedRate = 0.0,
    this.hasWheelchairAccess = false,
    this.medicalStations = const [],
    required this.elderGuidanceNotes,
  });
}
