import 'package:flutter/cupertino.dart' show CupertinoPage;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/admin_content_screen.dart';
import '../../features/admin/admin_moderation_screen.dart';
import '../../features/admin/admin_overview_screen.dart';
import '../../features/admin/admin_shell.dart';
import '../../features/admin/admin_system_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/splash_screen.dart';
import '../../features/booking/booking_screen.dart';
import '../../features/booking/ticket_screen.dart';
import '../../features/budget/budget_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/home/app_shell.dart';
import '../../features/home/home_screen.dart';
import '../../features/merchant/merchant_business_screen.dart';
import '../../features/merchant/merchant_overview.dart';
import '../../features/merchant/merchant_places.dart';
import '../../features/merchant/merchant_shell.dart';
import '../../features/merchant/place_form_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/poi/poi_detail_screen.dart';
import '../../features/profile/account_settings_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/saved/saved_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/trip/itinerary_screen.dart';
import '../../features/trip/trip_map_screen.dart';
import '../../features/trip/trip_wizard_screen.dart';
import '../../features/trip/trips_screen.dart';
import '../../features/wallet/wallet_screen.dart';
import '../../data/merchant_store.dart';
import '../auth/auth_controller.dart';

const _touristTabs = {'/home', '/explore', '/trips', '/me'};

/// Native: CupertinoPage (trượt theo ngón tay, vuốt cạnh trái để quay lại, không phát lại hiệu ứng sau cử chỉ).
/// Web: fade nhanh, không có hiệu ứng lùi vì trình duyệt tự quay lại.
Page<void> _page(GoRouterState state, Widget child) {
  if (!kIsWeb) return CupertinoPage<void>(key: state.pageKey, child: child);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: RepaintBoundary(child: HeroMode(enabled: false, child: child)),
    transitionDuration: const Duration(milliseconds: 140),
    reverseTransitionDuration: Duration.zero,
    transitionsBuilder: (context, animation, _, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      return FadeTransition(opacity: animation.drive(CurveTween(curve: Curves.easeOut)), child: child);
    },
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ValueNotifier<AuthState>(ref.read(authProvider));
  ref.listen<AuthState>(authProvider, (_, next) => auth.value = next);
  ref.onDispose(auth.dispose);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: auth,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final a = auth.value;
      // Đang khôi phục phiên đã lưu -> giữ ở splash
      if (a.isUnknown) return loc == '/splash' ? null : '/splash';
      if (a.isSignedOut) return loc == '/login' ? null : '/login';
      final home = a.isAdmin ? '/admin/overview' : (a.isMerchant ? '/m/overview' : '/home');
      if (loc == '/login' || loc == '/splash') return home;
      // Admin dùng /admin/*; đối tác dùng /m/*; du khách dùng /home..
      if (a.isAdmin && !loc.startsWith('/admin') && !loc.startsWith('/poi/')) return '/admin/overview';
      if (!a.isAdmin && loc.startsWith('/admin')) return home;
      if (a.isMerchant && _touristTabs.contains(loc)) return '/m/overview';
      if (!a.isMerchant && loc.startsWith('/m/')) return home;
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/chat', pageBuilder: (_, s) => _page(s, const ChatScreen())),
      GoRoute(path: '/search', pageBuilder: (_, s) => _page(s, const SearchScreen())),
      GoRoute(path: '/saved', pageBuilder: (_, s) => _page(s, const SavedScreen())),
      GoRoute(path: '/wallet', pageBuilder: (_, s) => _page(s, const WalletScreen())),
      GoRoute(path: '/notifications', pageBuilder: (_, s) => _page(s, const NotificationsScreen())),
      GoRoute(path: '/me/settings', pageBuilder: (_, s) => _page(s, const AccountSettingsScreen())),
      GoRoute(path: '/ticket/:id', pageBuilder: (_, s) => _page(s, TicketScreen(ticketId: s.pathParameters['id']!))),
      GoRoute(
        path: '/poi/:id',
        pageBuilder: (_, s) => _page(
          s,
          PoiDetailScreen(poiId: s.pathParameters['id']!, heroTag: s.extra as String?),
        ),
      ),
      GoRoute(path: '/poi/:id/book', pageBuilder: (_, s) => _page(s, BookingScreen(poiId: s.pathParameters['id']!))),
      GoRoute(path: '/trip/new', pageBuilder: (_, s) => _page(s, const TripWizardScreen())),
      GoRoute(path: '/trip/:id', pageBuilder: (_, s) => _page(s, ItineraryScreen(tripId: s.pathParameters['id']!))),
      GoRoute(path: '/trip/:id/map', pageBuilder: (_, s) => _page(s, TripMapScreen(tripId: s.pathParameters['id']!, initialDay: int.tryParse(s.uri.queryParameters['day'] ?? '') ?? 0))),
      GoRoute(path: '/trip/:id/budget', pageBuilder: (_, s) => _page(s, BudgetScreen(tripId: s.pathParameters['id']!))),
      GoRoute(path: '/m/places/new', pageBuilder: (_, s) => _page(s, const PlaceFormScreen())),
      GoRoute(path: '/m/places/edit', pageBuilder: (_, s) => _page(s, PlaceFormScreen(existing: s.extra as MerchantPlace?))),
      GoRoute(path: '/admin/places/new', pageBuilder: (_, s) => _page(s, const PlaceFormScreen())),
      GoRoute(path: '/admin/places/edit', pageBuilder: (_, s) => _page(s, PlaceFormScreen(existing: s.extra as MerchantPlace?))),

      // Tab du khách
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/explore', builder: (_, _) => const ExploreScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/trips', builder: (_, _) => const TripsScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/me', builder: (_, _) => const ProfileScreen())]),
        ],
      ),
      // Tab đối tác
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MerchantShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/m/overview', builder: (_, _) => const MerchantOverview())]),
          StatefulShellBranch(routes: [GoRoute(path: '/m/places', builder: (_, _) => const MerchantPlacesScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/m/business', builder: (_, _) => const MerchantBusinessScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/m/account', builder: (_, _) => const MerchantAccountScreen())]),
        ],
      ),
      // Tab quản trị viên
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdminShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/admin/overview', builder: (_, _) => const AdminOverviewScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/moderation', builder: (_, _) => const AdminModerationScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/content', builder: (_, _) => const AdminContentScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/system', builder: (_, _) => const AdminSystemScreen())]),
        ],
      ),
    ],
  );
});
