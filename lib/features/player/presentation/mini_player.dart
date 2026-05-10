import 'dart:ui';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/services/sleep_timer_manager.dart';
import 'full_player.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final audioHandler = getIt<AudioHandler>();

    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final mediaItem = snapshot.data;
        if (mediaItem == null) return const SizedBox.shrink();

        return Dismissible(
          key: const Key('mini_player_pill'),
          direction: DismissDirection.down,
          onDismissed: (_) => audioHandler.stop(),
          child: GestureDetector(
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                useRootNavigator: true,
                builder: (context) => const FullPlayerScreen(),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  height: 64,
                  decoration: AppTheme.glassDecoration(
                    opacity: 0.1,
                    borderRadius: 20,
                  ),
                  child: Stack(
                    children: [
                      // Progress Underline
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: _MiniProgressLine(audioHandler: audioHandler),
                      ),
                      
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(
                          children: [
                            // Glowing Artist Avatar
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AuraColors.auroraIndigo,
                                border: Border.all(color: AuraColors.neonCyan.withAlpha(77)),
                              ),
                              child: const Icon(Icons.music_note_rounded, size: 20, color: AuraColors.neonCyan),
                            ),
                            const SizedBox(width: 12),
                            // Title & Artist
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mediaItem.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    mediaItem.artist ?? 'Aura Node',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            // Sleep timer badge
                            Consumer<SleepTimerManager>(
                              builder: (context, sleepManager, _) {
                                if (!sleepManager.isActive) return const SizedBox.shrink();
                                return Container(
                                  margin: const EdgeInsets.only(right: 4),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AuraColors.electricMagenta.withAlpha(30),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AuraColors.electricMagenta.withAlpha(80), width: 0.5),
                                  ),
                                  child: Text(
                                    sleepManager.remainingFormatted,
                                    style: const TextStyle(
                                      color: AuraColors.electricMagenta,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                );
                              },
                            ),
                            // Compact Controls
                            StreamBuilder<PlaybackState>(
                              stream: audioHandler.playbackState,
                              builder: (context, snapshot) {
                                final playing = snapshot.data?.playing ?? false;
                                return IconButton(
                                  icon: Icon(
                                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                    color: AuraColors.neonCyan,
                                  ),
                                  onPressed: () => playing ? audioHandler.pause() : audioHandler.play(),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class MiniPlayerScaffold extends StatelessWidget {
  final Widget body;
  const MiniPlayerScaffold({super.key, required this.body});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        body,
        const Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: MiniPlayer(),
        ),
      ],
    );
  }
}

class _MiniProgressLine extends StatelessWidget {
  final AudioHandler audioHandler;
  const _MiniProgressLine({required this.audioHandler});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: AudioService.position,
      builder: (context, snapshot) {
        final position = snapshot.data ?? Duration.zero;
        final duration = audioHandler.mediaItem.value?.duration ?? const Duration(seconds: 1);
        final progress = position.inMilliseconds / duration.inMilliseconds;
        
        return FractionallySizedBox(
          alignment: Alignment.bottomLeft,
          widthFactor: progress.clamp(0.0, 1.0),
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              color: AuraColors.neonCyan,
              boxShadow: [
                BoxShadow(color: AuraColors.neonCyan.withAlpha(128), blurRadius: 4), // 128 is ~0.5 * 255
              ],
            ),
          ),
        );
      },
    );
  }
}
