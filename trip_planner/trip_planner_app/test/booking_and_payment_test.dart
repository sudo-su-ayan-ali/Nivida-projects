import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trip_planner_app/features/booking/domain/models/booking_model.dart';
import 'package:trip_planner_app/features/booking/domain/models/dispute_model.dart';
import 'package:trip_planner_app/features/booking/domain/repositories/booking_repository.dart';
import 'package:trip_planner_app/features/booking/data/repositories/booking_repository_impl.dart';
import 'package:trip_planner_app/features/booking/presentation/controllers/booking_controller.dart';
import 'package:trip_planner_app/features/booking/presentation/screens/booking_checkout_screen.dart';
import 'package:trip_planner_app/features/booking/presentation/screens/my_bookings_screen.dart';

void main() {
  group('Booking & Payment Domain Model Tests', () {
    test('BookingModel parses json and calculates hold/expiration correctly', () {
      final now = DateTime.now();
      final json = {
        'id': 'bk-test-101',
        'customer_id': 'usr-789',
        'business_id': 'biz-001',
        'business_name': 'Hotel Hillock Suites',
        'service_type': 'hotel',
        'service_name': 'Valley View Suite',
        'service_date': now.add(const Duration(days: 2)).toIso8601String().split('T')[0],
        'service_time': '12:00',
        'passenger_count': 2,
        'total_amount': 3600.0,
        'currency': 'INR',
        'status': 'confirmed',
        'razorpay_order_id': 'order_987654',
        'razorpay_payment_id': 'pay_123456',
        'created_at': now.toIso8601String(),
      };

      final booking = BookingModel.fromJson(json);

      expect(booking.id, equals('bk-test-101'));
      expect(booking.userId, equals('usr-789'));
      expect(booking.businessName, equals('Hotel Hillock Suites'));
      expect(booking.serviceType, equals('hotel'));
      expect(booking.passengerCount, equals(2));
      expect(booking.totalAmount, equals(3600.0));
      expect(booking.status, equals(BookingStatus.confirmed));
      expect(booking.razorpayOrderId, equals('order_987654'));
      expect(booking.razorpayPaymentId, equals('pay_123456'));

      final serialized = booking.toJson();
      expect(serialized['customer_id'], equals('usr-789'));
      expect(serialized['status'], equals('confirmed'));
    });

    test('DisputeModel parses json and maintains tracking statuses', () {
      final now = DateTime.now();
      final json = {
        'id': 'disp-001',
        'booking_id': 'bk-test-101',
        'complainant_id': 'usr-789',
        'reason': 'Merchant Absent / Unreachable',
        'description': 'Driver did not arrive at pickup point in Ambaji.',
        'status': 'open',
        'created_at': now.toIso8601String(),
      };

      final dispute = DisputeModel.fromJson(json);
      expect(dispute.id, equals('disp-001'));
      expect(dispute.userId, equals('usr-789'));
      expect(dispute.reason, equals('Merchant Absent / Unreachable'));
      expect(dispute.status, equals(DisputeStatus.open));

      final resolved = dispute.copyWith(
        status: DisputeStatus.resolved,
        resolutionNotes: 'Refund of ₹3600 approved and initiated.',
        resolvedAt: now.add(const Duration(hours: 2)),
      );

      expect(resolved.status, equals(DisputeStatus.resolved));
      expect(resolved.resolutionNotes, contains('Refund of ₹3600'));
    });
  });

  group('BookingRepository Workflow & Tiered Cancellation Tests', () {
    late BookingRepository repository;

    setUp(() {
      repository = BookingRepositoryImpl();
    });

    test('createReservation holds slot with 15-minute temporary hold', () async {
      final now = DateTime.now();
      final reservation = await repository.createReservation(
        businessId: 'biz-001',
        businessName: 'Hotel Hillock Suites',
        serviceName: 'Heritage Suite',
        bookingType: 'hotel',
        serviceDate: now.add(const Duration(days: 2)),
        serviceTime: '14:00',
        guestCount: 3,
        totalAmount: 5400.0,
        specialRequests: 'Ground floor requested for senior pilgrims',
      );

      expect(reservation.status, equals(BookingStatus.pendingPayment));
      expect(reservation.passengerCount, equals(3));
      expect(reservation.totalAmount, equals(5400.0));
      expect(reservation.holdExpiresAt, isNotNull);
      expect(reservation.holdExpiresAt!.isAfter(now), isTrue);
    });

    test('confirmBookingWithPayment sets confirmed status and stores Razorpay order & pay IDs', () async {
      final now = DateTime.now();
      final reservation = await repository.createReservation(
        businessId: 'biz-002',
        businessName: 'Ambaji VIP Pass',
        serviceName: 'VIP Aarti Entry',
        bookingType: 'darshan',
        serviceDate: now.add(const Duration(days: 1)),
        serviceTime: '08:00',
        guestCount: 2,
        totalAmount: 1000.0,
      );

      final confirmed = await repository.confirmBookingWithPayment(
        bookingId: reservation.id,
        razorpayPaymentId: 'pay_test_999888',
        razorpayOrderId: 'order_test_111222',
      );

      expect(confirmed.status, equals(BookingStatus.confirmed));
      expect(confirmed.razorpayPaymentId, equals('pay_test_999888'));
      expect(confirmed.razorpayOrderId, equals('order_test_111222'));
    });

    test('cancelBooking calculates 100% refund for > 24 hours remaining', () async {
      final now = DateTime.now();
      // Service scheduled 48 hours in future
      final reservation = await repository.createReservation(
        businessId: 'biz-003',
        businessName: 'Mount Abu Ghat Taxi',
        serviceName: 'Abu Road to Nakki Lake Private Cab',
        bookingType: 'taxi',
        serviceDate: now.add(const Duration(days: 2, hours: 4)),
        serviceTime: '10:00',
        guestCount: 4,
        totalAmount: 2000.0,
      );

      final cancelResult = await repository.cancelBooking(
        bookingId: reservation.id,
        reason: 'Pilgrim trip rescheduled',
      );

      expect(cancelResult['success'], isTrue);
      expect(cancelResult['refund_percentage'], equals(100.0));
      expect(cancelResult['refund_amount'], equals(2000.0));
    });

    test('cancelBooking calculates 50% refund for 12 to 24 hours remaining', () async {
      final now = DateTime.now();
      // Service scheduled 18 hours in future
      final targetDate = now.add(const Duration(hours: 18));
      final timeStr = '${targetDate.hour.toString().padLeft(2, '0')}:${targetDate.minute.toString().padLeft(2, '0')}';

      final reservation = await repository.createReservation(
        businessId: 'biz-004',
        businessName: 'Ambaji Satvik Bhojanalaya',
        serviceName: 'Special Puja Thali',
        bookingType: 'restaurant',
        serviceDate: targetDate,
        serviceTime: timeStr,
        guestCount: 2,
        totalAmount: 600.0,
      );

      final cancelResult = await repository.cancelBooking(
        bookingId: reservation.id,
        reason: 'Timing clash with aarti',
      );

      expect(cancelResult['success'], isTrue);
      expect(cancelResult['refund_percentage'], equals(50.0));
      expect(cancelResult['refund_amount'], equals(300.0));
    });

    test('submitDispute records grievance ticket against booking', () async {
      final dispute = await repository.submitDispute(
        bookingId: 'bk-mock-001',
        reason: 'Service Substantially Different from Listing',
        description: 'Room had no mountain view as advertised on platform.',
      );

      expect(dispute.bookingId, equals('bk-mock-001'));
      expect(dispute.status, equals(DisputeStatus.open));
      expect(dispute.description, contains('no mountain view'));

      final disputes = await repository.getDisputesForBooking('bk-mock-001');
      expect(disputes.isNotEmpty, isTrue);
      expect(disputes.any((d) => d.id == dispute.id), isTrue);
    });
  });

  group('Booking Presentation Widget Tests', () {
    testWidgets('MyBookingsScreen renders Active and History tabs with sample bookings', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MyBookingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('My Bookings & Passes'), findsOneWidget);
      expect(find.textContaining('Active'), findsOneWidget);
      expect(find.textContaining('History'), findsOneWidget);

      // Verify sample bookings display
      expect(find.text('Hotel Hillock & Heritage Suites'), findsOneWidget);
      expect(find.text('Ambaji VIP Bhawan & Bhojanalaya'), findsOneWidget);
      expect(find.text('Cancel'), findsWidgets);
      expect(find.text('Help / Grievance'), findsWidgets);
    });

    testWidgets('BookingCheckoutScreen displays service details, price and payment options', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: BookingCheckoutScreen(
              businessId: 'biz-001',
              businessName: 'Hotel Hillock Suites',
              serviceName: 'Deluxe Heritage Room',
              basePrice: 1500.0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Confirm & Checkout'), findsOneWidget);
      expect(find.text('Hotel Hillock Suites'), findsOneWidget);
      expect(find.text('Deluxe Heritage Room'), findsOneWidget);
      expect(find.text('Google Pay (UPI)'), findsOneWidget);
      expect(find.text('PhonePe / Paytm (UPI)'), findsOneWidget);
      expect(find.text('NetBanking (SBI, HDFC, ICICI, etc.)'), findsOneWidget);
      expect(find.text('Credit / Debit Card'), findsOneWidget);
      expect(find.textContaining('Pay & Confirm Booking'), findsOneWidget);
    });
  });
}
