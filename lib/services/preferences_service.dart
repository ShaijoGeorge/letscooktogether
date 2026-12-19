import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_preferences.dart';
import '../models/timer_state.dart';

/// Persists user preferences and active timer state via SharedPreferences.
class PreferencesService {
  static const String _seenTutorialKey = 'seenTutorial';
  static const String _clockFormatKey = 'pref_clock_format';
  static const String _clockFontKey = 'pref_clock_font';
  static const String _appFontKey = 'pref_app_font';
  static const String _clockLayoutKey = 'pref_clock_layout';
  static const String _clockScaleKey = 'pref_clock_scale';
  static const String _isLandscapeKey = 'pref_is_landscape';
  static const String _showSecondsKey = 'pref_show_seconds';
  static const String _showMillisecondsKey = 'pref_show_milliseconds';
  static const String _showDateKey = 'pref_show_date';
  static const String _keepScreenAwakeKey = 'pref_keep_screen_awake';
  static const String _focusMinutesKey = 'pref_focus_minutes';
  static const String _breakMinutesKey = 'pref_break_minutes';
  static const String _soundEnabledKey = 'pref_sound_enabled';
  static const String _vibrationEnabledKey = 'pref_vibration_enabled';

  static const String _sessionTypeKey = 'timer_session_type';
  static const String _statusKey = 'timer_status';
  static const String _endTimeMsKey = 'timer_end_time_ms';
  static const String _remainingMsKey = 'timer_remaining_ms';
  static const String _focusSecondsKey = 'timer_focus_seconds';
  static const String _breakSecondsKey = 'timer_break_seconds';

  static const String _installationIdKey = 'analytics_installation_id';
  static const String _analyticsOptOutKey = 'analytics_opt_out';
  static const String _lastAnalyticsPingMsKey = 'analytics_last_ping_ms';

  Future<void> _writeQueue = Future<void>.value();

  Future<T> _enqueueWrite<T>(Future<T> Function() action) {
    final next = _writeQueue.then((_) => action());
    _writeQueue = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<AppPreferences> loadPreferences() async {
    await _writeQueue;
    final prefs = await SharedPreferences.getInstance();

    final formatName = prefs.getString(_clockFormatKey);
    final clockFormat = ClockFormat.values.firstWhere(
      (f) => f.name == formatName,
      orElse: () => ClockFormat.h12,
    );

    final clockFontName = prefs.getString(_clockFontKey);
    final clockFont = ClockFont.values.firstWhere(
      (f) => f.name == clockFontName,
      orElse: () => ClockFont.inter,
    );

    final appFontName = prefs.getString(_appFontKey);
    final appFont = AppFont.values.firstWhere(
      (f) => f.name == appFontName,
      orElse: () => AppFont.inter,
    );

    final layoutName = prefs.getString(_clockLayoutKey);
    final clockLayout = ClockLayout.values.firstWhere(
      (l) => l.name == layoutName,
      orElse: () => ClockLayout.classic,
    );

    final rawFocus =
        prefs.getInt(_focusMinutesKey) ?? AppPreferences.defaultFocusMinutes;
    final rawBreak =
        prefs.getInt(_breakMinutesKey) ?? AppPreferences.defaultBreakMinutes;

    final rawScale =
        prefs.getDouble(_clockScaleKey) ?? AppPreferences.defaultClockScale;

    return AppPreferences(
      clockFormat: clockFormat,
      clockFont: clockFont,
      appFont: appFont,
      clockLayout: clockLayout,
      clockScale: AppPreferences.clampClockScale(rawScale),
      isLandscape: prefs.getBool(_isLandscapeKey) ?? true,
      showSeconds: prefs.getBool(_showSecondsKey) ?? true,
      showMilliseconds: prefs.getBool(_showMillisecondsKey) ?? false,
      showDate: prefs.getBool(_showDateKey) ?? true,
      keepScreenAwake: prefs.getBool(_keepScreenAwakeKey) ?? true,
      focusDurationMinutes: AppPreferences.clampFocusMinutes(rawFocus),
      breakDurationMinutes: AppPreferences.clampBreakMinutes(rawBreak),
      soundEnabled: prefs.getBool(_soundEnabledKey) ?? true,
      vibrationEnabled: prefs.getBool(_vibrationEnabledKey) ?? true,
      seenTutorial: prefs.getBool(_seenTutorialKey) ?? false,
    );
  }

  Future<void> savePreferences(AppPreferences preferences) {
    return _enqueueWrite(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_clockFormatKey, preferences.clockFormat.name);
      await prefs.setString(_clockFontKey, preferences.clockFont.name);
      await prefs.setString(_appFontKey, preferences.appFont.name);
      await prefs.setString(_clockLayoutKey, preferences.clockLayout.name);
      await prefs.setDouble(
        _clockScaleKey,
        AppPreferences.clampClockScale(preferences.clockScale),
      );
      await prefs.setBool(_isLandscapeKey, preferences.isLandscape);
      await prefs.setBool(_showSecondsKey, preferences.showSeconds);
      await prefs.setBool(_showMillisecondsKey, preferences.showMilliseconds);
      await prefs.setBool(_showDateKey, preferences.showDate);
      await prefs.setBool(_keepScreenAwakeKey, preferences.keepScreenAwake);
      await prefs.setInt(
        _focusMinutesKey,
        AppPreferences.clampFocusMinutes(preferences.focusDurationMinutes),
      );
      await prefs.setInt(
        _breakMinutesKey,
        AppPreferences.clampBreakMinutes(preferences.breakDurationMinutes),
      );
      await prefs.setBool(_soundEnabledKey, preferences.soundEnabled);
      await prefs.setBool(_vibrationEnabledKey, preferences.vibrationEnabled);
      await prefs.setBool(_seenTutorialKey, preferences.seenTutorial);
    });
  }

  Future<bool> hasSeenTutorial() async {
    await _writeQueue;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_seenTutorialKey) ?? false;
  }

  Future<void> markTutorialSeen() {
    return _enqueueWrite(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_seenTutorialKey, true);
    });
  }

  Future<void> saveTimerState(TimerState state) {
    return _enqueueWrite(() => _writeTimerState(state));
  }

  Future<void> _writeTimerState(TimerState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _sessionTypeKey,
      state.sessionType == TimerSessionType.breakSession ? 'break' : 'focus',
    );
    await prefs.setString(_statusKey, state.status.name);
    await prefs.setInt(_remainingMsKey, state.remaining.inMilliseconds);
    await prefs.setInt(_focusSecondsKey, state.focusDuration.inSeconds);
    await prefs.setInt(_breakSecondsKey, state.breakDuration.inSeconds);

    if (state.endTime != null) {
      await prefs.setInt(_endTimeMsKey, state.endTime!.millisecondsSinceEpoch);
    } else {
      await prefs.remove(_endTimeMsKey);
    }
  }

  Future<TimerState?> loadTimerState() async {
    await _writeQueue;
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_statusKey)) return null;

    final sessionStr = prefs.getString(_sessionTypeKey) ?? 'focus';
    final sessionType = sessionStr == 'break'
        ? TimerSessionType.breakSession
        : TimerSessionType.focus;

    final statusStr = prefs.getString(_statusKey) ?? TimerStatus.idle.name;
    final status = TimerStatus.values.firstWhere(
      (s) => s.name == statusStr,
      orElse: () => TimerStatus.idle,
    );

    final focusSeconds =
        prefs.getInt(_focusSecondsKey) ??
        TimerState.defaultFocusDuration.inSeconds;
    final breakSeconds =
        prefs.getInt(_breakSecondsKey) ??
        TimerState.defaultBreakDuration.inSeconds;
    final remainingMs = prefs.getInt(_remainingMsKey);
    final endTimeMs = prefs.getInt(_endTimeMsKey);

    final focusDuration = Duration(seconds: focusSeconds);
    final breakDuration = Duration(seconds: breakSeconds);
    final configured = sessionType == TimerSessionType.focus
        ? focusDuration
        : breakDuration;

    return TimerState(
      sessionType: sessionType,
      status: status,
      focusDuration: focusDuration,
      breakDuration: breakDuration,
      remaining: remainingMs != null
          ? Duration(milliseconds: remainingMs < 0 ? 0 : remainingMs)
          : configured,
      endTime: endTimeMs != null
          ? DateTime.fromMillisecondsSinceEpoch(endTimeMs)
          : null,
    );
  }

  Future<void> clearActiveTimerState() {
    return _enqueueWrite(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_endTimeMsKey);
      await prefs.setString(_statusKey, TimerStatus.idle.name);
    });
  }

  Future<String?> getInstallationId() async {
    await _writeQueue;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_installationIdKey);
  }

  Future<void> setInstallationId(String id) {
    return _enqueueWrite(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_installationIdKey, id);
    });
  }

  Future<bool> isAnalyticsOptedOut() async {
    await _writeQueue;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_analyticsOptOutKey) ?? false;
  }

  Future<void> setAnalyticsOptedOut(bool optedOut) {
    return _enqueueWrite(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_analyticsOptOutKey, optedOut);
    });
  }

  Future<DateTime?> getLastAnalyticsPingAt() async {
    await _writeQueue;
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_lastAnalyticsPingMsKey);
    return ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  Future<void> setLastAnalyticsPingAt(DateTime timestamp) {
    return _enqueueWrite(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _lastAnalyticsPingMsKey,
        timestamp.millisecondsSinceEpoch,
      );
    });
  }

  Future<void> clearLastAnalyticsPingAt() {
    return _enqueueWrite(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_lastAnalyticsPingMsKey);
    });
  }
}
