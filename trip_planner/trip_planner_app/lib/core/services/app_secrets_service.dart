import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fetches and caches runtime API keys/secrets stored in Supabase `app_secrets`.
class AppSecretsService {
  static final Map<String, String> _cache = {};

  /// Returns the secret value for [key] from in-memory cache or Supabase DB.
  /// Returns `null` if unavailable or if Supabase is not initialized.
  static Future<String?> getSecret(
    String key, {
    SupabaseClient? client,
  }) async {
    final cached = _cache[key];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    try {
      final supabase = client ?? Supabase.instance.client;
      final row = await supabase
          .from('app_secrets')
          .select('value')
          .eq('key', key)
          .maybeSingle();

      final value = row?['value'] as String?;
      if (value != null && value.isNotEmpty) {
        _cache[key] = value;
        return value;
      }
    } catch (e) {
      debugPrint('AppSecretsService: failed to fetch "$key" from Supabase: $e');
    }
    return null;
  }

  /// Clears the in-memory secret cache (e.g., on sign-out or key rotation).
  static void clearCache() => _cache.clear();
}
