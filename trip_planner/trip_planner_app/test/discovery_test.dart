import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trip_planner_app/app/localization/generated/app_localizations.dart';
import 'package:trip_planner_app/features/community/data/repositories/community_repository_impl.dart';
import 'package:trip_planner_app/features/community/presentation/controllers/community_controller.dart';
import 'package:trip_planner_app/features/discovery/data/repositories/discovery_repository_impl.dart';
import 'package:trip_planner_app/features/discovery/domain/models/attraction_model.dart';
import 'package:trip_planner_app/features/discovery/domain/models/destination_model.dart';
import 'package:trip_planner_app/features/discovery/presentation/controllers/discovery_controller.dart';
import 'package:trip_planner_app/features/discovery/presentation/screens/attraction_detail_screen.dart';
import 'package:trip_planner_app/features/discovery/presentation/screens/discovery_screen.dart';
import 'package:trip_planner_app/features/discovery/presentation/widgets/attraction_card.dart';

void main() {
  group('Discovery Domain Models Tests', () {
    test('DestinationModel correctly deserializes and supports trilingual localization', () {
      final json = {
        'id': 'dest-001',
        'name_en': 'Mount Abu',
        'name_hi': 'माउंट आबू',
        'name_gu': 'માઉન્ટ આબુ',
        'state': 'Rajasthan',
        'description_en': 'Hill station of Rajasthan',
        'description_hi': 'राजस्थान का हिल स्टेशन',
        'description_gu': 'રાજસ્થાનનું હિલ સ્ટેશન',
        'latitude': 24.59,
        'longitude': 72.71,
      };

      final dest = DestinationModel.fromJson(json);
      expect(dest.id, 'dest-001');
      expect(dest.localizedName('en'), 'Mount Abu');
      expect(dest.localizedName('hi'), 'माउंट आबू');
      expect(dest.localizedName('gu'), 'માઉન્ટ આબુ');
      expect(dest.localizedDescription('hi'), 'राजस्थान का हिल स्टेशन');
    });

    test(
      'AttractionModel parses darshan timings JSONB and computes elder support',
      () {
        final json = {
          'id': 'attr-001',
          'destination_id': 'dest-001',
          'name_en': 'Dilwara Jain Temples',
          'name_hi': 'दिलवाड़ा जैन मंदिर',
          'name_gu': 'દેલવાડા જૈન મંદિર',
          'category': 'temple',
          'latitude': 24.6042,
          'longitude': 72.7231,
          'opening_time': '06:00:00',
          'closing_time': '18:00:00',
          'step_count': 25,
          'wheelchair_accessible': true,
          'ropeway_available': false,
          'doli_available': true,
          'darshan_timings': [
            {
              'name_en': 'Morning Aarti',
              'name_hi': 'प्रातः आरती',
              'name_gu': 'પ્રાતઃ આરતી',
              'time': '06:00 - 12:00',
              'description_en': 'Daily morning prayer',
            },
          ],
        };

        final attr = AttractionModel.fromJson(json);
        expect(attr.id, 'attr-001');
        expect(attr.darshanTimings.length, 1);
        expect(attr.darshanTimings.first.time, '06:00 - 12:00');
        expect(attr.darshanTimings.first.localizedName('hi'), 'प्रातः आरती');
        expect(attr.hasElderSupport, isTrue);
        expect(attr.localizedName('gu'), 'દેલવાડા જૈન મંદિર');
      },
    );
  });

  group('DiscoveryRepository Tests', () {
    test(
      'Fallback repo returns pan-India destinations and master attractions',
      () async {
        final repo = DiscoveryRepositoryImpl();

        final destinations = await repo.getDestinations();
        expect(destinations.length, greaterThanOrEqualTo(10));
        expect(destinations.any((d) => d.nameEn == 'Mount Abu'), isTrue);
        expect(destinations.any((d) => d.nameEn == 'Ambaji'), isTrue);
        expect(destinations.any((d) => d.nameEn == 'Varanasi'), isTrue);

        final allAttractions = await repo.getAttractions();
        expect(allAttractions.length, greaterThanOrEqualTo(15));

        // Mount Abu attractions (5)
        final mountAbuAttractions = await repo.getAttractions(
          destinationId: destinations
              .firstWhere((d) => d.nameEn == 'Mount Abu')
              .id,
        );
        expect(mountAbuAttractions.length, 5);

        // Ambaji attractions (4)
        final ambajiAttractions = await repo.getAttractions(
          destinationId: destinations
              .firstWhere((d) => d.nameEn == 'Ambaji')
              .id,
        );
        expect(ambajiAttractions.length, 4);

        // Category filter for temples
        final temples = await repo.getAttractions(category: 'temple');
        expect(temples.every((a) => a.category == 'temple'), isTrue);
      },
    );

    test('getNearbyAttractions calculates proximity distance using Haversine fallback', () async {
      final repo = DiscoveryRepositoryImpl();
      // Pilgrims standing at Nakki Lake: lat 24.5936, lon 72.7058
      final nearby = await repo.getNearbyAttractions(
        userLat: 24.5936,
        userLng: 72.7058,
        radiusKm: 15.0,
      );

      expect(nearby.isNotEmpty, isTrue);
      expect(nearby.first.nameEn, 'Nakki Lake');
      expect(nearby.first.distanceKm, lessThanOrEqualTo(0.5));
    });

    test('getAttractionById returns matching attraction or null', () async {
      final repo = DiscoveryRepositoryImpl();
      final attr = await repo.getAttractionById(
        'b0000000-0000-0000-0000-000000000001',
      );
      expect(attr, isNotNull);
      expect(attr!.nameEn, 'Dilwara Jain Temples');

      final notFound = await repo.getAttractionById('non-existent-id');
      expect(notFound, isNull);
    });
  });

  group('DiscoveryController State Tests', () {
    test('Loads initial data and filters by destination, category, and search query', () async {
      final container = ProviderContainer(
        overrides: [
          discoveryRepositoryProvider.overrideWithValue(
            DiscoveryRepositoryImpl(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(discoveryControllerProvider.notifier);
      await controller.loadInitialData();

      var state = container.read(discoveryControllerProvider);
      expect(state.isLoading, isFalse);
      expect(state.attractions.length, greaterThanOrEqualTo(15));
      expect(state.filteredAttractions.length, greaterThanOrEqualTo(15));

      // Filter by Ambaji destination
      final ambajiId = state.destinations
          .firstWhere((d) => d.nameEn == 'Ambaji')
          .id;
      controller.selectDestination(ambajiId);
      state = container.read(discoveryControllerProvider);
      expect(state.filteredAttractions.length, 4);

      // Filter by category within Ambaji
      controller.selectCategory('heritage');
      state = container.read(discoveryControllerProvider);
      expect(state.filteredAttractions.length, 1);
      expect(state.filteredAttractions.first.nameEn, 'Mansarovar Kund');

      // Reset filters and test vernacular search
      controller.selectDestination(null);
      controller.selectCategory(null);
      controller.setSearchQuery('गब्बर'); // Hindi search for Gabbar
      state = container.read(discoveryControllerProvider);
      expect(state.filteredAttractions.length, 1);
      expect(state.filteredAttractions.first.nameEn, contains('Gabbar'));
    });
  });

  group('Discovery Presentation Widget Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    Widget buildTestApp(Widget child) {
      return ProviderScope(
        overrides: [
          discoveryRepositoryProvider.overrideWithValue(
            DiscoveryRepositoryImpl(),
          ),
          communityRepositoryProvider.overrideWithValue(
            CommunityRepositoryImpl(),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: child,
        ),
      );
    }

    testWidgets(
      'DiscoveryScreen displays search, circuit chips, and attraction cards',
      (tester) async {
        await tester.pumpWidget(buildTestApp(const DiscoveryScreen()));
        await tester.pumpAndSettle();

        // Verify search input field exists
        expect(find.byType(TextField), findsOneWidget);

        // Verify circuit pills
        expect(find.text('All Circuits'), findsOneWidget);
        expect(find.text('Mount Abu (Rajasthan)'), findsOneWidget);
        expect(find.text('Ambaji (Gujarat)'), findsOneWidget);

        // Verify category chips
        expect(find.text('Temples'), findsOneWidget);
        expect(find.text('Nature'), findsOneWidget);

        // Verify attraction cards rendered
        expect(find.byType(AttractionCard), findsWidgets);
        expect(find.text('Dilwara Jain Temples'), findsOneWidget);
      },
    );

    testWidgets(
      'AttractionDetailScreen displays Aarti schedule and elder guidance',
      (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            const AttractionDetailScreen(
              attractionId:
                  'b0000000-0000-0000-0000-000000000007', // Gabbar Hill
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify title
        expect(
          find.text('Gabbar Hill & Shaktipeeth Parikrama'),
          findsOneWidget,
        );

        // Verify elder accessibility section
        expect(find.text('Elder & Senior-Citizen Guidance'), findsOneWidget);
        expect(find.text('999 Steps'), findsOneWidget);
        expect(find.text('Ropeway (Udankhatola) Operational'), findsOneWidget);

        // Verify darshan timings section
        expect(find.text('Verified Aarti & Darshan Schedule'), findsOneWidget);
        expect(find.text('Akhand Jyot Darshan'), findsOneWidget);
        expect(find.text('06:30 - 19:30'), findsOneWidget);

        // Verify Action buttons
        expect(find.text('Get Directions'), findsOneWidget);
      },
    );
  });
}
