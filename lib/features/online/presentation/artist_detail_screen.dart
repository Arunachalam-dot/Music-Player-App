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
import 'album_detail_screen.dart';

class ArtistDetailScreen extends StatefulWidget {
  final String artistId;

  const ArtistDetailScreen({super.key, required this.artistId});

  @override
  State<ArtistDetailScreen> createState() => _ArtistDetailScreenState();
}

class _ArtistDetailScreenState extends State<ArtistDetailScreen> {
  final JioSaavnService _api = JioSaavnService();
  JioArtist? _artist;
  List<JioSong> _songs = [];
  List<JioAlbum> _albums = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArtist();
  }

  Future<void> _loadArtist() async {
    final artist = await _api.getArtistDetails(widget.artistId);
    final seenIds = <String>{};
    final songs = <JioSong>[];

    void addUnique(List<JioSong> batch) {
      for (final s in batch) {
        if (seenIds.add(s.id)) songs.add(s);
      }
    }

    // Source 1: topSongs from artist detail
    addUnique(_filterTamilStrict(artist?.topSongs ?? []));

    // Source 2: paginated artist songs endpoint
    if (songs.length < 10) {
      final fetched = await _api.getArtistSongsMultiPage(widget.artistId, pages: 5);
      addUnique(_filterTamilStrict(fetched));
    }

    // Source 3: search fallback
    if (songs.length < 10 && artist != null) {
      final searched = await _api.searchSongs('${artist.name} Tamil songs', limit: 40);
      addUnique(_filterTamilStrict(searched));
    }

    // Filter albums to Tamil only
    List<JioAlbum> albums = artist?.topAlbums ?? [];
    albums = albums.where((a) =>
      a.language?.toLowerCase() == 'tamil'
    ).toList();

    if (mounted) {
      setState(() {
        _artist = artist;
        _songs = songs;
        _albums = albums;
        _isLoading = false;
      });
    }
  }

  List<JioSong> _filterTamilStrict(List<JioSong> songs) {
    return songs.where((s) =>
      s.language?.toLowerCase() == 'tamil'
    ).toList();
  }

  void _playSong(JioSong song, List<JioSong> playlist, int index) async {
    final handler = getIt<AudioHandler>() as MusicHandler;
    final mediaItems = playlist.map((s) => s.toMediaItem()).toList();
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

    if (_artist == null) {
      return Scaffold(
        backgroundColor: AuraColors.obsidian,
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: const Center(
          child: Text('Artist not found',
              style: TextStyle(color: Colors.white38)),
        ),
      );
    }

    final artist = _artist!;

    return MiniPlayerScaffold(
      body: Scaffold(
      backgroundColor: AuraColors.obsidian,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Artist hero image
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AuraColors.obsidian,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (artist.imageUrl != null)
                    CachedNetworkImage(
                      imageUrl: artist.imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: AuraColors.auroraIndigo,
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AuraColors.auroraIndigo,
                        child: const Icon(Icons.person_rounded,
                            color: AuraColors.neonCyan, size: 80),
                      ),
                    )
                  else
                    Container(
                      color: AuraColors.auroraIndigo,
                      child: const Icon(Icons.person_rounded,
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
                    artist.name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (artist.followerCount != null)
                    Text(
                      '${_formatCount(artist.followerCount!)} followers',
                      style:
                          const TextStyle(color: Colors.white38, fontSize: 13),
                    ),
                  const SizedBox(height: 24),
                  // Top Songs section
                  if (_songs.isNotEmpty) ...[
                    const Text(
                      'Top Songs',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
          // Top songs list
          if (_songs.isNotEmpty)
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  if (index >= _songs.length) return null;
                  final song = _songs[index];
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
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: song.imageUrl != null
                                  ? CachedNetworkImage(
                                      imageUrl: song.imageUrl!,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) =>
                                          _defaultArtwork(),
                                      errorWidget: (_, __, ___) =>
                                          _defaultArtwork(),
                                    )
                                  : _defaultArtwork(),
                            ),
                          ),
                          title: Text(song.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            '${song.albumName ?? ''} · ${_formatDuration(song.duration)}',
                            style: const TextStyle(
                                color: Colors.white38, fontSize: 12),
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
                            ],
                          ),
                          onLongPress: () => PlaylistHelpers.showAddToOnlinePlaylistDialog(context, song),
                          onTap: () => _playSong(
                              song, _songs, index),
                        ),
                      );
                    },
                  );
                },
                childCount: _songs.length,
              ),
            ),
          // Albums section
          if (_albums.isNotEmpty)
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 24, 24, 12),
                    child: Text(
                      'Albums',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _albums.length,
                      itemBuilder: (context, index) {
                        final album = _albums[index];
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    AlbumDetailScreen(albumId: album.id),
                              ),
                            );
                          },
                          child: Container(
                            width: 150,
                            margin: const EdgeInsets.only(right: 14),
                            decoration: AppTheme.glassDecoration(opacity: 0.08),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  height: 130,
                                  width: double.infinity,
                                  child: album.imageUrl != null
                                      ? CachedNetworkImage(
                                          imageUrl: album.imageUrl!,
                                          fit: BoxFit.cover,
                                          placeholder: (_, __) =>
                                              _defaultArtwork(size: 40),
                                          errorWidget: (_, __, ___) =>
                                              _defaultArtwork(size: 40),
                                        )
                                      : _defaultArtwork(size: 40),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(album.name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                      if (album.year != null)
                                        Text(album.year!,
                                            style: const TextStyle(
                                                color: Colors.white38,
                                                fontSize: 11)),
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
                  const SizedBox(height: 120),
                ],
              ),
            ),
          // Bottom padding if no albums
          if (_albums.isEmpty)
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    ),
    );
  }

  Widget _defaultArtwork({double size = 20}) {
    return Container(
      color: AuraColors.auroraIndigo,
      child: Center(
        child: Icon(Icons.music_note_rounded,
            color: AuraColors.neonCyan, size: size),
      ),
    );
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}
