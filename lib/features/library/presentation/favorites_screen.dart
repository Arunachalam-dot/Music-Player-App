import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:audio_service/audio_service.dart';
import 'package:provider/provider.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/playlist_manager.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final audioQuery = OnAudioQuery();
    
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Favorites', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Consumer<PlaylistManager>(
        builder: (context, manager, child) {
          if (manager.favoriteIds.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border_rounded, size: 64, color: Colors.white10),
                  SizedBox(height: 16),
                  Text("No songs added to favorites yet.", 
                    style: TextStyle(color: Colors.white24, fontSize: 14)),
                ],
              ),
            );
          }

          return FutureBuilder<List<SongModel>>(
            future: audioQuery.querySongs(
              sortType: null,
              orderType: OrderType.ASC_OR_SMALLER,
              uriType: UriType.EXTERNAL,
              ignoreCase: true,
            ),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AuraColors.neonCyan));
              
              // Filter songs that are in favorites by comparing stable IDs
              final favSongs = snapshot.data!.where((s) => manager.favoriteIds.contains(s.id.toString())).toList();

              if (favSongs.isEmpty && manager.favoriteIds.isNotEmpty) {
                 return const Center(child: Text("Syncing your frequencies...", style: TextStyle(color: Colors.white24)));
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                itemCount: favSongs.length,
                itemBuilder: (context, index) {
                  final song = favSongs[index];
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
                      subtitle: Text(song.artist ?? "Unknown Entity", style: const TextStyle(color: Colors.white38, fontSize: 12)),
                      trailing: IconButton(
                        icon: const Icon(Icons.favorite_rounded, color: AuraColors.electricMagenta, size: 20),
                        onPressed: () => manager.toggleFavorite(song.id.toString()),
                      ),
                      onTap: () async {
                        final items = favSongs.map((e) => MediaItem(
                          id: e.uri ?? '',
                          album: e.album ?? "Unknown Node",
                          title: e.title,
                          artist: e.artist ?? "Unknown Entity",
                          duration: Duration(milliseconds: e.duration ?? 0),
                          extras: {'id': e.id},
                        )).toList();
                        
                        final handler = getIt<AudioHandler>() as MusicHandler;
                        await handler.setPlaylist(items, initialIndex: index);
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
