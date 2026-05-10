import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';

class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final handler = getIt<AudioHandler>() as MusicHandler;

    return Scaffold(
      backgroundColor: AuraColors.obsidian,
      appBar: AppBar(
        title: const Text('Queue', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AuraColors.obsidian,
        elevation: 0,
      ),
      body: StreamBuilder<List<MediaItem>>(
        stream: handler.queue,
        builder: (context, queueSnapshot) {
          final queue = queueSnapshot.data ?? [];
          if (queue.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.queue_music_rounded, size: 64, color: Colors.white.withAlpha(25)),
                  const SizedBox(height: 16),
                  const Text('Queue is empty', style: TextStyle(color: Colors.white24)),
                ],
              ),
            );
          }

          return StreamBuilder<PlaybackState>(
            stream: handler.playbackState,
            builder: (context, stateSnapshot) {
              final currentIndex = stateSnapshot.data?.queueIndex ?? -1;

              return ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 180),
                physics: const BouncingScrollPhysics(),
                itemCount: queue.length,
                onReorder: (oldIndex, newIndex) {
                  if (newIndex > oldIndex) newIndex--;
                  handler.moveQueueItem(oldIndex, newIndex);
                },
                proxyDecorator: (child, index, animation) {
                  return AnimatedBuilder(
                    animation: animation,
                    builder: (context, _) => Material(
                      color: Colors.transparent,
                      elevation: 0,
                      child: child,
                    ),
                  );
                },
                itemBuilder: (context, index) {
                  final item = queue[index];
                  final isPlaying = index == currentIndex;

                  return Dismissible(
                    key: ValueKey('queue_${item.id}_$index'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withAlpha(40),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.delete_rounded, color: Colors.redAccent),
                    ),
                    onDismissed: (_) {
                      handler.removeQueueItemAt(index);
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isPlaying
                                  ? AuraColors.neonCyan.withAlpha(15)
                                  : Colors.white.withAlpha(6),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isPlaying
                                    ? AuraColors.neonCyan.withAlpha(80)
                                    : Colors.white.withAlpha(10),
                                width: isPlaying ? 1.5 : 0.5,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                              leading: isPlaying
                                  ? Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AuraColors.neonCyan.withAlpha(25),
                                      ),
                                      child: const Icon(Icons.equalizer_rounded, color: AuraColors.neonCyan, size: 22),
                                    )
                                  : Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AuraColors.auroraIndigo.withAlpha(100),
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${index + 1}',
                                          style: const TextStyle(color: Colors.white38, fontSize: 13, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ),
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: isPlaying ? AuraColors.neonCyan : Colors.white,
                                ),
                              ),
                              subtitle: Text(
                                item.artist ?? 'Unknown',
                                style: TextStyle(
                                  color: isPlaying ? AuraColors.neonCyan.withAlpha(120) : Colors.white38,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(Icons.drag_handle_rounded, color: Colors.white24, size: 20),
                                ),
                              ),
                              onTap: () => handler.skipToQueueItem(index),
                            ),
                          ),
                        ),
                      ),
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
