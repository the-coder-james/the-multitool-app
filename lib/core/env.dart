/// Build-time configuration.
///
/// Defaults target the local Supabase Docker stack (docs/SETUP.md). Override
/// with `--dart-define` for on-device runs (LAN IP) or the hosted project.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'http://127.0.0.1:54351',
  );

  // The CLI's shared local-dev default key — never valid against a hosted
  // project, so it is safe to keep in source.
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH',
  );
}
