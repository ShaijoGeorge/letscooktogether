import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../models/timer_state.dart';
import 'digital_clock.dart';

/// Renders the Pomodoro countdown and completion/helper state.
class FocusTimer extends StatelessWidget {
  final TimerState timerState;

  const FocusTimer({
    super.key,
    required this.timerState,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = (!timerState.isRunning && !timerState.isFinished)
        ? AppTheme.secondaryText
        : AppTheme.primaryText;

    final helperText = timerState.isFinished
        ? 'TAP SCREEN TO RESET'
        : (!timerState.isRunning
            ? 'DOUBLE TAP TO START • LONG PRESS TO RESET'
            : '');

    return DigitalClock(
      displayText: timerState.displayText,
      textColor: textColor,
      helperText: helperText,
    );
  }
}

