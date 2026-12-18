/// Compile-time environment configuration for Niyata.
///
/// Values are supplied at build/run time using `--dart-define` or
/// `--dart-define-from-file=.env`. Only public client-side configuration
/// belongs here; never include service-role keys or backend secrets.
class AppConfig {
  final String supabaseUrl;
  final String supabaseAnonKey;

  const AppConfig({this.supabaseUrl = '', this.supabaseAnonKey = ''});

  /// Loads configuration from compile-time Dart environment defines.
  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
    );
  }

  /// Whether both required public Supabase settings are present and look valid.
  bool get isSupabaseConfigured {
    final trimmedUrl = supabaseUrl.trim();
    final trimmedKey = supabaseAnonKey.trim();
    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) return false;
    final uri = Uri.tryParse(trimmedUrl);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }
}
