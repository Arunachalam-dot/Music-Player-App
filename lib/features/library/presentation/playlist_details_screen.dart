import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:audio_service/audio_service.dart';
import 'package:provider/provider.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/playlist_manager.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/features/library/presentation/playlist_song_picker.dart';

class PlaylistDetailsScreen extends StatefulWidget {
  final String playlistId;
  final String title;

  const PlaylistDetailsScreen({
    super.key,
    required this.playlistId,
    required this.title,
  });

  @override
  State<PlaylistDetailsScreen> createState() => _PlaylistDetailsScreenState();
}

class _PlaylistDetailsScreenState extends State<PlaylistDetailsScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  List<SongModel>? _allSongs;

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  Future<void> _loadSongs() async {
    final songs = await _audioQuery.querySongs(
      sortType: null,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );
    if (mounted) setState(() => _allSongs = songs);
  }

  List<SongModel> _resolvePlaylistSongs(Playlist playlist) {
    if (_allSongs == null) return [];
    final songMap = <String, SongModel>{};
    for (final s in _allSongs!) {
      songMap[s.id.toString()] = s;
    }
    // Preserve playlist order
    return playlist.songIds
        .where((id) => songMap.containsKey(id))
        .map((id) => songMap[id]!)
        .toList();
  }

  int _totalDurationMinutes(List<SongModel> songs) {
    int ms = 0;
    for (final s in songs) {
      ms += s.duration ?? 0;
    }
    return (ms / 60000).round();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuraColors.obsidian,
      body: Consumer<PlaylistManager>(
        builder: (context, manager, _) {
          final playlist = manager.playlists.firstWhere(
            (p) => p.id == widget.playlistId,
            orElse: () => Playlist(id: '', title: '', songIds: []),
          );

          if (playlist.id.isEmpty) {
            return const Center(child: Text("Playlist not found"));
          }

          if (_allSongs == null) {
            return const Center(child: CircularProgressIndicator(color: AuraColors.neonCyan));
          }

          final playlistSongs = _resolvePlaylistSongs(playlist);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildHeroHeader(context, playlist, playlistSongs),
              if (playlistSongs.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.api_rounded, size: 64, color: Colors.white.withAlpha(25)),
                        const SizedBox(height: 16),
                        const Text("No songs in this playlist yet.",
                          style: TextStyle(color: Colors.white24, fontSize: 14)),
                        const SizedBox(height: 24),
                        _buildAddSongsButton(context),
                      ],
                    ),
                  ),
                )
              else ...[
                SliverToBoxAdapter(child: _buildActionRow(context, playlistSongs)),
                _buildSongList(context, manager, playlist, playlistSongs),
                const SliverToBoxAdapter(child: SizedBox(height: 180)),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroHeader(BuildContext context, Playlist playlist, List<SongModel> songs) {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: AuraColors.obsidian,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withAlpha(100),
          ),
          child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.add_circle_outline_rounded, color: AuraColors.neonCyan),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PlaylistSongPicker(
                playlistId: widget.playlistId,
                playlistTitle: widget.title,
              ),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline_rounded, color: Colors.white24),
          onPressed: () => _confirmDelete(context),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Artwork mosaic or gradient
            _buildArtworkMosaic(songs),
            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AuraColors.obsidian.withAlpha(80),
                    AuraColors.obsidian,
                  ],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
            ),
            // Glass blur
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                child: Container(color: Colors.transparent),
              ),
            ),
            // Title + stats
            Positioned(
              left: 24,
              right: 24,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.title,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${songs.length} songs | ${_totalDurationMinutes(songs)} min',
                    style: TextStyle(
                      color: AuraColors.neonCyan.withAlpha(180),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArtworkMosaic(List<SongModel> songs) {
    if (songs.isEmpty) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AuraColors.deepPurple, AuraColors.auroraIndigo, AuraColors.obsidian],
          ),
        ),
        child: Center(
          child: Icon(Icons.music_note_rounded, size: 80, color: AuraColors.neonCyan.withAlpha(40)),
        ),
      );
    }

    if (songs.length < 4) {
      return QueryArtworkWidget(
        id: songs.first.id,
        type: ArtworkType.AUDIO,
        artworkWidth: double.infinity,
        artworkHeight: 300,
        artworkFit: BoxFit.cover,
        nullArtworkWidget: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AuraColors.deepPurple, AuraColors.auroraIndigo, AuraColors.obsidian],
            ),
          ),
        ),
      );
    }

    // 2x2 mosaic from first 4 songs
    return Row(
      children: [
        Expanded(
          child: Column(
            children: [
              Expanded(child: _mosaicTile(songs[0].id)),
              Expanded(child: _mosaicTile(songs[2].id)),
            ],
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Expanded(child: _mosaicTile(songs[1].id)),
              Expanded(child: _mosaicTile(songs[3].id)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mosaicTile(int songId) {
    return QueryArtworkWidget(
      id: songId,
      type: ArtworkType.AUDIO,
      artworkFit: BoxFit.cover,
      artworkWidth: double.infinity,
      artworkHeight: double.infinity,
      nullArtworkWidget: Container(
        color: AuraColors.auroraIndigo,
        child: Icon(Icons.music_note_rounded, color: AuraColors.neonCyan.withAlpha(30)),
      ),
    );
  }

  Widget _buildActionRow(BuildContext context, List<SongModel> songs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Row(
        children: [
          Expanded(child: _buildNeonButton('Play All', Icons.play_arrow_rounded, AuraColors.neonCyan, () => _playAll(songs, shuffle: false))),
          const SizedBox(width: 16),
          Expanded(child: _buildNeonButton('Shuffle', Icons.shuffle_rounded, AuraColors.electricMagenta, () => _playAll(songs, shuffle: true))),
        ],
      ),
    );
  }

  Widget _buildNeonButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withAlpha(80), width: 1),
              boxShadow: [
                BoxShadow(color: color.withAlpha(25), blurRadius: 12, spreadRadius: -2),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 14)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSongList(BuildContext context, PlaylistManager manager, Playlist playlist, List<SongModel> songs) {
    return SliverReorderableList(
      itemCount: songs.length,
      onReorder: (oldIndex, newIndex) {
        if (newIndex > oldIndex) newIndex--;
        manager.reorderSong(widget.playlistId, oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        final song = songs[index];
        return ReorderableDelayedDragStartListener(
          key: ValueKey('playlist_song_${song.id}_$index'),
          index: index,
          child: Dismissible(
            key: ValueKey('dismiss_${song.id}_$index'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(40),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.delete_rounded, color: Colors.redAccent),
            ),
            onDismissed: (_) {
              manager.removeFromPlaylist(widget.playlistId, song.id.toString());
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(8),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withAlpha(12), width: 0.5),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      leading: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                color: AuraColors.neonCyan.withAlpha(120),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: QueryArtworkWidget(
                                id: song.id,
                                type: ArtworkType.AUDIO,
                                artworkFit: BoxFit.cover,
                                nullArtworkWidget: Container(
                                  color: AuraColors.auroraIndigo,
                                  child: const Icon(Icons.music_note_rounded, color: AuraColors.neonCyan, size: 20),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      title: Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        song.artist ?? 'Unknown Entity',
                        style: const TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                      trailing: ReorderableDragStartListener(
                        index: index,
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.drag_handle_rounded, color: Colors.white24, size: 20),
                        ),
                      ),
                      onTap: () => _playFromIndex(songs, index),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAddSongsButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlaylistSongPicker(
            playlistId: widget.playlistId,
            playlistTitle: widget.title,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AuraColors.neonCyan.withAlpha(100)),
          color: AuraColors.neonCyan.withAlpha(15),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: AuraColors.neonCyan, size: 20),
            SizedBox(width: 8),
            Text('Add Songs', style: TextStyle(color: AuraColors.neonCyan, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Future<void> _playAll(List<SongModel> songs, {bool shuffle = false}) async {
    if (songs.isEmpty) return;
    final items = _toMediaItems(songs);
    final handler = getIt<AudioHandler>() as MusicHandler;
    if (shuffle) {
      items.shuffle();
    }
    await handler.setPlaylist(items);
  }

  Future<void> _playFromIndex(List<SongModel> songs, int index) async {
    final items = _toMediaItems(songs);
    final handler = getIt<AudioHandler>() as MusicHandler;
    await handler.setPlaylist(items, initialIndex: index);
  }

  List<MediaItem> _toMediaItems(List<SongModel> songs) {
    return songs.map((e) => MediaItem(
      id: e.uri ?? '',
      album: e.album ?? 'Unknown',
      title: e.title,
      artist: e.artist ?? 'Unknown Entity',
      duration: Duration(milliseconds: e.duration ?? 0),
      extras: {'id': e.id},
    )).toList();
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AuraColors.auroraIndigo,
        title: const Text("Delete Playlist?"),
        content: Text("Are you sure you want to delete '${widget.title}'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              getIt<PlaylistManager>().deletePlaylist(widget.playlistId);
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text("Delete", style: TextStyle(color: AuraColors.electricMagenta)),
          ),
        ],
      ),
    );
  }
}
