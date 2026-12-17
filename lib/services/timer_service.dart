import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/timer_state.dart';
import 'audio_service.dart';

/// Manages Pomodoro countdown timing outside UI widgets.
class TimerService extends ChangeNotifier {
  final AudioService _audioService;
  Timer? _timer;
  TimerState _state = const TimerState();

  TimerService({AudioService? audioService})
      : _audioService = audioService ?? AudioService();

  TimerState get state => _state;

  void toggleStartPause() {
    if (_state.isFinished) return;

    if (_state.isRunning) {
      _timer?.cancel();
      _state = _state.copyWith(isRunning: false);
      notifyListeners();
      return;
    }

    _state = _state.copyWith(isRunning: true, isFinished: false);
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_state.remainingSeconds > 0) {
        _state = _state.copyWith(remainingSeconds: _state.remainingSeconds - 1);
        notifyListeners();
      } else {
        _timer?.cancel();
        _audioService.playCompletion();
        _state = _state.copyWith(isRunning: false, isFinished: true);
        notifyListeners();
      }
    });
  }

  void reset() {
    _timer?.cancel();
    _state = TimerState(
      totalSeconds: _state.totalSeconds,
      remainingSeconds: _state.totalSeconds,
      isRunning: false,
      isFinished: false,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioService.dispose();
    super.dispose();
  }
}
