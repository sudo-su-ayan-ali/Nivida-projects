import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/auth_state.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/repositories/auth_repository_impl.dart';

class AuthController extends Notifier<AuthState> {
  IAuthRepository get _authRepository => ref.read(authRepositoryProvider);
  StreamSubscription<UserProfile?>? _authSubscription;

  @override
  AuthState build() {
    _authSubscription?.cancel();
    _authSubscription = _authRepository.authStateChanges().listen((
      UserProfile? profile,
    ) {
      if (profile != null) {
        if (!profile.profileCompleted) {
          state = AuthNeedsProfileCompletion(profile);
        } else {
          state = AuthAuthenticated(profile);
        }
      } else {
        state = const AuthUnauthenticated();
      }
    });

    ref.onDispose(() {
      _authSubscription?.cancel();
    });

    Future.microtask(() => checkInitialSession());
    return const AuthUnauthenticated();
  }

  Future<void> checkInitialSession() async {
    try {
      final profile = await _authRepository.getCurrentUserProfile();
      if (profile != null) {
        if (!profile.profileCompleted) {
          state = AuthNeedsProfileCompletion(profile);
        } else {
          state = AuthAuthenticated(profile);
        }
      } else {
        state = const AuthUnauthenticated();
      }
    } catch (_) {
      state = const AuthUnauthenticated();
    }
  }

  Future<bool> signInWithGoogle() async {
    state = const AuthLoading(message: 'Connecting to Google...');
    try {
      final profile = await _authRepository.signInWithGoogle();
      if (!profile.profileCompleted) {
        state = AuthNeedsProfileCompletion(profile);
      } else {
        state = AuthAuthenticated(profile);
      }
      return true;
    } catch (e) {
      state = AuthErrorState(message: e.toString());
      return false;
    }
  }

  Future<bool> signInWithIdentifierPassword({
    required String identifier,
    required String password,
  }) async {
    state = const AuthLoading(message: 'Signing in...');
    try {
      final profile = await _authRepository.signInWithIdentifierPassword(
        identifier: identifier,
        password: password,
      );
      if (!profile.profileCompleted) {
        state = AuthNeedsProfileCompletion(profile);
      } else {
        state = AuthAuthenticated(profile);
      }
      return true;
    } catch (e) {
      state = AuthErrorState(message: e.toString());
      return false;
    }
  }

  Future<bool> signUpWithEmailPassword({
    required String email,
    required String password,
    required String username,
    String? fullName,
  }) async {
    state = const AuthLoading(message: 'Creating your account...');
    try {
      final profile = await _authRepository.signUpWithEmailPassword(
        email: email,
        password: password,
        username: username,
        fullName: fullName,
      );
      if (!profile.profileCompleted) {
        state = AuthNeedsProfileCompletion(profile);
      } else {
        state = AuthAuthenticated(profile);
      }
      return true;
    } catch (e) {
      state = AuthErrorState(message: e.toString());
      return false;
    }
  }

  Future<bool> completeProfile({
    required String phone,
    required String fullName,
    required String homeCity,
    required String dietaryPreference,
    required bool hasSeniorsOrChildren,
  }) async {
    state = const AuthLoading(message: 'Saving your yatra profile...');
    try {
      final updatedProfile = await _authRepository.completeUserProfile(
        phone: phone,
        fullName: fullName,
        homeCity: homeCity,
        dietaryPreference: dietaryPreference,
        hasSeniorsOrChildren: hasSeniorsOrChildren,
      );
      state = AuthAuthenticated(updatedProfile);
      return true;
    } catch (e) {
      state = AuthErrorState(message: e.toString());
      return false;
    }
  }

  Future<void> signOut() async {
    state = const AuthLoading(message: 'Signing out...');
    try {
      await _authRepository.signOut();
    } finally {
      state = const AuthUnauthenticated();
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

final currentUserProvider = Provider<UserProfile?>((ref) {
  final authState = ref.watch(authControllerProvider);
  if (authState is AuthAuthenticated) {
    return authState.profile;
  } else if (authState is AuthNeedsProfileCompletion) {
    return authState.profile;
  }
  return null;
});
