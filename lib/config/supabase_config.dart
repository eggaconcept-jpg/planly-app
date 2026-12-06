import 'package:flutter/foundation.dart';

/// Public client configuration for Supabase.
///
/// These values are supplied at build time with --dart-define.
/// The publishable key is intended for use in client applications; database
/// access must still be protected by Supabase Row Level Security policies.
abstract final class SupabaseConfig {
  static const projectUrl = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isConfigured =>
      projectUrl.isNotEmpty && publishableKey.isNotEmpty;

  static void logConfigurationStatus() {
    if (kDebugMode) {
      debugPrint(
        isConfigured
            ? 'Planly: Supabase configuration is present.'
            : 'Planly: Supabase is not configured; running in local-only mode.',
      );
    }
  }
}
