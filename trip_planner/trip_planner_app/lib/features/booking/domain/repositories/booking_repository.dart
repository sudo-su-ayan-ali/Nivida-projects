import '../models/booking_model.dart';
import '../models/dispute_model.dart';

abstract class BookingRepository {
  /// Fetch all bookings for the currently authenticated user
  Future<List<BookingModel>> getMyBookings();

  /// Create an atomic booking reservation with 15-minute slot lock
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
  });

  /// Confirm a reservation after successful payment verification
  Future<BookingModel> confirmBookingWithPayment({
    required String bookingId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    String? razorpaySignature,
  });

  /// Cancel a booking and compute tiered refund
  Future<Map<String, dynamic>> cancelBooking({
    required String bookingId,
    String? reason,
  });

  /// Submit a grievance / dispute for a reservation
  Future<DisputeModel> submitDispute({
    required String bookingId,
    required String reason,
    required String description,
  });

  /// Get disputes for a specific booking
  Future<List<DisputeModel>> getDisputesForBooking(String bookingId);
}
