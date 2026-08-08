import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The contract every sub-app implements (docs/ARCHITECTURE.md).
///
/// The shell knows nothing about individual sub-apps beyond the registry:
/// the dashboard renders a tile per entry and navigates to `/apps/<id>`,
/// which each sub-app's [routes] must serve.
///
/// Theming: every top-level screen a sub-app registers should use
/// `GlassAppBar` (core/theme/glass_surface.dart) in place of `AppBar`, and
/// `GlassSurface` for any standalone panel/card that should pick up the
/// Liquid Glass look. Both fall back to the plain Material look automatically
/// on Android and pre-iOS-26 devices — see the Grocery Tracker sub-app
/// (subapps/grocery/) for the reference usage.
///
/// Navigation: do **not** add your own back button. `GlassAppBar` puts the
/// shared nav menu (Home + every registered sub-app) in the leading slot of
/// any screen that has nothing to pop, so a sub-app is always exitable just by
/// using it. Registering here is all that is needed to appear in that menu.
abstract class SubApp {
  /// Stable key, e.g. 'grocery'. Also the route prefix: `/apps/<id>`.
  String get id;

  /// Display name on the dashboard tile.
  String get name;

  /// Dashboard tile icon.
  IconData get icon;

  /// Route subtree; must include the sub-app home at `/apps/<id>`.
  List<RouteBase> get routes;

  /// Optional per-sub-app settings UI; null if none.
  Widget? settingsScreen();
}
