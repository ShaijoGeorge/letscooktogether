import 'package:material_ui/material_ui.dart';

import '../models/timer_state.dart';
import '../widgets/focus_timer.dart';

/// Focus mode view observing app lifecycle transitions to keep timer synced.
class FocusScreen extends StatefulWidget {
  final TimerState timerState;
  final VoidCallback onLifecycleSync;
  final VoidCallback? onStartBreak;
  final VoidCallback? onStartFocus;
  final ValueChanged<TimerSessionType>? onSwitchSession;

  const FocusScreen({
    super.key,
    required this.timerState,
    required this.onLifecycleSync,
    this.onStartBreak,
    this.onStartFocus,
    this.onSwitchSession,
  });

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      widget.onLifecycleSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FocusTimer(
      timerState: widget.timerState,
      onStartBreak: widget.onStartBreak,
      onStartFocus: widget.onStartFocus,
      onSwitchSession: widget.onSwitchSession,
    );
  }
}
