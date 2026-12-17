enum AppMode { clock, pomodoro }

enum ClockFormat { h24, h12AmPm, h12 }

enum TimerSessionType { focus, breakSession }

enum TimerStatus { idle, running, paused, finished }

/// Immutable state snapshot for the focus/break timer.
class TimerState {
  static const Duration defaultFocusDuration = Duration(minutes: 25);
  static const Duration defaultBreakDuration = Duration(minutes: 5);

  final TimerSessionType sessionType;
  final TimerStatus status;
  final Duration focusDuration;
  final Duration breakDuration;
  final Duration remaining;
  final DateTime? endTime;

  const TimerState({
    this.sessionType = TimerSessionType.focus,
    this.status = TimerStatus.idle,
    this.focusDuration = defaultFocusDuration,
    this.breakDuration = defaultBreakDuration,
    this.remaining = defaultFocusDuration,
    this.endTime,
  });

  bool get isRunning => status == TimerStatus.running;
  bool get isPaused => status == TimerStatus.paused;
  bool get isFinished => status == TimerStatus.finished;
  bool get isBreak => sessionType == TimerSessionType.breakSession;

  Duration get configuredDuration =>
      sessionType == TimerSessionType.focus ? focusDuration : breakDuration;

  String get sessionLabel =>
      sessionType == TimerSessionType.focus ? 'FOCUS' : 'BREAK';

  String get formattedTime {
    final totalSeconds = remaining <= Duration.zero
        ? 0
        : (remaining.inMilliseconds + 999) ~/ 1000;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get displayText => isFinished ? 'DONE' : formattedTime;

  TimerState copyWith({
    TimerSessionType? sessionType,
    TimerStatus? status,
    Duration? focusDuration,
    Duration? breakDuration,
    Duration? remaining,
    DateTime? endTime,
    bool clearEndTime = false,
  }) {
    return TimerState(
      sessionType: sessionType ?? this.sessionType,
      status: status ?? this.status,
      focusDuration: focusDuration ?? this.focusDuration,
      breakDuration: breakDuration ?? this.breakDuration,
      remaining: remaining ?? this.remaining,
      endTime: clearEndTime ? null : (endTime ?? this.endTime),
    );
  }
}
