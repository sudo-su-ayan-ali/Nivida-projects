import '../models/user_profile.dart';

abstract class IAuthRepository {
  /// Sign in with 1-Tap Google OAuth
  Future<UserProfile> signInWithGoogle();

  /// Sign in with username or email + password
  Future<UserProfile> signInWithIdentifierPassword({
    required String identifier,
    required String password,
  });

  /// Register a new account with email, username, and password
  Future<UserProfile> signUpWithEmailPassword({
    required String email,
    required String password,
    required String username,
    String? fullName,
  });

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
