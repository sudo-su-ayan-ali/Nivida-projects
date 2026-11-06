import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trip_planner_app/core/networking/connectivity_provider.dart';
import 'package:trip_planner_app/core/storage/offline_storage_service.dart';
import 'package:trip_planner_app/core/storage/sync_mutation.dart';
import 'package:trip_planner_app/core/widgets/offline_banner.dart';
import 'package:trip_planner_app/features/discovery/domain/models/attraction_model.dart';
import 'package:trip_planner_app/features/discovery/domain/models/destination_model.dart';
import 'package:trip_planner_app/features/map/data/repositories/map_routing_repository.dart';
import 'package:trip_planner_app/features/planner/domain/models/itinerary_plan.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Offline Storage & Cache Service Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('Destinations can be cached and retrieved offline', () async {
      final storage = OfflineStorageService();
      expect(await storage.getCachedDestinations(), isEmpty);

      const pilotDestinations = [
        DestinationModel(
          id: 'mount-abu',
          nameEn: 'Mount Abu',
          nameHi: 'माउंट आबू',
          nameGu: 'માઉન્ટ આબુ',
          state: 'Rajasthan',
        ),
        DestinationModel(
          id: 'ambaji',
          nameEn: 'Ambaji',
          nameHi: 'अम्बाजी',
          nameGu: 'અંબાજી',
          state: 'Gujarat',
        ),
      ];

      await storage.saveDestinations(pilotDestinations);
      final cached = await storage.getCachedDestinations();

      expect(cached.length, 2);
      expect(cached.first.id, 'mount-abu');
      expect(cached.first.state, 'Rajasthan');
      expect(cached.last.id, 'ambaji');
    });

    test('Attractions can be cached with Aarti timings and elder metrics', () async {
      final storage = OfflineStorageService();
      expect(await storage.getCachedAttractions(), isEmpty);

      const attractions = [
        AttractionModel(
          id: 'dilwara-temples',
          destinationId: 'mount-abu',
          nameEn: 'Dilwara Temples',
          nameHi: 'दिलवाड़ा जैन मंदिर',
          nameGu: 'દિલવારા જૈન મંદિર',
          category: 'temple',
          latitude: 24.6033,
          longitude: 72.7228,
          stepCount: 45,
          wheelchairAccessible: true,
        ),
      ];

      await storage.saveAttractions(attractions);
      final cached = await storage.getCachedAttractions();

      expect(cached.length, 1);
      expect(cached.first.nameEn, 'Dilwara Temples');
      expect(cached.first.stepCount, 45);
      expect(cached.first.wheelchairAccessible, isTrue);
    });

    test('Itineraries persist locally and can be read offline', () async {
      final storage = OfflineStorageService();
      const plan = ItineraryPlan(
        circuitName: 'Mount Abu Sacred Circuit',
        totalDays: 1,
        pacing: 'relaxed',
        estimatedBudget: EstimatedBudget(totalEstimate: 3200),
        days: [
          ItineraryDay(
            dayNumber: 1,
            dateTitle: 'Day 1: Mount Abu Temples',
            slots: [
              ItinerarySlot(
                attractionId: 'dilwara',
                attractionName: 'Dilwara Temple Darshan',
                startTime: '09:00',
                endTime: '11:00',
                activityType: ActivityType.templeDarshan,
              ),
            ],
          ),
        ],
      );

      await storage.saveItinerary(plan);
      final cached = await storage.getCachedItineraries();

      expect(cached.length, 1);
      expect(cached.first.circuitName, 'Mount Abu Sacred Circuit');
      expect(cached.first.days.first.slots.first.attractionName, 'Dilwara Temple Darshan');
    });

    test('Offline Mutation SyncQueue records and removes mutations correctly', () async {
      final storage = OfflineStorageService();
      expect(await storage.getPendingMutations(), isEmpty);

      final mutation = SyncMutation(
        id: 'mut_test_123',
        action: 'save_itinerary',
        payload: {'circuit': 'mount_abu', 'days': 2},
        createdAt: DateTime.now(),
      );

      await storage.enqueueMutation(mutation);
      final pending = await storage.getPendingMutations();

      expect(pending.length, 1);
      expect(pending.first.id, 'mut_test_123');
      expect(pending.first.action, 'save_itinerary');
      expect(pending.first.payload['circuit'], 'mount_abu');

      await storage.removeMutation('mut_test_123');
      expect(await storage.getPendingMutations(), isEmpty);
    });
  });

  group('Map Routing & Mountain Road Geometry Tests', () {
    final routingRepo = MapRoutingRepositoryImpl();

    test('Pilot waypoints returned for Mount Abu and Ambaji circuits', () {
      final allWaypoints = routingRepo.getPilotWaypoints(circuitFilter: 'all');
      expect(allWaypoints.length, greaterThanOrEqualTo(9));

      final mountAbuWaypoints = routingRepo.getPilotWaypoints(circuitFilter: 'mount_abu');
      expect(mountAbuWaypoints.any((w) => w.id == 'dilwara-temples'), isTrue);
      expect(mountAbuWaypoints.any((w) => w.id == 'guru-shikhar'), isTrue);

      final ambajiWaypoints = routingRepo.getPilotWaypoints(circuitFilter: 'ambaji');
      expect(ambajiWaypoints.any((w) => w.id == 'ambaji-mata-temple'), isTrue);
      expect(ambajiWaypoints.any((w) => w.id == 'gabbar-hill'), isTrue);
    });

    test('Circuit route segments define mountain ghat passes and highway corridors', () {
      final segments = routingRepo.getCircuitRouteSegments();
      expect(segments.length, greaterThanOrEqualTo(3));

      final ghatPass = segments.firstWhere((s) => s.id == 'route-ghat-abu-road-mount-abu');
      expect(ghatPass.roadType, 'ghat_mountain');
      expect(ghatPass.distanceKm, 28.0);
      expect(ghatPass.coordinates.length, greaterThanOrEqualTo(5));
      expect(ghatPass.warningNote, contains('curves'));
    });

    test('Haversine formula applies 1.45x mountain winding factor for realistic travel calculation', () {
      // Direct distance between Nakki Lake and Guru Shikhar
      const nakki = LatLng(24.5926, 72.7156);
      const guruShikhar = LatLng(24.6506, 72.7797);

      final roadDistance = routingRepo.calculateMountainDistanceKm(nakki, guruShikhar);
      // Geodesic is ~9.2 km; with 1.45x winding terrain factor it should be approx 13-15 km
      expect(roadDistance, greaterThan(12.0));
      expect(roadDistance, lessThan(17.0));
    });

    test('Precomputed distance matrix retrieves verified road distance between corridor points', () {
      final dist = routingRepo.getPrecomputedDistanceKm('dilwara-temples', 'nakki-lake');
      expect(dist, 3.2);

      final crossGhatDist = routingRepo.getPrecomputedDistanceKm('nakki-lake', 'ambaji-mata-temple');
      expect(crossGhatDist, 52.0);
    });
  });

  group('WCAG 2.1 AA Accessibility & Offline Banner Widget Tests', () {
    testWidgets('OfflineBanner renders warning when offline with liveRegion accessibility semantics', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWithValue(false),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: OfflineBanner(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(find.textContaining('Viewing offline cached yatra plan'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);

      // Verify Semantics
      final semanticsFinder = find.byWidgetPredicate(
        (widget) => widget is Semantics && (widget.properties.liveRegion ?? false),
      );
      expect(semanticsFinder, findsOneWidget);
    });

    testWidgets('OfflineBanner hides completely when network is online', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWithValue(true),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: OfflineBanner(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.textContaining('Viewing offline cached yatra plan'), findsNothing);
      expect(find.byIcon(Icons.cloud_off_rounded), findsNothing);
    });
  });
}
