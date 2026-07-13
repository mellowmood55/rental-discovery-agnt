import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/domain/models.dart';
import '../../features/auth/presentation/auth_screens.dart';
import '../../features/caretaker_inbox/presentation/caretaker_screens.dart';
import '../../features/favorites/presentation/favorites_screen.dart';
import '../../features/landlord_properties/presentation/landlord_screens.dart';
import '../../features/seeker_browse/presentation/seeker_browse_screen.dart';
import '../../features/unit_detail/presentation/unit_detail_screen.dart';
import '../config/app_config.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

String? _homeForRole(UserRole? role) {
  return switch (role) {
    UserRole.landlord => '/landlord',
    UserRole.caretaker => '/caretaker',
    UserRole.seeker => '/',
    null => '/setup',
  };
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);
  final profileAsync = ref.watch(profileProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: _RouterRefresh(ref),
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == '/login';
      final settingUp = state.matchedLocation == '/setup';
      final loc = state.matchedLocation;

      if (!AppConfig.hasSupabaseCredentials && loc != '/login') {
        return '/login';
      }

      final signedIn = session != null;
      if (!signedIn) {
        return loggingIn ? null : '/login';
      }

      final profile = profileAsync.asData?.value;
      if (profileAsync.isLoading) {
        return null;
      }

      if (profile == null || profile.needsRole) {
        return settingUp ? null : '/setup';
      }

      if (loggingIn || settingUp) {
        return _homeForRole(profile.role);
      }

      if (profile.role == UserRole.landlord &&
          (loc == '/' || loc.startsWith('/caretaker'))) {
        return '/landlord';
      }
      if (profile.role == UserRole.caretaker &&
          (loc == '/' || loc.startsWith('/landlord'))) {
        // Caretakers may open media routes under /landlord/.../media
        if (!loc.contains('/media')) {
          return '/caretaker';
        }
      }
      if (profile.role == UserRole.seeker &&
          (loc.startsWith('/landlord') || loc.startsWith('/caretaker'))) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const PhoneAuthScreen(),
      ),
      GoRoute(
        path: '/setup',
        builder: (context, state) => const RoleSetupScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const SeekerBrowseScreen(),
      ),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(
        path: '/units/:unitId',
        builder: (context, state) => UnitDetailScreen(
          unitId: state.pathParameters['unitId']!,
        ),
      ),
      GoRoute(
        path: '/landlord',
        builder: (context, state) => const LandlordHomeScreen(),
      ),
      GoRoute(
        path: '/landlord/properties/new',
        builder: (context, state) => const CreatePropertyScreen(),
      ),
      GoRoute(
        path: '/landlord/properties/:propertyId',
        builder: (context, state) => PropertyDetailScreen(
          propertyId: state.pathParameters['propertyId']!,
        ),
      ),
      GoRoute(
        path: '/landlord/properties/:propertyId/units/new',
        builder: (context, state) => CreateUnitScreen(
          propertyId: state.pathParameters['propertyId']!,
        ),
      ),
      GoRoute(
        path: '/landlord/properties/:propertyId/units/:unitId/media',
        builder: (context, state) => UnitMediaScreen(
          propertyId: state.pathParameters['propertyId']!,
          unitId: state.pathParameters['unitId']!,
        ),
      ),
      GoRoute(
        path: '/caretaker',
        builder: (context, state) => const CaretakerHomeScreen(),
      ),
      GoRoute(
        path: '/caretaker/accept-invite',
        builder: (context, state) => const AcceptInviteScreen(),
      ),
      GoRoute(
        path: '/caretaker/properties/:propertyId',
        builder: (context, state) => CaretakerPropertyScreen(
          propertyId: state.pathParameters['propertyId']!,
        ),
      ),
    ],
  );
});

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(this._ref) {
    _ref.listen(sessionProvider, (_, _) => notifyListeners());
    _ref.listen(profileProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;
}
