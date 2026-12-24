/// ShopyTadz — Zero-Cost Serverless Configuration (Supabase Free Tier)
/// Fill in SUPABASE_URL and SUPABASE_ANON_KEY after creating your free
/// Supabase project, or pass them via --dart-define at build time.
class AppConfig {
  static const String appName = 'ShopyTadz';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://cdctftdbazeificyojmx.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_s1C6SBKeAE39EIL0gRlDYQ_yJUhsSUy',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  /// Support email & legal URLs (update with your GitHub Pages / domain link)
  static const String supportEmail = 'shopytadz@gmail.com';
  static const String privacyPolicyUrl =
      'https://nashaat97.blogspot.com/2025/05/blog-post.html';

  /// Synthetic email domain used internally so Syrian phone login works
  /// on Supabase Free Tier with $0 SMS cost. Never shown to end users.
  static const String syntheticAuthDomain = 'shopytadz.app';
}
