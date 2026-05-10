import 'package:flutter/material.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/features/player/presentation/equalizer_screen.dart';
import 'package:music_player_with_ads/features/ads/data/ads_manager.dart';
import 'package:music_player_with_ads/core/services/playlist_manager.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';


import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/features/library/presentation/favorites_screen.dart';
import 'package:music_player_with_ads/features/library/presentation/playlist_details_screen.dart';
import 'package:music_player_with_ads/core/utils/playlist_helpers.dart';
import 'package:music_player_with_ads/core/services/gesture_control_manager.dart';
import 'package:music_player_with_ads/features/stats/presentation/stats_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  List<SongModel> _recentSongs = [];
  bool _isLoadingRecent = true;

  @override
  void initState() {
    super.initState();
    _loadRecentSongs();
  }

  Future<void> _loadRecentSongs() async {
    try {
      // Add a small delay for system stability on startup
      await Future.delayed(const Duration(milliseconds: 500));

      // Robust permission check using permission_handler
      final status = await Permission.audio.status;
      if (!status.isGranted) {
        if (mounted) setState(() => _isLoadingRecent = false);
        return;
      }
      
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.DATE_ADDED,
        orderType: OrderType.DESC_OR_GREATER,
        uriType: UriType.EXTERNAL,
      );
      if (mounted) {
        setState(() {
          _recentSongs = songs.take(10).toList();
          _isLoadingRecent = false;
        });
      }
    } catch (e) {
      debugPrint("Recent Songs Query Error: $e");
      if (mounted) setState(() => _isLoadingRecent = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, 
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            floating: true,
            pinned: true,
            backgroundColor: AuraColors.obsidian.withAlpha(200),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              title: Text(
                'Aura Music',
                style: AppTheme.darkTheme.textTheme.displayLarge?.copyWith(fontSize: 28),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AuraColors.neonCyan.withAlpha(13),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: AuraColors.neonCyan),
                onPressed: _loadRecentSongs,
              ),
              IconButton(
                icon: const Icon(Icons.settings_rounded, color: Colors.white38),
                onPressed: () => _showSettingsSheet(context),
              ),
              const SizedBox(width: 8),
            ],
          ),

          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildQuickActions(context),
                const SizedBox(height: 16),
                _buildStatsCard(context),
                const SizedBox(height: 32),
                _SectionHeader(title: "Your Playlists", showSeeAll: false),
                _buildPlaylistNodes(context),
                const SizedBox(height: 32),
                _SectionHeader(title: "Recent Tracks"),
                _buildRecentList(context),
                const SizedBox(height: 180),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _buildActionCard(
              context,
              title: "Favorites",
              subtitle: "Your Favorites",
              icon: Icons.favorite_rounded,
              color: AuraColors.electricMagenta,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const FavoritesScreen()),
                );
              },
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildActionCard(
              context,
              title: "Equalizer",
              subtitle: "Sound Effects",
              icon: Icons.tune_rounded,
              color: AuraColors.neonCyan,
              onTap: () {
                if (AdsManager().isEqualizerUnlocked) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const EqualizerScreen()),
                  );
                } else {
                  AdsManager().showRewardedAd(context, onReward: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const EqualizerScreen()),
                    );
                  });
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: AppTheme.neonDecoration(color: color, blurRadius: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsScreen())),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                AuraColors.deepPurple.withAlpha(40),
                AuraColors.auroraIndigo.withAlpha(60),
              ],
            ),
            border: Border.all(color: AuraColors.deepPurple.withAlpha(80), width: 1),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AuraColors.deepPurple.withAlpha(50),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bar_chart_rounded, color: AuraColors.neonCyan, size: 24),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Listening Stats', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('Your music insights', style: TextStyle(color: Colors.white38, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white24),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Consumer<GestureControlManager>(
          builder: (context, gestureManager, _) => Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AuraColors.obsidian,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: Colors.white.withAlpha(15)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Settings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Shake to Skip', style: TextStyle(fontSize: 16)),
                  subtitle: const Text('Shake your phone to skip to next track', style: TextStyle(color: Colors.white38, fontSize: 12)),
                  value: gestureManager.isEnabled,
                  activeColor: AuraColors.neonCyan,
                  onChanged: (val) => gestureManager.setEnabled(val),
                  secondary: Icon(
                    Icons.vibration_rounded,
                    color: gestureManager.isEnabled ? AuraColors.neonCyan : Colors.white24,
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlaylistNodes(BuildContext context) {
    return Consumer<PlaylistManager>(
      builder: (context, manager, child) {
        final playlists = manager.playlists;
        if (playlists.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text("No Playlists Available", style: TextStyle(color: Colors.white24, fontSize: 12)),
          );
        }

        return SizedBox(
          height: 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: playlists.length,
            itemBuilder: (context, index) {
              final playlist = playlists[index];
              final List<Color> cardColors = [
                AuraColors.neonCyan,
                AuraColors.electricMagenta,
                AuraColors.auroraIndigo,
                AuraColors.deepPurple,
              ];
              final color = cardColors[index % cardColors.length];

              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PlaylistDetailsScreen(
                        playlistId: playlist.id,
                        title: playlist.title,
                      ),
                    ),
                  );
                },
                child: Container(
                  width: 140,
                  margin: const EdgeInsets.only(right: 16, bottom: 8),
                  child: Stack(
                    children: [
                      // 1. Precise Glass Base with Subtle Hub Glow
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              color.withAlpha(30), 
                              Colors.black.withAlpha(40), 
                            ],
                          ),
                          border: Border.all(
                            color: color.withAlpha(70), // Precise, thin neon border
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withAlpha(15),
                              blurRadius: 10,
                              spreadRadius: -1,
                            ),
                          ],
                        ),
                      ),
                      
                      // 2. Depth Icon (Background Layer)
                      Positioned(
                        right: -10,
                        bottom: -10,
                        child: Icon(
                          Icons.api_rounded, // Reverted to brand icon for consistency
                          size: 80,
                          color: color.withAlpha(12),
                        ),
                      ),
                      
                      // 3. Content Layer
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: color.withAlpha(40),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.api_rounded, color: color, size: 20),
                            ),
                            const Spacer(),
                            Text(
                              playlist.title,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: color.withAlpha(30),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                "${playlist.songIds.length} Songs",
                                style: TextStyle(
                                  color: color.withAlpha(200),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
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
      },
    );
  }

  Widget _buildRecentList(BuildContext context) {
    if (_isLoadingRecent) {
      return const Center(child: CircularProgressIndicator(color: AuraColors.neonCyan));
    }

    if (_recentSongs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 24),
        child: Text("No Music Found", style: TextStyle(color: Colors.white24)),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _recentSongs.length,
      itemBuilder: (context, index) {
        final song = _recentSongs[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: AppTheme.glassDecoration(opacity: 0.05),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () async {
                final handler = getIt<AudioHandler>() as MusicHandler;
                final mediaItems = _recentSongs.map((e) => MediaItem(
                  id: e.uri ?? '',
                  album: e.album ?? "Unknown Album",
                  title: e.title,
                  artist: e.artist ?? "Unknown Artist",
                  duration: Duration(milliseconds: e.duration ?? 0),
                  extras: {'id': e.id},
                )).toList();
                await handler.setPlaylist(mediaItems, initialIndex: index);
              },
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: QueryArtworkWidget(
                  id: song.id,
                  type: ArtworkType.AUDIO,
                  nullArtworkWidget: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AuraColors.auroraIndigo,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.music_note_rounded, color: AuraColors.neonCyan),
                  ),
                ),
                title: Text(song.title, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(song.artist ?? "Unknown Artist", style: const TextStyle(color: Colors.white38, fontSize: 12)),
                trailing: IconButton(
                  icon: const Icon(Icons.add_circle_outline_rounded, color: AuraColors.neonCyan, size: 22),
                  onPressed: () => PlaylistHelpers.showAddToPlaylistDialog(context, song),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final bool showSeeAll;
  const _SectionHeader({required this.title, this.showSeeAll = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          if (showSeeAll)
            const Text(
              "See All",
              style: TextStyle(color: AuraColors.neonCyan, fontSize: 12),
            ),
        ],
      ),
    );
  }
}
