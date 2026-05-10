import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:audio_service/audio_service.dart';
import 'package:provider/provider.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/models/jiosaavn_models.dart';
import 'package:music_player_with_ads/core/services/jiosaavn_service.dart';
import 'package:music_player_with_ads/core/services/download_manager.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/utils/playlist_helpers.dart';
import 'package:music_player_with_ads/features/player/presentation/mini_player.dart';

class GenreSongsScreen extends StatefulWidget {
  final String title;
  final String query;
  final String? playlistQuery;

  const GenreSongsScreen({
    super.key,
    required this.title,
    required this.query,
    this.playlistQuery,
  });

  @override
  State<GenreSongsScreen> createState() => _GenreSongsScreenState();
}

class _GenreSongsScreenState extends State<GenreSongsScreen> {
  final JioSaavnService _api = JioSaavnService();
  List<JioSong> _songs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  Future<void> _loadSongs() async {
    // Strategy 1: Search for a curated playlist matching this genre
    final playlistSearch = widget.playlistQuery ?? widget.query;
    final playlistSongs = await _api.getPlaylistSongsBySearch(playlistSearch);
    if (playlistSongs.isNotEmpty) {
      final tamil = playlistSongs
          .where((s) => s.language?.toLowerCase() == 'tamil')
          .toList();
      if (tamil.length >= 5) {
        if (mounted) {
          setState(() {
            _songs = _dedup(tamil);
            _isLoading = false;
          });
        }
        return;
      }
      // Use all songs if not enough Tamil-tagged ones (playlist is already curated)
      if (playlistSongs.length >= 5) {
        if (mounted) {
          setState(() {
            _songs = _dedup(playlistSongs);
            _isLoading = false;
          });
        }
        return;
      }
    }

    // Strategy 2: Fallback to song search with multiple pages
    final allResults = <JioSong>[];
    for (int page = 1; page <= 3; page++) {
      final results = await _api.searchSongs(widget.query, page: page, limit: 40);
      if (results.isEmpty) break;
      allResults.addAll(results);
    }
    final tamil = allResults
        .where((s) => s.language?.toLowerCase() == 'tamil')
        .toList();
    if (mounted) {
      setState(() {
        _songs = _dedup(tamil.isNotEmpty ? tamil : allResults);
        _isLoading = false;
      });
    }
  }

  List<JioSong> _dedup(List<JioSong> songs) {
    final seenIds = <String>{};
    final seenNames = <String>{};
    return songs.where((s) {
      final nameKey = s.name.toLowerCase().trim();
      return seenIds.add(s.id) && seenNames.add(nameKey);
    }).toList();
  }

  void _playSong(JioSong song, int index) async {
    final handler = getIt<AudioHandler>() as MusicHandler;
    final mediaItems = _songs.map((s) => s.toMediaItem()).toList();
    await handler.setPlaylist(mediaItems, initialIndex: index);
  }

  @override
  Widget build(BuildContext context) {
    return MiniPlayerScaffold(
      body: Scaffold(
      backgroundColor: AuraColors.obsidian,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            backgroundColor: AuraColors.obsidian,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.symmetric(horizontal: 56, vertical: 16),
              title: Text(
                widget.title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AuraColors.deepPurple.withAlpha(40),
                      AuraColors.obsidian,
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: AuraColors.neonCyan),
              ),
            )
          else if (_songs.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Text('No songs found', style: TextStyle(color: Colors.white24)),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  if (index >= _songs.length) return const SizedBox(height: 120);
                  final song = _songs[index];
                  return Consumer<DownloadManager>(
                    builder: (context, dm, _) {
                      final isDownloaded = dm.isDownloaded(song.id);
                      final isDownloading = dm.isDownloading(song.id);
                      final progress = dm.downloadProgress[song.id];

                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                        decoration: AppTheme.glassDecoration(opacity: 0.05),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: song.imageUrl != null
                                  ? CachedNetworkImage(
                                      imageUrl: song.imageUrl!,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => _defaultArtwork(),
                                      errorWidget: (_, __, ___) => _defaultArtwork(),
                                    )
                                  : _defaultArtwork(),
                            ),
                          ),
                          title: Text(song.name,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            '${song.artistNames} · ${_formatDuration(song.duration)}',
                            style: const TextStyle(color: Colors.white38, fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isDownloading)
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    value: progress,
                                    strokeWidth: 2,
                                    color: AuraColors.neonCyan,
                                  ),
                                )
                              else
                                IconButton(
                                  icon: Icon(
                                    isDownloaded ? Icons.download_done_rounded : Icons.download_rounded,
                                    color: isDownloaded ? Colors.greenAccent : AuraColors.neonCyan,
                                    size: 20,
                                  ),
                                  onPressed: isDownloaded ? null : () => dm.downloadSong(song),
                                ),
                            ],
                          ),
                          onLongPress: () => PlaylistHelpers.showAddToOnlinePlaylistDialog(context, song),
                          onTap: () => _playSong(song, index),
                        ),
                      );
                    },
                  );
                },
                childCount: _songs.length + 1,
              ),
            ),
        ],
      ),
    ),
    );
  }

  Widget _defaultArtwork() {
    return Container(
      color: AuraColors.auroraIndigo,
      child: const Center(
        child: Icon(Icons.music_note_rounded, color: AuraColors.neonCyan, size: 20),
      ),
    );
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
