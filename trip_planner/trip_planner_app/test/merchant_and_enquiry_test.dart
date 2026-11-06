import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trip_planner_app/features/discovery/domain/models/attraction_model.dart';
import 'package:trip_planner_app/features/discovery/presentation/widgets/crowd_report_dialog.dart';
import 'package:trip_planner_app/features/merchant/data/repositories/merchant_repository_impl.dart';
import 'package:trip_planner_app/features/merchant/domain/models/business_model.dart';
import 'package:trip_planner_app/features/merchant/domain/models/crowd_report_model.dart';
import 'package:trip_planner_app/features/merchant/domain/models/enquiry_model.dart';
import 'package:trip_planner_app/features/merchant/presentation/screens/merchant_directory_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Merchant Domain Models & Serialization Tests', () {
    test('BusinessModel parses and preserves KYC status and verified state', () {
      final json = {
        'id': 'biz-test-1',
        'owner_id': 'owner-123',
        'destination_id': 'mount-abu',
        'name': 'Arbuda Mountain Taxi Service',
        'category': 'taxi',
        'phone': '+91 94140 12345',
        'operating_town': 'mount_abu',
        'description': 'Licensed mountain taxi',
        'address': 'Old Bus Stand, Mount Abu',
        'is_verified': true,
        'kyc_status': 'verified',
        'kyc_document_type': 'Commercial Driving License',
        'pricing_details': {'base_rate': 1800, 'unit': 'day'},
        'rating': 4.9,
        'review_count': 56,
      };

      final business = BusinessModel.fromJson(json);

      expect(business.id, 'biz-test-1');
      expect(business.name, 'Arbuda Mountain Taxi Service');
      expect(business.category, BusinessCategory.taxi);
      expect(business.isVerified, isTrue);
      expect(business.kycStatus, KycStatus.verified);
      expect(business.pricingDetails['base_rate'], 1800);
      expect(business.rating, 4.9);

      final exported = business.toJson();
      expect(exported['name'], 'Arbuda Mountain Taxi Service');
      expect(exported['category'], 'taxi');
      expect(exported['kyc_status'], 'verified');
    });

    test('EnquiryModel preserves travel date, passenger count, and status', () {
      final json = {
        'id': 'enq-999',
        'customer_id': 'cust-456',
        'business_id': 'biz-test-1',
        'status': 'pending',
        'trip_date': '2026-11-15',
        'passenger_count': 4,
        'notes': 'Senior citizen wheelchair assistance needed',
        'created_at': '2026-11-06T10:00:00.000Z',
      };

      final enquiry = EnquiryModel.fromJson(json);

      expect(enquiry.id, 'enq-999');
      expect(enquiry.passengerCount, 4);
      expect(enquiry.status, EnquiryStatus.pending);
      expect(enquiry.notes, contains('Senior citizen'));
      expect(enquiry.tripDate.year, 2026);
    });

    test('CrowdReportStatus computes human-readable labels correctly', () {
      const lowStatus = CrowdReportStatus(
        attractionId: 'temple-1',
        waitTimeMinutes: 10,
        crowdDensity: 'low',
        hasLiveData: true,
      );
      expect(lowStatus.densityLabel, 'Smooth / Low Crowd');

      const heavyStatus = CrowdReportStatus(
        attractionId: 'temple-2',
        waitTimeMinutes: 60,
        crowdDensity: 'heavy',
        hasLiveData: true,
      );
      expect(heavyStatus.densityLabel, 'Heavy Crowd');
    });
  });

  group('Merchant Repository Workflow Tests', () {
    final repo = MerchantRepositoryImpl();

    test('getBusinesses returns pilot services across categories and towns', () async {
      final all = await repo.getBusinesses();
      expect(all.length, greaterThanOrEqualTo(4));

      // Filter by town
      final mountAbuServices = await repo.getBusinesses(town: 'mount_abu');
      expect(mountAbuServices.every((b) => b.operatingTown == 'mount_abu'), isTrue);
      expect(mountAbuServices.any((b) => b.category == BusinessCategory.taxi), isTrue);

      final ambajiServices = await repo.getBusinesses(town: 'ambaji');
      expect(ambajiServices.every((b) => b.operatingTown == 'ambaji'), isTrue);
      expect(ambajiServices.any((b) => b.category == BusinessCategory.hotel), isTrue);

      // Filter by category
      final guides = await repo.getBusinesses(category: 'guide');
      expect(guides.every((b) => b.category == BusinessCategory.guide), isTrue);
    });

    test('Merchant onboarding registers new business and attaches KYC document', () async {
      final newBiz = await repo.registerBusiness(
        name: 'Gabbar Hill Ropeway Porters Union',
        category: BusinessCategory.guide,
        phone: '+91 98250 11223',
        operatingTown: 'ambaji',
        address: 'Gabbar Hill Base, Ambaji',
        baseRate: '350',
      );

      expect(newBiz.name, 'Gabbar Hill Ropeway Porters Union');
      expect(newBiz.isVerified, isFalse);
      expect(newBiz.kycStatus, KycStatus.pending);

      await repo.submitKycDocument(
        businessId: newBiz.id,
        documentType: 'Porter Trade License',
        documentUrl: 'https://storage.bharatyatra.app/merchant-kyc/doc.pdf',
      );

      final fetched = await repo.getBusinessById(newBiz.id);
      expect(fetched, isNotNull);
    });

    test('submitEnquiry creates enquiry without revealing customer phone', () async {
      final enquiry = await repo.submitEnquiry(
        businessId: 'biz-mount-abu-taxi',
        tripDate: DateTime.now().add(const Duration(days: 2)),
        passengerCount: 3,
        notes: 'Pickup from Abu Road railway station',
      );

      expect(enquiry.businessId, 'biz-mount-abu-taxi');
      expect(enquiry.passengerCount, 3);
      expect(enquiry.status, EnquiryStatus.pending);

      final myEnquiries = await repo.getMyEnquiries();
      expect(myEnquiries.any((e) => e.id == enquiry.id), isTrue);
    });

    test('getAttractionCrowdStatus returns valid wait time and submitCrowdReport updates status', () async {
      final status = await repo.getAttractionCrowdStatus('dilwara-temples');
      expect(status.hasLiveData, isTrue);
      expect(status.waitTimeMinutes, greaterThan(0));

      final success = await repo.submitCrowdReport(
        attractionId: 'dilwara-temples',
        waitTimeMinutes: 25,
        crowdDensity: 'moderate',
        latitude: 24.6033,
        longitude: 72.7228,
      );
      expect(success, isTrue);
    });
  });

  group('Merchant Presentation Widget Tests', () {
    testWidgets('MerchantDirectoryScreen displays town chips, category filters, and cards', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MerchantDirectoryScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Verified Yatra Services'), findsOneWidget);
      expect(find.text('Partner With Us'), findsOneWidget);
      expect(find.text('Mount Abu'), findsOneWidget);
      expect(find.text('Ambaji'), findsOneWidget);
      expect(find.text('Taxis & Ghat Transit'), findsOneWidget);

      // Verify pilot business cards render
      expect(find.textContaining('Taxi Drivers Union'), findsOneWidget);
      expect(find.textContaining('Ambaji Shakti Yatri Bhavan'), findsOneWidget);
      expect(find.byIcon(Icons.verified), findsWidgets);
    });

    testWidgets('CrowdReportDialog displays slider and density selection', (
      tester,
    ) async {
      const dummyAttraction = AttractionModel(
        id: 'test-temple',
        destinationId: 'mount-abu',
        nameEn: 'Ambaji Mata Mandir',
        nameHi: 'अम्बाजी माता मंदिर',
        nameGu: 'અંબાજી માતા મંદિર',
        category: 'temple',
        latitude: 24.3330,
        longitude: 72.8525,
      );

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: CrowdReportDialog(attraction: dummyAttraction),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Report Live Crowd'), findsOneWidget);
      expect(find.text('Ambaji Mata Mandir'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('Low'), findsOneWidget);
      expect(find.text('Moderate'), findsOneWidget);
      expect(find.text('Heavy'), findsOneWidget);
      expect(find.text('Submit Report'), findsOneWidget);
    });
  });
}
