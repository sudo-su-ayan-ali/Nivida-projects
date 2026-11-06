import 'package:latlong2/latlong.dart';

/// Waypoint along a pilgrimage route.
class RouteWaypoint {
  final String id;
  final String nameEn;
  final String nameHi;
  final String nameGu;
  final LatLng point;
  final String category;
  final bool isMajorTemple;
  final String? darshanSummary;
  final int stepCount;
  final bool ropewayAvailable;

  const RouteWaypoint({
    required this.id,
    required this.nameEn,
    required this.nameHi,
    required this.nameGu,
    required this.point,
    required this.category,
    this.isMajorTemple = false,
    this.darshanSummary,
    this.stepCount = 0,
    this.ropewayAvailable = false,
  });
}

/// A connected pilgrimage route segment (e.g. Mount Abu ghat road, temple trail).
class CircuitRouteSegment {
  final String id;
  final String name;
  final String circuit; // 'mount_abu', 'ambaji', 'corridor'
  final List<LatLng> coordinates;
  final double distanceKm;
  final double estimatedHours;
  final String roadType; // 'ghat_mountain', 'plains_highway', 'temple_approach'
  final String warningNote;

  const CircuitRouteSegment({
    required this.id,
    required this.name,
    required this.circuit,
    required this.coordinates,
    required this.distanceKm,
    required this.estimatedHours,
    required this.roadType,
    this.warningNote = '',
  });
}
