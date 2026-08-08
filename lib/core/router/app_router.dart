import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shell/dashboard/dashboard_screen.dart';
import '../../shell/profile/profile_screen.dart';
import '../../subapps/registry.dart';
import '../auth/login_screen.dart';
import '../supabase/supabase_providers.dart';

/// The app's routes.
///
/// There is deliberately **no auth redirect**. The app is offline-first: all
/// data lives on the device and every screen works with no account, so gating
/// the dashboard on a session would block access to the user's own local data
/// — including when there is no network to sign in over.
///
/// `/login` is still a route, but it is reached by choosing "enable sync" from
/// the profile screen rather than by being forced there at launch.
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(supabaseClientProvider)?.auth;

  // Still refreshed on auth changes so screens that show sync state update
  // when the user signs in or out. Null when no backend is configured.
  final refresh =
      auth == null ? null : _StreamListenable(auth.onAuthStateChange);
  if (refresh != null) ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      for (final app in subApps) ...app.routes,
    ],
  );
});

/// Adapts a stream to a [Listenable] so go_router re-runs `redirect`
/// whenever auth state changes.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
