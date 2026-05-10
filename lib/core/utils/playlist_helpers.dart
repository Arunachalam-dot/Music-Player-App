import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/playlist_manager.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/models/jiosaavn_models.dart';

class PlaylistHelpers {
  static void showAddToPlaylistDialog(BuildContext context, SongModel song) {
    final playlistManager = getIt<PlaylistManager>();
    final mediaItem = MediaItem(
      id: song.uri ?? '',
      album: song.album ?? "Unknown Playlist",
      title: song.title,
      artist: song.artist ?? "Unknown Entity",
      duration: Duration(milliseconds: song.duration ?? 0),
      extras: {'id': song.id},
    );

    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        alignment: Alignment.bottomCenter,
        insetPadding: const EdgeInsets.only(bottom: 110, left: 24, right: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AuraColors.neonCyan.withAlpha(80), width: 1.5),
            boxShadow: [
              BoxShadow(color: AuraColors.neonCyan.withAlpha(30), blurRadius: 20, spreadRadius: -5),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Add to Playlist', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white24, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: playlistManager,
                builder: (context, _) {
                  if (playlistManager.playlists.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.glassDecoration(opacity: 0.05, borderRadius: 16),
                      child: const Text('No playlists initialized.', style: TextStyle(color: Colors.white38, fontSize: 13)),
                    );
                  }
                  return Container(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: playlistManager.playlists.length,
                      itemBuilder: (context, index) {
                        final playlist = playlistManager.playlists[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: AppTheme.glassDecoration(opacity: 0.03, borderRadius: 12),
                          child: ListTile(
                            title: Text(playlist.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            leading: const Icon(Icons.api_rounded, color: AuraColors.neonCyan, size: 20),
                            onTap: () {
                              playlistManager.addToPlaylist(playlist.id, song.id.toString());
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AuraColors.auroraIndigo,
                                  content: Text('Song added to ${playlist.title}', style: const TextStyle(color: AuraColors.neonCyan)),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  showCreatePlaylistDialog(context, mediaItem);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AuraColors.neonCyan, AuraColors.auroraIndigo]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 10),
                      Text('Create New Playlist', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void showCreatePlaylistDialog(BuildContext context, MediaItem? song) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        alignment: Alignment.bottomCenter,
        insetPadding: const EdgeInsets.only(bottom: 110, left: 24, right: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AuraColors.neonCyan.withAlpha(80), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Create Playlist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 20),
              TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Playlist Name',
                  hintStyle: const TextStyle(color: Colors.white24),
                  filled: true,
                  fillColor: Colors.white.withAlpha(13),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AuraColors.neonCyan)),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AuraColors.neonCyan,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        if (controller.text.isNotEmpty) {
                          final manager = getIt<PlaylistManager>();
                          manager.createPlaylist(controller.text);
                          if (song != null) {
                            final newPlaylist = manager.playlists.last;
                            manager.addToPlaylist(newPlaylist.id, song.extras?['id']?.toString() ?? song.id);
                          }
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Create', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void showAddToOnlinePlaylistDialog(BuildContext context, JioSong song) {
    final playlistManager = getIt<PlaylistManager>();

    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        alignment: Alignment.bottomCenter,
        insetPadding: const EdgeInsets.only(bottom: 110, left: 24, right: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AuraColors.electricMagenta.withAlpha(80), width: 1.5),
            boxShadow: [
              BoxShadow(color: AuraColors.electricMagenta.withAlpha(30), blurRadius: 20, spreadRadius: -5),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Add to Online Playlist', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white24, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: playlistManager,
                builder: (context, _) {
                  if (playlistManager.onlinePlaylists.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.glassDecoration(opacity: 0.05, borderRadius: 16),
                      child: const Text('No online playlists yet.', style: TextStyle(color: Colors.white38, fontSize: 13)),
                    );
                  }
                  return Container(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: playlistManager.onlinePlaylists.length,
                      itemBuilder: (context, index) {
                        final playlist = playlistManager.onlinePlaylists[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: AppTheme.glassDecoration(opacity: 0.03, borderRadius: 12),
                          child: ListTile(
                            title: Text(playlist.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Text('${playlist.songs.length} songs', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                            leading: const Icon(Icons.queue_music_rounded, color: AuraColors.electricMagenta, size: 20),
                            onTap: () {
                              playlistManager.addToOnlinePlaylist(playlist.id, song);
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AuraColors.auroraIndigo,
                                  content: Text('Added to ${playlist.title}', style: const TextStyle(color: AuraColors.electricMagenta)),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  showCreateOnlinePlaylistDialog(context, song);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AuraColors.electricMagenta, AuraColors.deepPurple]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 10),
                      Text('Create New Playlist', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void showCreateOnlinePlaylistDialog(BuildContext context, JioSong? song) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        alignment: Alignment.bottomCenter,
        insetPadding: const EdgeInsets.only(bottom: 110, left: 24, right: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AuraColors.electricMagenta.withAlpha(80), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Create Online Playlist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 20),
              TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Playlist Name',
                  hintStyle: const TextStyle(color: Colors.white24),
                  filled: true,
                  fillColor: Colors.white.withAlpha(13),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AuraColors.electricMagenta)),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AuraColors.electricMagenta,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        if (controller.text.isNotEmpty) {
                          final manager = getIt<PlaylistManager>();
                          manager.createOnlinePlaylist(controller.text);
                          if (song != null) {
                            final newPlaylist = manager.onlinePlaylists.last;
                            manager.addToOnlinePlaylist(newPlaylist.id, song);
                          }
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Create', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
