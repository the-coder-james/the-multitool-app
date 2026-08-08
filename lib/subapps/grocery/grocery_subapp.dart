import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../subapp.dart';
import 'screens/analytics_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/grocery_nav_shell.dart';
import 'screens/grocery_settings_screen.dart';
import 'screens/list_detail_screen.dart';
import 'screens/lists_home_screen.dart';
import 'screens/manage_categories_screen.dart';
import 'screens/product_detail_screen.dart';
import 'screens/tools_screen.dart';

/// Personal grocery lists with barcode-based item entry and a private price
/// ledger — docs/sub-apps/GROCERY_TRACKER.md.
///
/// Top level is a `StatefulShellRoute` with a persistent bottom nav bar
/// (`GroceryNavShell`) across five branches — Lists, Catalog, Analytics,
/// Tools, Settings — each keeping its own navigation stack (e.g. pushing a
/// list or product detail doesn't reset the other tabs).
class GrocerySubApp extends SubApp {
  @override
  String get id => 'grocery';

  @override
  String get name => 'Grocery Tracker';

  @override
  IconData get icon => Icons.shopping_cart_outlined;

  @override
  List<RouteBase> get routes => [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              GroceryNavShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/apps/grocery',
                  builder: (context, state) => const ListsHomeScreen(),
                  routes: [
                    GoRoute(
                      path: 'lists/:listId',
                      builder: (context, state) => ListDetailScreen(
                        listId: state.pathParameters['listId']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/apps/grocery/catalog',
                  builder: (context, state) => const CatalogScreen(),
                  routes: [
                    GoRoute(
                      path: 'categories',
                      builder: (context, state) =>
                          const ManageCategoriesScreen(),
                    ),
                    GoRoute(
                      path: ':productId',
                      builder: (context, state) => ProductDetailScreen(
                        productId: state.pathParameters['productId']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/apps/grocery/analytics',
                  builder: (context, state) => const AnalyticsScreen(),
                ),
              ],
            ),
            // Order must match GroceryNavShell._tabs — the shell indexes
            // branches positionally.
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/apps/grocery/tools',
                  builder: (context, state) => const ToolsScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/apps/grocery/settings',
                  builder: (context, state) => const GrocerySettingsScreen(),
                ),
              ],
            ),
          ],
        ),
      ];

  @override
  Widget? settingsScreen() => const GrocerySettingsScreen();
}
