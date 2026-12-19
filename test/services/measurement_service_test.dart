import 'package:flutter_test/flutter_test.dart';
import 'package:niyata/services/measurement_service.dart';
import 'package:niyata/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMeasurementTransport implements MeasurementTransport {
  final List<Map<String, String>> pings = [];
  final List<String> optOuts = [];
  bool shouldSucceed = true;
  bool shouldThrow = false;

  @override
  Future<bool> sendPing({
    required String installationId,
    required String platform,
    required String appVersion,
  }) async {
    if (shouldThrow) {
      throw Exception('Network unavailable');
    }
    pings.add({
      'installation_id': installationId,
      'platform': platform,
      'app_version': appVersion,
    });
    return shouldSucceed;
  }

  @override
  Future<bool> sendOptOut({required String installationId}) async {
    optOuts.add(installationId);
    return shouldSucceed;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final uuidV4Regex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('generateInstallationUuid produces valid unique UUID v4 values', () {
    final first = generateInstallationUuid();
    final second = generateInstallationUuid();

    expect(uuidV4Regex.hasMatch(first), isTrue);
    expect(uuidV4Regex.hasMatch(second), isTrue);
    expect(first, isNot(second));
  });

  test(
    'persists generated installation id and reuses it across pings',
    () async {
      final prefs = PreferencesService();
      final transport = _FakeMeasurementTransport();
      var now = DateTime.utc(2026, 12, 19, 10, 0);

      final service = MeasurementService(
        preferencesService: prefs,
        transport: transport,
        now: () => now,
        idGenerator: () => '11111111-2222-4333-8444-555555555555',
        platformProvider: () => 'android',
        appVersion: '2.0.0',
      );

      final firstSent = await service.pingIfDue();
      expect(firstSent, isTrue);
      expect(transport.pings, hasLength(1));
      expect(transport.pings.first, {
        'installation_id': '11111111-2222-4333-8444-555555555555',
        'platform': 'android',
        'app_version': '2.0.0',
      });

      // Within 24h: throttled.
      now = now.add(const Duration(hours: 23, minutes: 59));
      final throttled = await service.pingIfDue();
      expect(throttled, isFalse);
      expect(transport.pings, hasLength(1));

      // At 24h: sends again with the same installation ID.
      now = now.add(const Duration(minutes: 1));
      final secondSent = await service.pingIfDue();
      expect(secondSent, isTrue);
      expect(transport.pings, hasLength(2));
      expect(
        transport.pings.last['installation_id'],
        '11111111-2222-4333-8444-555555555555',
      );
    },
  );

  test(
    'failed or throwing transport never throws and does not throttle',
    () async {
      final prefs = PreferencesService();
      final transport = _FakeMeasurementTransport()..shouldThrow = true;
      final service = MeasurementService(
        preferencesService: prefs,
        transport: transport,
        now: () => DateTime.utc(2026, 12, 19, 10, 0),
      );

      final sent = await service.pingIfDue();
      expect(sent, isFalse);
      expect(await prefs.getLastAnalyticsPingAt(), isNull);
    },
  );

  test(
    'opt-out stops future pings and notifies backend with existing id',
    () async {
      final prefs = PreferencesService();
      final transport = _FakeMeasurementTransport();
      final service = MeasurementService(
        preferencesService: prefs,
        transport: transport,
        now: () => DateTime.utc(2026, 12, 19, 10, 0),
        idGenerator: () => 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
        platformProvider: () => 'android',
        appVersion: '2.0.0',
      );

      expect(await service.pingIfDue(), isTrue);
      expect(transport.pings, hasLength(1));

      await service.setOptedOut(true);
      expect(await service.isOptedOut(), isTrue);
      expect(transport.optOuts, ['aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee']);

      expect(await service.pingIfDue(), isFalse);
      expect(transport.pings, hasLength(1));

      // Re-enabling clears throttle so the next ping runs immediately.
      await service.setOptedOut(false);
      expect(await service.isOptedOut(), isFalse);
      expect(await service.pingIfDue(), isTrue);
      expect(transport.pings, hasLength(2));
    },
  );
}
