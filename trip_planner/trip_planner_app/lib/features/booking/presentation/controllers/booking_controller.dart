import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/booking_model.dart';
import '../../domain/models/dispute_model.dart';
import '../../domain/repositories/booking_repository.dart';
import '../../data/repositories/booking_repository_impl.dart';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  SupabaseClient? client;
  try {
    client = Supabase.instance.client;
  } catch (_) {
    client = null;
  }
  return BookingRepositoryImpl(client: client);
});

class BookingState {
  final bool isLoading;
  final String? errorMessage;
  final List<BookingModel> myBookings;
  final BookingModel? activeReservation;
  final Map<String, dynamic>? lastCancellationResult;

  const BookingState({
    this.isLoading = false,
    this.errorMessage,
    this.myBookings = const [],
    this.activeReservation,
    this.lastCancellationResult,
  });

  BookingState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<BookingModel>? myBookings,
    BookingModel? activeReservation,
    Map<String, dynamic>? lastCancellationResult,
  }) {
    return BookingState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      myBookings: myBookings ?? this.myBookings,
      activeReservation: activeReservation ?? this.activeReservation,
      lastCancellationResult: lastCancellationResult ?? this.lastCancellationResult,
    );
  }
}

class BookingController extends Notifier<BookingState> {
  late final BookingRepository _repository;

  @override
  BookingState build() {
    _repository = ref.read(bookingRepositoryProvider);
    // Load initial bookings asynchronously
    Future.microtask(() => loadMyBookings());
    return const BookingState(isLoading: true);
  }

  Future<void> loadMyBookings() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _repository.getMyBookings();
      state = state.copyWith(isLoading: false, myBookings: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<BookingModel?> createReservation({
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
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final booking = await _repository.createReservation(
        businessId: businessId,
        businessName: businessName,
        serviceName: serviceName,
        bookingType: bookingType,
        serviceDate: serviceDate,
        serviceTime: serviceTime,
        guestCount: guestCount,
        totalAmount: totalAmount,
        specialRequests: specialRequests,
      );

      final updatedList = [booking, ...state.myBookings];
      state = state.copyWith(
        isLoading: false,
        activeReservation: booking,
        myBookings: updatedList,
      );
      return booking;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<bool> confirmBookingWithPayment({
    required String bookingId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    String? razorpaySignature,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final confirmed = await _repository.confirmBookingWithPayment(
        bookingId: bookingId,
        razorpayPaymentId: razorpayPaymentId,
        razorpayOrderId: razorpayOrderId,
        razorpaySignature: razorpaySignature,
      );

      final updatedList = state.myBookings.map((b) => b.id == bookingId ? confirmed : b).toList();
      state = state.copyWith(
        isLoading: false,
        activeReservation: confirmed,
        myBookings: updatedList,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<Map<String, dynamic>?> cancelBooking({
    required String bookingId,
    String? reason,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await _repository.cancelBooking(
        bookingId: bookingId,
        reason: reason,
      );

      await loadMyBookings();
      state = state.copyWith(isLoading: false, lastCancellationResult: result);
      return result;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<DisputeModel?> submitDispute({
    required String bookingId,
    required String reason,
    required String description,
  }) async {
    try {
      final dispute = await _repository.submitDispute(
        bookingId: bookingId,
        reason: reason,
        description: description,
      );
      return dispute;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return null;
    }
  }
}

final bookingControllerProvider = NotifierProvider<BookingController, BookingState>(() {
  return BookingController();
});
