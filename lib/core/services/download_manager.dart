import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/jiosaavn_models.dart';

class DownloadManager extends ChangeNotifier {
  static const String _prefsKey = 'downloaded_songs';
  static const String _downloadDir = 'AuraMusic';

  final Map<String, double> downloadProgress = {};
  List<JioSong> _downloadedSongs = [];

  List<JioSong> get downloadedSongs => _downloadedSongs;

  Future<void> init() async {
    await _loadDownloadedSongs();
  }

  Future<String> get _downloadPath async {
    if (Platform.isAndroid) {
      // Save to public Music folder so files appear in phone storage
      final musicDir = Directory('/storage/emulated/0/Music/$_downloadDir');
      try {
        if (!await musicDir.exists()) {
          await musicDir.create(recursive: true);
        }
        return musicDir.path;
      } catch (e) {
        debugPrint('Cannot write to public Music dir: $e');
      }
    }
    // Fallback to app-specific storage
    final dir = await getApplicationDocumentsDirectory();
    final downloadDir = Directory('${dir.path}/$_downloadDir');
    if (!await downloadDir.exists()) {
      await downloadDir.create(recursive: true);
    }
    return downloadDir.path;
  }

  /// Sanitize filename by removing illegal characters
  String _sanitizeFilename(String name) {
    return name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '').trim();
  }

  Future<void> _loadDownloadedSongs() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_prefsKey);
    if (jsonStr != null) {
      final List<dynamic> jsonList = jsonDecode(jsonStr);
      _downloadedSongs = jsonList
          .map((j) => JioSong.fromStoredJson(j as Map<String, dynamic>))
          .toList();
      notifyListeners();
    }
  }

  Future<void> _saveMetadata() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = _downloadedSongs.map((s) => s.toJson()).toList();
    await prefs.setString(_prefsKey, jsonEncode(jsonList));
  }

  bool isDownloaded(String songId) {
    return _downloadedSongs.any((s) => s.id == songId);
  }

  bool isDownloading(String songId) {
    return downloadProgress.containsKey(songId);
  }

  Future<bool> _requestStoragePermission() async {
    if (!Platform.isAndroid) return true;

    // Android 11+ (API 30+): need MANAGE_EXTERNAL_STORAGE
    if (await Permission.manageExternalStorage.isGranted) return true;

    // Try storage permission first
    var status = await Permission.storage.request();
    if (status.isGranted) return true;

    // For Android 11+, request manage external storage
    status = await Permission.manageExternalStorage.request();
    return status.isGranted;
  }

  Future<void> downloadSong(JioSong song) async {
    if (isDownloaded(song.id) || isDownloading(song.id)) return;
    if (song.downloadUrl == null || song.downloadUrl!.isEmpty) return;

    // Request storage permission
    final hasPermission = await _requestStoragePermission();
    if (!hasPermission) {
      debugPrint('Storage permission denied');
      return;
    }

    downloadProgress[song.id] = 0.0;
    notifyListeners();

    try {
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(song.downloadUrl!));
      final response = await client.send(request);

      final contentLength = response.contentLength ?? 0;
      final basePath = await _downloadPath;
      final songName = _sanitizeFilename(song.name);
      final artistName = _sanitizeFilename(song.artistNames);
      final fileName = '$songName - $artistName';
      final filePath = '$basePath/$fileName.m4a';
      final file = File(filePath);
      final sink = file.openWrite();

      int received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (contentLength > 0) {
          downloadProgress[song.id] = received / contentLength;
          notifyListeners();
        }
      }

      await sink.close();
      client.close();

      // Update song's downloadUrl to local path for stored metadata
      final storedSong = JioSong(
        id: song.id,
        name: song.name,
        year: song.year,
        duration: song.duration,
        language: song.language,
        playCount: song.playCount,
        hasLyrics: song.hasLyrics,
        albumName: song.albumName,
        albumId: song.albumId,
        primaryArtists: song.primaryArtists,
        imageUrl: song.imageUrl,
        downloadUrl: filePath,
      );

      _downloadedSongs.insert(0, storedSong);
      await _saveMetadata();

      downloadProgress.remove(song.id);
      notifyListeners();
    } catch (e) {
      debugPrint('Download error for ${song.name}: $e');
      downloadProgress.remove(song.id);
      notifyListeners();
    }
  }

  Future<void> deleteDownload(String songId) async {
    final song = _downloadedSongs.firstWhere(
      (s) => s.id == songId,
      orElse: () => JioSong(id: '', name: '', duration: 0),
    );

    if (song.id.isEmpty) return;

    // Delete file
    if (song.downloadUrl != null) {
      final file = File(song.downloadUrl!);
      if (await file.exists()) {
        await file.delete();
      }
    }

    _downloadedSongs.removeWhere((s) => s.id == songId);
    await _saveMetadata();
    notifyListeners();
  }

  Future<int> getTotalStorageUsed() async {
    int total = 0;
    for (final song in _downloadedSongs) {
      if (song.downloadUrl != null) {
        final file = File(song.downloadUrl!);
        if (await file.exists()) {
          total += await file.length();
        }
      }
    }
    return total;
  }

  String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
