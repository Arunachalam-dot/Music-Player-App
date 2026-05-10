import 'dart:async';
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
import 'album_detail_screen.dart';
import 'package:music_player_with_ads/core/utils/playlist_helpers.dart';
import 'artist_detail_screen.dart';

class OnlineSearchScreen extends StatefulWidget {
  const OnlineSearchScreen({super.key});

  @override
  State<OnlineSearchScreen> createState() => _OnlineSearchScreenState();
}

class _OnlineSearchScreenState extends State<OnlineSearchScreen>
    with SingleTickerProviderStateMixin {
  final JioSaavnService _api = JioSaavnService();
  final TextEditingController _searchController = TextEditingController();
  late TabController _tabController;
  Timer? _debounce;

  List<JioSong> _songResults = [];
  List<JioAlbum> _albumResults = [];
  List<JioArtist> _artistResults = [];
  bool _isSearching = false;
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.isEmpty) {
      setState(() {
        _songResults = [];
        _albumResults = [];
        _artistResults = [];
        _hasSearched = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _performSearch(query);
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isSearching = true);
    final results = await Future.wait([
      _api.searchSongs(query),
      _api.searchAlbums(query),
      _api.searchArtists(query),
    ]);
    if (mounted) {
      setState(() {
        _songResults = results[0] as List<JioSong>;
        _albumResults = results[1] as List<JioAlbum>;
        _artistResults = results[2] as List<JioArtist>;
        _isSearching = false;
        _hasSearched = true;
      });
    }
  }

  void _playSong(JioSong song, List<JioSong> playlist, int index) async {
    final handler = getIt<AudioHandler>() as MusicHandler;
    final mediaItems = playlist.map((s) => s.toMediaItem()).toList();
    await handler.setPlaylist(mediaItems, initialIndex: index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text(
                'Search Online',
                style: Theme.of(context)
                    .textTheme
                    .displayLarge
                    ?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 24),
              // Glass Search Bar
              Container(
                decoration:
                    AppTheme.glassDecoration(opacity: 0.1, borderRadius: 16),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search songs, albums, artists...',
                    hintStyle: const TextStyle(color: Colors.white24),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AuraColors.neonCyan),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded,
                                color: Colors.white38),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_hasSearched || _isSearching) ...[
                // Tab Bar
                Container(
                  decoration: AppTheme.glassDecoration(
                      opacity: 0.05, borderRadius: 12),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AuraColors.neonCyan,
                    indicatorSize: TabBarIndicatorSize.label,
                    labelColor: AuraColors.neonCyan,
                    unselectedLabelColor: Colors.white38,
                    dividerColor: Colors.transparent,
                    tabs: [
                      Tab(text: 'Songs (${_songResults.length})'),
                      Tab(text: 'Albums (${_albumResults.length})'),
                      Tab(text: 'Artists (${_artistResults.length})'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _isSearching
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AuraColors.neonCyan))
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildSongsTab(),
                            _buildAlbumsTab(),
                            _buildArtistsTab(),
                          ],
                        ),
                ),
              ] else ...[
                const Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.travel_explore_rounded,
                            color: Colors.white12, size: 80),
                        SizedBox(height: 16),
                        Text('Search Music',
                            style:
                                TextStyle(color: Colors.white24, fontSize: 16)),
                        SizedBox(height: 4),
                        Text('Find songs, albums, and artists',
                            style:
                                TextStyle(color: Colors.white12, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSongsTab() {
    if (_songResults.isEmpty) {
      return const Center(
          child: Text('No songs found', style: TextStyle(color: Colors.white38)));
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 260),
      itemCount: _songResults.length,
      itemBuilder: (context, index) {
        final song = _songResults[index];
        return Consumer<DownloadManager>(
          builder: (context, downloadManager, _) {
            final isDownloaded = downloadManager.isDownloaded(song.id);
            final isDownloading = downloadManager.isDownloading(song.id);
            final progress = downloadManager.downloadProgress[song.id];

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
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
                            placeholder: (_, __) => _defaultArtwork(),
                            errorWidget: (_, __, ___) => _defaultArtwork(),
                          )
                        : _defaultArtwork(),
                  ),
                ),
                title: Text(song.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(song.artistNames,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(color: Colors.white38, fontSize: 12)),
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
                            : () => downloadManager.downloadSong(song),
                      ),
                    IconButton(
                      icon: const Icon(Icons.play_circle_filled_rounded,
                          color: AuraColors.neonCyan, size: 28),
                      onPressed: () =>
                          _playSong(song, _songResults, index),
                    ),
                  ],
                ),
                onLongPress: () => PlaylistHelpers.showAddToOnlinePlaylistDialog(context, song),
                onTap: () => _playSong(song, _songResults, index),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAlbumsTab() {
    if (_albumResults.isEmpty) {
      return const Center(
          child:
              Text('No albums found', style: TextStyle(color: Colors.white38)));
    }

    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 260),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.8,
      ),
      itemCount: _albumResults.length,
      itemBuilder: (context, index) {
        final album = _albumResults[index];
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AlbumDetailScreen(albumId: album.id),
              ),
            );
          },
          child: Container(
            decoration: AppTheme.glassDecoration(opacity: 0.08),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SizedBox(
                    width: double.infinity,
                    child: album.imageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: album.imageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => _defaultArtwork(size: 40),
                            errorWidget: (_, __, ___) =>
                                _defaultArtwork(size: 40),
                          )
                        : _defaultArtwork(size: 40),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(album.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(album.artistNames,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildArtistsTab() {
    if (_artistResults.isEmpty) {
      return const Center(
          child: Text('No artists found',
              style: TextStyle(color: Colors.white38)));
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 260),
      itemCount: _artistResults.length,
      itemBuilder: (context, index) {
        final artist = _artistResults[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: AppTheme.glassDecoration(opacity: 0.05),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: AuraColors.auroraIndigo,
              backgroundImage: artist.imageUrl != null
                  ? CachedNetworkImageProvider(artist.imageUrl!)
                  : null,
              child: artist.imageUrl == null
                  ? const Icon(Icons.person_rounded,
                      color: AuraColors.neonCyan, size: 24)
                  : null,
            ),
            title: Text(artist.name,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: artist.followerCount != null
                ? Text(
                    '${_formatCount(artist.followerCount!)} followers',
                    style:
                        const TextStyle(color: Colors.white38, fontSize: 12),
                  )
                : null,
            trailing: const Icon(Icons.chevron_right_rounded,
                color: Colors.white24),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ArtistDetailScreen(artistId: artist.id),
                ),
              );
            },
          ),
        );
      },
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
