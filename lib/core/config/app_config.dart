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

  /// Support email & legal/web URLs (GitHub Pages)
  static const String supportEmail = 'shopytadz@gmail.com';
  static const String webBaseUrl =
      'https://salah97nashaat.github.io/shopytadz-app';
  static const String privacyPolicyUrl = '$webBaseUrl/privacy-policy.html';

  static String listingShareUrl(String listingId) =>
      '$webBaseUrl/ad.html?id=$listingId';

  /// Synthetic email domain used internally so Syrian phone login works
  /// on Supabase Free Tier with $0 SMS cost. Never shown to end users.
  static const String syntheticAuthDomain = 'shopytadz.app';
}
