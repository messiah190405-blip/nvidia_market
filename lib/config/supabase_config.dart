/// Supabase runtime configuration.
/// Defaults to the configured Nvidia Market Supabase project and can be
/// overridden at build time via `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
class SupabaseConfig {
  static const String _defaultUrl = 'https://xeaomnuvfovjyupeeuit.supabase.co';
  static const String _defaultAnonKey =
      'sb_publishable_Dtph5KXAVPGK_b-YuC7x7Q_-x3Jar04';

  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get url =>
      _envUrl.trim().isNotEmpty ? _envUrl.trim() : _defaultUrl;

  static String get anonKey =>
      _envAnonKey.trim().isNotEmpty ? _envAnonKey.trim() : _defaultAnonKey;

  static bool get hasCredentials => url.isNotEmpty && anonKey.isNotEmpty;
}
