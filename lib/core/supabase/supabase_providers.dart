import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access, used *only* for optional sync and the Wi-Fi dataset
/// download. No screen reads app data through these providers — the on-device
/// store is the source of truth (docs/ARCHITECTURE.md).
///
/// Everything here tolerates Supabase never having been initialized, because
/// offline-first means a launch with no network and no account must work.
/// `Supabase.instance` throws in that state, so [supabaseClientProvider] is
/// nullable and callers must handle null rather than assume a client.

/// Whether `Supabase.initialize` has completed.
///
/// Set by `main()` after a successful init. A plain flag rather than a
/// try/catch around `Supabase.instance` because that getter throws a bare
/// `AssertionError`, which is indistinguishable from a real bug.
var supabaseReady = false;

/// The client, or null when Supabase was never initialized (no backend
/// configured, or init failed at launch).
final supabaseClientProvider = Provider<SupabaseClient?>(
  (ref) => supabaseReady ? Supabase.instance.client : null,
);

/// Auth events, or an empty stream when there is no backend — so a widget
/// watching this never hangs waiting for a stream that can't arrive.
final authStateProvider = StreamProvider<AuthState>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client?.auth.onAuthStateChange ?? const Stream.empty();
});

/// Current session; rebuilds dependents on login/logout. Null means "not
/// syncing" — either signed out or no backend at all. It no longer gates
/// access to the app.
final currentSessionProvider = Provider<Session?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(supabaseClientProvider)?.auth.currentSession;
});

/// Whether sync is currently active: a backend exists and someone is signed in.
final syncEnabledProvider = Provider<bool>(
  (ref) => ref.watch(currentSessionProvider) != null,
);
