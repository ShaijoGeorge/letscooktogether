import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:niyata/models/timer_state.dart';
import 'package:niyata/services/audio_service.dart';
import 'package:niyata/services/preferences_service.dart';
import 'package:niyata/services/timer_service.dart';

class _FakeAudioService implements AudioService {
  int playCount = 0;

  @override
  Future<void> playCompletion() async {
    playCount++;
  }

  @override
  void dispose() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime currentNow;
  late _FakeAudioService fakeAudio;
  late PreferencesService prefsService;
  late int vibrateCount;

  TimerService createService() {
    return TimerService(
      audioService: fakeAudio,
      preferencesService: prefsService,
      now: () => currentNow,
      onVibrate: () async {
        vibrateCount++;
      },
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    currentNow = DateTime(2026, 12, 17, 10, 0, 0);
    fakeAudio = _FakeAudioService();
    prefsService = PreferencesService();
    vibrateCount = 0;
  });

  test(
    'Initial timer duration defaults to 25m focus and 5m break in idle state',
    () {
      final service = createService();
      addTearDown(service.dispose);

      expect(service.state.sessionType, TimerSessionType.focus);
      expect(service.state.status, TimerStatus.idle);
      expect(service.state.focusDuration, const Duration(minutes: 25));
      expect(service.state.breakDuration, const Duration(minutes: 5));
      expect(service.state.remaining, const Duration(minutes: 25));
      expect(service.state.endTime, isNull);
      expect(service.state.formattedTime, '25:00');
    },
  );

  test('Starting a session begins countdown with absolute endTime', () {
    final service = createService();
    addTearDown(service.dispose);

    service.start();

    expect(service.state.isRunning, isTrue);
    expect(service.state.endTime, currentNow.add(const Duration(minutes: 25)));
    expect(service.state.formattedTime, '25:00');
  });

  test('Pausing a session stops decreasing and clears endTime', () {
    final service = createService();
    addTearDown(service.dispose);

    service.start();
    currentNow = currentNow.add(const Duration(minutes: 5));
    service.pause();

    expect(service.state.isPaused, isTrue);
    expect(service.state.endTime, isNull);
    expect(service.state.remaining, const Duration(minutes: 20));

    // Advancing clock while paused does not change remaining time.
    currentNow = currentNow.add(const Duration(minutes: 3));
    service.syncWithClock();
    expect(service.state.remaining, const Duration(minutes: 20));
  });

  test(
    'Resuming a session continues countdown from saved remaining duration',
    () {
      final service = createService();
      addTearDown(service.dispose);

      service.start();
      currentNow = currentNow.add(const Duration(minutes: 5));
      service.pause();

      currentNow = currentNow.add(const Duration(minutes: 10));
      service.start();

      expect(service.state.isRunning, isTrue);
      expect(
        service.state.endTime,
        currentNow.add(const Duration(minutes: 20)),
      );

      currentNow = currentNow.add(const Duration(minutes: 2));
      service.syncWithClock();
      expect(service.state.remaining, const Duration(minutes: 18));
    },
  );

  test(
    'Resetting a session restores configured duration from running, paused, and finished',
    () async {
      final service = createService();
      addTearDown(service.dispose);

      // From running
      service.start();
      currentNow = currentNow.add(const Duration(minutes: 4));
      service.reset();
      expect(service.state.status, TimerStatus.idle);
      expect(service.state.remaining, const Duration(minutes: 25));
      expect(service.state.endTime, isNull);

      // From paused
      service.start();
      currentNow = currentNow.add(const Duration(minutes: 2));
      service.pause();
      service.reset();
      expect(service.state.status, TimerStatus.idle);
      expect(service.state.remaining, const Duration(minutes: 25));

      // From finished
      service.start();
      currentNow = currentNow.add(const Duration(minutes: 25));
      service.syncWithClock();
      await Future<void>.delayed(Duration.zero);
      expect(service.state.isFinished, isTrue);

      service.reset();
      expect(service.state.status, TimerStatus.idle);
      expect(service.state.isFinished, isFalse);
      expect(service.state.remaining, const Duration(minutes: 25));
    },
  );

  test(
    'Timer expiration transitions to finished and clamps negative duration to zero',
    () async {
      final service = createService();
      addTearDown(service.dispose);

      service.start();
      currentNow = currentNow.add(const Duration(minutes: 30));
      service.syncWithClock();
      await Future<void>.delayed(Duration.zero);

      expect(service.state.isFinished, isTrue);
      expect(service.state.remaining, Duration.zero);
      expect(service.state.endTime, isNull);
      expect(service.state.displayText, 'DONE');
    },
  );

  test(
    'Completion callback and alerts are invoked only once per expiration',
    () async {
      final service = createService();
      addTearDown(service.dispose);

      int finishedNotifications = 0;
      service.addListener(() {
        if (service.state.isFinished) {
          finishedNotifications++;
        }
      });

      service.start();
      currentNow = currentNow.add(const Duration(minutes: 25));
      service.syncWithClock();
      service.syncWithClock();
      service.pause();
      service.start();
      await Future<void>.delayed(Duration.zero);

      expect(finishedNotifications, 1);
      expect(fakeAudio.playCount, 1);
      expect(vibrateCount, 1);
    },
  );

  test(
    'Focus-to-break transition switches session and starts break countdown',
    () async {
      final service = createService();
      addTearDown(service.dispose);

      service.start();
      currentNow = currentNow.add(const Duration(minutes: 25));
      service.syncWithClock();
      await Future<void>.delayed(Duration.zero);
      expect(service.state.isFinished, isTrue);

      service.startBreak();

      expect(service.state.sessionType, TimerSessionType.breakSession);
      expect(service.state.sessionLabel, 'BREAK');
      expect(service.state.isRunning, isTrue);
      expect(service.state.remaining, const Duration(minutes: 5));
      expect(service.state.formattedTime, '05:00');
      expect(service.state.endTime, currentNow.add(const Duration(minutes: 5)));

      currentNow = currentNow.add(const Duration(minutes: 1));
      service.pause();
      expect(service.state.remaining, const Duration(minutes: 4));

      service.reset();
      expect(service.state.remaining, const Duration(minutes: 5));
      expect(service.state.status, TimerStatus.idle);

      service.switchSession(TimerSessionType.focus);
      expect(service.state.sessionType, TimerSessionType.focus);
      expect(service.state.remaining, const Duration(minutes: 25));
    },
  );

  test(
    'Restoring persisted running timer state recovers accurate remaining time',
    () async {
      final service1 = createService();
      service1.start();
      await Future<void>.delayed(Duration.zero);
      service1.dispose();

      // Simulate app closed for 7 minutes, then reopened.
      currentNow = currentNow.add(const Duration(minutes: 7));
      final service2 = createService();
      addTearDown(service2.dispose);
      await service2.restore();

      expect(service2.state.isRunning, isTrue);
      expect(service2.state.remaining, const Duration(minutes: 18));
    },
  );

  test(
    'Restoring persisted paused timer state recovers exact paused duration',
    () async {
      final service1 = createService();
      service1.start();
      currentNow = currentNow.add(const Duration(minutes: 6));
      service1.pause();
      await Future<void>.delayed(Duration.zero);
      service1.dispose();

      // Simulate app closed for 1 hour while paused.
      currentNow = currentNow.add(const Duration(hours: 1));
      final service2 = createService();
      addTearDown(service2.dispose);
      await service2.restore();

      expect(service2.state.isPaused, isTrue);
      expect(service2.state.remaining, const Duration(minutes: 19));
      expect(service2.state.endTime, isNull);
    },
  );

  test(
    'Restoring persisted expired running timer completes without alerts',
    () async {
      final service1 = createService();
      service1.start();
      await Future<void>.delayed(Duration.zero);
      service1.dispose();

      // Simulate app closed past the 25-minute end time.
      currentNow = currentNow.add(const Duration(minutes: 30));
      final service2 = createService();
      addTearDown(service2.dispose);
      await service2.restore();

      expect(service2.state.isFinished, isTrue);
      expect(service2.state.remaining, Duration.zero);
      expect(fakeAudio.playCount, 0);
      expect(vibrateCount, 0);
    },
  );

  test('Multiple pause and resume cycles have zero time drift', () {
    final service = createService();
    addTearDown(service.dispose);

    service.start();
    for (int i = 0; i < 5; i++) {
      currentNow = currentNow.add(const Duration(minutes: 2, seconds: 30));
      service.pause();
      currentNow = currentNow.add(const Duration(seconds: 40));
      service.start();
    }

    // 5 * 2.5 minutes = 12.5 minutes elapsed -> 12m30s remaining.
    currentNow = currentNow.add(const Duration(seconds: 30));
    service.syncWithClock();
    expect(service.state.remaining, const Duration(minutes: 12));
  });

  test('Sound and vibration preferences gate completion feedback', () async {
    final service = createService();
    addTearDown(service.dispose);
    service.enableSound = false;
    service.enableVibration = false;

    service.start();
    currentNow = currentNow.add(const Duration(minutes: 25));
    service.syncWithClock();
    await Future<void>.delayed(Duration.zero);

    expect(service.state.isFinished, isTrue);
    expect(fakeAudio.playCount, 0);
    expect(vibrateCount, 0);
  });

  test(
    'configureDurations validates bounds and does not alter running session',
    () {
      final service = createService();
      addTearDown(service.dispose);

      service.start();
      currentNow = currentNow.add(const Duration(minutes: 5));
      service.syncWithClock();
      expect(service.state.remaining, const Duration(minutes: 20));

      service.configureDurations(
        focusDuration: const Duration(minutes: 200),
        breakDuration: const Duration(minutes: 0),
      );

      // Running session remains unaffected; next session gets clamped values.
      expect(service.state.remaining, const Duration(minutes: 20));
      expect(service.state.focusDuration, const Duration(minutes: 120));
      expect(service.state.breakDuration, const Duration(minutes: 1));

      service.reset();
      expect(service.state.remaining, const Duration(minutes: 120));
    },
  );
}
