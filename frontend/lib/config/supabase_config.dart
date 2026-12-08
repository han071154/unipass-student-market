class SupabaseConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://cnuqoyhjpuypqwotokjk.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_7M68oKybjJY7OOitJXthbA_8z4Vluqx',
  );

  static bool get isConfigured =>
      !supabaseUrl.contains('your-project-id') &&
      !supabaseAnonKey.contains('your-supabase-anon-key');
}
