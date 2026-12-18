import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/models/circuit_route.dart';

abstract class MapRoutingRepository {
  List<RouteWaypoint> getPilotWaypoints({String? circuitFilter});
  List<CircuitRouteSegment> getCircuitRouteSegments({String? circuitFilter});
  double calculateMountainDistanceKm(LatLng from, LatLng to);
  double getPrecomputedDistanceKm(String fromWaypointId, String toWaypointId);
}

class MapRoutingRepositoryImpl implements MapRoutingRepository {
  // Mountain terrain winding factor for Aravalli ghat passes
  static const double mountainTerrainFactor = 1.45;

  static const List<RouteWaypoint> _pilotWaypoints = [
    // Mount Abu Circuit
    RouteWaypoint(
      id: 'dilwara-temples',
      nameEn: 'Dilwara Jain Temples',
      nameHi: 'दिलवाड़ा जैन मंदिर',
      nameGu: 'દિલવારા જૈન મંદિર',
      point: LatLng(24.6033, 72.7228),
      category: 'temple',
      isMajorTemple: true,
      darshanSummary: '06:00 - 18:00 (Jain) / 12:00 - 18:00 (General)',
      stepCount: 45,
    ),
    RouteWaypoint(
      id: 'nakki-lake',
      nameEn: 'Nakki Lake',
      nameHi: 'नक्की झील',
      nameGu: 'નક્કી તળાવ',
      point: LatLng(24.5926, 72.7156),
      category: 'nature',
      darshanSummary: 'Open all day • Boating 08:00 - 18:00',
      stepCount: 15,
    ),
    RouteWaypoint(
      id: 'guru-shikhar',
      nameEn: 'Guru Shikhar Dattatreya Temple',
      nameHi: 'गुरु शिखर दत्तात्रेय मंदिर',
      nameGu: 'ગુરુ શિખર દત્તાત્રેય મંદિર',
      point: LatLng(24.6506, 72.7797),
      category: 'temple',
      isMajorTemple: true,
      darshanSummary: '06:00 - 18:30 • Highest Peak (1,722m)',
      stepCount: 300,
    ),
    RouteWaypoint(
      id: 'achalgarh-fort',
      nameEn: 'Achalgarh Fort & Achaleshwar Mahadev',
      nameHi: 'अचलगढ़ किला एवं अचलेश्वर महादेव',
      nameGu: 'અચલગઢ કિલ્લો અને અચલેશ્વર મહાદેવ',
      point: LatLng(24.6214, 72.7533),
      category: 'heritage',
      isMajorTemple: true,
      darshanSummary: '06:30 - 19:00',
      stepCount: 180,
    ),
    RouteWaypoint(
      id: 'sunset-point',
      nameEn: 'Sunset Point Mount Abu',
      nameHi: 'सनसेट पॉइंट माउंट आबू',
      nameGu: 'સનસેટ પોઇન્ટ માઉન્ટ આબુ',
      point: LatLng(24.5852, 72.7031),
      category: 'viewpoint',
      darshanSummary: 'Best viewing 17:30 - 18:45',
      stepCount: 60,
    ),

    // Abu Road Junction
    RouteWaypoint(
      id: 'abu-road-junction',
      nameEn: 'Abu Road Transit Hub',
      nameHi: 'आबू रोड ट्रांजिट हब',
      nameGu: 'આબુ રોડ ટ્રાન્ઝિટ હબ',
      point: LatLng(24.4827, 72.7833),
      category: 'transit',
      darshanSummary: 'Railway Station & Bus Stand',
      stepCount: 0,
    ),

    // Ambaji Circuit
    RouteWaypoint(
      id: 'ambaji-mata-temple',
      nameEn: 'Arasuri Ambaji Mata Temple',
      nameHi: 'अरासुरी अम्बाजी माता मंदिर',
      nameGu: 'આરાસુરી અંબાજી માતા મંદિર',
      point: LatLng(24.3330, 72.8525),
      category: 'temple',
      isMajorTemple: true,
      darshanSummary: 'Aarti 07:30, 19:00 • No idol, Shree Yantra darshan',
      stepCount: 30,
    ),
    RouteWaypoint(
      id: 'gabbar-hill',
      nameEn: 'Gabbar Hill & Akhand Jyot',
      nameHi: 'गब्बर हिल एवं अखंड ज्योत',
      nameGu: 'ગબ્બર ટેકરી અને અખંડ જ્યોત',
      point: LatLng(24.3217, 72.8256),
      category: 'temple',
      isMajorTemple: true,
      darshanSummary: 'Ropeway operational 07:00 - 19:00 • 999 Steps',
      stepCount: 999,
      ropewayAvailable: true,
    ),
    RouteWaypoint(
      id: 'koteshwar-mahadev',
      nameEn: 'Koteshwar Mahadev & Saraswati Origin',
      nameHi: 'कोटेश्वर महादेव एवं सरस्वती उद्गम',
      nameGu: 'કોટેશ્વર મહાદેવ અને સરસ્વતી ઉદ્ગમ',
      point: LatLng(24.3597, 72.8711),
      category: 'temple',
      darshanSummary: '06:00 - 19:30',
      stepCount: 50,
    ),
    RouteWaypoint(
      id: 'mansarovar-kund',
      nameEn: 'Mansarovar Kund Ambaji',
      nameHi: 'मानसरोवर कुंड अम्बाजी',
      nameGu: 'માનસરોવર કુંડ અંબાજી',
      point: LatLng(24.3345, 72.8550),
      category: 'heritage',
      darshanSummary: 'Sacred water ablution pool',
      stepCount: 40,
    ),
  ];

  static const List<CircuitRouteSegment> _circuitSegments = [
    // 1. Mount Abu Local Circuit
    CircuitRouteSegment(
      id: 'route-mount-abu-local',
      name: 'Mount Abu Heritage & Sacred Trail',
      circuit: 'mount_abu',
      coordinates: [
        LatLng(24.5852, 72.7031), // Sunset Point
        LatLng(24.5926, 72.7156), // Nakki Lake
        LatLng(24.6033, 72.7228), // Dilwara Temples
        LatLng(24.6214, 72.7533), // Achalgarh Fort
        LatLng(24.6506, 72.7797), // Guru Shikhar
      ],
      distanceKm: 22.5,
      estimatedHours: 1.5,
      roadType: 'ghat_mountain',
      warningNote: 'Steep hill curves towards Guru Shikhar; maintain moderate speed.',
    ),

    // 2. Cross-Border Mountain Ghat Corridor (Abu Road -> Mount Abu)
    CircuitRouteSegment(
      id: 'route-ghat-abu-road-mount-abu',
      name: 'Abu Road - Mount Abu Ghat Pass',
      circuit: 'corridor',
      coordinates: [
        LatLng(24.4827, 72.7833), // Abu Road
        LatLng(24.5120, 72.7650), // Checkpost
        LatLng(24.5500, 72.7420), // Mid-Ghat Hairpin Bends
        LatLng(24.5750, 72.7250), // Toll Booth
        LatLng(24.5926, 72.7156), // Nakki Lake / Central Mount Abu
      ],
      distanceKm: 28.0,
      estimatedHours: 1.2,
      roadType: 'ghat_mountain',
      warningNote: '22 hair-pin curves. Speed limit 40 km/h. Cellular blind zones.',
    ),

    // 3. Abu Road to Ambaji Corridor (SH-11 / Cross-state border)
    CircuitRouteSegment(
      id: 'route-abu-road-ambaji',
      name: 'Abu Road to Ambaji Sacred Corridor',
      circuit: 'corridor',
      coordinates: [
        LatLng(24.4827, 72.7833), // Abu Road (RJ)
        LatLng(24.4100, 72.8100), // RJ-GJ Border (Maval)
        LatLng(24.3600, 72.8350), // Ambaji Foothills
        LatLng(24.3330, 72.8525), // Ambaji Temple (GJ)
      ],
      distanceKm: 24.0,
      estimatedHours: 0.8,
      roadType: 'plains_highway',
      warningNote: 'Smooth state highway crossing Rajasthan-Gujarat border.',
    ),

    // 4. Ambaji Local Pilgrimage Trail
    CircuitRouteSegment(
      id: 'route-ambaji-local',
      name: 'Ambaji Shakti Peeth Circuit',
      circuit: 'ambaji',
      coordinates: [
        LatLng(24.3345, 72.8550), // Mansarovar Kund
        LatLng(24.3330, 72.8525), // Ambaji Temple
        LatLng(24.3217, 72.8256), // Gabbar Hill
        LatLng(24.3597, 72.8711), // Koteshwar Mahadev
      ],
      distanceKm: 14.0,
      estimatedHours: 0.7,
      roadType: 'temple_approach',
      warningNote: 'Heavy pilgrim pedestrian movement around Temple bazaar.',
    ),
  ];

  @override
  List<RouteWaypoint> getPilotWaypoints({String? circuitFilter}) {
    if (circuitFilter == null || circuitFilter == 'all') {
      return _pilotWaypoints;
    }
    if (circuitFilter == 'mount_abu') {
      return _pilotWaypoints
          .where((w) =>
              w.id.contains('dilwara') ||
              w.id.contains('nakki') ||
              w.id.contains('guru') ||
              w.id.contains('achalgarh') ||
              w.id.contains('sunset') ||
              w.id.contains('abu-road'))
          .toList();
    }
    if (circuitFilter == 'ambaji') {
      return _pilotWaypoints
          .where((w) =>
              w.id.contains('ambaji') ||
              w.id.contains('gabbar') ||
              w.id.contains('koteshwar') ||
              w.id.contains('mansarovar'))
          .toList();
    }
    return _pilotWaypoints;
  }

  @override
  List<CircuitRouteSegment> getCircuitRouteSegments({String? circuitFilter}) {
    if (circuitFilter == null || circuitFilter == 'all') {
      return _circuitSegments;
    }
    return _circuitSegments
        .where((s) => s.circuit == circuitFilter || s.circuit == 'corridor')
        .toList();
  }

  @override
  double calculateMountainDistanceKm(LatLng from, LatLng to) {
    const earthRadiusKm = 6371.0;
    final dLat = _deg2rad(to.latitude - from.latitude);
    final dLon = _deg2rad(to.longitude - from.longitude);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_deg2rad(from.latitude)) *
            cos(_deg2rad(to.latitude)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final straightLineKm = earthRadiusKm * c;

    // Apply mountain winding coefficient
    final actualDistanceKm = straightLineKm * mountainTerrainFactor;
    return double.parse(actualDistanceKm.toStringAsFixed(1));
  }

  @override
  double getPrecomputedDistanceKm(String fromWaypointId, String toWaypointId) {
    // Key pairs for Mount Abu <-> Ambaji pilot corridor
    final key = '${fromWaypointId}__$toWaypointId';
    final reverseKey = '${toWaypointId}__$fromWaypointId';

    final matrix = <String, double>{
      'dilwara-temples__nakki-lake': 3.2,
      'nakki-lake__sunset-point': 2.1,
      'nakki-lake__guru-shikhar': 15.4,
      'nakki-lake__achalgarh-fort': 10.8,
      'abu-road-junction__nakki-lake': 28.0,
      'abu-road-junction__ambaji-mata-temple': 24.0,
      'nakki-lake__ambaji-mata-temple': 52.0,
      'ambaji-mata-temple__gabbar-hill': 4.5,
      'ambaji-mata-temple__koteshwar-mahadev': 8.2,
      'ambaji-mata-temple__mansarovar-kund': 0.8,
    };

    if (matrix.containsKey(key)) return matrix[key]!;
    if (matrix.containsKey(reverseKey)) return matrix[reverseKey]!;

    // Fallback using coordinate calculation
    final fromW = _pilotWaypoints.firstWhere((w) => w.id == fromWaypointId,
        orElse: () => _pilotWaypoints.first);
    final toW = _pilotWaypoints.firstWhere((w) => w.id == toWaypointId,
        orElse: () => _pilotWaypoints.last);
    return calculateMountainDistanceKm(fromW.point, toW.point);
  }

  double _deg2rad(double deg) => deg * (pi / 180);
}

final mapRoutingRepositoryProvider = Provider<MapRoutingRepository>((ref) {
  return MapRoutingRepositoryImpl();
});
