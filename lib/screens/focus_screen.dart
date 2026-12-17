import 'package:material_ui/material_ui.dart';

import '../models/timer_state.dart';
import '../widgets/focus_timer.dart';

/// Presentation-only view for Pomodoro focus mode.
class FocusScreen extends StatelessWidget {
  final TimerState timerState;

  const FocusScreen({
    super.key,
    required this.timerState,
  });

  @override
  Widget build(BuildContext context) {
    return FocusTimer(timerState: timerState);
  }
}

