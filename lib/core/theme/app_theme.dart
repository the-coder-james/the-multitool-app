import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../profile/profile_repository.dart';
import '../supabase/supabase_providers.dart';

abstract final class AppTheme {
  static final light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
    useMaterial3: true,
  );

  static final dark = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: Brightness.dark,
    ),
    useMaterial3: true,
  );
}

/// Theme preference, persisted in `profiles.settings.theme`.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    if (ref.watch(currentSessionProvider) != null) _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final row = await ref.read(profileRepositoryProvider).fetch();
    final saved = (row?['settings'] as Map<String, dynamic>?)?['theme'];
    if (saved is String) {
      state = ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
    }
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(profileRepositoryProvider).updateSetting('theme', mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
