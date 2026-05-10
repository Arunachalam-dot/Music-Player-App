import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audio_service/audio_service.dart';

class GestureControlManager extends ChangeNotifier {
  static const String _enabledKey = 'shake_to_skip_enabled';
  static const double _shakeThreshold = 15.0;
  static const Duration _cooldown = Duration(seconds: 2);

  final AudioHandler _audioHandler;
  bool _isEnabled = false;
  DateTime _lastShake = DateTime(2000);
  StreamSubscription? _accelSubscription;

  GestureControlManager(this._audioHandler);

  bool get isEnabled => _isEnabled;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isEnabled = prefs.getBool(_enabledKey) ?? false;
    if (_isEnabled) _startListening();
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    _isEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);

    if (value) {
      _startListening();
    } else {
      _stopListening();
    }
    notifyListeners();
  }

  void _startListening() {
    _accelSubscription?.cancel();
    _accelSubscription = accelerometerEventStream().listen((event) {
      final magnitude = event.x * event.x + event.y * event.y + event.z * event.z;
      if (magnitude > _shakeThreshold * _shakeThreshold) {
        final now = DateTime.now();
        if (now.difference(_lastShake) > _cooldown) {
          _lastShake = now;
          _audioHandler.skipToNext();
        }
      }
    });
  }

  void _stopListening() {
    _accelSubscription?.cancel();
    _accelSubscription = null;
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }
}
