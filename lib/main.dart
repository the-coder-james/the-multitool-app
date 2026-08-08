import 'dart:async';
import 'dart:io' show SocketException;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'core/router/app_router.dart';
import 'core/supabase/supabase_providers.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  // Guarded zone, because one class of Supabase failure cannot be caught at
  // the call site: when a session was saved by a previous sign-in, gotrue
  // starts a background token refresh on a timer. Offline, that throws
  // `AuthRetryableFetchException` from inside that timer — long after
  // `Supabase.initialize` returned successfully — so no try/catch around
  // startup ever sees it, and it surfaces as an unhandled exception on every
  // offline launch.
  //
  // Sync failing is expected and non-fatal here; the app's data is local.
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await _initSupabase();
    runApp(const ProviderScope(child: MultiToolApp()));
  }, (error, stack) {
    if (_isOfflineAuthFailure(error)) {
      debugPrint('sync unavailable (offline): ${error.runtimeType}');
      return;
    }
    // Anything else is a real crash and must stay loud.
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
  });
}

/// Whether [error] is just "the backend is unreachable".
///
/// Deliberately narrow: only auth's own retryable-fetch failure and raw socket
/// errors qualify. Swallowing more than this would hide genuine bugs behind a
/// blanket "probably offline".
bool _isOfflineAuthFailure(Object error) =>
    error is AuthRetryableFetchException ||
    error is SocketException ||
    error is ClientException;

/// Brings up Supabase for optional sync, and never prevents the app starting.
///
/// The app is offline-first: its data is on the device, so a failure here costs
/// only sync. Previously this was an unguarded `await` in `main`, which meant a
/// launch with no network — or with no backend configured at all — threw before
/// `runApp` and showed the user a blank screen instead of their own data.
Future<void> _initSupabase() async {
  if (Env.supabaseUrl.isEmpty || Env.supabaseAnonKey.isEmpty) return;

  try {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
    supabaseReady = true;
  } on Object catch (error, stack) {
    // Reported, not swallowed silently: sync being unavailable is a real
    // condition worth seeing in logs, just not a fatal one.
    supabaseReady = false;
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'the_multitool',
        context: ErrorDescription(
          'initializing Supabase — the app continues offline, sync is off',
        ),
      ),
    );
  }
}

class MultiToolApp extends ConsumerWidget {
  const MultiToolApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'The Multi Tool',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
