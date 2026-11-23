import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/models/auth_state.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/screens/complete_profile_screen.dart';
import '../../features/auth/presentation/screens/google_login_screen.dart';
import '../../features/discovery/presentation/screens/attraction_detail_screen.dart';
import '../../features/discovery/presentation/screens/discovery_screen.dart';
import '../../features/planner/presentation/screens/trip_planner_form_screen.dart';
import '../../features/planner/presentation/screens/itinerary_view_screen.dart';
import '../../features/map/presentation/screens/pilgrimage_map_screen.dart';
import '../../features/merchant/presentation/screens/merchant_directory_screen.dart';
import '../../features/merchant/presentation/screens/business_detail_screen.dart';
import '../../features/merchant/presentation/screens/merchant_onboarding_screen.dart';
import '../../features/booking/presentation/screens/my_bookings_screen.dart';
import '../../features/booking/presentation/screens/booking_checkout_screen.dart';
import '../../features/innovations/presentation/screens/yatra_mitra_chat_screen.dart';
import '../../features/innovations/presentation/screens/live_aarti_screen.dart';
import '../../features/community/presentation/screens/community_feed_screen.dart';
import '../../features/community/presentation/screens/story_composer_screen.dart';
import '../../features/community/presentation/screens/photo_uploader_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/auth/login',
    refreshListenable: _AuthListenable(ref),
    redirect: (BuildContext context, GoRouterState state) {
      final authState = ref.read(authControllerProvider);
      final isAuthPath = state.matchedLocation.startsWith('/auth');

      // 1. Unauthenticated users must land on Google login
      if (authState is AuthUnauthenticated) {
        if (state.matchedLocation != '/auth/login') {
          return '/auth/login';
        }
        return null;
      }

      // 2. Authenticated with Google but pending first-time profile completion
      if (authState is AuthNeedsProfileCompletion) {
        if (state.matchedLocation != '/auth/complete-profile') {
          return '/auth/complete-profile';
        }
        return null;
      }

      // 3. Fully completed profile users should bypass auth screens
      if (authState is AuthAuthenticated) {
        if (isAuthPath) {
          return '/home';
        }
        return null;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const GoogleLoginScreen(),
      ),
      GoRoute(
        path: '/auth/complete-profile',
        builder: (context, state) => const CompleteProfileScreen(),
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/explore',
        builder: (context, state) => const DiscoveryScreen(),
      ),
      GoRoute(
        path: '/planner',
        builder: (context, state) => const TripPlannerFormScreen(),
      ),
      GoRoute(
        path: '/planner/itinerary',
        builder: (context, state) => const ItineraryViewScreen(),
      ),
      GoRoute(
        path: '/map',
        builder: (context, state) {
          final circuit = state.uri.queryParameters['circuit'];
          final attractionId = state.uri.queryParameters['attractionId'];
          final latStr = state.uri.queryParameters['lat'];
          final lngStr = state.uri.queryParameters['lng'];
          final title = state.uri.queryParameters['title'];
          final category = state.uri.queryParameters['category'];

          return PilgrimageMapScreen(
            initialCircuit: circuit,
            selectedAttractionId: attractionId,
            targetLat: latStr != null ? double.tryParse(latStr) : null,
            targetLng: lngStr != null ? double.tryParse(lngStr) : null,
            targetTitle: title,
            targetCategory: category,
          );
        },
      ),
      GoRoute(
        path: '/attraction/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return AttractionDetailScreen(attractionId: id);
        },
      ),
      GoRoute(
        path: '/services',
        builder: (context, state) => const MerchantDirectoryScreen(),
      ),
      GoRoute(
        path: '/business/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return BusinessDetailScreen(businessId: id);
        },
      ),
      GoRoute(
        path: '/merchant/onboard',
        builder: (context, state) => const MerchantOnboardingScreen(),
      ),
      GoRoute(
        path: '/bookings',
        builder: (context, state) => const MyBookingsScreen(),
      ),
      GoRoute(
        path: '/checkout',
        builder: (context, state) {
          final businessId = state.uri.queryParameters['businessId'] ?? 'biz-001';
          final businessName = state.uri.queryParameters['businessName'] ?? 'Pilgrimage Service';
          final serviceName = state.uri.queryParameters['serviceName'] ?? 'Standard Pass / Reservation';
          final bookingType = state.uri.queryParameters['bookingType'] ?? 'service';
          final priceStr = state.uri.queryParameters['price'];
          final basePrice = priceStr != null ? double.tryParse(priceStr) ?? 1200.0 : 1200.0;

          return BookingCheckoutScreen(
            businessId: businessId,
            businessName: businessName,
            serviceName: serviceName,
            bookingType: bookingType,
            basePrice: basePrice,
          );
        },
      ),
      GoRoute(
        path: '/yatra-mitra',
        builder: (context, state) => const YatraMitraChatScreen(),
      ),
      GoRoute(
        path: '/aarti-live',
        builder: (context, state) => const LiveAartiScreen(),
      ),
      GoRoute(
        path: '/community',
        builder: (context, state) => const CommunityFeedScreen(),
      ),
      GoRoute(
        path: '/community/compose',
        builder: (context, state) {
          final dest = state.uri.queryParameters['dest'];
          final category = state.uri.queryParameters['category'];
          return StoryComposerScreen(
            initialDestination: dest,
            initialCategory: category,
          );
        },
      ),
      GoRoute(
        path: '/community/upload-photo',
        builder: (context, state) {
          final dest = state.uri.queryParameters['dest'];
          return PhotoUploaderScreen(
            initialDestination: dest,
          );
        },
      ),
    ],
  );
});

class _AuthListenable extends ChangeNotifier {
  final Ref _ref;

  _AuthListenable(this._ref) {
    _ref.listen<AuthState>(authControllerProvider, (_, _) {
      notifyListeners();
    });
  }
}
