import 'package:cupertino_liquid_glass/cupertino_liquid_glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_nav_menu.dart';
import 'glass_support.dart';

/// The one place every screen gets its Liquid Glass surface from.
///
/// On iOS 26+ this renders a real [CupertinoLiquidGlass] frosted panel; on
/// Android and pre-26 iOS it renders [child] with a plain [color] background
/// instead, so sub-apps never need their own version branching — see
/// CLAUDE.md's "Theming" section.
class GlassSurface extends ConsumerWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.color,
    this.padding,
    this.borderRadius,
  });

  final Widget child;

  /// Background used on the non-glass fallback path. Defaults to the
  /// ambient [ThemeData.colorScheme.surface].
  final Color? color;

  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = ref.watch(glassSupportedProvider).value ?? false;

    if (!glass) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? Theme.of(context).colorScheme.surface,
          borderRadius: borderRadius,
        ),
        child: child,
      );
    }

    return CupertinoLiquidGlass(
      padding: padding,
      borderRadius: borderRadius ?? const BorderRadius.all(Radius.circular(20)),
      child: child,
    );
  }
}

/// A drop-in [AppBar] replacement that renders as a Liquid Glass bar on iOS
/// 26+ and as the app's normal flat [AppBar] everywhere else.
///
/// Used by the shell (dashboard, profile) and expected of every sub-app's
/// top-level screen — see CLAUDE.md.
///
/// It also owns the shell's cross-app navigation. When a screen is a sub-app
/// root (nothing to pop), this renders the [AppNavMenuButton] hamburger in the
/// leading slot; when the screen was pushed, the framework's normal back
/// button wins, because "go back one step" is the more useful action there and
/// the menu is still one step away. Centralising it here is what keeps the two
/// sub-apps consistent: Grocery used to hand-roll a `BackButton` and Wi-Fi had
/// no way out at all.
class GlassAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const GlassAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.showNavMenu = true,
  });

  final Widget title;
  final List<Widget>? actions;

  /// Overrides the leading widget entirely, opting out of both the back button
  /// and the nav menu. Reserve this for screens that need a bespoke leading
  /// action (a close button on a modal, say).
  final Widget? leading;

  /// Whether to fall back to the nav-menu hamburger when there is nothing to
  /// pop. Set false for screens that are not app destinations — e.g. the login
  /// screen, where jumping into a sub-app mid-sign-in makes no sense.
  final bool showNavMenu;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  /// The leading widget, or null to let [AppBar] supply its own back button.
  ///
  /// [ModalRoute.canPop] rather than `context.canPop()` on purpose: go_router's
  /// version reports whether the *root* router can pop, which is true for a
  /// pushed shell even on a branch root — exactly the case that used to crash
  /// with "popped the last page off of the stack". This asks the local
  /// [Navigator] instead, which is the same question [AppBar] itself asks when
  /// deciding whether to draw a back button, so the two never disagree.
  Widget? _resolveLeading(BuildContext context) {
    if (leading != null) return leading;
    if (!showNavMenu) return null;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return canPop ? null : const AppNavMenuButton();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = ref.watch(glassSupportedProvider).value ?? false;
    final resolvedLeading = _resolveLeading(context);

    if (!glass) {
      return AppBar(title: title, actions: actions, leading: resolvedLeading);
    }

    return AppBar(
      title: title,
      actions: actions,
      leading: resolvedLeading,
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      flexibleSpace: const CupertinoLiquidGlass(
        borderRadius: BorderRadius.zero,
        child: SizedBox.expand(),
      ),
    );
  }
}
