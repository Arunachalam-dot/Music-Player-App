import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'audio_handler.dart';

class SleepTimerManager extends ChangeNotifier {
  final MusicHandler _audioHandler;
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _endOfSong = false;
  static const int _fadeDurationSeconds = 120; // 2 minutes

  SleepTimerManager(this._audioHandler);

  bool get isActive => _remainingSeconds > 0 || _endOfSong;
  int get remaining => _remainingSeconds;
  bool get isFading => _remainingSeconds > 0 && _remainingSeconds <= _fadeDurationSeconds;

  String get remainingFormatted {
    if (_endOfSong) return 'End of song';
    final m = _remainingSeconds ~/ 60;
    final s = _remainingSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void startTimer(int minutes) {
    cancel();
    _endOfSong = false;
    _remainingSeconds = minutes * 60;
    _audioHandler.setVolume(1.0);

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _remainingSeconds--;

      // Smart fade in the last 2 minutes
      if (_remainingSeconds <= _fadeDurationSeconds && _remainingSeconds > 0) {
        final volume = _remainingSeconds / _fadeDurationSeconds;
        _audioHandler.setVolume(volume.clamp(0.0, 1.0));
      }

      if (_remainingSeconds <= 0) {
        _onComplete();
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void startEndOfSong() {
    cancel();
    _endOfSong = true;

    // Listen for song completion
    _audioHandler.mediaItem.listen((item) {
      if (_endOfSong && item == null) {
        _onComplete();
      }
    });

    // Also use processing state to detect song end
    _audioHandler.playbackState.listen((state) {
      if (_endOfSong && state.processingState == AudioProcessingState.completed) {
        _onComplete();
      }
    });
    notifyListeners();
  }

  void _onComplete() {
    _audioHandler.pause();
    _audioHandler.setVolume(1.0);
    _remainingSeconds = 0;
    _endOfSong = false;
    _timer?.cancel();
    _timer = null;
    notifyListeners();
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _remainingSeconds = 0;
    _endOfSong = false;
    _audioHandler.setVolume(1.0);
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
