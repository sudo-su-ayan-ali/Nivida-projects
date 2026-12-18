// Tests for Sprint 3: AI Planner Engine, Fallback Templates & Invariants

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trip_planner_app/features/planner/domain/models/itinerary_plan.dart';
import 'package:trip_planner_app/features/planner/data/repositories/planner_repository_impl.dart';
import 'package:trip_planner_app/features/planner/presentation/controllers/planner_controller.dart';
import 'package:trip_planner_app/features/planner/presentation/screens/trip_planner_form_screen.dart';
import 'package:trip_planner_app/features/planner/presentation/screens/itinerary_view_screen.dart';
import 'package:trip_planner_app/features/planner/presentation/widgets/itinerary_slot_tile.dart';

void main() {
  group('AI Planner Domain Model & Serialization Tests', () {
    test(
      'ItinerarySlot serialization and ActivityType parsing works accurately',
      () {
        final json = {
          'attraction_id': 'ambaji-temple',
          'attraction_name': 'Shri Arasuri Ambaji Temple',
          'start_time': '08:00',
          'end_time': '10:00',
          'activity_type': 'temple_darshan',
          'notes': 'Strict white dress code',
          'accessibility_note': 'Wheelchair assistance available',
        };

        final slot = ItinerarySlot.fromJson(json);
        expect(slot.attractionId, 'ambaji-temple');
        expect(slot.activityType, ActivityType.templeDarshan);
        expect(slot.notes, 'Strict white dress code');
        expect(slot.accessibilityNote, 'Wheelchair assistance available');

        final serialized = slot.toJson();
        expect(serialized['activity_type'], 'temple_darshan');
        expect(serialized['start_time'], '08:00');
      },
    );

    test('ItineraryPlan parses days, slots, and budget totals correctly', () {
      final json = {
        'circuit_name': 'Mount Abu & Ambaji Circuit',
        'total_days': 2,
        'pacing': 'relaxed',
        'estimated_budget': {
          'currency': 'INR',
          'total_estimate': 5000.0,
          'stay_estimate': 2000.0,
        },
        'days': [
          {
            'day_number': 1,
            'date_title': 'Day 1: Ambaji Darshan',
            'slots': [
              {
                'attraction_id': 'ambaji-mata',
                'attraction_name': 'Ambaji Temple',
                'start_time': '08:00',
                'end_time': '10:00',
                'activity_type': 'temple_darshan',
              },
            ],
          },
        ],
        'is_fallback': true,
        'warnings': ['Transit buffer applied'],
      };

      final plan = ItineraryPlan.fromJson(json);
      expect(plan.circuitName, 'Mount Abu & Ambaji Circuit');
      expect(plan.totalDays, 2);
      expect(plan.isFallback, isTrue);
      expect(plan.estimatedBudget.totalEstimate, 5000.0);
      expect(plan.days.length, 1);
      expect(plan.days.first.slots.first.attractionName, 'Ambaji Temple');
      expect(plan.warnings.first, 'Transit buffer applied');
    });
  });

  group('PlannerRepository Fallback & Invariants Tests', () {
    final repo = PlannerRepositoryImpl();

    test(
      'Generates deterministic 1-day Mount Abu itinerary with elder buffers',
      () async {
        final plan = await repo.generateItinerary(
          const TripPlannerRequest(
            circuit: 'mount_abu',
            durationDays: 1,
            hasSeniors: true,
          ),
        );

        expect(plan.circuitName, contains('Mount Abu'));
        expect(plan.days.length, 1);
        expect(plan.isFallback, isTrue);
        expect(
          plan.days.first.slots.any(
            (s) => s.attractionId == 'dilwara-jain-temples',
          ),
          isTrue,
        );
        expect(
          plan.days.first.slots.any(
            (s) => s.activityType == ActivityType.mealBreak,
          ),
          isTrue,
        );
        expect(plan.warnings.any((w) => w.contains('rest buffers')), isTrue);
      },
    );

    test('Generates deterministic 1-day Ambaji itinerary respecting Rajbhog recess', () async {
      final plan = await repo.generateItinerary(
        const TripPlannerRequest(
          circuit: 'ambaji',
          durationDays: 1,
          hasSeniors: true,
        ),
      );

      expect(plan.circuitName, contains('Ambaji'));
      expect(plan.days.length, 1);
      expect(plan.isFallback, isTrue);
      expect(
        plan.days.first.slots.any(
          (s) => s.attractionId == 'ambaji-mata-temple',
        ),
        isTrue,
      );
      expect(
        plan.days.first.slots.any((s) => s.attractionId == 'gabbar-hill'),
        isTrue,
      );
      expect(plan.warnings.any((w) => w.contains('Rajbhog closure')), isTrue);
    });

    test('Generates 2-day Combined Circuit with transit buffer and senior accommodations', () async {
      final plan = await repo.generateItinerary(
        const TripPlannerRequest(
          circuit: 'mount_abu_ambaji',
          durationDays: 2,
          hasSeniors: true,
        ),
      );

      expect(plan.days.length, 2);
      expect(plan.estimatedBudget.totalEstimate, 7000.0);
      // Day 1 has Ambaji & Ghat Transit
      expect(
        plan.days[0].slots.any((s) => s.activityType == ActivityType.transit),
        isTrue,
      );
      // Day 2 has Dilwara & Nakki Lake
      expect(
        plan.days[1].slots.any((s) => s.attractionId == 'dilwara-jain-temples'),
        isTrue,
      );
    });

    test('Can save and retrieve saved itineraries', () async {
      final plan = await repo.generateItinerary(
        const TripPlannerRequest(circuit: 'mount_abu', durationDays: 1),
      );
      await repo.saveItinerary(plan);
      final saved = await repo.getSavedItineraries();
      expect(saved.length, 1);
      expect(saved.first.circuitName, plan.circuitName);
    });
  });

  group('Planner Riverpod Controller State Tests', () {
    test(
      'PlannerNotifier updates request params and generates plan cleanly',
      () async {
        final container = ProviderContainer(
          overrides: [
            plannerRepositoryProvider.overrideWithValue(
              PlannerRepositoryImpl(),
            ),
          ],
        );

        final notifier = container.read(plannerControllerProvider.notifier);
        expect(
          container.read(plannerControllerProvider).status,
          PlannerStatus.initial,
        );

        notifier.updateCircuit('ambaji');
        notifier.updateDuration(1);
        notifier.updatePartyType('family_with_elders');

        expect(
          container.read(plannerControllerProvider).request.circuit,
          'ambaji',
        );
        expect(
          container.read(plannerControllerProvider).request.hasSeniors,
          isTrue,
        );

        await notifier.generateItinerary();

        final state = container.read(plannerControllerProvider);
        expect(state.status, PlannerStatus.success);
        expect(state.currentPlan, isNotNull);
        expect(state.currentPlan!.circuitName, contains('Ambaji'));

        await notifier.saveCurrentPlan();
        expect(container.read(plannerControllerProvider).savedPlans.length, 1);
      },
    );
  });

  group('Planner Presentation Widget Tests', () {
    testWidgets(
      'TripPlannerFormScreen renders preference selectors and triggers generation',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            plannerRepositoryProvider.overrideWithValue(
              PlannerRepositoryImpl(),
            ),
          ],
        );

        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final router = GoRouter(
          initialLocation: '/planner',
          routes: [
            GoRoute(
              path: '/planner',
              builder: (context, state) => const TripPlannerFormScreen(),
            ),
            GoRoute(
              path: '/planner/itinerary',
              builder: (context, state) => const Scaffold(body: Text('Itinerary Results Screen')),
            ),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              routerConfig: router,
            ),
          ),
        );

        expect(find.text('AI Pilgrimage Planner'), findsOneWidget);
        expect(find.text('Select Pilgrimage Circuit'), findsOneWidget);
        expect(find.text('Mount Abu & Ambaji (Circuit)'), findsOneWidget);
        expect(find.text('Generate Itinerary'), findsOneWidget);

        // Scroll into view if needed and tap generate button
        await tester.scrollUntilVisible(
          find.text('Generate Itinerary'),
          500,
          scrollable: find.byType(Scrollable),
        );
        await tester.tap(find.text('Generate Itinerary'));
        await tester.pumpAndSettle();

        final state = container.read(plannerControllerProvider);
        expect(state.status, PlannerStatus.success);
        expect(find.text('Itinerary Results Screen'), findsOneWidget);
      },
    );

    testWidgets(
      'ItinerarySlotTile displays timings, activity tag and accessibility badge',
      (tester) async {
        const slot = ItinerarySlot(
          attractionId: 'gabbar-hill',
          attractionName: 'Gabbar Hill Temple',
          startTime: '14:00',
          endTime: '16:00',
          activityType: ActivityType.templeDarshan,
          notes: 'Akhand Jyot darshan',
          accessibilityNote: 'Ropeway avoids 999 stairs',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: ItinerarySlotTile(slot: slot)),
          ),
        );

        expect(find.text('Gabbar Hill Temple'), findsOneWidget);
        expect(find.text('14:00 - 16:00'), findsOneWidget);
        expect(find.text('Temple Darshan'), findsOneWidget);
        expect(find.text('Ropeway avoids 999 stairs'), findsOneWidget);
      },
    );

    testWidgets(
      'ItineraryViewScreen displays circuit name, timeline and budget bar',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            plannerRepositoryProvider.overrideWithValue(
              PlannerRepositoryImpl(),
            ),
          ],
        );

        // Preload state with generated plan
        final repo = PlannerRepositoryImpl();
        final plan = await repo.generateItinerary(
          const TripPlannerRequest(circuit: 'mount_abu', durationDays: 1),
        );

        container
            .read(plannerControllerProvider.notifier)
            .updateCircuit('mount_abu');
        await container
            .read(plannerControllerProvider.notifier)
            .generateItinerary();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: ItineraryViewScreen()),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text(plan.circuitName), findsOneWidget);
        expect(find.text('Dilwara Jain Temples'), findsOneWidget);
        expect(find.text('Estimated Trip Budget'), findsOneWidget);
        expect(find.text('Breakdown'), findsOneWidget);
      },
    );
  });
}
