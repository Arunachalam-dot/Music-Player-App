import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/playlist_manager.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';

class PlaylistSongPicker extends StatefulWidget {
  final String playlistId;
  final String playlistTitle;

  const PlaylistSongPicker({
    super.key,
    required this.playlistId,
    required this.playlistTitle,
  });

  @override
  State<PlaylistSongPicker> createState() => _PlaylistSongPickerState();
}

class _PlaylistSongPickerState extends State<PlaylistSongPicker> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final TextEditingController _searchController = TextEditingController();
  List<SongModel> _allSongs = [];
  List<SongModel> _filteredSongs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  Future<void> _loadSongs() async {
    final songs = await _audioQuery.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );
    if (mounted) {
      setState(() {
        _allSongs = songs;
        _filteredSongs = songs;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _filteredSongs = _allSongs.where((song) {
        final titleMatch = song.title.toLowerCase().contains(query.toLowerCase());
        final artistMatch = song.artist?.toLowerCase().contains(query.toLowerCase()) ?? false;
        return titleMatch || artistMatch;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add Songs', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(widget.playlistTitle, style: const TextStyle(color: Colors.white38, fontSize: 12)),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Container(
              decoration: AppTheme.glassDecoration(opacity: 0.1, borderRadius: 12),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search songs to add...',
                  hintStyle: const TextStyle(color: Colors.white24),
                  prefixIcon: const Icon(Icons.search_rounded, color: AuraColors.neonCyan),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AuraColors.neonCyan))
          : Consumer<PlaylistManager>(
              builder: (context, manager, child) {
                final playlist = manager.playlists.firstWhere((p) => p.id == widget.playlistId);

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  itemCount: _filteredSongs.length,
                  itemBuilder: (context, index) {
                    final song = _filteredSongs[index];
                    final isInPlaylist = playlist.songIds.contains(song.id.toString());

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
                            child: const Icon(Icons.music_note_rounded, color: AuraColors.neonCyan),
                          ),
                        ),
                        title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(song.artist ?? "Unknown Artist", style: const TextStyle(color: Colors.white38, fontSize: 12)),
                        trailing: Checkbox(
                          value: isInPlaylist,
                          activeColor: AuraColors.neonCyan,
                          checkColor: Colors.black,
                          side: const BorderSide(color: Colors.white24),
                          onChanged: (bool? value) {
                            if (value == true) {
                              manager.addToPlaylist(widget.playlistId, song.id.toString());
                            } else {
                              manager.removeFromPlaylist(widget.playlistId, song.id.toString());
                            }
                          },
                        ),
                        onTap: () {
                          if (isInPlaylist) {
                            manager.removeFromPlaylist(widget.playlistId, song.id.toString());
                          } else {
                            manager.addToPlaylist(widget.playlistId, song.id.toString());
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
