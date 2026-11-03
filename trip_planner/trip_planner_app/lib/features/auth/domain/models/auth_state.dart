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

class AuthNeedsProfileCompletion extends AuthState {
  final UserProfile profile;
  const AuthNeedsProfileCompletion(this.profile);
}

class AuthAuthenticated extends AuthState {
  final UserProfile profile;
  const AuthAuthenticated(this.profile);
}

class AuthErrorState extends AuthState {
  final String message;
  const AuthErrorState({required this.message});
}
