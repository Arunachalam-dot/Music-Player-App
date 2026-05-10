import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:audio_service/audio_service.dart';
import 'package:provider/provider.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/models/jiosaavn_models.dart';
import 'package:music_player_with_ads/core/services/download_manager.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/services/playlist_manager.dart';
import 'package:music_player_with_ads/core/utils/playlist_helpers.dart';

class OnlineLibraryScreen extends StatefulWidget {
  const OnlineLibraryScreen({super.key});

  @override
  State<OnlineLibraryScreen> createState() => _OnlineLibraryScreenState();
}

class _OnlineLibraryScreenState extends State<OnlineLibraryScreen> {
  int _storageUsed = 0;

  @override
  void initState() {
    super.initState();
    _loadStorageInfo();
  }

  Future<void> _loadStorageInfo() async {
    final dm = getIt<DownloadManager>();
    final used = await dm.getTotalStorageUsed();
    if (mounted) setState(() => _storageUsed = used);
  }

  void _playAll(List<JioSong> songs, {bool shuffle = false}) async {
    if (songs.isEmpty) return;
    final handler = getIt<AudioHandler>() as MusicHandler;
    final mediaItems = songs.map((s) {
      // Use local file path for downloaded songs
      return MediaItem(
        id: s.downloadUrl ?? '',
        album: s.albumName ?? 'Unknown Album',
        title: s.name,
        artist: s.artistNames,
        duration: Duration(seconds: s.duration),
        artUri: s.imageUrl != null ? Uri.parse(s.imageUrl!) : null,
        extras: {'jiosaavn_id': s.id, 'imageUrl': s.imageUrl},
      );
    }).toList();

    if (shuffle) mediaItems.shuffle();
    await handler.setPlaylist(mediaItems);
  }

  void _playSong(JioSong song, List<JioSong> playlist, int index) async {
    final handler = getIt<AudioHandler>() as MusicHandler;
    final mediaItems = playlist.map((s) {
      return MediaItem(
        id: s.downloadUrl ?? '',
        album: s.albumName ?? 'Unknown Album',
        title: s.name,
        artist: s.artistNames,
        duration: Duration(seconds: s.duration),
        artUri: s.imageUrl != null ? Uri.parse(s.imageUrl!) : null,
        extras: {'jiosaavn_id': s.id, 'imageUrl': s.imageUrl},
      );
    }).toList();
    await handler.setPlaylist(mediaItems, initialIndex: index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Consumer<DownloadManager>(
        builder: (context, downloadManager, _) {
          final songs = downloadManager.downloadedSongs;
          final activeDownloads = downloadManager.downloadProgress;

          return RefreshIndicator(
            onRefresh: () async => _loadStorageInfo(),
            color: AuraColors.neonCyan,
            backgroundColor: AuraColors.obsidian,
            edgeOffset: 120,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              slivers: [
                SliverAppBar(
                  expandedHeight: 120,
                  floating: true,
                  pinned: true,
                  automaticallyImplyLeading: false,
                  backgroundColor: AuraColors.obsidian.withAlpha(200),
                  flexibleSpace: FlexibleSpaceBar(
                    titlePadding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    title: Text(
                      'Downloads',
                      style: AppTheme.darkTheme.textTheme.displayLarge
                          ?.copyWith(fontSize: 28),
                    ),
                  ),
                ),
              // Online Favorites section
              SliverToBoxAdapter(
                child: Consumer<PlaylistManager>(
                  builder: (context, manager, _) {
                    final favs = manager.onlineFavorites;
                    if (favs.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(24, 16, 24, 12),
                          child: Text('Favorites',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                        ),
                        SizedBox(
                          height: 170,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: favs.length,
                            itemBuilder: (context, index) {
                              final song = favs[index];
                              return GestureDetector(
                                onTap: () {
                                  final handler = getIt<AudioHandler>() as MusicHandler;
                                  final mediaItems = favs.map((s) => s.toMediaItem()).toList();
                                  handler.setPlaylist(mediaItems, initialIndex: index);
                                },
                                child: Container(
                                  width: 130,
                                  margin: const EdgeInsets.only(right: 14),
                                  decoration: AppTheme.glassDecoration(opacity: 0.08),
                                  clipBehavior: Clip.antiAlias,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        height: 110,
                                        width: double.infinity,
                                        child: song.imageUrl != null
                                            ? CachedNetworkImage(
                                                imageUrl: song.imageUrl!,
                                                fit: BoxFit.cover,
                                                placeholder: (_, __) => Container(
                                                  color: AuraColors.auroraIndigo,
                                                  child: const Icon(Icons.favorite_rounded,
                                                      color: AuraColors.electricMagenta, size: 30),
                                                ),
                                                errorWidget: (_, __, ___) => Container(
                                                  color: AuraColors.auroraIndigo,
                                                  child: const Icon(Icons.favorite_rounded,
                                                      color: AuraColors.electricMagenta, size: 30),
                                                ),
                                              )
                                            : Container(
                                                color: AuraColors.auroraIndigo,
                                                child: const Icon(Icons.favorite_rounded,
                                                    color: AuraColors.electricMagenta, size: 30),
                                              ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(song.name,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                                maxLines: 1, overflow: TextOverflow.ellipsis),
                                            Text(song.artistNames,
                                                style: const TextStyle(color: Colors.white38, fontSize: 10),
                                                maxLines: 1, overflow: TextOverflow.ellipsis),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    );
                  },
                ),
              ),
              // Online Playlists section
              SliverToBoxAdapter(
                child: Consumer<PlaylistManager>(
                  builder: (context, manager, _) {
                    final playlists = manager.onlinePlaylists;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Online Playlists',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline_rounded, color: AuraColors.electricMagenta, size: 24),
                                onPressed: () => PlaylistHelpers.showCreateOnlinePlaylistDialog(context, null),
                              ),
                            ],
                          ),
                        ),
                        if (playlists.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24),
                            child: Text('No online playlists yet. Tap + to create one.',
                                style: TextStyle(color: Colors.white24, fontSize: 13)),
                          )
                        else
                          ...playlists.map((playlist) {
                            final songs = manager.getOnlinePlaylistSongs(playlist.id);
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                              decoration: AppTheme.glassDecoration(opacity: 0.05),
                              child: ListTile(
                                leading: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AuraColors.electricMagenta.withAlpha(20),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AuraColors.electricMagenta.withAlpha(60)),
                                  ),
                                  child: const Icon(Icons.queue_music_rounded, color: AuraColors.electricMagenta, size: 22),
                                ),
                                title: Text(playlist.title,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                    maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Text('${playlist.songs.length} songs',
                                    style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                trailing: const Icon(Icons.play_circle_filled_rounded, color: AuraColors.electricMagenta, size: 28),
                                onTap: () {
                                  if (songs.isNotEmpty) {
                                    final handler = getIt<AudioHandler>() as MusicHandler;
                                    final mediaItems = songs.map((s) => s.toMediaItem()).toList();
                                    handler.setPlaylist(mediaItems);
                                  }
                                },
                                onLongPress: () {
                                  showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      backgroundColor: AuraColors.auroraIndigo,
                                      title: const Text('Delete Playlist?'),
                                      content: Text('Remove "${playlist.title}"?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            manager.deleteOnlinePlaylist(playlist.id);
                                            Navigator.pop(ctx);
                                          },
                                          child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            );
                          }),
                        const SizedBox(height: 12),
                      ],
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats header
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AuraColors.neonCyan.withAlpha(20),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: AuraColors.neonCyan.withAlpha(60)),
                            ),
                            child: Text(
                              '${songs.length} songs',
                              style: const TextStyle(
                                  color: AuraColors.neonCyan, fontSize: 12,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AuraColors.deepPurple.withAlpha(20),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: AuraColors.deepPurple.withAlpha(60)),
                            ),
                            child: Text(
                              downloadManager.formatBytes(_storageUsed),
                              style: TextStyle(
                                  color: AuraColors.deepPurple.withAlpha(200),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Play All / Shuffle buttons
                    if (songs.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _playAll(songs),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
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
                                onTap: () => _playAll(songs, shuffle: true),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  decoration: AppTheme.glassDecoration(
                                      opacity: 0.1, borderRadius: 14),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.shuffle_rounded,
                                          color: AuraColors.neonCyan,
                                          size: 22),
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
                      ),
                    // Active downloads
                    if (activeDownloads.isNotEmpty) ...[
                      const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        child: Text('Downloading...',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AuraColors.neonCyan)),
                      ),
                      ...activeDownloads.entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 4),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: AppTheme.glassDecoration(
                                opacity: 0.08, borderRadius: 12),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    value: entry.value,
                                    strokeWidth: 2.5,
                                    color: AuraColors.neonCyan,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.key,
                                        style: const TextStyle(fontSize: 12),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      LinearProgressIndicator(
                                        value: entry.value,
                                        backgroundColor:
                                            Colors.white.withAlpha(10),
                                        color: AuraColors.neonCyan,
                                        minHeight: 3,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              // Downloaded songs list
              if (songs.isEmpty)
                const SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.download_rounded,
                            color: Colors.white12, size: 80),
                        SizedBox(height: 16),
                        Text('No downloads yet',
                            style: TextStyle(
                                color: Colors.white24, fontSize: 16)),
                        SizedBox(height: 4),
                        Text('Download songs from Search or Discover',
                            style: TextStyle(
                                color: Colors.white12, fontSize: 13)),
                      ],
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index >= songs.length) return null;
                      final song = songs[index];
                      return _buildDownloadedSongTile(
                          song, songs, index, downloadManager);
                    },
                    childCount: songs.length + 1, // +1 for bottom padding
                  ),
                ),
            ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDownloadedSongTile(JioSong song, List<JioSong> playlist,
      int index, DownloadManager downloadManager) {
    if (index >= playlist.length) {
      return const SizedBox(height: 260);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      decoration: AppTheme.glassDecoration(opacity: 0.05),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 48,
            height: 48,
            child: song.imageUrl != null
                ? CachedNetworkImage(
                    imageUrl: song.imageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: AuraColors.auroraIndigo,
                      child: const Icon(Icons.music_note_rounded,
                          color: AuraColors.neonCyan, size: 20),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: AuraColors.auroraIndigo,
                      child: const Icon(Icons.music_note_rounded,
                          color: AuraColors.neonCyan, size: 20),
                    ),
                  )
                : Container(
                    color: AuraColors.auroraIndigo,
                    child: const Icon(Icons.music_note_rounded,
                        color: AuraColors.neonCyan, size: 20),
                  ),
          ),
        ),
        title: Text(song.name,
            style: const TextStyle(fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        subtitle: Text(song.artistNames,
            style: const TextStyle(color: Colors.white38, fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline_rounded,
              color: Colors.redAccent, size: 22),
          onPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: AuraColors.auroraIndigo,
                title: const Text('Delete Download?'),
                content: Text('Remove "${song.name}" from downloads?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel',
                        style: TextStyle(color: Colors.white38)),
                  ),
                  TextButton(
                    onPressed: () {
                      downloadManager.deleteDownload(song.id);
                      Navigator.pop(ctx);
                      _loadStorageInfo();
                    },
                    child: const Text('Delete',
                        style: TextStyle(color: Colors.redAccent)),
                  ),
                ],
              ),
            );
          },
        ),
        onTap: () => _playSong(song, playlist, index),
      ),
    );
  }
}
