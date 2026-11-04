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
        supabase: null,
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
      expect(
        () => repository.formatIndianPhoneNumber('5876543210'),
        throwsA(isA<AuthFailure>()),
      );

      expect(
        () => repository.formatIndianPhoneNumber('98765'),
        throwsA(isA<AuthFailure>()),
      );
    });

    test(
      'completeUserProfile creates complete profile with yatra preferences',
      () async {
        final profile = await repository.completeUserProfile(
          phone: '9876543210',
          fullName: 'Ayan Pilgrim',
          homeCity: 'Ahmedabad',
          dietaryPreference: 'satvik',
          hasSeniorsOrChildren: true,
        );

        expect(profile.phone, '+919876543210');
        expect(profile.fullName, 'Ayan Pilgrim');
        expect(profile.homeCity, 'Ahmedabad');
        expect(profile.dietaryPreference, 'satvik');
        expect(profile.hasSeniorsOrChildren, isTrue);
        expect(profile.profileCompleted, isTrue);
      },
    );
  });

  group('UserProfile Model Serialization', () {
    test('UserProfile toJson and fromJson preserve all properties', () {
      final now = DateTime.now();
      final profile = UserProfile(
        id: 'test-uuid',
        phone: '+919876543210',
        email: 'test@bharatyatra.in',
        fullName: 'Somnath Pilgrim',
        avatarUrl: 'https://example.com/avatar.jpg',
        homeCity: 'Surat',
        hasSeniorsOrChildren: true,
        profileCompleted: true,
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
      expect(restored.avatarUrl, profile.avatarUrl);
      expect(restored.homeCity, 'Surat');
      expect(restored.hasSeniorsOrChildren, isTrue);
      expect(restored.profileCompleted, isTrue);
      expect(restored.role, 'pilgrim');
      expect(restored.dietaryPreference, 'satvik');
      expect(restored.locale, 'gu');
    });
  });

  group('AuthController State Transitions', () {
    test('signInWithGoogle moves to AuthNeedsProfileCompletion when profile is incomplete', () async {
      final mockRepo = MockAuthRepository();
      final incompleteUser = UserProfile(
        id: 'google-uid',
        email: 'yatri@gmail.com',
        fullName: 'Google Yatri',
        profileCompleted: false,
        createdAt: DateTime.now(),
      );

      when(() => mockRepo.authStateChanges())
          .thenAnswer((_) => const Stream<UserProfile?>.empty());
      when(() => mockRepo.getCurrentUserProfile())
          .thenAnswer((_) async => null);
      when(() => mockRepo.signInWithGoogle())
          .thenAnswer((_) async => incompleteUser);

      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(mockRepo)],
      );
      addTearDown(container.dispose);

      final controller = container.read(authControllerProvider.notifier);

      final success = await controller.signInWithGoogle();
      expect(success, isTrue);

      final state = container.read(authControllerProvider);
      expect(state, isA<AuthNeedsProfileCompletion>());
      final needsCompletion = state as AuthNeedsProfileCompletion;
      expect(needsCompletion.profile.email, 'yatri@gmail.com');
      expect(needsCompletion.profile.profileCompleted, isFalse);
    });

    test(
      'completeProfile transitions from incomplete to AuthAuthenticated',
      () async {
        final mockRepo = MockAuthRepository();
        final completedUser = UserProfile(
          id: 'google-uid',
          email: 'yatri@gmail.com',
          fullName: 'Google Yatri',
          phone: '+919876543210',
          homeCity: 'Ahmedabad',
          dietaryPreference: 'satvik',
          hasSeniorsOrChildren: true,
          profileCompleted: true,
          createdAt: DateTime.now(),
        );

        when(() => mockRepo.authStateChanges())
            .thenAnswer((_) => const Stream<UserProfile?>.empty());
        when(() => mockRepo.getCurrentUserProfile())
            .thenAnswer((_) async => null);
        when(
          () => mockRepo.completeUserProfile(
            phone: any(named: 'phone'),
            fullName: any(named: 'fullName'),
            homeCity: any(named: 'homeCity'),
            dietaryPreference: any(named: 'dietaryPreference'),
            hasSeniorsOrChildren: any(named: 'hasSeniorsOrChildren'),
          ),
        ).thenAnswer((_) async => completedUser);

        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(mockRepo)],
        );
        addTearDown(container.dispose);

        final controller = container.read(authControllerProvider.notifier);

        final success = await controller.completeProfile(
          phone: '9876543210',
          fullName: 'Google Yatri',
          homeCity: 'Ahmedabad',
          dietaryPreference: 'satvik',
          hasSeniorsOrChildren: true,
        );
        expect(success, isTrue);

        final state = container.read(authControllerProvider);
        expect(state, isA<AuthAuthenticated>());
        final authenticated = state as AuthAuthenticated;
        expect(authenticated.profile.profileCompleted, isTrue);
        expect(authenticated.profile.homeCity, 'Ahmedabad');
      },
    );
  });
}
