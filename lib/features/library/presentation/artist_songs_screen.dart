import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/core/utils/playlist_helpers.dart';

class ArtistSongsScreen extends StatelessWidget {
  final String artistName;
  final OnAudioQuery _audioQuery = OnAudioQuery();

  ArtistSongsScreen({super.key, required this.artistName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(artistName, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: FutureBuilder<List<SongModel>>(
        future: _audioQuery.querySongs(
          sortType: SongSortType.TITLE,
          orderType: OrderType.ASC_OR_SMALLER,
          uriType: UriType.EXTERNAL,
          ignoreCase: true,
        ),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AuraColors.neonCyan));
          
          final artistSongs = snapshot.data!.where((song) {
            // Use the same extraction logic for consistency
            final mainArtist = (song.artist ?? "Unknown Artist")
                .split(RegExp(r'[,&/]|ft\.|feat\.'))
                .first.trim();
            return mainArtist == artistName;
          }).toList();

          if (artistSongs.isEmpty) {
            return const Center(child: Text("No songs found for this artist", style: TextStyle(color: Colors.white24)));
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
            itemCount: artistSongs.length,
            itemBuilder: (context, index) {
              final song = artistSongs[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: AppTheme.glassDecoration(opacity: 0.05),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final mediaItems = artistSongs.map((e) => MediaItem(
                        id: e.uri ?? '',
                        album: e.album ?? "Unknown Album",
                        title: e.title,
                        artist: e.artist ?? "Unknown Artist",
                        duration: Duration(milliseconds: e.duration ?? 0),
                        extras: {'id': e.id},
                      )).toList();
                      
                      final handler = getIt<AudioHandler>() as MusicHandler;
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
                      title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(song.album ?? "Unknown Album", style: const TextStyle(color: Colors.white38, fontSize: 12)),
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
        },
      ),
    );
  }
}
