import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/app_config.dart';

/// Thin lifecycle wrapper around the Supabase client.
///
/// Initialization is intentionally non-fatal and non-blocking for ordinary
/// offline clock usage: when configuration is missing or initialization fails,
/// Niyata continues running normally in offline mode.
class SupabaseService {
  static bool _isInitialized = false;
  static SupabaseClient? _overrideClient;

  SupabaseService._();

  /// Whether a Supabase client has been successfully initialized.
  static bool get isInitialized => _isInitialized || _overrideClient != null;

  /// Active [SupabaseClient], or `null` when running unconfigured / offline.
  static SupabaseClient? get client {
    if (_overrideClient != null) return _overrideClient;
    if (!_isInitialized) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Initializes Supabase if public client configuration is present.
  ///
  /// Returns `true` if initialized (or already initialized), `false` otherwise.
  static Future<bool> initialize({AppConfig? config}) async {
    if (_isInitialized) return true;

    final resolved = config ?? AppConfig.fromEnvironment();
    if (!resolved.isSupabaseConfigured) {
      debugPrint('Supabase not configured; continuing in offline-only mode.');
      return false;
    }

    try {
      await Supabase.initialize(
        url: resolved.supabaseUrl.trim(),
        publishableKey: resolved.supabaseAnonKey.trim(),
        authOptions: const FlutterAuthClientOptions(autoRefreshToken: true),
      );
      _isInitialized = true;
      return true;
    } catch (e) {
      debugPrint('Supabase initialization failed (continuing offline): $e');
      return false;
    }
  }

  /// Injects a mock/fake client for unit testing.
  @visibleForTesting
  static void setClientForTesting(SupabaseClient? client) {
    _overrideClient = client;
  }

  /// Resets internal test flags without touching platform plugins.
  @visibleForTesting
  static void resetForTesting() {
    _isInitialized = false;
    _overrideClient = null;
  }
}
