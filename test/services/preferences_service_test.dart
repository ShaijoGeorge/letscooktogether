import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:niyata/models/app_preferences.dart';
import 'package:niyata/models/timer_state.dart';
import 'package:niyata/services/preferences_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Default values are returned when storage is empty', () async {
    final service = PreferencesService();
    final prefs = await service.loadPreferences();

    expect(prefs.clockFormat, ClockFormat.h12);
    expect(prefs.clockFont, ClockFont.inter);
    expect(prefs.appFont, AppFont.inter);
    expect(prefs.clockLayout, ClockLayout.classic);
    expect(prefs.clockScale, 1.0);
    expect(prefs.isLandscape, isTrue);
    expect(prefs.showSeconds, isTrue);
    expect(prefs.showMilliseconds, isFalse);
    expect(prefs.showDate, isTrue);
    expect(prefs.keepScreenAwake, isTrue);
    expect(prefs.focusDurationMinutes, 25);
    expect(prefs.breakDurationMinutes, 5);
    expect(prefs.soundEnabled, isTrue);
    expect(prefs.vibrationEnabled, isTrue);
    expect(prefs.seenTutorial, isFalse);
    expect(await service.hasSeenTutorial(), isFalse);
    expect(await service.loadTimerState(), isNull);
  });

  test('Saving and loading preferences round-trips all fields', () async {
    final service = PreferencesService();
    const expected = AppPreferences(
      clockFormat: ClockFormat.h24,
      clockFont: ClockFont.digital7,
      appFont: AppFont.jetbrainsMono,
      clockLayout: ClockLayout.editorial,
      clockScale: 1.25,
      isLandscape: true,
      showSeconds: false,
      showMilliseconds: true,
      showDate: false,
      keepScreenAwake: false,
      focusDurationMinutes: 45,
      breakDurationMinutes: 10,
      soundEnabled: false,
      vibrationEnabled: false,
      seenTutorial: true,
    );

    await service.savePreferences(expected);
    final loaded = await service.loadPreferences();

    expect(loaded.clockFormat, ClockFormat.h24);
    expect(loaded.clockFont, ClockFont.digital7);
    expect(loaded.appFont, AppFont.jetbrainsMono);
    expect(loaded.clockLayout, ClockLayout.editorial);
    expect(loaded.clockScale, 1.25);
    expect(loaded.isLandscape, isTrue);
    expect(loaded.showSeconds, isFalse);
    expect(loaded.showMilliseconds, isTrue);
    expect(loaded.showDate, isFalse);
    expect(loaded.keepScreenAwake, isFalse);
    expect(loaded.focusDurationMinutes, 45);
    expect(loaded.breakDurationMinutes, 10);
    expect(loaded.soundEnabled, isFalse);
    expect(loaded.vibrationEnabled, isFalse);
    expect(loaded.seenTutorial, isTrue);
  });

  test('Updating individual preferences preserves all other values', () async {
    final service = PreferencesService();
    final initial = await service.loadPreferences();

    final updatedFormat = initial.copyWith(clockFormat: ClockFormat.h12AmPm);
    await service.savePreferences(updatedFormat);

    final afterFormat = await service.loadPreferences();
    expect(afterFormat.clockFormat, ClockFormat.h12AmPm);
    expect(afterFormat.showSeconds, isTrue);
    expect(afterFormat.focusDurationMinutes, 25);

    final updatedSound = afterFormat.copyWith(soundEnabled: false);
    await service.savePreferences(updatedSound);

    final afterSound = await service.loadPreferences();
    expect(afterSound.clockFormat, ClockFormat.h12AmPm);
    expect(afterSound.soundEnabled, isFalse);
    expect(afterSound.vibrationEnabled, isTrue);

    await service.markTutorialSeen();
    expect(await service.hasSeenTutorial(), isTrue);
    expect((await service.loadPreferences()).seenTutorial, isTrue);
  });

  test(
    'Missing or invalid stored values fall back safely to valid defaults/bounds',
    () async {
      SharedPreferences.setMockInitialValues({
        'pref_clock_format': 'invalid_format',
        'pref_clock_font': 'unknown_clock_font',
        'pref_app_font': 'unknown_app_font',
        'pref_clock_layout': 'unknown_layout',
        'pref_clock_scale': 3.5,
        'pref_focus_minutes': 999,
        'pref_break_minutes': -5,
        // Omit boolean keys to verify missing-key defaults.
      });

      final service = PreferencesService();
      final prefs = await service.loadPreferences();

      expect(prefs.clockFormat, ClockFormat.h12);
      expect(prefs.clockFont, ClockFont.inter);
      expect(prefs.appFont, AppFont.inter);
      expect(prefs.clockLayout, ClockLayout.classic);
      expect(prefs.clockScale, AppPreferences.maxClockScale);
      expect(prefs.focusDurationMinutes, AppPreferences.maxFocusMinutes);
      expect(prefs.breakDurationMinutes, AppPreferences.minBreakMinutes);
      expect(prefs.showSeconds, isTrue);
      expect(prefs.showDate, isTrue);
      expect(prefs.keepScreenAwake, isTrue);
      expect(prefs.soundEnabled, isTrue);
      expect(prefs.vibrationEnabled, isTrue);
      expect(prefs.seenTutorial, isFalse);
    },
  );

  test(
    'Invalid or partial timer state falls back safely when loading',
    () async {
      SharedPreferences.setMockInitialValues({
        'timer_session_type': 'unknown',
        'timer_status': 'corrupted_status',
        'timer_remaining_ms': -2500,
      });

      final service = PreferencesService();
      final loaded = await service.loadTimerState();

      expect(loaded, isNotNull);
      expect(loaded!.sessionType, TimerSessionType.focus);
      expect(loaded.status, TimerStatus.idle);
      expect(loaded.remaining, Duration.zero);
      expect(loaded.focusDuration, TimerState.defaultFocusDuration);
      expect(loaded.breakDuration, TimerState.defaultBreakDuration);
    },
  );

  test(
    'Restoring previous settings across new service instances works',
    () async {
      final writer = PreferencesService();
      await writer.savePreferences(
        const AppPreferences(
          clockFormat: ClockFormat.h12AmPm,
          isLandscape: true,
          showSeconds: false,
          showDate: false,
          keepScreenAwake: false,
          focusDurationMinutes: 50,
          breakDurationMinutes: 15,
          soundEnabled: false,
          vibrationEnabled: true,
          seenTutorial: true,
        ),
      );

      final endTime = DateTime(2026, 12, 17, 12, 30, 0);
      await writer.saveTimerState(
        TimerState(
          sessionType: TimerSessionType.breakSession,
          status: TimerStatus.running,
          focusDuration: const Duration(minutes: 50),
          breakDuration: const Duration(minutes: 15),
          remaining: const Duration(minutes: 12),
          endTime: endTime,
        ),
      );

      // Simulate app restart with a fresh PreferencesService instance.
      final reader = PreferencesService();
      final restoredPrefs = await reader.loadPreferences();
      final restoredTimer = await reader.loadTimerState();

      expect(restoredPrefs.clockFormat, ClockFormat.h12AmPm);
      expect(restoredPrefs.isLandscape, isTrue);
      expect(restoredPrefs.showSeconds, isFalse);
      expect(restoredPrefs.focusDurationMinutes, 50);
      expect(restoredPrefs.breakDurationMinutes, 15);
      expect(restoredPrefs.soundEnabled, isFalse);
      expect(restoredPrefs.seenTutorial, isTrue);

      expect(restoredTimer, isNotNull);
      expect(restoredTimer!.sessionType, TimerSessionType.breakSession);
      expect(restoredTimer.status, TimerStatus.running);
      expect(restoredTimer.remaining, const Duration(minutes: 12));
      expect(restoredTimer.endTime, endTime);

      await reader.clearActiveTimerState();
      final clearedTimer = await reader.loadTimerState();
      expect(clearedTimer!.status, TimerStatus.idle);
      expect(clearedTimer.endTime, isNull);
    },
  );

  test('Duration clamping enforces min, max, and 5-minute focus steps', () {
    expect(AppPreferences.clampFocusMinutes(1), 5);
    expect(AppPreferences.clampFocusMinutes(150), 120);
    expect(AppPreferences.clampFocusMinutes(27), 25);
    expect(AppPreferences.clampFocusMinutes(28), 30);

    expect(AppPreferences.clampBreakMinutes(0), 1);
    expect(AppPreferences.clampBreakMinutes(45), 30);
    expect(AppPreferences.clampBreakMinutes(12), 12);
  });
}
