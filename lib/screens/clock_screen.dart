import 'dart:async';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app/app_theme.dart';
import '../models/app_preferences.dart';
import '../models/timer_state.dart';
import '../services/measurement_service.dart';
import '../services/preferences_service.dart';
import '../services/timer_service.dart';
import '../widgets/clock_controls.dart';
import '../widgets/clock_layouts.dart';
import '../widgets/onboarding_tour.dart';
import '../widgets/rotation_overlay.dart';
import '../widgets/tutorial_dialog.dart';
import 'focus_screen.dart';
import 'settings_screen.dart';

class ClockScreen extends StatefulWidget {
  final bool startTourOnLaunch;

  const ClockScreen({super.key, this.startTourOnLaunch = false});

  @override
  State<ClockScreen> createState() => _ClockScreenState();
}

class _ClockScreenState extends State<ClockScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  // Services
  final PreferencesService _preferencesService = PreferencesService();
  final TimerService _timerService = TimerService();
  final MeasurementService _measurementService = MeasurementService();

  // Preferences & Clock State
  AppPreferences _prefs = const AppPreferences();
  Timer? _timeTimer;
  late final Ticker _precisionTicker;
  bool _isAppActive = true;
  bool _isSettingsOpen = false;
  DateTime _currentTime = DateTime.now();
  AppMode _currentMode = AppMode.clock;

  // Controls Visibility State
  bool _areControlsVisible = true;
  Timer? _hideControlsTimer;
  bool _isTourActive = false;
  bool _showRotationOverlay = false;
  bool _rotationTargetLandscape = true;

  // Onboarding Tour Target Keys
  final GlobalKey _guideKey = GlobalKey();
  final GlobalKey _settingsKey = GlobalKey();
  final GlobalKey _orientationKey = GlobalKey();
  final GlobalKey _formatKey = GlobalKey();
  final GlobalKey _modeKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timerService.addListener(_onTimerChanged);

    _applyWakelock();

    _precisionTicker = createTicker((_) {
      if (!mounted) return;
      final now = DateTime.now();
      if ((now.millisecond ~/ 10) != (_currentTime.millisecond ~/ 10) ||
          now.second != _currentTime.second) {
        setState(() {
          _currentTime = now;
        });
      }
    });
    _syncClockTicker();

    _startHideTimer();
    unawaited(_initializeState());
  }

  Future<void> _initializeState() async {
    final loaded = await _preferencesService.loadPreferences();
    if (!mounted) return;

    setState(() {
      _prefs = loaded;
    });
    AppTheme.appFontNotifier.value = loaded.appFont;

    _applyWakelock();
    _applyOrientation();
    _syncClockTicker();
    await _timerService.restore();
    if (!mounted) return;

    _timerService.enableSound = loaded.soundEnabled;
    _timerService.enableVibration = loaded.vibrationEnabled;
    _timerService.configureDurations(
      focusDuration: loaded.focusDuration,
      breakDuration: loaded.breakDuration,
    );

    if (widget.startTourOnLaunch || !loaded.seenTutorial) {
      _startOnboardingTour();
    }

    unawaited(_measurementService.pingIfDue());
  }

  void _onTimerChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _applyWakelock() {
    WakelockPlus.toggle(enable: _prefs.keepScreenAwake);
  }

  void _applyOrientation() {
    if (_prefs.isLandscape) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    }
  }

  void _startOnboardingTour() {
    _hideControlsTimer?.cancel();
    setState(() {
      _currentMode = AppMode.clock;
      _areControlsVisible = true;
      _isTourActive = true;
    });
  }

  void _completeOnboardingTour() {
    if (!mounted) return;
    final updated = _prefs.copyWith(seenTutorial: true);
    setState(() {
      _isTourActive = false;
      _prefs = updated;
    });
    unawaited(_preferencesService.markTutorialSeen());
    _startHideTimer();
  }

  List<OnboardingStep> _buildOnboardingSteps() {
    return [
      OnboardingStep(
        targetKey: _formatKey,
        icon: Icons.schedule,
        title: 'Clock Format',
        description:
            'Tap here (or double-tap the clock) to cycle between 12H, 24H, and AM·PM formats.',
      ),
      OnboardingStep(
        targetKey: _modeKey,
        icon: Icons.timer_outlined,
        title: 'Focus & Break Timer',
        description:
            'Switch between the full-screen Clock and Pomodoro Focus Timer. Tap bottom controls or double-tap to start and pause.',
      ),
      OnboardingStep(
        targetKey: _orientationKey,
        icon: Icons.screen_rotation_alt,
        title: 'Rotate Screen',
        description:
            'Toggle between portrait and landscape orientation right from inside the app.',
      ),
      OnboardingStep(
        targetKey: _settingsKey,
        icon: Icons.settings_outlined,
        title: 'Settings',
        description:
            'Customize focus and break durations, seconds, date display, Keep Screen Awake, and completion alerts.',
      ),
      OnboardingStep(
        targetKey: _guideKey,
        icon: Icons.info_outline,
        title: 'Quick Guide',
        description:
            'Tap here anytime to view gesture shortcuts or replay this guided tour.',
      ),
    ];
  }

  Future<void> _showTutorial() async {
    _hideControlsTimer?.cancel();
    await showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (context) => TutorialDialog(onReplayTour: _startOnboardingTour),
    );
    if (!mounted || _isTourActive) return;
    _startHideTimer();
  }

  void _applyPreferences(AppPreferences updated) {
    setState(() {
      _prefs = updated;
    });
    AppTheme.appFontNotifier.value = updated.appFont;
    _applyWakelock();
    _syncClockTicker();
    _timerService.enableSound = updated.soundEnabled;
    _timerService.enableVibration = updated.vibrationEnabled;
    _timerService.configureDurations(
      focusDuration: updated.focusDuration,
      breakDuration: updated.breakDuration,
    );
    unawaited(_preferencesService.savePreferences(updated));
  }

  Future<void> _openSettings() async {
    _hideControlsTimer?.cancel();
    _isSettingsOpen = true;
    _syncClockTicker();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          initialPreferences: _prefs,
          onPreferencesChanged: _applyPreferences,
        ),
      ),
    );
    _isSettingsOpen = false;
    if (!mounted) return;
    _syncClockTicker();
    _startHideTimer();
  }

  void _syncClockTicker() {
    final usePrecision =
        _currentMode == AppMode.clock &&
        _prefs.showMilliseconds &&
        _isAppActive &&
        !_isSettingsOpen;

    if (usePrecision) {
      _timeTimer?.cancel();
      _timeTimer = null;
      if (!_precisionTicker.isActive) {
        _precisionTicker.start();
      }
      return;
    }

    if (_precisionTicker.isActive) {
      _precisionTicker.stop();
    }

    if (_isAppActive && _currentMode == AppMode.clock) {
      _timeTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _currentTime = DateTime.now();
        });
      });
    } else {
      _timeTimer?.cancel();
      _timeTimer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timerService.removeListener(_onTimerChanged);
    _timerService.dispose();
    WakelockPlus.disable();
    SystemChrome.setPreferredOrientations([]);
    _timeTimer?.cancel();
    _precisionTicker.dispose();
    _hideControlsTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _isAppActive = true;
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      _applyWakelock();
      _applyOrientation();
      _syncClockTicker();
      unawaited(_measurementService.pingIfDue());
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _isAppActive = false;
      _syncClockTicker();
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.detached) {
        WakelockPlus.disable();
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
    final ClockFormat nextFormat;
    switch (_prefs.clockFormat) {
      case ClockFormat.h24:
        nextFormat = ClockFormat.h12AmPm;
        break;
      case ClockFormat.h12AmPm:
        nextFormat = ClockFormat.h12;
        break;
      case ClockFormat.h12:
        nextFormat = ClockFormat.h24;
        break;
    }

    final updated = _prefs.copyWith(clockFormat: nextFormat);
    setState(() {
      _prefs = updated;
    });
    unawaited(_preferencesService.savePreferences(updated));
  }

  void _toggleMode() {
    setState(() {
      _currentMode = _currentMode == AppMode.clock
          ? AppMode.pomodoro
          : AppMode.clock;
      _areControlsVisible = true;
    });
    _syncClockTicker();
    _startHideTimer();
  }

  void _toggleOrientation() {
    final updated = _prefs.copyWith(isLandscape: !_prefs.isLandscape);
    setState(() {
      _prefs = updated;
      _areControlsVisible = true;
      _rotationTargetLandscape = updated.isLandscape;
      _showRotationOverlay = true;
    });
    _startHideTimer();
    unawaited(_preferencesService.savePreferences(updated));
  }

  String _formatBadgeLabel() {
    switch (_prefs.clockFormat) {
      case ClockFormat.h12:
        return '12H';
      case ClockFormat.h12AmPm:
        return 'AM·PM';
      case ClockFormat.h24:
        return '24H';
    }
  }

  String _getFormattedTime() {
    final showMilliseconds = _prefs.showMilliseconds;
    final showSeconds = _prefs.showSeconds || showMilliseconds;
    final msSuffix = showMilliseconds
        ? '.${(_currentTime.millisecond ~/ 10).toString().padLeft(2, '0')}'
        : '';

    switch (_prefs.clockFormat) {
      case ClockFormat.h24:
        final base = DateFormat(
          showSeconds ? 'HH:mm:ss' : 'HH:mm',
        ).format(_currentTime);
        return '$base$msSuffix';
      case ClockFormat.h12AmPm:
      case ClockFormat.h12:
        final base = DateFormat(
          showSeconds ? 'h:mm:ss' : 'h:mm',
        ).format(_currentTime);
        return '$base$msSuffix';
    }
  }

  String? _getPeriodText() {
    if (_prefs.clockFormat != ClockFormat.h12AmPm) return null;
    return DateFormat('a').format(_currentTime);
  }

  ClockDisplayData _buildClockData() {
    final is24 = _prefs.clockFormat == ClockFormat.h24;
    final hoursText = DateFormat(is24 ? 'HH' : 'h').format(_currentTime);
    final minutesText = DateFormat('mm').format(_currentTime);
    final showMilliseconds = _prefs.showMilliseconds;
    final showSeconds = _prefs.showSeconds || showMilliseconds;
    final msSuffix = showMilliseconds
        ? '.${(_currentTime.millisecond ~/ 10).toString().padLeft(2, '0')}'
        : '';
    final secondsText = showSeconds
        ? '${DateFormat('ss').format(_currentTime)}$msSuffix'
        : null;
    final formattedDate = _prefs.showDate
        ? DateFormat('EEEE, MMM d').format(_currentTime).toUpperCase()
        : null;

    return ClockDisplayData(
      hoursText: hoursText,
      minutesText: minutesText,
      secondsText: secondsText,
      fullTimeText: _getFormattedTime(),
      periodText: _getPeriodText(),
      dateText: formattedDate,
      clockFont: _prefs.clockFont,
      clockScale: _prefs.clockScale,
      showWordmark: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final timerState = _timerService.state;
    final clockData = _buildClockData();
    final showCornerDate =
        _currentMode == AppMode.clock &&
        _prefs.showDate &&
        (_prefs.clockLayout == ClockLayout.classic ||
            _prefs.clockLayout == ClockLayout.stacked);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          GestureDetector(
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
                  ClockLayoutView(layout: _prefs.clockLayout, data: clockData)
                else
                  FocusScreen(
                    timerState: timerState,
                    clockFont: _prefs.clockFont,
                    clockScale: _prefs.clockScale,
                    controlsVisible: _areControlsVisible,
                    onLifecycleSync: _timerService.syncWithClock,
                    onToggleStartPause: () {
                      _startHideTimer();
                      _timerService.toggleStartPause();
                    },
                    onReset: () {
                      _startHideTimer();
                      _timerService.reset();
                    },
                    onStartBreak: _timerService.startBreak,
                    onStartFocus: _timerService.startFocus,
                    onSwitchSession: (type) {
                      _startHideTimer();
                      _timerService.switchSession(type);
                    },
                  ),

                ClockControls(
                  visible: _areControlsVisible,
                  currentMode: _currentMode,
                  formattedDate: showCornerDate ? clockData.dateText : null,
                  formatLabel: _formatBadgeLabel(),
                  onShowGuide: _showTutorial,
                  onOpenSettings: _openSettings,
                  onToggleFormat: () {
                    _startHideTimer();
                    _toggleFormat();
                  },
                  onToggleOrientation: _toggleOrientation,
                  onToggleMode: _toggleMode,
                  guideKey: _guideKey,
                  settingsKey: _settingsKey,
                  orientationKey: _orientationKey,
                  formatKey: _formatKey,
                  modeKey: _modeKey,
                ),
              ],
            ),
          ),
          if (_showRotationOverlay)
            ScreenRotationOverlay(
              toLandscape: _rotationTargetLandscape,
              pureBlackBackground: true,
              onFinished: () {
                if (!mounted) return;
                setState(() {
                  _showRotationOverlay = false;
                });
                _applyOrientation();
              },
            ),
          if (_isTourActive)
            OnboardingTour(
              steps: _buildOnboardingSteps(),
              onComplete: _completeOnboardingTour,
            ),
        ],
      ),
    );
  }
}
