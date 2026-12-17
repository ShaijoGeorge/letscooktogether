import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/app_preferences.dart';
import '../models/timer_state.dart';
import 'audio_service.dart';
import 'preferences_service.dart';

/// Timestamp-based focus/break countdown engine independent of UI widgets.
class TimerService extends ChangeNotifier {
  final AudioService _audioService;
  final PreferencesService _preferencesService;
  final DateTime Function() _now;
  final Future<void> Function()? _onVibrate;

  Timer? _ticker;
  TimerState _state = const TimerState();
  bool enableSound;
  bool enableVibration;
  bool _isDisposed = false;

  TimerService({
    AudioService? audioService,
    PreferencesService? preferencesService,
    DateTime Function()? now,
    Future<void> Function()? onVibrate,
    this.enableSound = true,
    this.enableVibration = true,
  }) : _audioService = audioService ?? AudioService(),
       _preferencesService = preferencesService ?? PreferencesService(),
       _now = now ?? DateTime.now,
       _onVibrate = onVibrate;

  TimerState get state => _state;

  /// Restores persisted timer state on startup and reconciles elapsed time.
  Future<void> restore() async {
    final saved = await _preferencesService.loadTimerState();
    if (_isDisposed || saved == null) return;

    if (saved.status == TimerStatus.running && saved.endTime != null) {
      final diff = saved.endTime!.difference(_now());
      if (diff <= Duration.zero) {
        _state = saved;
        await _completeSession(playAlerts: false);
      } else {
        _state = saved.copyWith(remaining: diff);
        _startTicker();
        _notify();
      }
      return;
    }

    if (saved.status == TimerStatus.finished) {
      // Clear stale completed state back to configured duration on fresh launch.
      _state = saved.copyWith(
        status: TimerStatus.idle,
        remaining: saved.configuredDuration,
        clearEndTime: true,
      );
      await _preferencesService.saveTimerState(_state);
      _notify();
      return;
    }

    _state = saved.copyWith(clearEndTime: true);
    _notify();
  }

  void toggleStartPause() {
    if (_state.isFinished) return;
    if (_state.isRunning) {
      pause();
    } else {
      start();
    }
  }

  void start() {
    if (_state.isRunning || _state.isFinished) return;

    final startingRemaining = _state.remaining > Duration.zero
        ? _state.remaining
        : _state.configuredDuration;

    _state = _state.copyWith(
      status: TimerStatus.running,
      remaining: startingRemaining,
      endTime: _now().add(startingRemaining),
    );
    _startTicker();
    _persistState();
    _notify();
  }

  void pause() {
    if (!_state.isRunning) return;

    _ticker?.cancel();
    _ticker = null;

    final diff = _state.endTime != null
        ? _state.endTime!.difference(_now())
        : _state.remaining;

    if (diff <= Duration.zero) {
      unawaited(_completeSession());
      return;
    }

    _state = _state.copyWith(
      status: TimerStatus.paused,
      remaining: diff,
      clearEndTime: true,
    );
    _persistState();
    _notify();
  }

  void reset() {
    _ticker?.cancel();
    _ticker = null;
    _state = _state.copyWith(
      status: TimerStatus.idle,
      remaining: _state.configuredDuration,
      clearEndTime: true,
    );
    _persistState();
    _notify();
  }

  void switchSession(TimerSessionType sessionType) {
    _ticker?.cancel();
    _ticker = null;
    final duration = sessionType == TimerSessionType.focus
        ? _state.focusDuration
        : _state.breakDuration;
    _state = _state.copyWith(
      sessionType: sessionType,
      status: TimerStatus.idle,
      remaining: duration,
      clearEndTime: true,
    );
    _persistState();
    _notify();
  }

  void startBreak() {
    switchSession(TimerSessionType.breakSession);
    start();
  }

  void startFocus() {
    switchSession(TimerSessionType.focus);
    start();
  }

  void configureDurations({Duration? focusDuration, Duration? breakDuration}) {
    final nextFocus = focusDuration != null
        ? Duration(
            minutes: AppPreferences.clampFocusMinutes(focusDuration.inMinutes),
          )
        : _state.focusDuration;
    final nextBreak = breakDuration != null
        ? Duration(
            minutes: AppPreferences.clampBreakMinutes(breakDuration.inMinutes),
          )
        : _state.breakDuration;
    final nextConfigured = _state.sessionType == TimerSessionType.focus
        ? nextFocus
        : nextBreak;

    _state = _state.copyWith(
      focusDuration: nextFocus,
      breakDuration: nextBreak,
      remaining: _state.status == TimerStatus.idle ? nextConfigured : null,
    );
    _persistState();
    _notify();
  }

  /// Recalculates remaining duration from the absolute end timestamp.
  void syncWithClock() {
    if (!_state.isRunning || _state.endTime == null) return;

    final difference = _state.endTime!.difference(_now());
    if (difference <= Duration.zero) {
      unawaited(_completeSession());
      return;
    }

    _state = _state.copyWith(remaining: difference);
    _notify();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      syncWithClock();
    });
  }

  Future<void> _completeSession({bool playAlerts = true}) async {
    if (_state.isFinished) return;

    _ticker?.cancel();
    _ticker = null;
    _state = _state.copyWith(
      status: TimerStatus.finished,
      remaining: Duration.zero,
      clearEndTime: true,
    );
    _notify();

    if (playAlerts) {
      if (enableSound) {
        unawaited(_audioService.playCompletion());
      }
      if (enableVibration) {
        if (_onVibrate != null) {
          unawaited(_onVibrate());
        } else {
          unawaited(HapticFeedback.mediumImpact());
        }
      }
    }

    await _preferencesService.saveTimerState(_state);
  }

  void _persistState() {
    unawaited(_preferencesService.saveTimerState(_state));
  }

  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _ticker?.cancel();
    _audioService.dispose();
    super.dispose();
  }
}
