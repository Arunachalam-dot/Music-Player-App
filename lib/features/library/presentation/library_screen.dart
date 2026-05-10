import 'package:flutter/material.dart';
import 'package:music_player_with_ads/features/library/presentation/artist_songs_screen.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/core/services/playlist_manager.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:music_player_with_ads/features/library/presentation/playlist_details_screen.dart';
import 'package:music_player_with_ads/core/utils/playlist_helpers.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final AudioHandler _audioHandler = getIt<AudioHandler>();
  bool _hasPermission = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    // Use permission_handler for a more robust check before interacting with on_audio_query
    final status = await Permission.audio.status;
    
    if (status.isGranted) {
      _hasPermission = true;
    } else {
      _hasPermission = false;
    }
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _requestPermission() async {
    final status = await Permission.audio.request();
    if (status.isGranted) {
      setState(() {
        _hasPermission = true;
      });
    } else if (status.isPermanentlyDenied) {
      openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AuraColors.neonCyan));
    }

    if (!_hasPermission) {
      return _buildPermissionRequestUI();
    }

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text('Your Library', style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 28)),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: EdgeInsets.zero,
            labelPadding: const EdgeInsets.symmetric(horizontal: 16),
            indicatorColor: AuraColors.neonCyan,
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
            tabs: const [
              Tab(text: 'Songs'),
              Tab(text: 'Playlists'),
              Tab(text: 'Folders'),
              Tab(text: 'Artists'),
              Tab(text: 'Albums'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildSongsList(),
            _buildPlaylistsTab(),
            _buildFoldersList(),
            _buildArtistsList(),
            const Center(child: Text('Albums coming soon', style: TextStyle(color: Colors.white24))),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionRequestUI() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 60, color: AuraColors.electricMagenta),
            const SizedBox(height: 24),
            Text(
              "Access Required",
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              "Aura needs access to your local music to build your song library.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _requestPermission,
              style: ElevatedButton.styleFrom(
                backgroundColor: AuraColors.neonCyan.withAlpha(50),
                foregroundColor: AuraColors.neonCyan,
                side: const BorderSide(color: AuraColors.neonCyan),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text("Grant Access"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoldersList() {
    return FutureBuilder<List<String>>(
      future: _audioQuery.queryAllPath(),
      builder: (context, item) {
        if (!item.hasData) return const Center(child: CircularProgressIndicator());
        if (item.data!.isEmpty) return const Center(child: Text("No Music Folders Found"));

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 180),
          itemCount: item.data!.length,
          itemBuilder: (context, index) {
            final path = item.data![index];
            final folderName = path.split('/').lastWhere((e) => e.isNotEmpty, orElse: () => path);
            
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: AppTheme.glassDecoration(opacity: 0.05),
              child: ListTile(
                leading: const Icon(Icons.folder_open_rounded, color: AuraColors.neonCyan),
                title: Text(folderName, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(path, style: const TextStyle(fontSize: 10, color: Colors.white38), maxLines: 1),
                onTap: () {
                   ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Scanning songs from $folderName')),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSongsList() {
    return FutureBuilder<List<SongModel>>(
      future: _audioQuery.querySongs(
        sortType: SongSortType.DATE_ADDED,
        orderType: OrderType.DESC_OR_GREATER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      ),
      builder: (context, item) {
        if (item.hasError) return Center(child: Text(item.error.toString()));
        if (!item.hasData) return const Center(child: CircularProgressIndicator());
        if (item.data!.isEmpty) return const Center(child: Text("No Music Detected"));

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 180),
          itemCount: item.data!.length,
          itemBuilder: (context, index) {
            SongModel song = item.data![index];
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
                title: Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  song.artist ?? "Unknown Entity",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
                onTap: () async {
                  final mediaItems = item.data!.map((e) => MediaItem(
                    id: e.uri ?? '',
                    album: e.album ?? "Unknown Playlist",
                    title: e.title,
                    artist: e.artist ?? "Unknown Entity",
                    duration: Duration(milliseconds: e.duration ?? 0),
                    extras: {'id': e.id},
                  )).toList();
                  
                  try {
                    final handler = _audioHandler as MusicHandler;
                    await handler.setPlaylist(mediaItems, initialIndex: index);
                  } catch (e) {
                     debugPrint("Sync Error: $e");
                  }
                },
                trailing: IconButton(
                  icon: const Icon(Icons.add_circle_outline_rounded, color: AuraColors.neonCyan, size: 22),
                  onPressed: () => PlaylistHelpers.showAddToPlaylistDialog(context, song),
                ),
                onLongPress: () => PlaylistHelpers.showAddToPlaylistDialog(context, song),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPlaylistsTab() {
    return Consumer<PlaylistManager>(
      builder: (context, manager, child) {
        if (manager.playlists.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.api_rounded, size: 64, color: Colors.white10),
                const SizedBox(height: 16),
                const Text("No playlists yet.", style: TextStyle(color: Colors.white24)),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => PlaylistHelpers.showCreatePlaylistDialog(context, null),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text("Create First Playlist"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AuraColors.neonCyan.withAlpha(30),
                    foregroundColor: AuraColors.neonCyan,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: InkWell(
                onTap: () => PlaylistHelpers.showCreatePlaylistDialog(context, null),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.glassDecoration(opacity: 0.1),
                  child: const Row(
                    children: [
                      Icon(Icons.add_circle_outline_rounded, color: AuraColors.neonCyan),
                      SizedBox(width: 16),
                      Text("Create New Playlist", style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 180),
                itemCount: manager.playlists.length,
                itemBuilder: (context, index) {
                  final playlist = manager.playlists[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: AppTheme.glassDecoration(opacity: 0.05),
                    child: ListTile(
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AuraColors.neonCyan.withAlpha(20),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.api_rounded, color: AuraColors.neonCyan, size: 24),
                      ),
                      title: Text(playlist.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("${playlist.songIds.length} tracks", style: const TextStyle(color: Colors.white38, fontSize: 12)),
                      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white24),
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
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  String _extractPrimaryArtist(String? artist) {
    if (artist == null || artist.isEmpty) return "Unknown Artist";
    // Split by common delimiters and take the first one
    final mainArtist = artist.split(RegExp(r'[,&/]|ft\.|feat\.')).first.trim();
    return mainArtist.isEmpty ? "Unknown Artist" : mainArtist;
  }

  Widget _buildArtistsList() {
    return FutureBuilder<List<SongModel>>(
      future: _audioQuery.querySongs(
        sortType: SongSortType.ARTIST,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AuraColors.neonCyan));
        if (snapshot.data!.isEmpty) return const Center(child: Text("No Artists Found", style: TextStyle(color: Colors.white24)));

        // Group songs by primary artist
        final Map<String, List<SongModel>> artistGroups = {};
        for (var song in snapshot.data!) {
          final artistName = _extractPrimaryArtist(song.artist);
          if (!artistGroups.containsKey(artistName)) {
            artistGroups[artistName] = [];
          }
          artistGroups[artistName]!.add(song);
        }

        final sortedArtists = artistGroups.keys.toList()..sort();

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 180),
          itemCount: sortedArtists.length,
          itemBuilder: (context, index) {
            final artistName = sortedArtists[index];
            final songs = artistGroups[artistName]!;
            
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: AppTheme.glassDecoration(opacity: 0.05),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ArtistSongsScreen(artistName: artistName),
                      ),
                    );
                  },
                  child: ListTile(
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AuraColors.neonCyan.withAlpha(20),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person_rounded, color: AuraColors.neonCyan),
                    ),
                    title: Text(artistName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("${songs.length} Tracks", style: const TextStyle(color: Colors.white38, fontSize: 12)),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
