import 'dart:async';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app/app_theme.dart';
import '../models/timer_state.dart';
import '../services/preferences_service.dart';
import '../services/timer_service.dart';
import '../widgets/clock_controls.dart';
import '../widgets/digital_clock.dart';
import '../widgets/tutorial_dialog.dart';
import 'focus_screen.dart';

class ClockScreen extends StatefulWidget {
  const ClockScreen({super.key});

  @override
  State<ClockScreen> createState() => _ClockScreenState();
}

class _ClockScreenState extends State<ClockScreen> with WidgetsBindingObserver {
  // Services
  final PreferencesService _preferencesService = PreferencesService();
  final TimerService _timerService = TimerService();

  // Clock State
  late Timer _timeTimer;
  DateTime _currentTime = DateTime.now();
  ClockFormat _clockFormat = ClockFormat.h12;
  AppMode _currentMode = AppMode.clock;

  // Orientation State
  bool _isLandscape = false;

  // Controls Visibility State
  bool _areControlsVisible = true;
  Timer? _hideControlsTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();
    _timerService.addListener(_onTimerChanged);

    // Start in Portrait mode by default
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    _timeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _currentTime = DateTime.now();
      });
    });

    // Start auto-hide timer
    _startHideTimer();

    // Restore active/paused timer state and check tutorial
    unawaited(_timerService.restore());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _checkFirstRun();
    });
  }

  void _onTimerChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _checkFirstRun() async {
    final seenTutorial = await _preferencesService.hasSeenTutorial();
    if (!mounted) return;

    if (!seenTutorial) {
      _showTutorial();
      await _preferencesService.markTutorialSeen();
    }
  }

  void _showTutorial() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (context) => const TutorialDialog(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timerService.removeListener(_onTimerChanged);
    _timerService.dispose();
    WakelockPlus.disable();
    SystemChrome.setPreferredOrientations([]);
    _timeTimer.cancel();
    _hideControlsTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      WakelockPlus.enable();
      if (_isLandscape) {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } else {
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      }
    }
  }

  void _startHideTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() {
        _areControlsVisible = false;
      });
    });
  }

  void _toggleFormat() {
    setState(() {
      switch (_clockFormat) {
        case ClockFormat.h24:
          _clockFormat = ClockFormat.h12AmPm;
          break;
        case ClockFormat.h12AmPm:
          _clockFormat = ClockFormat.h12;
          break;
        case ClockFormat.h12:
          _clockFormat = ClockFormat.h24;
          break;
      }
    });
  }

  void _toggleMode() {
    setState(() {
      _currentMode = _currentMode == AppMode.clock
          ? AppMode.pomodoro
          : AppMode.clock;
      _areControlsVisible = true;
    });
    _startHideTimer();
  }

  void _toggleOrientation() {
    setState(() {
      _isLandscape = !_isLandscape;
      _areControlsVisible = true;
    });
    _startHideTimer();

    if (_isLandscape) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    }
  }

  String _getFormattedTime() {
    String pattern;
    switch (_clockFormat) {
      case ClockFormat.h24:
        pattern = 'HH:mm:ss';
        break;
      case ClockFormat.h12AmPm:
        pattern = 'h:mm:ss a';
        break;
      case ClockFormat.h12:
        pattern = 'h:mm:ss';
        break;
    }
    return DateFormat(pattern).format(_currentTime);
  }

  @override
  Widget build(BuildContext context) {
    final timerState = _timerService.state;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_currentMode == AppMode.pomodoro && timerState.isFinished) {
            _timerService.reset();
            return;
          }

          setState(() {
            _areControlsVisible = !_areControlsVisible;
          });
          if (_areControlsVisible) {
            _startHideTimer();
          } else {
            _hideControlsTimer?.cancel();
          }
        },
        onDoubleTap: () {
          if (_currentMode == AppMode.clock) {
            _toggleFormat();
          } else if (!timerState.isFinished) {
            _timerService.toggleStartPause();
          }
        },
        onLongPress: () {
          if (_currentMode == AppMode.pomodoro) {
            _timerService.reset();
          }
        },
        child: Stack(
          children: [
            if (_currentMode == AppMode.clock)
              DigitalClock(displayText: _getFormattedTime())
            else
              FocusScreen(
                timerState: timerState,
                onLifecycleSync: _timerService.syncWithClock,
                onStartBreak: _timerService.startBreak,
                onStartFocus: _timerService.startFocus,
                onSwitchSession: _timerService.switchSession,
              ),

            ClockControls(
              visible: _areControlsVisible,
              currentMode: _currentMode,
              formattedDate: _currentMode == AppMode.clock
                  ? DateFormat('EEEE, MMM d').format(_currentTime).toUpperCase()
                  : null,
              onShowGuide: _showTutorial,
              onToggleOrientation: _toggleOrientation,
              onToggleMode: _toggleMode,
            ),
          ],
        ),
      ),
    );
  }
}
