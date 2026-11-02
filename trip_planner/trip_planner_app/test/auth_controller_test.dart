import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:trip_planner_app/core/errors/failures.dart';
import 'package:trip_planner_app/core/storage/secure_storage_service.dart';
import 'package:trip_planner_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:trip_planner_app/features/auth/domain/models/auth_state.dart';
import 'package:trip_planner_app/features/auth/domain/models/user_profile.dart';
import 'package:trip_planner_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:trip_planner_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MockSecureStorageService extends Mock implements SecureStorageService {}

class MockAuthRepository extends Mock implements IAuthRepository {}

void main() {
  group('AuthRepositoryImpl - Indian Phone Validation', () {
    late MockSecureStorageService mockStorage;
    late AuthRepositoryImpl repository;

    setUp(() {
      mockStorage = MockSecureStorageService();
      when(() => mockStorage.saveUserPhone(any())).thenAnswer((_) async {});
      when(
        () => mockStorage.saveAuthTokens(
          accessToken: any(named: 'accessToken'),
          refreshToken: any(named: 'refreshToken'),
        ),
      ).thenAnswer((_) async {});

      repository = AuthRepositoryImpl(
        supabase: null, // mock offline mode
        secureStorage: mockStorage,
      );
    });

    test('Valid 10-digit Indian numbers starting with 6,7,8,9 are formatted to E.164', () {
      expect(repository.formatIndianPhoneNumber('9876543210'), '+919876543210');
      expect(repository.formatIndianPhoneNumber('8123456789'), '+918123456789');
      expect(repository.formatIndianPhoneNumber('7000000000'), '+917000000000');
      expect(repository.formatIndianPhoneNumber('6200000000'), '+916200000000');
    });

    test('Number prefixed with 91 is correctly parsed', () {
      expect(
        repository.formatIndianPhoneNumber('919876543210'),
        '+919876543210',
      );
    });

    test('Invalid mobile numbers throw AuthFailure', () {
      // Starts with 5 (invalid Indian mobile prefix)
      expect(
        () => repository.formatIndianPhoneNumber('5876543210'),
        throwsA(isA<AuthFailure>()),
      );

      // Too short
      expect(
        () => repository.formatIndianPhoneNumber('98765'),
        throwsA(isA<AuthFailure>()),
      );

      // Contains non-digit junk resulting in invalid length
      expect(
        () => repository.formatIndianPhoneNumber('abcdefghij'),
        throwsA(isA<AuthFailure>()),
      );
    });

    test('verifyOtp requires exactly 6 digits', () async {
      expect(
        () => repository.verifyOtp(phoneNumber: '9876543210', token: '123'),
        throwsA(isA<AuthFailure>()),
      );

      expect(
        () => repository.verifyOtp(phoneNumber: '9876543210', token: 'abcdef'),
        throwsA(isA<AuthFailure>()),
      );

      final profile = await repository.verifyOtp(
        phoneNumber: '9876543210',
        token: '123456',
      );
      expect(profile.phone, '+919876543210');
      expect(profile.role, 'traveller');
    });
  });

  group('UserProfile Model Serialization', () {
    test('UserProfile toJson and fromJson preserve all properties', () {
      final now = DateTime.now();
      final profile = UserProfile(
        id: 'test-uuid',
        phone: '+919876543210',
        email: 'test@bharatyatra.in',
        fullName: 'Somnath Pilgrim',
        role: 'pilgrim',
        dietaryPreference: 'satvik',
        locale: 'gu',
        createdAt: now,
      );

      final json = profile.toJson();
      final restored = UserProfile.fromJson(json);

      expect(restored.id, profile.id);
      expect(restored.phone, profile.phone);
      expect(restored.email, profile.email);
      expect(restored.fullName, profile.fullName);
      expect(restored.role, 'pilgrim');
      expect(restored.dietaryPreference, 'satvik');
      expect(restored.locale, 'gu');
    });
  });

  group('AuthController State Transitions', () {
    test(
      'sendOtp transitions through loading and enters AuthOtpSent state',
      () async {
        final mockRepo = MockAuthRepository();
        when(() => mockRepo.getCurrentUserProfile())
            .thenAnswer((_) async => null);
        when(() => mockRepo.sendOtp(phoneNumber: any(named: 'phoneNumber')))
            .thenAnswer((_) async {});

        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(mockRepo)],
        );
        addTearDown(container.dispose);

        final controller = container.read(authControllerProvider.notifier);

        final success = await controller.sendOtp('9876543210');
        expect(success, isTrue);

        final state = container.read(authControllerProvider);
        expect(state, isA<AuthOtpSent>());
        final otpSent = state as AuthOtpSent;
        expect(otpSent.phoneNumber, '9876543210');
        expect(otpSent.resendCountdown, 60);
      },
    );
  });
}
