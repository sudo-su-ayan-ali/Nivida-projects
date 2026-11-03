import '../models/user_profile.dart';

abstract class IAuthRepository {
  /// Sign in with 1-Tap Google OAuth
  Future<UserProfile> signInWithGoogle();

  /// Complete first-time pilgrim onboarding profile
  Future<UserProfile> completeUserProfile({
    required String phone,
    required String fullName,
    required String homeCity,
    required String dietaryPreference,
    required bool hasSeniorsOrChildren,
  });

  /// Get currently active user profile, or null if unauthenticated
  Future<UserProfile?> getCurrentUserProfile();

  /// Sign out current session
  Future<void> signOut();

  /// Stream auth state changes
  Stream<UserProfile?> authStateChanges();
}
