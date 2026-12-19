import 'package:flutter_test/flutter_test.dart';
import 'package:niyata/app/app_config.dart';
import 'package:niyata/services/supabase_service.dart';

void main() {
  tearDown(() {
    SupabaseService.resetForTesting();
  });

  group('AppConfig', () {
    test('reports unconfigured when values are empty', () {
      const config = AppConfig();
      expect(config.isSupabaseConfigured, isFalse);
    });

    test('reports unconfigured when URL or key is missing', () {
      const missingKey = AppConfig(supabaseUrl: 'https://example.supabase.co');
      const missingUrl = AppConfig(supabaseAnonKey: 'anon-key');
      const invalidUrl = AppConfig(
        supabaseUrl: 'not-a-url',
        supabaseAnonKey: 'anon-key',
      );
      const unsupportedScheme = AppConfig(
        supabaseUrl: 'ftp://example.supabase.co',
        supabaseAnonKey: 'anon-key',
      );

      expect(missingKey.isSupabaseConfigured, isFalse);
      expect(missingUrl.isSupabaseConfigured, isFalse);
      expect(invalidUrl.isSupabaseConfigured, isFalse);
      expect(unsupportedScheme.isSupabaseConfigured, isFalse);
    });

    test('reports configured with valid URL and anon key', () {
      const config = AppConfig(
        supabaseUrl: 'https://example.supabase.co',
        supabaseAnonKey: 'public-anon-key',
      );
      expect(config.isSupabaseConfigured, isTrue);
    });

    test('trims whitespace when validating configuration', () {
      const blank = AppConfig(supabaseUrl: '   ', supabaseAnonKey: '   ');
      const valid = AppConfig(
        supabaseUrl: '  https://example.supabase.co  ',
        supabaseAnonKey: '  public-anon-key  ',
      );
      expect(blank.isSupabaseConfigured, isFalse);
      expect(valid.isSupabaseConfigured, isTrue);
    });

    test('validates Google Web client ID presence', () {
      const missing = AppConfig();
      const blank = AppConfig(googleWebClientId: '   ');
      const configured = AppConfig(
        googleWebClientId: 'web-client-id.apps.googleusercontent.com',
      );

      expect(missing.isGoogleSignInConfigured, isFalse);
      expect(blank.isGoogleSignInConfigured, isFalse);
      expect(configured.isGoogleSignInConfigured, isTrue);
    });
  });

  group('SupabaseService', () {
    test('defaults to uninitialized with null client', () {
      expect(SupabaseService.isInitialized, isFalse);
      expect(SupabaseService.client, isNull);
    });

    test('returns false and stays offline when config is missing', () async {
      final result = await SupabaseService.initialize(
        config: const AppConfig(),
      );

      expect(result, isFalse);
      expect(SupabaseService.isInitialized, isFalse);
      expect(SupabaseService.client, isNull);
    });
  });
}
