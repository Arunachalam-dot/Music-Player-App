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

class AlbumDetailScreen extends StatefulWidget {
  final String albumId;

  const AlbumDetailScreen({super.key, required this.albumId});

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  final JioSaavnService _api = JioSaavnService();
  JioAlbum? _album;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAlbum();
  }

  Future<void> _loadAlbum() async {
    final album = await _api.getAlbumDetails(widget.albumId);
    if (mounted) {
      setState(() {
        _album = album;
        _isLoading = false;
      });
    }
  }

  void _playAll({bool shuffle = false}) async {
    final songs = _album?.songs;
    if (songs == null || songs.isEmpty) return;
    final handler = getIt<AudioHandler>() as MusicHandler;
    final mediaItems = songs.map((s) => s.toMediaItem()).toList();
    if (shuffle) mediaItems.shuffle();
    await handler.setPlaylist(mediaItems);
  }

  void _playSong(int index) async {
    final songs = _album?.songs;
    if (songs == null || songs.isEmpty) return;
    final handler = getIt<AudioHandler>() as MusicHandler;
    final mediaItems = songs.map((s) => s.toMediaItem()).toList();
    await handler.setPlaylist(mediaItems, initialIndex: index);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AuraColors.obsidian,
        body: const Center(
          child: CircularProgressIndicator(color: AuraColors.neonCyan),
        ),
      );
    }

    if (_album == null) {
      return Scaffold(
        backgroundColor: AuraColors.obsidian,
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: const Center(
          child: Text('Album not found', style: TextStyle(color: Colors.white38)),
        ),
      );
    }

    final album = _album!;
    final songs = album.songs ?? [];

    return MiniPlayerScaffold(
      body: Scaffold(
      backgroundColor: AuraColors.obsidian,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Hero album artwork
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AuraColors.obsidian,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (album.imageUrl != null)
                    CachedNetworkImage(
                      imageUrl: album.imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: AuraColors.auroraIndigo,
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AuraColors.auroraIndigo,
                        child: const Icon(Icons.album_rounded,
                            color: AuraColors.neonCyan, size: 80),
                      ),
                    )
                  else
                    Container(
                      color: AuraColors.auroraIndigo,
                      child: const Icon(Icons.album_rounded,
                          color: AuraColors.neonCyan, size: 80),
                    ),
                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AuraColors.obsidian.withAlpha(200),
                          AuraColors.obsidian,
                        ],
                        stops: const [0.3, 0.7, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    album.name,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    album.artistNames,
                    style: const TextStyle(color: Colors.white60, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (album.year != null)
                        Text(
                          album.year!,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12),
                        ),
                      if (album.year != null && songs.isNotEmpty)
                        const Text(' · ',
                            style: TextStyle(color: Colors.white38)),
                      if (songs.isNotEmpty)
                        Text(
                          '${songs.length} songs',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Play All / Shuffle
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _playAll(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AuraColors.neonCyan,
                                  AuraColors.deepPurple
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.play_arrow_rounded,
                                    color: Colors.white, size: 22),
                                SizedBox(width: 6),
                                Text('Play All',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _playAll(shuffle: true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: AppTheme.glassDecoration(
                                opacity: 0.1, borderRadius: 14),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shuffle_rounded,
                                    color: AuraColors.neonCyan, size: 22),
                                SizedBox(width: 6),
                                Text('Shuffle',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AuraColors.neonCyan)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          // Song list
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index >= songs.length) {
                  return const SizedBox(height: 120);
                }
                final song = songs[index];
                return Consumer<DownloadManager>(
                  builder: (context, dm, _) {
                    final isDownloaded = dm.isDownloaded(song.id);
                    final isDownloading = dm.isDownloading(song.id);
                    final progress = dm.downloadProgress[song.id];

                    return Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 5),
                      decoration: AppTheme.glassDecoration(opacity: 0.05),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 2),
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AuraColors.neonCyan.withAlpha(15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                  color: AuraColors.neonCyan,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                            ),
                          ),
                        ),
                        title: Text(song.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          '${song.artistNames} · ${_formatDuration(song.duration)}',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: isDownloading
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 2,
                                  color: AuraColors.neonCyan,
                                ),
                              )
                            : IconButton(
                                icon: Icon(
                                  isDownloaded
                                      ? Icons.download_done_rounded
                                      : Icons.download_rounded,
                                  color: isDownloaded
                                      ? Colors.greenAccent
                                      : AuraColors.neonCyan,
                                  size: 20,
                                ),
                                onPressed: isDownloaded
                                    ? null
                                    : () => dm.downloadSong(song),
                              ),
                        onLongPress: () => PlaylistHelpers.showAddToOnlinePlaylistDialog(context, song),
                        onTap: () => _playSong(index),
                      ),
                    );
                  },
                );
              },
              childCount: songs.length + 1,
            ),
          ),
        ],
      ),
    ),
    );
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
