import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../subapp.dart';
import 'screens/wifi_dataset_screen.dart';
import 'screens/wifi_history_screen.dart';
import 'screens/wifi_home_screen.dart';
import 'screens/wifi_nav_shell.dart';
import 'screens/wifi_result_screen.dart';
import 'screens/wifi_settings_screen.dart';

/// Assesses the safety of the Wi-Fi network you are connected to —
/// docs/sub-apps/WIFI_SECURITY_CHECKER.md.
///
/// Scope note worth knowing before extending this: it deliberately does *not*
/// list nearby networks, because iOS exposes no public API to enumerate
/// access points and the only one that ever sees a scan list
/// (`NEHotspotHelper`) needs an entitlement Apple grants solely for
/// hotspot-provider integration. The sub-app therefore assesses the network
/// you are on rather than surveying ones you are not.
///
/// Top level is a `StatefulShellRoute` with a persistent bottom nav bar
/// (`WifiNavShell`) across three branches — Check, History, Settings — each
/// keeping its own navigation stack.
class WifiSubApp extends SubApp {
  @override
  String get id => 'wifi';

  @override
  String get name => 'Wi-Fi Checker';

  @override
  IconData get icon => Icons.wifi_tethering_outlined;

  @override
  List<RouteBase> get routes => [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              WifiNavShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/apps/wifi',
                  builder: (context, state) => const WifiHomeScreen(),
                  routes: [
                    // Nested under the Check branch so running a check pushes
                    // its result onto the same stack the user started from.
                    GoRoute(
                      path: 'scans/:scanId',
                      builder: (context, state) => WifiResultScreen(
                        scanId: state.pathParameters['scanId']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            // Order must match WifiNavShell._tabs — the shell indexes
            // branches positionally.
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/apps/wifi/history',
                  builder: (context, state) => const WifiHistoryScreen(),
                  routes: [
                    // History gets its own result route rather than reusing
                    // the Check branch's: navigating across branches would
                    // yank the user to the Check tab and lose their place in
                    // the list they were browsing.
                    GoRoute(
                      path: 'scans/:scanId',
                      builder: (context, state) => WifiResultScreen(
                        scanId: state.pathParameters['scanId']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/apps/wifi/settings',
                  builder: (context, state) => const WifiSettingsScreen(),
                  routes: [
                    GoRoute(
                      path: 'dataset',
                      builder: (context, state) => const WifiDatasetScreen(),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ];

  @override
  Widget? settingsScreen() => const WifiSettingsScreen();
}
