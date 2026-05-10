import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ListeningStatsManager extends ChangeNotifier {
  static const String _statsKey = 'listening_stats';

  final AudioHandler _audioHandler;
  Timer? _ticker;
  String? _currentTrackId;

  // Data: songId -> {playCount, listenSeconds, title, artist}
  Map<String, Map<String, dynamic>> _songStats = {};
  // Daily: "yyyy-MM-dd" -> seconds
  Map<String, int> _dailyStats = {};

  ListeningStatsManager(this._audioHandler);

  Future<void> init() async {
    await _loadStats();

    // Track song changes → increment play count
    _audioHandler.mediaItem.listen((item) {
      if (item != null) {
        final id = item.extras?['id']?.toString() ?? item.id;
        if (id != _currentTrackId) {
          _currentTrackId = id;
          _songStats.putIfAbsent(id, () => {'playCount': 0, 'listenSeconds': 0, 'title': '', 'artist': ''});
          _songStats[id]!['playCount'] = (_songStats[id]!['playCount'] as int) + 1;
          _songStats[id]!['title'] = item.title;
          _songStats[id]!['artist'] = item.artist ?? 'Unknown';
          _saveStats();
          notifyListeners();
        }
      }
    });

    // Accumulate listen time every 5 seconds while playing
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) {
      final playing = _audioHandler.playbackState.value.playing;
      if (playing && _currentTrackId != null) {
        final id = _currentTrackId!;
        _songStats.putIfAbsent(id, () => {'playCount': 0, 'listenSeconds': 0, 'title': '', 'artist': ''});
        _songStats[id]!['listenSeconds'] = (_songStats[id]!['listenSeconds'] as int) + 5;

        final today = _todayKey();
        _dailyStats[today] = (_dailyStats[today] ?? 0) + 5;

        _saveStats();
        notifyListeners();
      }
    });
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_statsKey);
    if (raw != null) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _songStats = (decoded['songs'] as Map<String, dynamic>?)?.map(
        (k, v) => MapEntry(k, Map<String, dynamic>.from(v)),
      ) ?? {};
      _dailyStats = (decoded['daily'] as Map<String, dynamic>?)?.map(
        (k, v) => MapEntry(k, v as int),
      ) ?? {};
    }
  }

  Future<void> _saveStats() async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode({'songs': _songStats, 'daily': _dailyStats});
    await prefs.setString(_statsKey, data);
  }

  // --- Getters ---

  int get totalListenSeconds {
    int total = 0;
    for (final s in _songStats.values) {
      total += (s['listenSeconds'] as int? ?? 0);
    }
    return total;
  }

  Map<String, int> get dailyListenSeconds => Map.unmodifiable(_dailyStats);

  /// Returns last 7 days of listen seconds, ordered Mon..Sun or by date.
  List<MapEntry<String, int>> get weeklyListenSeconds {
    final now = DateTime.now();
    final entries = <MapEntry<String, int>>[];
    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final key = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      entries.add(MapEntry(key, _dailyStats[key] ?? 0));
    }
    return entries;
  }

  List<MapEntry<String, Map<String, dynamic>>> get topSongsByPlayCount {
    final sorted = _songStats.entries.toList()
      ..sort((a, b) => (b.value['playCount'] as int).compareTo(a.value['playCount'] as int));
    return sorted.take(10).toList();
  }

  int getPlayCount(String songId) =>
      _songStats[songId]?['playCount'] as int? ?? 0;

  int getListenSeconds(String songId) =>
      _songStats[songId]?['listenSeconds'] as int? ?? 0;

  List<String> get topPlayedSongIds =>
      topSongsByPlayCount.map((e) => e.key).toList();

  List<MapEntry<String, int>> get topArtistsByTime {
    final artistMap = <String, int>{};
    for (final entry in _songStats.values) {
      final artist = entry['artist'] as String? ?? 'Unknown';
      artistMap[artist] = (artistMap[artist] ?? 0) + (entry['listenSeconds'] as int? ?? 0);
    }
    final sorted = artistMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(10).toList();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
