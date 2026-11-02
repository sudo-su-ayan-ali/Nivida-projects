import '../models/user_profile.dart';

abstract class IAuthRepository {
  /// Send SMS OTP to 10-digit Indian mobile number
  Future<void> sendOtp({required String phoneNumber});

  /// Verify 6-digit OTP code sent to the phone number
  Future<UserProfile> verifyOtp({
    required String phoneNumber,
    required String token,
  });

  /// Get currently active user profile, or null if unauthenticated
  Future<UserProfile?> getCurrentUserProfile();

  /// Sign out current session
  Future<void> signOut();

  /// Stream auth state changes
  Stream<UserProfile?> authStateChanges();
}
