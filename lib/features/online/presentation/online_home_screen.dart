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
import 'package:music_player_with_ads/core/services/listening_stats_manager.dart';
import 'package:music_player_with_ads/core/utils/playlist_helpers.dart';
import 'package:music_player_with_ads/core/services/playlist_manager.dart';
import 'artist_detail_screen.dart';
import 'genre_songs_screen.dart';

class OnlineHomeScreen extends StatefulWidget {
  const OnlineHomeScreen({super.key});

  @override
  State<OnlineHomeScreen> createState() => _OnlineHomeScreenState();
}

class _OnlineHomeScreenState extends State<OnlineHomeScreen> {
  final JioSaavnService _api = JioSaavnService();
  List<JioSong> _trendingSongs = [];
  List<JioSong> _latestSongs = [];
  List<JioSong> _madeForYou = [];
  bool _isLoading = true;

  // Genre/Mood data — playlistQuery is used to find curated playlists on JioSaavn
  static const List<Map<String, dynamic>> _genres = [
    {'label': 'Romantic', 'icon': Icons.favorite_rounded, 'query': 'tamil romantic songs', 'playlistQuery': 'romantic tamil'},
    {'label': 'Kuthu', 'icon': Icons.local_fire_department_rounded, 'query': 'tamil kuthu songs', 'playlistQuery': 'tamil dance kuthu'},
    {'label': 'Melody', 'icon': Icons.music_note_rounded, 'query': 'tamil melody songs', 'playlistQuery': 'tamil melody'},
    {'label': 'Folk', 'icon': Icons.nature_people_rounded, 'query': 'tamil folk gaana songs', 'playlistQuery': 'tamil folk gaana'},
    {'label': 'Devotional', 'icon': Icons.temple_hindu_rounded, 'query': 'tamil devotional songs', 'playlistQuery': 'tamil devotional'},
    {'label': 'Rock', 'icon': Icons.electric_bolt_rounded, 'query': 'tamil rock songs', 'playlistQuery': 'tamil rock'},
  ];

  // Year chart data
  static const List<int> _chartYears = [2025, 2024, 2023, 2022, 2021, 2020, 2019, 2018];

  // Popular Tamil artists with IDs
  static const List<Map<String, String>> _popularArtistIds = [
    {'id': '455663', 'name': 'Anirudh'},
    {'id': '459320', 'name': 'A.R. Rahman'},
    {'id': '456091', 'name': 'Yuvan'},
    {'id': '689580', 'name': 'Sid Sriram'},
    {'id': '455662', 'name': 'Dhanush'},
    {'id': '455926', 'name': 'Ilaiyaraaja'},
    {'id': '455243', 'name': 'Harris Jayaraj'},
    {'id': '457494', 'name': 'D. Imman'},
    {'id': '695872', 'name': 'Hip Hop Tamizha'},
  ];

  // Loaded artist data with images
  List<Map<String, String>> _popularArtists = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      _api.getTamilTrending(),
      _api.getLatestTamil(),
      _loadArtistImages(),
      _loadMadeForYou(),
    ]);
    if (mounted) {
      setState(() {
        _trendingSongs = results[0] as List<JioSong>;
        _latestSongs = results[1] as List<JioSong>;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMadeForYou() async {
    try {
      final statsManager = getIt<ListeningStatsManager>();
      final topIds = statsManager.topPlayedSongIds.take(3).toList();
      if (topIds.isEmpty) return;

      final seenIds = <String>{};
      final suggestions = <JioSong>[];
      for (final id in topIds) {
        final results = await _api.getSongSuggestions(id);
        for (final s in results) {
          if (seenIds.add(s.id)) suggestions.add(s);
        }
      }
      if (mounted) setState(() => _madeForYou = suggestions);
    } catch (e) {
      debugPrint('Made for You error: $e');
    }
  }

  Future<void> _loadArtistImages() async {
    final loaded = <Map<String, String>>[];
    await Future.wait(_popularArtistIds.map((a) async {
      try {
        final artist = await _api.getArtistDetails(a['id']!);
        loaded.add({
          'id': a['id']!,
          'name': artist?.name ?? a['name']!,
          'imageUrl': artist?.imageUrl ?? '',
        });
      } catch (e) {
        debugPrint('Artist load error for ${a['name']}: $e');
        loaded.add({'id': a['id']!, 'name': a['name']!, 'imageUrl': ''});
      }
    }));
    // Preserve original order
    _popularArtists = _popularArtistIds.map((a) {
      return loaded.firstWhere((l) => l['id'] == a['id'],
          orElse: () => {'id': a['id']!, 'name': a['name']!, 'imageUrl': ''});
    }).toList();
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
      body: RefreshIndicator(
        onRefresh: _loadData,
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
                  'Discover',
                  style: AppTheme.darkTheme.textTheme.displayLarge
                      ?.copyWith(fontSize: 28),
                ),
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AuraColors.deepPurple.withAlpha(20),
                        Colors.transparent,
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
          else
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  // 1. Popular Tamil Artists
                  _buildSectionHeader('Popular Artists'),
                  _buildArtistsRow(),
                  const SizedBox(height: 24),
                  // 2. Made for You (only if has history)
                  if (_madeForYou.isNotEmpty) ...[
                    _buildSectionHeader('Made for You'),
                    _buildMadeForYouCards(),
                    const SizedBox(height: 24),
                  ],
                  // 3. Browse Moods
                  _buildSectionHeader('Browse Moods'),
                  _buildGenreMoodsRow(),
                  const SizedBox(height: 24),
                  // 4. Tamil Trending
                  _buildSectionHeader('Tamil Trending'),
                  _buildTrendingCards(),
                  const SizedBox(height: 24),
                  // 5. Top Charts by Year
                  _buildSectionHeader('Top Charts by Year'),
                  _buildYearChipsRow(),
                  const SizedBox(height: 24),
                  // 6. Your Online Playlists
                  _buildOnlinePlaylistsSection(),
                  // 7. Latest Tamil Releases
                  _buildSectionHeader('Latest Releases'),
                  _buildLatestList(),
                  const SizedBox(height: 260),
                ],
              ),
            ),
        ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildArtistsRow() {
    final artists = _popularArtists.isNotEmpty ? _popularArtists : _popularArtistIds;
    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: artists.length,
        itemBuilder: (context, index) {
          final artist = artists[index];
          final imageUrl = artist['imageUrl'] ?? '';
          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ArtistDetailScreen(artistId: artist['id']!),
                ),
              );
            },
            child: Container(
              width: 80,
              margin: const EdgeInsets.only(right: 16),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AuraColors.neonCyan.withAlpha(80),
                        width: 1.5,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: AuraColors.auroraIndigo,
                              child: const Icon(Icons.person_rounded,
                                  color: AuraColors.neonCyan, size: 28),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: AuraColors.auroraIndigo,
                              child: const Icon(Icons.person_rounded,
                                  color: AuraColors.neonCyan, size: 28),
                            ),
                          )
                        : Container(
                            color: AuraColors.auroraIndigo,
                            child: const Icon(Icons.person_rounded,
                                color: AuraColors.neonCyan, size: 28),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    artist['name']!,
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTrendingCards() {
    if (_trendingSongs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 24),
        child: Text('No trending songs available',
            style: TextStyle(color: Colors.white24)),
      );
    }

    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _trendingSongs.length,
        itemBuilder: (context, index) {
          final song = _trendingSongs[index];
          return GestureDetector(
            onTap: () => _playSong(song, _trendingSongs, index),
            onLongPress: () => PlaylistHelpers.showAddToOnlinePlaylistDialog(context, song),
            child: Container(
              width: 160,
              margin: const EdgeInsets.only(right: 16),
              decoration: AppTheme.glassDecoration(opacity: 0.08),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Artwork
                  SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: song.imageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: song.imageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: AuraColors.auroraIndigo,
                              child: const Icon(Icons.music_note_rounded,
                                  color: AuraColors.neonCyan, size: 40),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: AuraColors.auroraIndigo,
                              child: const Icon(Icons.music_note_rounded,
                                  color: AuraColors.neonCyan, size: 40),
                            ),
                          )
                        : Container(
                            color: AuraColors.auroraIndigo,
                            child: const Icon(Icons.music_note_rounded,
                                color: AuraColors.neonCyan, size: 40),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          song.artistNames,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Made for You ───
  Widget _buildMadeForYouCards() {
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _madeForYou.length,
        itemBuilder: (context, index) {
          final song = _madeForYou[index];
          return GestureDetector(
            onTap: () => _playSong(song, _madeForYou, index),
            onLongPress: () => PlaylistHelpers.showAddToOnlinePlaylistDialog(context, song),
            child: Container(
              width: 160,
              margin: const EdgeInsets.only(right: 16),
              decoration: AppTheme.glassDecoration(opacity: 0.08),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: song.imageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: song.imageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: AuraColors.auroraIndigo,
                              child: const Icon(Icons.music_note_rounded,
                                  color: AuraColors.neonCyan, size: 40),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: AuraColors.auroraIndigo,
                              child: const Icon(Icons.music_note_rounded,
                                  color: AuraColors.neonCyan, size: 40),
                            ),
                          )
                        : Container(
                            color: AuraColors.auroraIndigo,
                            child: const Icon(Icons.music_note_rounded,
                                color: AuraColors.neonCyan, size: 40),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(song.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(song.artistNames,
                            style: const TextStyle(color: Colors.white38, fontSize: 11),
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
    );
  }

  // ─── Genre/Mood Browsing ───
  Widget _buildGenreMoodsRow() {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _genres.length,
        itemBuilder: (context, index) {
          final genre = _genres[index];
          return GestureDetector(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => GenreSongsScreen(
                  title: 'Tamil ${genre['label']}',
                  query: genre['query'] as String,
                  playlistQuery: genre['playlistQuery'] as String?,
                ),
              ));
            },
            child: Container(
              width: 90,
              margin: const EdgeInsets.only(right: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AuraColors.neonCyan.withAlpha(20),
                    AuraColors.auroraIndigo.withAlpha(30),
                  ],
                ),
                border: Border.all(color: AuraColors.neonCyan.withAlpha(40), width: 0.5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(genre['icon'] as IconData, color: AuraColors.neonCyan, size: 32),
                  const SizedBox(height: 10),
                  Text(
                    genre['label'] as String,
                    style: const TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Top Charts by Year ───
  Widget _buildYearChipsRow() {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _chartYears.length,
        itemBuilder: (context, index) {
          final year = _chartYears[index];
          return GestureDetector(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => GenreSongsScreen(
                  title: 'Tamil Hits $year',
                  query: 'tamil hits $year',
                ),
              ));
            },
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  colors: [
                    AuraColors.deepPurple.withAlpha(40),
                    AuraColors.electricMagenta.withAlpha(20),
                  ],
                ),
                border: Border.all(color: AuraColors.electricMagenta.withAlpha(60), width: 0.5),
              ),
              child: Text(
                '$year',
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOnlinePlaylistsSection() {
    return Consumer<PlaylistManager>(
      builder: (context, manager, _) {
        final playlists = manager.onlinePlaylists;
        if (playlists.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Your Online Playlists'),
            SizedBox(
              height: 130,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: playlists.length,
                itemBuilder: (context, index) {
                  final playlist = playlists[index];
                  return GestureDetector(
                    onTap: () {
                      final songs = manager.getOnlinePlaylistSongs(playlist.id);
                      if (songs.isNotEmpty) {
                        final handler = getIt<AudioHandler>() as MusicHandler;
                        final mediaItems = songs.map((s) => s.toMediaItem()).toList();
                        handler.setPlaylist(mediaItems);
                      }
                    },
                    child: Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AuraColors.electricMagenta.withAlpha(25),
                            AuraColors.deepPurple.withAlpha(20),
                          ],
                        ),
                        border: Border.all(color: AuraColors.electricMagenta.withAlpha(50), width: 0.5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.queue_music_rounded, color: AuraColors.electricMagenta, size: 36),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              playlist.title,
                              style: const TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w600),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${playlist.songs.length} songs',
                            style: const TextStyle(fontSize: 10, color: Colors.white30),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  Widget _buildLatestList() {
    if (_latestSongs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 24),
        child: Text('No latest songs available',
            style: TextStyle(color: Colors.white24)),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _latestSongs.length,
      itemBuilder: (context, index) {
        final song = _latestSongs[index];
        return Consumer<DownloadManager>(
          builder: (context, downloadManager, _) {
            final isDownloaded = downloadManager.isDownloaded(song.id);
            final isDownloading = downloadManager.isDownloading(song.id);
            final progress = downloadManager.downloadProgress[song.id];

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: AppTheme.glassDecoration(opacity: 0.05),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
                    style:
                        const TextStyle(color: Colors.white38, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                trailing: isDownloading
                    ? SizedBox(
                        width: 24,
                        height: 24,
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
                          size: 22,
                        ),
                        onPressed: isDownloaded
                            ? null
                            : () => downloadManager.downloadSong(song),
                      ),
                onLongPress: () => PlaylistHelpers.showAddToOnlinePlaylistDialog(context, song),
                onTap: () => _playSong(song, _latestSongs, index),
              ),
            );
          },
        );
      },
    );
  }
}
