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

  test('loadPreferences returns defaults when storage is empty', () async {
    final service = PreferencesService();
    final prefs = await service.loadPreferences();

    expect(prefs.clockFormat, ClockFormat.h12);
    expect(prefs.isLandscape, isFalse);
    expect(prefs.showSeconds, isTrue);
    expect(prefs.showDate, isTrue);
    expect(prefs.keepScreenAwake, isTrue);
    expect(prefs.focusDurationMinutes, 25);
    expect(prefs.breakDurationMinutes, 5);
    expect(prefs.soundEnabled, isTrue);
    expect(prefs.vibrationEnabled, isTrue);
    expect(prefs.seenTutorial, isFalse);
  });

  test('savePreferences and loadPreferences round-trip all values', () async {
    final service = PreferencesService();
    const expected = AppPreferences(
      clockFormat: ClockFormat.h24,
      isLandscape: true,
      showSeconds: false,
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
    expect(loaded.isLandscape, isTrue);
    expect(loaded.showSeconds, isFalse);
    expect(loaded.showDate, isFalse);
    expect(loaded.keepScreenAwake, isFalse);
    expect(loaded.focusDurationMinutes, 45);
    expect(loaded.breakDurationMinutes, 10);
    expect(loaded.soundEnabled, isFalse);
    expect(loaded.vibrationEnabled, isFalse);
    expect(loaded.seenTutorial, isTrue);
  });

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
