import 'package:audio_service/audio_service.dart';

class JioArtistInfo {
  final String id;
  final String name;
  final String? imageUrl;

  JioArtistInfo({required this.id, required this.name, this.imageUrl});

  factory JioArtistInfo.fromJson(Map<String, dynamic> json) {
    return JioArtistInfo(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Artist',
      imageUrl: _extractImageUrl(json['image']),
    );
  }
}

class JioSong {
  final String id;
  final String name;
  final String? year;
  final int duration; // seconds
  final String? language;
  final int? playCount;
  final bool hasLyrics;
  final String? albumName;
  final String? albumId;
  final List<JioArtistInfo> primaryArtists;
  final String? imageUrl;
  final String? downloadUrl;

  JioSong({
    required this.id,
    required this.name,
    this.year,
    required this.duration,
    this.language,
    this.playCount,
    this.hasLyrics = false,
    this.albumName,
    this.albumId,
    this.primaryArtists = const [],
    this.imageUrl,
    this.downloadUrl,
  });

  String get artistNames =>
      primaryArtists.map((a) => a.name).join(', ').isNotEmpty
          ? primaryArtists.map((a) => a.name).join(', ')
          : 'Unknown Artist';

  factory JioSong.fromJson(Map<String, dynamic> json) {
    // Parse artists
    List<JioArtistInfo> artists = [];
    final primaryArtistsData = json['artists']?['primary'];
    if (primaryArtistsData is List) {
      artists =
          primaryArtistsData.map((a) => JioArtistInfo.fromJson(a)).toList();
    }

    // Parse download URL — pick highest quality (320kbps)
    String? downloadUrl;
    final downloadData = json['downloadUrl'];
    if (downloadData is List && downloadData.isNotEmpty) {
      // Try to get 320kbps, fall back to last (highest) quality
      for (final dl in downloadData.reversed) {
        if (dl is Map && dl['url'] != null) {
          downloadUrl = dl['url'].toString();
          break;
        }
      }
    }

    // Parse image URL — pick 500x500
    String? imageUrl = _extractImageUrl(json['image']);

    return JioSong(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown',
      year: json['year']?.toString(),
      duration: json['duration'] is int
          ? json['duration']
          : int.tryParse(json['duration']?.toString() ?? '0') ?? 0,
      language: json['language']?.toString(),
      playCount: json['playCount'] is int
          ? json['playCount']
          : int.tryParse(json['playCount']?.toString() ?? '0'),
      hasLyrics: json['hasLyrics'] == true || json['hasLyrics'] == 'true',
      albumName: json['album']?['name']?.toString(),
      albumId: json['album']?['id']?.toString(),
      primaryArtists: artists,
      imageUrl: imageUrl,
      downloadUrl: downloadUrl,
    );
  }

  MediaItem toMediaItem() {
    return MediaItem(
      id: downloadUrl ?? '',
      album: albumName ?? 'Unknown Album',
      title: name,
      artist: artistNames,
      duration: Duration(seconds: duration),
      artUri: imageUrl != null ? Uri.parse(imageUrl!) : null,
      extras: {
        'jiosaavn_id': id,
        'imageUrl': imageUrl,
      },
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'year': year,
      'duration': duration,
      'language': language,
      'playCount': playCount,
      'hasLyrics': hasLyrics,
      'albumName': albumName,
      'albumId': albumId,
      'artistNames': artistNames,
      'imageUrl': imageUrl,
      'downloadUrl': downloadUrl,
    };
  }

  factory JioSong.fromStoredJson(Map<String, dynamic> json) {
    return JioSong(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      year: json['year'],
      duration: json['duration'] ?? 0,
      language: json['language'],
      playCount: json['playCount'],
      hasLyrics: json['hasLyrics'] ?? false,
      albumName: json['albumName'],
      albumId: json['albumId'],
      primaryArtists: [
        JioArtistInfo(id: '', name: json['artistNames'] ?? 'Unknown Artist'),
      ],
      imageUrl: json['imageUrl'],
      downloadUrl: json['downloadUrl'],
    );
  }
}

class JioAlbum {
  final String id;
  final String name;
  final String? year;
  final int? songCount;
  final String? language;
  final String? imageUrl;
  final List<JioArtistInfo> artists;
  final List<JioSong>? songs;

  JioAlbum({
    required this.id,
    required this.name,
    this.year,
    this.songCount,
    this.language,
    this.imageUrl,
    this.artists = const [],
    this.songs,
  });

  String get artistNames =>
      artists.map((a) => a.name).join(', ').isNotEmpty
          ? artists.map((a) => a.name).join(', ')
          : 'Unknown Artist';

  factory JioAlbum.fromJson(Map<String, dynamic> json) {
    List<JioArtistInfo> artists = [];
    final artistsData = json['artists']?['primary'];
    if (artistsData is List) {
      artists = artistsData.map((a) => JioArtistInfo.fromJson(a)).toList();
    }

    List<JioSong>? songs;
    final songsData = json['songs'];
    if (songsData is List) {
      songs = songsData
          .map((s) => JioSong.fromJson(s as Map<String, dynamic>))
          .toList();
    }

    return JioAlbum(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Album',
      year: json['year']?.toString(),
      songCount: json['songCount'] is int
          ? json['songCount']
          : int.tryParse(json['songCount']?.toString() ?? '0'),
      language: json['language']?.toString(),
      imageUrl: _extractImageUrl(json['image']),
      artists: artists,
      songs: songs,
    );
  }
}

class JioArtist {
  final String id;
  final String name;
  final String? imageUrl;
  final int? followerCount;
  final List<JioSong> topSongs;
  final List<JioAlbum> topAlbums;

  JioArtist({
    required this.id,
    required this.name,
    this.imageUrl,
    this.followerCount,
    this.topSongs = const [],
    this.topAlbums = const [],
  });

  factory JioArtist.fromJson(Map<String, dynamic> json) {
    List<JioSong> topSongs = [];
    final topSongsData = json['topSongs'];
    if (topSongsData is List) {
      topSongs = topSongsData
          .map((s) => JioSong.fromJson(s as Map<String, dynamic>))
          .toList();
    }

    List<JioAlbum> topAlbums = [];
    final topAlbumsData = json['topAlbums'];
    if (topAlbumsData is List) {
      topAlbums = topAlbumsData
          .map((a) => JioAlbum.fromJson(a as Map<String, dynamic>))
          .toList();
    }

    return JioArtist(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Artist',
      imageUrl: _extractImageUrl(json['image']),
      followerCount: json['followerCount'] is int
          ? json['followerCount']
          : int.tryParse(json['followerCount']?.toString() ?? '0'),
      topSongs: topSongs,
      topAlbums: topAlbums,
    );
  }
}

/// Extract best quality image URL from the image array
String? _extractImageUrl(dynamic imageData) {
  if (imageData is List && imageData.isNotEmpty) {
    // Pick the last (highest quality) image
    for (final img in imageData.reversed) {
      if (img is Map && img['url'] != null) {
        return img['url'].toString();
      }
    }
  }
  if (imageData is String && imageData.isNotEmpty) {
    return imageData;
  }
  return null;
}
