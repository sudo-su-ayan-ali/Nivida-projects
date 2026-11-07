import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trip_planner_app/features/innovations/domain/models/chat_message.dart';
import 'package:trip_planner_app/features/innovations/domain/models/aarti_schedule_model.dart';
import 'package:trip_planner_app/features/innovations/domain/models/accessibility_profile.dart';
import 'package:trip_planner_app/features/innovations/domain/repositories/innovations_repository.dart';
import 'package:trip_planner_app/features/innovations/data/repositories/innovations_repository_impl.dart';
import 'package:trip_planner_app/features/innovations/presentation/controllers/innovations_controller.dart';
import 'package:trip_planner_app/features/innovations/presentation/screens/yatra_mitra_chat_screen.dart';
import 'package:trip_planner_app/features/innovations/presentation/screens/live_aarti_screen.dart';
import 'package:trip_planner_app/features/innovations/presentation/widgets/emergency_sos_dialog.dart';

void main() {
  group('Sprint 8 Sacred Innovations Domain Model Tests', () {
    test('AartiScheduleItem calculates formatted time and remaining duration correctly', () {
      const item = AartiScheduleItem(
        templeId: 'attr-ambaji-temple',
        templeName: 'Ambaji Mata Temple',
        operatingTown: 'ambaji',
        ritualType: RitualType.manglaAarti,
        hour: 7,
        minute: 30,
      );

      expect(item.formattedTime, equals('7:30 AM'));
      expect(item.isDoorsClosed, isFalse);

      final diff = item.timeRemaining;
      expect(diff.isNegative, isFalse);
    });

    test('AartiScheduleItem flags doors closed during Rajbhog ritual', () {
      const rajbhog = AartiScheduleItem(
        templeId: 'attr-ambaji-temple',
        templeName: 'Ambaji Mata Temple',
        operatingTown: 'ambaji',
        ritualType: RitualType.rajbhog,
        hour: 11,
        minute: 30,
        isDoorsClosed: true,
        durationMinutes: 60,
      );

      expect(rajbhog.isDoorsClosed, isTrue);
      expect(rajbhog.durationMinutes, equals(60));
    });

    test('AccessibilityProfile stores step count, ropeway, and doli rates', () {
      const profile = AccessibilityProfile(
        attractionId: 'attr-gabbar-hill',
        attractionName: 'Gabbar Hill',
        totalStairs: 999,
        hasRopeway: true,
        hasDoliService: true,
        doliApprovedRate: 1200.0,
        elderGuidanceNotes: 'Use ropeway for seniors',
      );

      expect(profile.totalStairs, equals(999));
      expect(profile.hasRopeway, isTrue);
      expect(profile.doliApprovedRate, equals(1200.0));
      expect(profile.hasWheelchairAccess, isFalse);
    });
  });

  group('Innovations Repository Intelligence & Query Tests', () {
    late InnovationsRepository repository;

    setUp(() {
      repository = InnovationsRepositoryImpl();
    });

    test('sendYatraMitraMessage detects senior/elder constraints and recommends ropeway/doli', () async {
      final reply = await repository.sendYatraMitraMessage(
        prompt: 'Traveling with my 70 year old mother who has knee problems',
        history: [],
      );

      expect(reply.sender, equals(MessageSender.ai));
      expect(reply.text, contains('Senior & Elderly Pilgrims'));
      expect(reply.text, contains('Ropeway'));
      expect(reply.text, contains('Doli & Palki'));
    });

    test('sendYatraMitraMessage provides strict Chauvihar and Jain rules upon query', () async {
      final reply = await repository.sendYatraMitraMessage(
        prompt: 'Where can we eat pure Jain food before sunset?',
        history: [],
      );

      expect(reply.sender, equals(MessageSender.ai));
      expect(reply.text, contains('Satvik & Jain Pilgrimage Dining'));
      expect(reply.text, contains('Chauvihar Rules'));
      expect(reply.text, contains('Zero Root Vegetables'));
    });

    test('sendYatraMitraMessage synthesizes customized itinerary on prompt', () async {
      final reply = await repository.sendYatraMitraMessage(
        prompt: 'Generate an itinerary for Ambaji and Mount Abu',
        history: [],
      );

      expect(reply.generatedItinerary, isNotNull);
      expect(reply.generatedItinerary!['elderOptimized'], isTrue);
      expect(reply.text, contains('Sacred Pilgrimage Itinerary Generated'));
    });

    test('getEmergencyBeacon returns accurate location and reunion point', () {
      final mountAbuBeacon = repository.getEmergencyBeacon(lat: 24.60);
      expect(mountAbuBeacon.reunionPoint, contains('Mount Abu Municipal Clock Tower'));
      expect(mountAbuBeacon.emergencyPoliceNumber, equals('112'));

      final ambajiBeacon = repository.getEmergencyBeacon(lat: 24.33);
      expect(ambajiBeacon.nearestLandmark, contains('Ambaji'));
      expect(ambajiBeacon.prefilledSmsText, contains('EMERGENCY PILGRIM SOS'));
    });
  });

  group('Sprint 8 Presentation Widget Tests', () {
    testWidgets('YatraMitraChatScreen renders trust banner, message input, and quick chips', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: YatraMitraChatScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Yatra Mitra'), findsOneWidget);
      expect(find.text('Sacred Pilgrimage AI Companion'), findsOneWidget);
      expect(find.textContaining('Sacred Rule Engine Active'), findsOneWidget);
      expect(find.text('Traveling with senior citizens'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('LiveAartiScreen displays temple schedules and countdown cards', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LiveAartiScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Live Aarti & Kapat Timings'), findsOneWidget);
      expect(find.text('All Circuits'), findsOneWidget);
      expect(find.text('Ambaji Shaktipeeth'), findsOneWidget);
      expect(find.text('Mount Abu'), findsOneWidget);
      expect(find.text('Ambaji Mata Temple (Main Shrine)'), findsWidgets);
    });

    testWidgets('EmergencySosDialog renders offline SMS beacon and reunion points', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: EmergencySosDialog(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Pilgrim Emergency SOS'), findsOneWidget);
      expect(find.textContaining('without mobile internet'), findsOneWidget);
      expect(find.text('Send SMS Beacon'), findsOneWidget);
    });
  });
}
