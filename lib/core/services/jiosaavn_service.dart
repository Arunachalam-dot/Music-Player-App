import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/jiosaavn_models.dart';

class JioSaavnService {
  static final JioSaavnService _instance = JioSaavnService._internal();
  factory JioSaavnService() => _instance;
  JioSaavnService._internal();

  static const String _baseUrl = 'https://saavn.sumit.co/api';

  // Known Tamil chart playlist URLs
  static const String _tamilTop50Url =
      'https://www.jiosaavn.com/featured/tamil-india-superhits-top-50/Dq3pWn1coqesud-ETNX4vg__';
  static const String _latestTamilUrl =
      'https://www.jiosaavn.com/featured/latest-tamil-hits/Q1POpnJeUPI_';

  final http.Client _client = http.Client();

  // ─── Search ───

  Future<List<JioSong>> searchSongs(String query,
      {int page = 1, int limit = 20}) async {
    try {
      final uri = Uri.parse('$_baseUrl/search/songs').replace(
        queryParameters: {
          'query': query,
          'page': page.toString(),
          'limit': limit.toString(),
        },
      );
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final results = json['data']?['results'];
        if (results is List) {
          return results
              .map((s) => JioSong.fromJson(s as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('JioSaavn searchSongs error: $e');
    }
    return [];
  }

  Future<List<JioAlbum>> searchAlbums(String query,
      {int page = 1, int limit = 20}) async {
    try {
      final uri = Uri.parse('$_baseUrl/search/albums').replace(
        queryParameters: {
          'query': query,
          'page': page.toString(),
          'limit': limit.toString(),
        },
      );
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final results = json['data']?['results'];
        if (results is List) {
          return results
              .map((a) => JioAlbum.fromJson(a as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('JioSaavn searchAlbums error: $e');
    }
    return [];
  }

  Future<List<JioArtist>> searchArtists(String query,
      {int page = 1, int limit = 20}) async {
    try {
      final uri = Uri.parse('$_baseUrl/search/artists').replace(
        queryParameters: {
          'query': query,
          'page': page.toString(),
          'limit': limit.toString(),
        },
      );
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final results = json['data']?['results'];
        if (results is List) {
          return results
              .map((a) => JioArtist.fromJson(a as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('JioSaavn searchArtists error: $e');
    }
    return [];
  }

  // ─── Song Details ───

  Future<JioSong?> getSongDetails(String id) async {
    try {
      final uri = Uri.parse('$_baseUrl/songs/$id');
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final data = json['data'];
        if (data is List && data.isNotEmpty) {
          return JioSong.fromJson(data[0] as Map<String, dynamic>);
        }
        if (data is Map<String, dynamic>) {
          return JioSong.fromJson(data);
        }
      }
    } catch (e) {
      debugPrint('JioSaavn getSongDetails error: $e');
    }
    return null;
  }

  Future<List<JioSong>> getSongSuggestions(String id) async {
    try {
      final uri = Uri.parse('$_baseUrl/songs/$id/suggestions');
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final data = json['data'];
        if (data is List) {
          return data
              .map((s) => JioSong.fromJson(s as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('JioSaavn getSongSuggestions error: $e');
    }
    return [];
  }

  // ─── Album Details ───

  Future<JioAlbum?> getAlbumDetails(String id) async {
    try {
      final uri = Uri.parse('$_baseUrl/albums').replace(
        queryParameters: {'id': id},
      );
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final data = json['data'];
        if (data is Map<String, dynamic>) {
          return JioAlbum.fromJson(data);
        }
      }
    } catch (e) {
      debugPrint('JioSaavn getAlbumDetails error: $e');
    }
    return null;
  }

  // ─── Artist Details ───

  Future<JioArtist?> getArtistDetails(String id) async {
    try {
      final uri = Uri.parse('$_baseUrl/artists').replace(
        queryParameters: {'id': id},
      );
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final data = json['data'];
        if (data is Map<String, dynamic>) {
          return JioArtist.fromJson(data);
        }
      }
    } catch (e) {
      debugPrint('JioSaavn getArtistDetails error: $e');
    }
    return null;
  }

  Future<List<JioSong>> getArtistSongs(String id, {int page = 1, String? sortBy}) async {
    try {
      final params = <String, String>{
        'page': page.toString(),
      };
      if (sortBy != null) params['sortBy'] = sortBy;

      final uri = Uri.parse('$_baseUrl/artists/$id/songs').replace(
        queryParameters: params,
      );
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final results = json['data']?['songs'];
        if (results is List && results.isNotEmpty) {
          return results
              .map((s) => JioSong.fromJson(s as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('JioSaavn getArtistSongs error: $e');
    }
    return [];
  }

  /// Fetch multiple pages of artist songs and combine results
  Future<List<JioSong>> getArtistSongsMultiPage(String id, {int pages = 3}) async {
    final allSongs = <JioSong>[];
    for (int page = 1; page <= pages; page++) {
      final songs = await getArtistSongs(id, page: page);
      if (songs.isEmpty) break;
      allSongs.addAll(songs);
    }
    return allSongs;
  }

  // ─── Playlists ───

  Future<List<JioSong>> getPlaylist(String link, {int limit = 100}) async {
    try {
      final uri = Uri.parse('$_baseUrl/playlists').replace(
        queryParameters: {'link': link, 'limit': limit.toString()},
      );
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final songs = json['data']?['songs'];
        if (songs is List) {
          return songs
              .map((s) => JioSong.fromJson(s as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('JioSaavn getPlaylist error: $e');
    }
    return [];
  }

  Future<List<JioSong>> getTamilTrending() async {
    return getPlaylist(_tamilTop50Url);
  }

  Future<List<JioSong>> getLatestTamil() async {
    return getPlaylist(_latestTamilUrl);
  }

  // ─── Playlist Search ───

  /// Search for curated playlists by keyword and return their songs
  Future<List<JioSong>> getPlaylistSongsBySearch(String query, {int limit = 100}) async {
    try {
      // Step 1: Search for playlists matching the genre/mood
      final searchUri = Uri.parse('$_baseUrl/search/playlists').replace(
        queryParameters: {'query': query, 'limit': '5'},
      );
      final searchResponse = await _client.get(searchUri);
      if (searchResponse.statusCode == 200) {
        final searchJson = jsonDecode(searchResponse.body);
        final results = searchJson['data']?['results'];
        if (results is List && results.isNotEmpty) {
          // Step 2: Load songs from the first matching playlist
          final playlistData = results[0] as Map<String, dynamic>;
          final playlistId = playlistData['id']?.toString();
          final playlistUrl = playlistData['url']?.toString();

          if (playlistId != null) {
            final playlistUri = Uri.parse('$_baseUrl/playlists').replace(
              queryParameters: {'id': playlistId, 'limit': limit.toString()},
            );
            final playlistResponse = await _client.get(playlistUri);
            if (playlistResponse.statusCode == 200) {
              final playlistJson = jsonDecode(playlistResponse.body);
              final songs = playlistJson['data']?['songs'];
              if (songs is List && songs.isNotEmpty) {
                return songs
                    .map((s) => JioSong.fromJson(s as Map<String, dynamic>))
                    .toList();
              }
            }
          }

          // Fallback: try by URL
          if (playlistUrl != null && playlistUrl.isNotEmpty) {
            return getPlaylist(playlistUrl, limit: limit);
          }
        }
      }
    } catch (e) {
      debugPrint('JioSaavn getPlaylistSongsBySearch error: $e');
    }
    return [];
  }

  // ─── Lyrics ───

  Future<String?> getLyrics(String songId) async {
    try {
      final uri = Uri.parse('$_baseUrl/songs/$songId/lyrics');
      final response = await _client.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final lyrics = json['data']?['lyrics'] as String?;
        if (lyrics != null && lyrics.isNotEmpty) return lyrics;
      }
    } catch (e) {
      debugPrint('JioSaavn getLyrics error: $e');
    }
    return null;
  }
}
