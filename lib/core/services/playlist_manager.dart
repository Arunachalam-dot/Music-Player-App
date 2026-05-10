import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:music_player_with_ads/core/models/jiosaavn_models.dart';

class Playlist {
  final String id;
  final String title;
  final List<String> songIds; // Store IDs instead of MediaItems for persistence

  Playlist({required this.id, required this.title, required this.songIds});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'songIds': songIds};
  
  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
    id: json['id'] as String,
    title: json['title'] as String,
    songIds: List<String>.from(json['songIds'] ?? []),
  );
}

class OnlinePlaylist {
  final String id;
  final String title;
  final List<Map<String, dynamic>> songs;

  OnlinePlaylist({required this.id, required this.title, required this.songs});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'songs': songs};

  factory OnlinePlaylist.fromJson(Map<String, dynamic> json) => OnlinePlaylist(
    id: json['id'] as String,
    title: json['title'] as String,
    songs: (json['songs'] as List<dynamic>?)
        ?.map((s) => Map<String, dynamic>.from(s))
        .toList() ?? [],
  );
}

class PlaylistManager extends ChangeNotifier {
  static const String _favoritesKey = 'favorites_song_ids';
  static const String _playlistsKey = 'user_playlists';
  static const String _onlineFavoritesKey = 'online_favorites_meta';
  static const String _onlinePlaylistsKey = 'online_playlists';

  final List<Playlist> _playlists = [];
  final List<String> _favoriteIds = []; // Store just IDs for persistence
  final Map<String, Map<String, dynamic>> _onlineFavorites = {};
  final List<OnlinePlaylist> _onlinePlaylists = [];

  List<Playlist> get playlists => _playlists;
  List<String> get favoriteIds => _favoriteIds;
  List<OnlinePlaylist> get onlinePlaylists => _onlinePlaylists;

  List<JioSong> get onlineFavorites =>
      _onlineFavorites.values.map((j) => JioSong.fromStoredJson(j)).toList();

  // Load stored data on app startup
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load favorites
    final favoritesJson = prefs.getStringList(_favoritesKey);
    if (favoritesJson != null) {
      _favoriteIds.clear();
      _favoriteIds.addAll(favoritesJson);
    }
    
    // Load playlists
    final playlistsJson = prefs.getString(_playlistsKey);
    if (playlistsJson != null) {
      final List<dynamic> decoded = jsonDecode(playlistsJson);
      _playlists.clear();
      _playlists.addAll(decoded.map((p) => Playlist.fromJson(p)));
    }

    // Load online playlists
    final onlinePlaylistsJson = prefs.getString(_onlinePlaylistsKey);
    if (onlinePlaylistsJson != null) {
      final List<dynamic> decoded = jsonDecode(onlinePlaylistsJson);
      _onlinePlaylists.clear();
      _onlinePlaylists.addAll(decoded.map((p) => OnlinePlaylist.fromJson(p)));
    }

    // Load online favorites
    final onlineFavsJson = prefs.getString(_onlineFavoritesKey);
    if (onlineFavsJson != null) {
      final Map<String, dynamic> decoded = jsonDecode(onlineFavsJson);
      _onlineFavorites.clear();
      decoded.forEach((k, v) {
        _onlineFavorites[k] = Map<String, dynamic>.from(v);
      });
    }

    notifyListeners();
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, _favoriteIds);
  }

  Future<void> _savePlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(_playlists.map((p) => p.toJson()).toList());
    await prefs.setString(_playlistsKey, json);
  }

  // --- Playlist Management ---
  void createPlaylist(String title) {
    _playlists.add(Playlist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      songIds: [],
    ));
    _savePlaylists();
    notifyListeners();
  }

  void deletePlaylist(String playlistId) {
    _playlists.removeWhere((p) => p.id == playlistId);
    _savePlaylists();
    notifyListeners();
  }

  void addToPlaylist(String playlistId, String songId) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1 && !_playlists[index].songIds.contains(songId)) {
      _playlists[index].songIds.add(songId);
      _savePlaylists();
      notifyListeners();
    }
  }

  void removeFromPlaylist(String playlistId, String songId) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      _playlists[index].songIds.remove(songId);
      _savePlaylists();
      notifyListeners();
    }
  }

  void reorderSong(String playlistId, int oldIndex, int newIndex) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      final songs = _playlists[index].songIds;
      if (oldIndex < 0 || oldIndex >= songs.length ||
          newIndex < 0 || newIndex >= songs.length) return;
      final item = songs.removeAt(oldIndex);
      songs.insert(newIndex, item);
      _savePlaylists();
      notifyListeners();
    }
  }

  // --- Favorites Logic ---
  void toggleFavorite(String songId) {
    if (_favoriteIds.contains(songId)) {
      _favoriteIds.remove(songId);
    } else {
      _favoriteIds.add(songId);
    }
    _saveFavorites();
    notifyListeners();
  }

  bool isFavorite(String songId) {
    return _favoriteIds.contains(songId);
  }

  // --- Online Favorites ---
  void toggleOnlineFavorite(String songId, JioSong song) {
    if (_onlineFavorites.containsKey(songId)) {
      _onlineFavorites.remove(songId);
    } else {
      _onlineFavorites[songId] = song.toJson();
    }
    _saveOnlineFavorites();
    notifyListeners();
  }

  bool isOnlineFavorite(String songId) =>
      _onlineFavorites.containsKey(songId);

  Future<void> _saveOnlineFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_onlineFavoritesKey, jsonEncode(_onlineFavorites));
  }

  // --- Online Playlists ---
  void createOnlinePlaylist(String title) {
    _onlinePlaylists.add(OnlinePlaylist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      songs: [],
    ));
    _saveOnlinePlaylists();
    notifyListeners();
  }

  void deleteOnlinePlaylist(String id) {
    _onlinePlaylists.removeWhere((p) => p.id == id);
    _saveOnlinePlaylists();
    notifyListeners();
  }

  void addToOnlinePlaylist(String playlistId, JioSong song) {
    final index = _onlinePlaylists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      final exists = _onlinePlaylists[index].songs.any((s) => s['id'] == song.id);
      if (!exists) {
        _onlinePlaylists[index].songs.add(song.toJson());
        _saveOnlinePlaylists();
        notifyListeners();
      }
    }
  }

  void removeFromOnlinePlaylist(String playlistId, String songId) {
    final index = _onlinePlaylists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      _onlinePlaylists[index].songs.removeWhere((s) => s['id'] == songId);
      _saveOnlinePlaylists();
      notifyListeners();
    }
  }

  List<JioSong> getOnlinePlaylistSongs(String playlistId) {
    final index = _onlinePlaylists.indexWhere((p) => p.id == playlistId);
    if (index == -1) return [];
    return _onlinePlaylists[index].songs
        .map((s) => JioSong.fromStoredJson(s))
        .toList();
  }

  Future<void> _saveOnlinePlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(_onlinePlaylists.map((p) => p.toJson()).toList());
    await prefs.setString(_onlinePlaylistsKey, json);
  }
}
