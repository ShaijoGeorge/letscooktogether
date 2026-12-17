import 'package:shared_preferences/shared_preferences.dart';

import '../models/timer_state.dart';

/// Persists user preferences and active timer state via SharedPreferences.
class PreferencesService {
  static const String _seenTutorialKey = 'seenTutorial';
  static const String _sessionTypeKey = 'timer_session_type';
  static const String _statusKey = 'timer_status';
  static const String _endTimeMsKey = 'timer_end_time_ms';
  static const String _remainingMsKey = 'timer_remaining_ms';
  static const String _focusSecondsKey = 'timer_focus_seconds';
  static const String _breakSecondsKey = 'timer_break_seconds';

  Future<bool> hasSeenTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_seenTutorialKey) ?? false;
  }

  Future<void> markTutorialSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenTutorialKey, true);
  }

  Future<void> _writeQueue = Future<void>.value();

  Future<void> saveTimerState(TimerState state) {
    final next = _writeQueue.then((_) => _writeTimerState(state));
    _writeQueue = next.catchError((_) {});
    return next;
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
        prefs.getInt(_focusSecondsKey) ?? TimerState.defaultFocusDuration.inSeconds;
    final breakSeconds =
        prefs.getInt(_breakSecondsKey) ?? TimerState.defaultBreakDuration.inSeconds;
    final remainingMs = prefs.getInt(_remainingMsKey);
    final endTimeMs = prefs.getInt(_endTimeMsKey);

    final focusDuration = Duration(seconds: focusSeconds);
    final breakDuration = Duration(seconds: breakSeconds);
    final configured =
        sessionType == TimerSessionType.focus ? focusDuration : breakDuration;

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

  Future<void> clearActiveTimerState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_endTimeMsKey);
    await prefs.setString(_statusKey, TimerStatus.idle.name);
  }
}
