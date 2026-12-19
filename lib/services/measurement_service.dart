import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'preferences_service.dart';
import 'supabase_service.dart';

/// Generates a cryptographically random RFC 4122 version 4 UUID.
String generateInstallationUuid([Random? random]) {
  final rng = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  String hex(int value) => value.toRadixString(16).padLeft(2, '0');
  final buffer = StringBuffer();
  for (var i = 0; i < 16; i++) {
    if (i == 4 || i == 6 || i == 8 || i == 10) {
      buffer.write('-');
    }
    buffer.write(hex(bytes[i]));
  }
  return buffer.toString();
}

/// Resolves the minimal platform label stored by anonymous installation metrics.
String currentMeasurementPlatform() {
  if (kIsWeb) return 'web';
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return 'android';
    case TargetPlatform.iOS:
      return 'ios';
    case TargetPlatform.linux:
    case TargetPlatform.macOS:
    case TargetPlatform.windows:
    case TargetPlatform.fuchsia:
      return 'desktop';
  }
}

/// Transport interface for anonymous installation Edge Functions.
abstract class MeasurementTransport {
  Future<bool> sendPing({
    required String installationId,
    required String platform,
    required String appVersion,
  });

  Future<bool> sendOptOut({required String installationId});
}

/// Default transport invoking Supabase Edge Functions with a short timeout.
class SupabaseMeasurementTransport implements MeasurementTransport {
  static const Duration _timeout = Duration(seconds: 8);

  SupabaseClient? _client() => SupabaseService.client;

  @override
  Future<bool> sendPing({
    required String installationId,
    required String platform,
    required String appVersion,
  }) async {
    final client = _client();
    if (client == null) return false;
    try {
      final response = await client.functions
          .invoke(
            'installations-ping',
            body: {
              'installation_id': installationId,
              'platform': platform,
              'app_version': appVersion,
            },
          )
          .timeout(_timeout);
      return response.status >= 200 && response.status < 300;
    } catch (e) {
      debugPrint('Installation ping failed (non-fatal): $e');
      return false;
    }
  }

  @override
  Future<bool> sendOptOut({required String installationId}) async {
    final client = _client();
    if (client == null) return false;
    try {
      final response = await client.functions
          .invoke(
            'installations-opt-out',
            body: {'installation_id': installationId},
          )
          .timeout(_timeout);
      return response.status >= 200 && response.status < 300;
    } catch (e) {
      debugPrint('Installation opt-out sync failed (non-fatal): $e');
      return false;
    }
  }
}

/// First-party, opt-out anonymous installation measurement service.
///
/// Generates a random UUID v4 stored locally (never hardware or ad IDs) and
/// reports activity at most once per 24 hours on app launch or resume.
class MeasurementService {
  static const Duration pingInterval = Duration(hours: 24);
  static const String defaultAppVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '2.0.0',
  );

  final PreferencesService _preferencesService;
  final MeasurementTransport _transport;
  final DateTime Function() _now;
  final String Function() _idGenerator;
  final String Function() _platformProvider;
  final String _appVersion;

  bool _pingInFlight = false;

  MeasurementService({
    PreferencesService? preferencesService,
    MeasurementTransport? transport,
    DateTime Function()? now,
    String Function()? idGenerator,
    String Function()? platformProvider,
    String appVersion = defaultAppVersion,
  }) : _preferencesService = preferencesService ?? PreferencesService(),
       _transport = transport ?? SupabaseMeasurementTransport(),
       _now = now ?? DateTime.now,
       _idGenerator = idGenerator ?? generateInstallationUuid,
       _platformProvider = platformProvider ?? currentMeasurementPlatform,
       _appVersion = appVersion;

  Future<bool> isOptedOut() => _preferencesService.isAnalyticsOptedOut();

  /// Updates the user's opt-out preference and notifies the backend best-effort.
  Future<void> setOptedOut(bool optedOut) async {
    await _preferencesService.setAnalyticsOptedOut(optedOut);
    if (optedOut) {
      final existingId = await _preferencesService.getInstallationId();
      if (existingId != null && existingId.isNotEmpty) {
        await _transport.sendOptOut(installationId: existingId);
      }
      return;
    }

    // Re-enabling allows a fresh ping on the next check without waiting 24h.
    await _preferencesService.clearLastAnalyticsPingAt();
  }

  /// Sends an anonymous installation ping if enabled and due (max once per 24h).
  ///
  /// Never throws and must never block UI startup or clock rendering.
  Future<bool> pingIfDue() async {
    if (_pingInFlight) return false;
    _pingInFlight = true;
    try {
      if (await _preferencesService.isAnalyticsOptedOut()) {
        return false;
      }

      final now = _now();
      final lastPing = await _preferencesService.getLastAnalyticsPingAt();
      if (lastPing != null && now.difference(lastPing) < pingInterval) {
        return false;
      }

      final installationId = await _getOrCreateInstallationId();
      final sent = await _transport.sendPing(
        installationId: installationId,
        platform: _platformProvider(),
        appVersion: _appVersion,
      );
      if (sent) {
        await _preferencesService.setLastAnalyticsPingAt(now);
      }
      return sent;
    } catch (e) {
      debugPrint('Measurement ping skipped: $e');
      return false;
    } finally {
      _pingInFlight = false;
    }
  }

  Future<String> _getOrCreateInstallationId() async {
    final existing = await _preferencesService.getInstallationId();
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final created = _idGenerator();
    await _preferencesService.setInstallationId(created);
    return created;
  }
}
