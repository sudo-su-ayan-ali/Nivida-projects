import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/networking/supabase_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements IAuthRepository {
  final SupabaseClient? supabase;
  final SecureStorageService secureStorage;
  final StreamController<UserProfile?> _authStateController =
      StreamController<UserProfile?>.broadcast();

  AuthRepositoryImpl({this.supabase, required this.secureStorage}) {
    _initAuthListener();
  }

  void _initAuthListener() {
    if (supabase != null) {
      supabase!.auth.onAuthStateChange.listen((data) async {
        final session = data.session;
        if (session != null) {
          final profile = await _fetchOrCreateProfile(session.user);
          _authStateController.add(profile);
        } else {
          _authStateController.add(null);
        }
      });
    }
  }

  /// Format 10-digit Indian phone number to E.164 (+91XXXXXXXXXX)
  String formatIndianPhoneNumber(String rawPhone) {
    final cleanDigits = rawPhone.replaceAll(RegExp(r'\D'), '');
    String tenDigits;
    if (cleanDigits.length == 10) {
      tenDigits = cleanDigits;
    } else if (cleanDigits.length == 12 && cleanDigits.startsWith('91')) {
      tenDigits = cleanDigits.substring(2);
    } else {
      throw AuthFailure.invalidPhoneNumber();
    }

    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(tenDigits)) {
      throw AuthFailure.invalidPhoneNumber();
    }

    return '+91$tenDigits';
  }

  @override
  Future<void> sendOtp({required String phoneNumber}) async {
    final formattedPhone = formatIndianPhoneNumber(phoneNumber);
    await secureStorage.saveUserPhone(formattedPhone);

    if (supabase != null) {
      try {
        await supabase!.auth.signInWithOtp(phone: formattedPhone);
      } catch (e) {
        throw AuthFailure.serverError(e.toString());
      }
    }
  }

  @override
  Future<UserProfile> verifyOtp({
    required String phoneNumber,
    required String token,
  }) async {
    final formattedPhone = formatIndianPhoneNumber(phoneNumber);
    final cleanToken = token.trim();

    if (cleanToken.length != 6 || !RegExp(r'^\d{6}$').hasMatch(cleanToken)) {
      throw AuthFailure.invalidOtp();
    }

    if (supabase != null) {
      try {
        final response = await supabase!.auth.verifyOTP(
          phone: formattedPhone,
          token: cleanToken,
          type: OtpType.sms,
        );

        final user = response.user;
        final session = response.session;

        if (user == null || session == null) {
          throw const AuthFailure('Invalid OTP verification response.');
        }

        await secureStorage.saveAuthTokens(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken ?? '',
        );

        final profile = await _fetchOrCreateProfile(user);
        _authStateController.add(profile);
        return profile;
      } catch (e) {
        throw AuthFailure.serverError(e.toString());
      }
    } else {
      // Local development / mock harness fallback
      final mockProfile = UserProfile(
        id: 'mock-user-uuid',
        phone: formattedPhone,
        fullName: 'Pilgrim Traveller',
        email: 'traveller@bharatyatra.local',
        role: 'traveller',
        createdAt: DateTime.now(),
      );
      await secureStorage.saveAuthTokens(
        accessToken: 'mock_jwt_token',
        refreshToken: 'mock_refresh_token',
      );
      _authStateController.add(mockProfile);
      return mockProfile;
    }
  }

  Future<UserProfile> _fetchOrCreateProfile(User user) async {
    if (supabase == null) {
      return UserProfile(
        id: user.id,
        phone: user.phone,
        email: user.email,
        createdAt: DateTime.now(),
      );
    }

    try {
      final data = await supabase!
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data != null) {
        return UserProfile.fromJson(data);
      }
    } catch (_) {
      // Fall through to default profile if table query fails
    }

    return UserProfile(
      id: user.id,
      phone: user.phone,
      email: user.email,
      fullName: user.userMetadata?['full_name'] as String?,
      locale: (user.userMetadata?['locale'] as String?) ?? 'en',
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<UserProfile?> getCurrentUserProfile() async {
    if (supabase != null) {
      final user = supabase!.auth.currentUser;
      if (user != null) {
        return _fetchOrCreateProfile(user);
      }
      return null;
    }

    final token = await secureStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      final phone = await secureStorage.getUserPhone();
      return UserProfile(
        id: 'persisted-user-uuid',
        phone: phone ?? '+919876543210',
        fullName: 'Pilgrim Traveller',
        createdAt: DateTime.now(),
      );
    }
    return null;
  }

  @override
  Future<void> signOut() async {
    if (supabase != null) {
      await supabase!.auth.signOut();
    }
    await secureStorage.clearAll();
    _authStateController.add(null);
  }

  @override
  Stream<UserProfile?> authStateChanges() => _authStateController.stream;
}

final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  final secureStorage = ref.watch(secureStorageServiceProvider);
  return AuthRepositoryImpl(supabase: supabase, secureStorage: secureStorage);
});
