enum AppMode { clock, pomodoro }

enum ClockFormat { h24, h12AmPm, h12 }

/// Immutable state snapshot for the Pomodoro focus timer.
class TimerState {
  static const int defaultWorkDurationSeconds = 25 * 60;

  final int totalSeconds;
  final int remainingSeconds;
  final bool isRunning;
  final bool isFinished;

  const TimerState({
    this.totalSeconds = defaultWorkDurationSeconds,
    this.remainingSeconds = defaultWorkDurationSeconds,
    this.isRunning = false,
    this.isFinished = false,
  });

  String get formattedTime {
    final minutes = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get displayText => isFinished ? 'DONE' : formattedTime;

  TimerState copyWith({
    int? totalSeconds,
    int? remainingSeconds,
    bool? isRunning,
    bool? isFinished,
  }) {
    return TimerState(
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      isFinished: isFinished ?? this.isFinished,
    );
  }
}
