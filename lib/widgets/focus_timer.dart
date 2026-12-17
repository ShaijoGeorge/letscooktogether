import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../models/timer_state.dart';
import 'digital_clock.dart';

/// Renders the focus/break countdown, session indicator, and completion actions.
class FocusTimer extends StatelessWidget {
  final TimerState timerState;
  final VoidCallback? onStartBreak;
  final VoidCallback? onStartFocus;
  final ValueChanged<TimerSessionType>? onSwitchSession;

  const FocusTimer({
    super.key,
    required this.timerState,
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
    } else if (timerState.isRunning) {
      helperText = '';
    } else if (timerState.isPaused) {
      helperText = 'PAUSED • DOUBLE TAP TO RESUME • LONG PRESS TO RESET';
    } else {
      helperText = 'DOUBLE TAP TO START • LONG PRESS TO RESET';
    }

    return Stack(
      children: [
        DigitalClock(
          displayText: timerState.displayText,
          textColor: textColor,
          helperText: helperText,
        ),

        // Session Type Indicator (Top Center)
        Positioned(
          top: 38,
          left: 0,
          right: 0,
          child: Center(
            child: GestureDetector(
              onTap: (!timerState.isRunning && onSwitchSession != null)
                  ? () => onSwitchSession!(
                        timerState.isBreak
                            ? TimerSessionType.focus
                            : TimerSessionType.breakSession,
                      )
                  : null,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.surfaceBorder),
                ),
                child: Text(
                  timerState.sessionLabel,
                  style: const TextStyle(
                    color: AppTheme.secondaryText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFamily: AppTheme.fontFamily,
                    letterSpacing: 2.0,
                  ),
                ),
              ),
            ),
          ),
        ),

        // Completion Follow-up Action (Bottom Center)
        if (timerState.isFinished)
          Positioned(
            bottom: 36,
            left: 0,
            right: 0,
            child: Center(
              child: OutlinedButton(
                onPressed: timerState.isBreak ? onStartFocus : onStartBreak,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryText,
                  side: const BorderSide(color: AppTheme.surfaceBorder),
                  backgroundColor: AppTheme.surface,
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
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFamily: AppTheme.fontFamily,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
