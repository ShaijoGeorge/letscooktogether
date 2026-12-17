import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays bundled offline audio cues for timer completion.
class AudioService {
  final AudioPlayer _player = AudioPlayer();
  bool _isDisposed = false;

  Future<void> playCompletion() async {
    if (_isDisposed) return;
    try {
      await _player.stop();
      if (_isDisposed) return;
      await _player.play(AssetSource('audio/completion.wav'));
    } catch (e) {
      debugPrint('Error playing completion sound: $e');
    }
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _player.dispose();
  }
}
