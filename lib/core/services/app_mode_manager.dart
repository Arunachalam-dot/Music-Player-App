import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppModeManager extends ChangeNotifier {
  static const String _prefsKey = 'app_mode_online';

  bool _isOnlineMode = false;
  bool get isOnlineMode => _isOnlineMode;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isOnlineMode = prefs.getBool(_prefsKey) ?? false;
    notifyListeners();
  }

  Future<void> toggleMode() async {
    _isOnlineMode = !_isOnlineMode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, _isOnlineMode);
  }

  Future<void> setMode(bool online) async {
    if (_isOnlineMode == online) return;
    _isOnlineMode = online;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, _isOnlineMode);
  }
}
