import 'package:flutter/foundation.dart';

import 'user_profile.dart';

@immutable
abstract class AuthState {
  const AuthState();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthLoading extends AuthState {
  final String message;
  const AuthLoading({this.message = 'Processing...'});
}

class AuthOtpSent extends AuthState {
  final String phoneNumber;
  final int resendCountdown;

  const AuthOtpSent({required this.phoneNumber, this.resendCountdown = 60});

  AuthOtpSent copyWith({String? phoneNumber, int? resendCountdown}) {
    return AuthOtpSent(
      phoneNumber: phoneNumber ?? this.phoneNumber,
      resendCountdown: resendCountdown ?? this.resendCountdown,
    );
  }
}

class AuthAuthenticated extends AuthState {
  final UserProfile profile;
  const AuthAuthenticated(this.profile);
}

class AuthErrorState extends AuthState {
  final String message;
  final String? previousPhone;

  const AuthErrorState({required this.message, this.previousPhone});
}
