import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/booking_model.dart';
import '../../domain/models/dispute_model.dart';
import '../../domain/repositories/booking_repository.dart';

class BookingRepositoryImpl implements BookingRepository {
  final SupabaseClient? client;

  // Local fallback storage for offline, mock, and test runs
  final List<BookingModel> _mockBookings = [];
  final List<DisputeModel> _mockDisputes = [];

  BookingRepositoryImpl({this.client}) {
    _initSampleMockBookings();
  }

  void _initSampleMockBookings() {
    final now = DateTime.now();
    _mockBookings.addAll([
      BookingModel(
        id: 'bk-mock-001',
        customerId: 'usr-pilgrim-current',
        businessId: 'biz-001',
        businessName: 'Hotel Hillock & Heritage Suites',
        serviceType: 'hotel',
        serviceName: 'Deluxe Valley View Suite',
        serviceDate: now.add(const Duration(days: 3)),
        serviceTime: '14:00',
        passengerCount: 2,
        totalAmount: 4500.0,
        currency: 'INR',
        status: BookingStatus.confirmed,
        razorpayOrderId: 'order_NYz8921Bca01',
        razorpayPaymentId: 'pay_NYz9811Cda99',
        specialRequests: 'Quiet upper floor room requested',
        createdAt: now.subtract(const Duration(hours: 4)),
        updatedAt: now.subtract(const Duration(hours: 4)),
      ),
      BookingModel(
        id: 'bk-mock-002',
        customerId: 'usr-pilgrim-current',
        businessId: 'biz-002',
        businessName: 'Ambaji VIP Bhawan & Bhojanalaya',
        serviceType: 'hotel',
        serviceName: 'VIP Darshan Pass & Satvik Thali',
        serviceDate: now.add(const Duration(days: 1, hours: 2)),
        serviceTime: '09:00',
        passengerCount: 4,
        totalAmount: 1200.0,
        currency: 'INR',
        status: BookingStatus.confirmed,
        razorpayOrderId: 'order_AB7719Bca02',
        razorpayPaymentId: 'pay_AB8829Cda88',
        specialRequests: 'Elderly assistance required',
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    ]);
  }

  @override
  Future<List<BookingModel>> getMyBookings() async {
    final currentUserId = client?.auth.currentUser?.id;

    if (client != null && currentUserId != null) {
      try {
        final response = await client!
            .from('bookings')
            .select()
            .eq('customer_id', currentUserId)
            .order('created_at', ascending: false);

        return (response as List<dynamic>)
            .map((e) => BookingModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        // Fall back to mock bookings if network/table not deployed yet
      }
    }

    return List.unmodifiable(_mockBookings);
  }

  @override
  Future<BookingModel> createReservation({
    required String businessId,
    required String businessName,
    required String serviceName,
    required String bookingType,
    required DateTime serviceDate,
    required String serviceTime,
    required int guestCount,
    required double totalAmount,
    String? specialRequests,
  }) async {
    final currentUserId = client?.auth.currentUser?.id ?? 'usr-pilgrim-current';

    final uuidRegex = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
    if (client != null &&
        client!.auth.currentUser != null &&
        uuidRegex.hasMatch(businessId)) {
      final dynamic rpcResult = await client!.rpc<dynamic>('create_booking_reservation', params: {
        'p_business_id': businessId,
        'p_service_type': bookingType,
        'p_service_date': serviceDate.toIso8601String().split('T')[0],
        'p_passenger_count': guestCount,
        'p_total_amount': totalAmount,
        'p_special_requests': specialRequests,
      });

      if (rpcResult != null) {
        final data = rpcResult is String ? jsonDecode(rpcResult) : rpcResult;
        if (data is Map && data['success'] == true) {
          if (data['booking'] is Map) {
            return BookingModel.fromJson(
                Map<String, dynamic>.from(data['booking'] as Map));
          }
          final bookingId = data['booking_id']?.toString();
          if (bookingId != null && bookingId.isNotEmpty) {
            final row = await client!
                .from('bookings')
                .select()
                .eq('id', bookingId)
                .single();
            return BookingModel.fromJson(Map<String, dynamic>.from(row));
          }
        } else if (data is Map) {
          throw Exception(data['error'] ?? 'Capacity limit exceeded');
        }
      }
      throw Exception('Failed to create booking on server');
    }

    // Local reservation mock
    final now = DateTime.now();
    final newBooking = BookingModel(
      id: 'bk-${now.millisecondsSinceEpoch}',
      customerId: currentUserId,
      businessId: businessId,
      businessName: businessName,
      serviceName: serviceName,
      serviceType: bookingType,
      serviceDate: serviceDate,
      serviceTime: serviceTime,
      passengerCount: guestCount,
      totalAmount: totalAmount,
      currency: 'INR',
      status: BookingStatus.pendingPayment,
      expiresAt: now.add(const Duration(minutes: 15)),
      specialRequests: specialRequests,
      createdAt: now,
      updatedAt: now,
    );

    _mockBookings.insert(0, newBooking);
    return newBooking;
  }

  @override
  Future<BookingModel> confirmBookingWithPayment({
    required String bookingId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    String? razorpaySignature,
  }) async {
    if (client != null) {
      try {
        final response = await client!
            .from('bookings')
            .update({
              'status': 'confirmed',
              'razorpay_payment_id': razorpayPaymentId,
              'razorpay_order_id': razorpayOrderId,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', bookingId)
            .select()
            .single();

        return BookingModel.fromJson(Map<String, dynamic>.from(response));
      } catch (_) {
        // Fallback to in-memory update
      }
    }

    final index = _mockBookings.indexWhere((b) => b.id == bookingId);
    if (index >= 0) {
      final updated = _mockBookings[index].copyWith(
        status: BookingStatus.confirmed,
        razorpayPaymentId: razorpayPaymentId,
        razorpayOrderId: razorpayOrderId,
        razorpaySignature: razorpaySignature,
        updatedAt: DateTime.now(),
      );
      _mockBookings[index] = updated;
      return updated;
    }

    throw Exception('Booking with ID $bookingId not found.');
  }

  @override
  Future<Map<String, dynamic>> cancelBooking({
    required String bookingId,
    String? reason,
  }) async {
    if (client != null) {
      try {
        final dynamic rpcResult = await client!.rpc<dynamic>('cancel_booking_with_refund', params: {
          'p_booking_id': bookingId,
          'p_cancellation_reason': reason ?? 'User requested cancellation',
        });

        if (rpcResult != null) {
          final data = rpcResult is String ? jsonDecode(rpcResult) : rpcResult;
          return Map<String, dynamic>.from(data as Map);
        }
      } catch (_) {
        // Fallback to local calculation
      }
    }

    // Local cancellation & refund tier calculation
    final index = _mockBookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) {
      throw Exception('Booking $bookingId not found.');
    }

    final booking = _mockBookings[index];
    final now = DateTime.now();

    final parts = booking.serviceTime.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 12 : 12;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final serviceDateTime = DateTime(
      booking.serviceDate.year,
      booking.serviceDate.month,
      booking.serviceDate.day,
      hour,
      minute,
    );

    final hoursRemaining = serviceDateTime.difference(now).inMinutes / 60.0;
    double refundPercent = 0.0;
    if (hoursRemaining >= 24.0) {
      refundPercent = 100.0;
    } else if (hoursRemaining >= 12.0) {
      refundPercent = 50.0;
    } else {
      refundPercent = 0.0;
    }

    final refundAmount = (booking.totalAmount * (refundPercent / 100.0));

    final updated = booking.copyWith(
      status: refundAmount > 0 ? BookingStatus.refunded : BookingStatus.cancelled,
      cancellationReason: reason ?? 'User requested cancellation',
      refundAmount: refundAmount,
      refundStatus: refundAmount > 0 ? 'processed' : 'non_refundable',
      updatedAt: now,
    );

    _mockBookings[index] = updated;

    return {
      'success': true,
      'booking_id': bookingId,
      'hours_remaining': hoursRemaining,
      'refund_percentage': refundPercent,
      'refund_amount': refundAmount,
      'status': updated.status.value,
    };
  }

  @override
  Future<DisputeModel> submitDispute({
    required String bookingId,
    required String reason,
    required String description,
  }) async {
    final currentUserId = client?.auth.currentUser?.id ?? 'usr-pilgrim-current';

    if (client != null && client!.auth.currentUser != null) {
      final uuidRegex = RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
      if (!uuidRegex.hasMatch(bookingId)) {
        throw Exception(
            'Sample/demo bookings cannot be disputed. Please create a real booking first.');
      }
      final response = await client!
          .from('disputes')
          .insert({
            'booking_id': bookingId,
            'complainant_id': currentUserId,
            'reason': reason,
            'description': description,
            'status': 'open',
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return DisputeModel.fromJson(Map<String, dynamic>.from(response));
    }

    final newDispute = DisputeModel(
      id: 'disp-${DateTime.now().millisecondsSinceEpoch}',
      bookingId: bookingId,
      complainantId: currentUserId,
      reason: reason,
      description: description,
      status: DisputeStatus.open,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _mockDisputes.add(newDispute);
    return newDispute;
  }

  @override
  Future<List<DisputeModel>> getDisputesForBooking(String bookingId) async {
    if (client != null) {
      try {
        final response = await client!
            .from('disputes')
            .select()
            .eq('booking_id', bookingId)
            .order('created_at', ascending: false);

        return (response as List<dynamic>)
            .map((e) => DisputeModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        // Fallback to local
      }
    }

    return _mockDisputes.where((d) => d.bookingId == bookingId).toList();
  }
}
