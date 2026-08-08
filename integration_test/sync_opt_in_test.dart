import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:the_multitool/main.dart' as app;

/// Sync opt-in, driven through the real UI against the local Supabase stack.
///
/// **This one needs a backend** — unlike `shell_flow_test.dart` and
/// `wifi_flow_test.dart`, which deliberately run against a closed port. Start
/// it with `make db-start` and create the account with `make test-user`, then:
///
///   make e2e-sync
///
/// It exists because sign-in is the one path the offline-first migration left
/// genuinely reachable-but-unexercised: every other flow works signed-out, so
/// nothing else would notice if login broke. Two real bugs it would have
/// caught:
///
/// - `[auth.email] enable_signup = false` in `supabase/config.toml` disables
///   the whole email provider, so *logging in* returned HTTP 422
///   `email_provider_disabled`. Signup is blocked at `[auth] enable_signup`
///   instead.
/// - The login screen popped to `/` on success, replacing the navigation stack
///   and landing the user on the dashboard. Sign-in had worked, but nothing
///   visibly changed — the sync state it enables lives on profile, which is
///   where this screen is pushed from.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('enable sync → sign in → returns to profile with sync on',
      (tester) async {
    await app.main();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    // Signed out is the default state, and the app is fully usable in it.
    expect(find.text('Sync off'), findsOneWidget);
    expect(
      find.text('Back up'),
      findsNothing,
      reason: 'backup/restore must stay hidden until a session exists',
    );

    await tester.ensureVisible(find.text('Enable sync'));
    await tester.tap(find.text('Enable sync'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'phase1-check@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'test-123456');
    await tester.tap(find.text('Sign in'));

    // Poll: the sign-in round-trip and the auth-state rebuild both land after
    // `pumpAndSettle` would have returned.
    for (var i = 0; i < 40 && find.text('Sync on').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pumpAndSettle();

    if (find.text('Sync on').evaluate().isEmpty) {
      // Dump the tree rather than screenshot: under `flutter drive`,
      // `takeScreenshot` captures the launch image, not the rendered frame.
      final texts = find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data)
          .whereType<String>()
          .take(30)
          .toList();
      fail('sign-in did not enable sync. On screen: $texts');
    }

    // Back on profile — not the dashboard — with sync on and its actions live.
    expect(find.text('Sync on'), findsOneWidget);
    expect(find.text('Back up'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
  });
}
