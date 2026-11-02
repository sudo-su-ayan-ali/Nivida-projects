import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/auth_state.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/repositories/auth_repository_impl.dart';

class AuthController extends Notifier<AuthState> {
  Timer? _countdownTimer;

  IAuthRepository get _authRepository => ref.read(authRepositoryProvider);

  @override
  AuthState build() {
    ref.onDispose(() {
      _countdownTimer?.cancel();
    });
    Future.microtask(() => checkInitialSession());
    return const AuthUnauthenticated();
  }

  Future<void> checkInitialSession() async {
    try {
      final profile = await _authRepository.getCurrentUserProfile();
      if (profile != null) {
        state = AuthAuthenticated(profile);
      } else {
        state = const AuthUnauthenticated();
      }
    } catch (_) {
      state = const AuthUnauthenticated();
    }
  }

  Future<bool> sendOtp(String rawPhone) async {
    state = const AuthLoading(message: 'Sending verification OTP...');
    try {
      await _authRepository.sendOtp(phoneNumber: rawPhone);
      startCountdownTimer(rawPhone);
      return true;
    } catch (e) {
      state = AuthErrorState(message: e.toString(), previousPhone: rawPhone);
      return false;
    }
  }

  void startCountdownTimer(String phone) {
    _countdownTimer?.cancel();
    state = AuthOtpSent(phoneNumber: phone, resendCountdown: 60);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final currentState = state;
      if (currentState is AuthOtpSent) {
        if (currentState.resendCountdown > 1) {
          state = currentState.copyWith(
            resendCountdown: currentState.resendCountdown - 1,
          );
        } else {
          state = currentState.copyWith(resendCountdown: 0);
          timer.cancel();
        }
      } else {
        timer.cancel();
      }
    });
  }

  Future<bool> verifyOtp({required String phone, required String otp}) async {
    state = const AuthLoading(message: 'Verifying code...');
    try {
      final profile = await _authRepository.verifyOtp(
        phoneNumber: phone,
        token: otp,
      );
      _countdownTimer?.cancel();
      state = AuthAuthenticated(profile);
      return true;
    } catch (e) {
      state = AuthErrorState(message: e.toString(), previousPhone: phone);
      return false;
    }
  }

  Future<void> signOut() async {
    _countdownTimer?.cancel();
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
  }
  return null;
});
