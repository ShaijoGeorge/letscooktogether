import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../models/app_preferences.dart';
import '../models/timer_state.dart';
import 'digital_clock.dart';

/// Renders the focus/break countdown, subtle session label, and minimal controls.
class FocusTimer extends StatelessWidget {
  final TimerState timerState;
  final ClockFont clockFont;
  final double clockScale;
  final bool controlsVisible;
  final VoidCallback? onToggleStartPause;
  final VoidCallback? onReset;
  final VoidCallback? onStartBreak;
  final VoidCallback? onStartFocus;
  final ValueChanged<TimerSessionType>? onSwitchSession;

  const FocusTimer({
    super.key,
    required this.timerState,
    this.clockFont = ClockFont.inter,
    this.clockScale = AppPreferences.defaultClockScale,
    this.controlsVisible = true,
    this.onToggleStartPause,
    this.onReset,
    this.onStartBreak,
    this.onStartFocus,
    this.onSwitchSession,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = (!timerState.isRunning && !timerState.isFinished)
        ? AppTheme.secondaryText
        : AppTheme.primaryText;

    final String helperText;
    if (timerState.isFinished) {
      helperText = timerState.isBreak
          ? 'BREAK COMPLETE • TAP SCREEN TO RESET'
          : 'FOCUS COMPLETE • TAP SCREEN TO RESET';
    } else if (timerState.isPaused) {
      helperText = 'PAUSED';
    } else {
      helperText = '';
    }

    final showSessionSwitch = !timerState.isRunning && onSwitchSession != null;

    return SafeArea(
      child: Stack(
        children: [
          DigitalClock(
            displayText: timerState.displayText,
            clockFont: clockFont,
            clockScale: clockScale,
            textColor: textColor,
            helperText: helperText,
            showWordmark: !controlsVisible && !timerState.isFinished,
          ),

          // Subtle Session Type Label (Top Center)
          Positioned(
            top: 20,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
                button: showSessionSwitch,
                label: showSessionSwitch
                    ? 'Session type ${timerState.sessionLabel}, tap to switch'
                    : 'Session type ${timerState.sessionLabel}',
                child: TextButton(
                  onPressed: showSessionSwitch
                      ? () => onSwitchSession!(
                          timerState.isBreak
                              ? TimerSessionType.focus
                              : TimerSessionType.breakSession,
                        )
                      : null,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.subtleText,
                    disabledForegroundColor: AppTheme.mutedText,
                    minimumSize: const Size(88, AppTheme.minTouchTarget),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: Text(
                    timerState.sessionLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFamily: AppTheme.fontFamily,
                      letterSpacing: 2.4,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Minimal Bottom Controls (Primary Start/Pause + Secondary Reset or Completion Action)
          if (timerState.isFinished)
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: timerState.isBreak ? onStartFocus : onStartBreak,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryText,
                      side: const BorderSide(color: AppTheme.surfaceBorder),
                      backgroundColor: AppTheme.surface,
                      minimumSize: const Size(0, AppTheme.minTouchTarget),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      timerState.isBreak
                          ? 'START ${timerState.focusDuration.inMinutes}M FOCUS'
                          : 'START ${timerState.breakDuration.inMinutes}M BREAK',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFamily: AppTheme.fontFamily,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  if (onReset != null) ...[
                    const SizedBox(width: 12),
                    IconButton(
                      onPressed: onReset,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: AppTheme.mutedText,
                        size: AppTheme.controlIconSize,
                      ),
                      tooltip: 'Reset Timer',
                    ),
                  ],
                ],
              ),
            )
          else
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !controlsVisible,
                child: ExcludeSemantics(
                  excluding: !controlsVisible,
                  child: AnimatedOpacity(
                    opacity: controlsVisible ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 250),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (onToggleStartPause != null)
                          IconButton(
                            onPressed: controlsVisible
                                ? onToggleStartPause
                                : null,
                            icon: Icon(
                              timerState.isRunning
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: AppTheme.primaryText,
                              size: 32,
                            ),
                            tooltip: timerState.isRunning
                                ? 'Pause Timer'
                                : 'Start Timer',
                          ),
                        if ((timerState.isRunning || timerState.isPaused) &&
                            onReset != null) ...[
                          const SizedBox(width: 12),
                          IconButton(
                            onPressed: controlsVisible ? onReset : null,
                            icon: const Icon(
                              Icons.refresh_rounded,
                              color: AppTheme.mutedText,
                              size: AppTheme.controlIconSize,
                            ),
                            tooltip: 'Reset Timer',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
