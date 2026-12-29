/// Non-secret client-side build configuration passed via `--dart-define`.
///
/// Strictly forbidden here:
///   - `ONESIGNAL_REST_API_KEY`
///   - `SUPABASE_SECRET_KEY`
///   - `GEMINI_API_KEY`
///   - `BRAWL_STARS_API_TOKEN`
class StarrAppConfig {
  StarrAppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const String oneSignalAppId = String.fromEnvironment(
    'ONESIGNAL_APP_ID',
    defaultValue: '',
  );

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static bool get hasOneSignal => oneSignalAppId.trim().isNotEmpty;
  static bool get hasSupabaseClient =>
      supabaseUrl.trim().isNotEmpty &&
      supabasePublishableKey.trim().startsWith('sb_publishable_');
}
