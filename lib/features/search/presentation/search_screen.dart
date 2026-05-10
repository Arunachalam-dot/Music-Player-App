import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_player_with_ads/core/utils/playlist_helpers.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final TextEditingController _searchController = TextEditingController();
  List<SongModel> _allSongs = [];
  List<SongModel> _searchResults = [];
  bool _isSearching = false;
  bool _songsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAllSongs();
  }

  Future<void> _loadAllSongs() async {
    final status = await Permission.audio.status;
    if (!status.isGranted) return;

    final results = await _audioQuery.querySongs(
      sortType: null,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    if (mounted) {
      setState(() {
        _allSongs = results;
        _songsLoaded = true;
      });
    }
  }

  void _onSearchChanged(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _searchResults = _allSongs.where((song) {
        final lowerQuery = query.toLowerCase();
        final titleMatch = song.title.toLowerCase().contains(lowerQuery);
        final artistMatch = song.artist?.toLowerCase().contains(lowerQuery) ?? false;
        return titleMatch || artistMatch;
      }).toList();
      _isSearching = false;
    });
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
                'Search Music',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 24),
              
              // 1. Glass Search Bar
              Container(
                decoration: AppTheme.glassDecoration(opacity: 0.1, borderRadius: 16),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search your library...',
                    hintStyle: const TextStyle(color: Colors.white24),
                    prefixIcon: const Icon(Icons.search_rounded, color: AuraColors.neonCyan),
                    suffixIcon: _searchController.text.isNotEmpty 
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, color: Colors.white38),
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
              
              const SizedBox(height: 32),
              
              if (_searchController.text.isEmpty) ...[
                const Text(
                  'Browse',
                  style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
                ),
                const SizedBox(height: 16),
                Expanded(child: _buildCategoryGrid()),
              ] else if (_isSearching) ...[
                const Expanded(child: Center(child: CircularProgressIndicator(color: AuraColors.neonCyan))),
              ] else if (_searchResults.isEmpty) ...[
                const Expanded(child: Center(child: Text("No songs found", style: TextStyle(color: Colors.white38)))),
              ] else ...[
                Expanded(child: _buildSearchResults()),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryGrid() {
    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 180),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.5,
      ),
      itemCount: browseCategories.length,
      itemBuilder: (context, index) {
        final cat = browseCategories[index];
        final color = cat['color'] as Color;
        final icon = cat['icon'] as IconData;
        return GestureDetector(
          onTap: () {
             _searchController.text = cat['name'] as String;
             _onSearchChanged(_searchController.text);
          },
          child: Container(
            decoration: AppTheme.neonDecoration(
              color: color,
              blurRadius: 10,
              borderRadius: 16,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          color.withAlpha(180),
                          color.withAlpha(20),
                          AuraColors.obsidian,
                        ],
                        stops: const [0.0, 0.3, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: Text(
                    cat['name'] as String,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Positioned(
                  top: -10,
                  right: -10,
                  child: Icon(
                    icon,
                    size: 70,
                    color: Colors.white.withAlpha(15),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Icon(icon, size: 20, color: color.withAlpha(100)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchResults() {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 180),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final song = _searchResults[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: AppTheme.glassDecoration(opacity: 0.05),
          child: ListTile(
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
                child: const Icon(Icons.waves_rounded, color: AuraColors.neonCyan, size: 20),
              ),
            ),
            title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(song.artist ?? "Unknown Entity", style: const TextStyle(color: Colors.white38, fontSize: 12)),
            onTap: () async {
              final handler = getIt<AudioHandler>() as MusicHandler;
              final mediaItem = MediaItem(
                id: song.uri ?? '',
                album: song.album ?? "Unknown Node",
                title: song.title,
                artist: song.artist ?? "Unknown Entity",
                duration: Duration(milliseconds: song.duration ?? 0),
                extras: {'id': song.id},
              );
              await handler.setPlaylist([mediaItem]);
            },
            trailing: IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded, color: AuraColors.neonCyan, size: 22),
              onPressed: () => PlaylistHelpers.showAddToPlaylistDialog(context, song),
            ),
          ),
        );
      },
    );
  }
}

final List<Map<String, dynamic>> browseCategories = [
  {'name': 'Cyberpunk', 'color': AuraColors.neonCyan, 'icon': Icons.bolt_rounded},
  {'name': 'Deep Void', 'color': AuraColors.deepPurple, 'icon': Icons.adjust_rounded},
  {'name': 'Neon Soul', 'color': AuraColors.electricMagenta, 'icon': Icons.favorite_rounded},
  {'name': 'Pulse', 'color': Colors.amber, 'icon': Icons.graphic_eq_rounded},
  {'name': 'Zen Glass', 'color': Colors.tealAccent, 'icon': Icons.blur_on_rounded},
  {'name': 'Ethereal', 'color': Colors.blueAccent, 'icon': Icons.auto_awesome_rounded},
  {'name': 'Distortion', 'color': Colors.redAccent, 'icon': Icons.waves_rounded},
  {'name': 'Binary', 'color': Colors.greenAccent, 'icon': Icons.code_rounded},
];
