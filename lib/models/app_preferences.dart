import 'timer_state.dart';

/// Immutable user preferences for Niyata.
class AppPreferences {
  static const int minFocusMinutes = 5;
  static const int maxFocusMinutes = 120;
  static const int focusStepMinutes = 5;
  static const int defaultFocusMinutes = 25;

  static const int minBreakMinutes = 1;
  static const int maxBreakMinutes = 30;
  static const int breakStepMinutes = 1;
  static const int defaultBreakMinutes = 5;

  final ClockFormat clockFormat;
  final bool isLandscape;
  final bool showSeconds;
  final bool showMilliseconds;
  final bool showDate;
  final bool keepScreenAwake;
  final int focusDurationMinutes;
  final int breakDurationMinutes;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool seenTutorial;

  const AppPreferences({
    this.clockFormat = ClockFormat.h12,
    this.isLandscape = true,
    this.showSeconds = true,
    this.showMilliseconds = false,
    this.showDate = true,
    this.keepScreenAwake = true,
    this.focusDurationMinutes = defaultFocusMinutes,
    this.breakDurationMinutes = defaultBreakMinutes,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.seenTutorial = false,
  });

  static int clampFocusMinutes(int minutes) {
    final clamped = minutes.clamp(minFocusMinutes, maxFocusMinutes);
    return ((clamped / focusStepMinutes).round() * focusStepMinutes)
        .clamp(minFocusMinutes, maxFocusMinutes);
  }

  static int clampBreakMinutes(int minutes) {
    return minutes.clamp(minBreakMinutes, maxBreakMinutes);
  }

  Duration get focusDuration => Duration(minutes: focusDurationMinutes);
  Duration get breakDuration => Duration(minutes: breakDurationMinutes);

  AppPreferences copyWith({
    ClockFormat? clockFormat,
    bool? isLandscape,
    bool? showSeconds,
    bool? showMilliseconds,
    bool? showDate,
    bool? keepScreenAwake,
    int? focusDurationMinutes,
    int? breakDurationMinutes,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? seenTutorial,
  }) {
    return AppPreferences(
      clockFormat: clockFormat ?? this.clockFormat,
      isLandscape: isLandscape ?? this.isLandscape,
      showSeconds: showSeconds ?? this.showSeconds,
      showMilliseconds: showMilliseconds ?? this.showMilliseconds,
      showDate: showDate ?? this.showDate,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      focusDurationMinutes: focusDurationMinutes != null
          ? clampFocusMinutes(focusDurationMinutes)
          : this.focusDurationMinutes,
      breakDurationMinutes: breakDurationMinutes != null
          ? clampBreakMinutes(breakDurationMinutes)
          : this.breakDurationMinutes,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      seenTutorial: seenTutorial ?? this.seenTutorial,
    );
  }
}
