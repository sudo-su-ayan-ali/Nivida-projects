import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/networking/supabase_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements IAuthRepository {
  final SupabaseClient? supabase;
  final SecureStorageService secureStorage;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: kIsWeb
        ? '227468416872-h0s7hicm41074geh7co1bqkhthcbch1n.apps.googleusercontent.com'
        : null,
    serverClientId:
        '227468416872-h0s7hicm41074geh7co1bqkhthcbch1n.apps.googleusercontent.com',
    scopes: ['email', 'profile'],
  );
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
  Future<UserProfile> signInWithGoogle() async {
    if (supabase != null) {
      try {
        if (kIsWeb) {
          // Web OAuth via Supabase GoTrue with browser redirect
          // Dynamically detect current origin (scheme + host + port), e.g. http://localhost:PORT
          final redirectUrl = Uri.base.origin;
          await supabase!.auth.signInWithOAuth(
            OAuthProvider.google,
            redirectTo: redirectUrl,
          );
          // On Web, signInWithOAuth navigates away to Google's consent screen.
          // Returning current user if available, or keeping the UI in loading state while navigation happens
          final user = supabase!.auth.currentUser;
          if (user != null) {
            return await _fetchOrCreateProfile(user);
          }
          final completer = Completer<UserProfile>();
          return await completer.future;
        } else {
          // Native Android/iOS Google Sign In
          // First try native GoogleSignIn. If it fails with ApiException: 10 (common with unregistered local keystores),
          // fallback seamlessly to Supabase Browser OAuth flow so the user is never blocked!
          try {
            final googleUser = await _googleSignIn.signIn();
            if (googleUser == null) {
              throw const AuthFailure('Google sign-in was canceled.');
            }
            final googleAuth = await googleUser.authentication;
            final idToken = googleAuth.idToken;
            final accessToken = googleAuth.accessToken;

            if (idToken == null) {
              throw const AuthFailure('Could not retrieve Google ID Token.');
            }

            final response = await supabase!.auth.signInWithIdToken(
              provider: OAuthProvider.google,
              idToken: idToken,
              accessToken: accessToken,
            );

            final user = response.user;
            final session = response.session;
            if (user == null || session == null) {
              throw const AuthFailure('Authentication response empty.');
            }

            await secureStorage.saveAuthTokens(
              accessToken: session.accessToken,
              refreshToken: session.refreshToken ?? '',
            );

            final profile = await _fetchOrCreateProfile(user);
            _authStateController.add(profile);
            return profile;
          } catch (nativeError) {
            final errStr = nativeError.toString();
            if (errStr.contains('ApiException: 10') || errStr.contains('sign_in_failed')) {
              debugPrint('Native Google Sign-In failed ($nativeError). Falling over to Supabase Browser OAuth...');
              // Fallback to Supabase OAuth with deep linking
              await supabase!.auth.signInWithOAuth(
                OAuthProvider.google,
                redirectTo: 'io.supabase.bharatyatra://login-callback',
              );
              final user = supabase!.auth.currentUser;
              if (user != null) {
                return await _fetchOrCreateProfile(user);
              }
              final completer = Completer<UserProfile>();
              return await completer.future;
            } else {
              rethrow;
            }
          }
        }
      } catch (e) {
        throw AuthFailure.serverError(e.toString());
      }
    } else {
      // Mock / Offline Test Harness Fallback
      final mockProfile = UserProfile(
        id: 'mock-google-user-uuid',
        email: 'yatri@gmail.com',
        fullName: 'Pilgrim Yatri',
        avatarUrl: 'https://lh3.googleusercontent.com/a/default-avatar',
        role: 'traveller',
        profileCompleted: false,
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

  @override
  Future<UserProfile> completeUserProfile({
    required String phone,
    required String fullName,
    required String homeCity,
    required String dietaryPreference,
    required bool hasSeniorsOrChildren,
  }) async {
    final formattedPhone = formatIndianPhoneNumber(phone);

    if (supabase != null) {
      try {
        final data = await supabase!.rpc<dynamic>(
          'complete_user_profile',
          params: {
            'p_phone': formattedPhone,
            'p_full_name': fullName.trim(),
            'p_home_city': homeCity.trim(),
            'p_dietary_preference': dietaryPreference,
            'p_has_seniors_or_children': hasSeniorsOrChildren,
          },
        );

        UserProfile updatedProfile;
        if (data != null && data is Map<String, dynamic>) {
          updatedProfile = UserProfile.fromJson(data);
        } else {
          final user = supabase!.auth.currentUser!;
          updatedProfile = await _fetchOrCreateProfile(user);
        }

        await secureStorage.saveUserPhone(formattedPhone);
        _authStateController.add(updatedProfile);
        return updatedProfile;
      } catch (e) {
        throw AuthFailure.serverError(e.toString());
      }
    } else {
      final updatedProfile = UserProfile(
        id: 'mock-google-user-uuid',
        email: 'yatri@gmail.com',
        fullName: fullName.trim(),
        phone: formattedPhone,
        homeCity: homeCity.trim(),
        dietaryPreference: dietaryPreference,
        hasSeniorsOrChildren: hasSeniorsOrChildren,
        profileCompleted: true,
        createdAt: DateTime.now(),
      );
      await secureStorage.saveUserPhone(formattedPhone);
      _authStateController.add(updatedProfile);
      return updatedProfile;
    }
  }

  Future<UserProfile> _fetchOrCreateProfile(User user) async {
    if (supabase == null) {
      return UserProfile(
        id: user.id,
        phone: user.phone,
        email: user.email,
        fullName: user.userMetadata?['full_name'] as String?,
        avatarUrl: user.userMetadata?['avatar_url'] as String?,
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
      fullName:
          (user.userMetadata?['full_name'] ?? user.userMetadata?['name'])
              as String?,
      avatarUrl:
          (user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'])
              as String?,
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
        email: 'yatri@gmail.com',
        fullName: 'Pilgrim Yatri',
        phone: phone,
        profileCompleted: phone != null && phone.isNotEmpty,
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
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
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
