import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_player_with_ads/core/services/jiosaavn_service.dart';

Future<AudioHandler> initAudioService() async {
  return await AudioService.init(
    builder: () => MusicHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.music_player_with_ads.channel.audio',
      androidNotificationChannelName: 'Music Player',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );
}

class MusicHandler extends BaseAudioHandler with SeekHandler {
  final _equalizer = AndroidEqualizer();
  late final AudioPlayer _player;

  // Autoplay state
  bool autoplayEnabled = true;
  bool _isFetchingMore = false;
  final Set<String> _playedIds = {};

  MusicHandler() {
    _player = AudioPlayer(
      audioPipeline: AudioPipeline(
        androidAudioEffects: [
          _equalizer,
        ],
      ),
    );
    _equalizer.setEnabled(true);
    _init();
  }

  AndroidEqualizer get equalizer => _equalizer;

  Future<void> _init() async {
    // Propagate playback state to AudioService
    _player.playbackEventStream.listen((PlaybackEvent event) => _updatePlaybackState());
    _player.shuffleModeEnabledStream.listen((_) => _updatePlaybackState());
    _player.loopModeStream.listen((_) => _updatePlaybackState());

    // Propagate current media item to AudioService & track played IDs
    _player.currentIndexStream.listen((index) {
      if (index != null && queue.value.isNotEmpty) {
        final currentQueue = queue.value;
        if (index < currentQueue.length) {
          mediaItem.add(currentQueue[index]);
          final id = currentQueue[index].extras?['jiosaavn_id'] as String?;
          if (id != null && id.isNotEmpty) {
            _playedIds.add(id);
          }
        }
      }
    });

    // Propagate processing state for queue auto-advance/completion
    _player.processingStateStream.listen((state) {
      _updatePlaybackState();
      if (state == ProcessingState.completed) {
        _handleQueueEnd();
      }
    });
  }

  void _updatePlaybackState() {
    final playing = _player.playing;
    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 3],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState] ?? AudioProcessingState.idle,
      playing: playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: _player.currentIndex,
      shuffleMode: (_player.shuffleModeEnabled) 
        ? AudioServiceShuffleMode.all 
        : AudioServiceShuffleMode.none,
      repeatMode: const {
        LoopMode.off: AudioServiceRepeatMode.none,
        LoopMode.one: AudioServiceRepeatMode.one,
        LoopMode.all: AudioServiceRepeatMode.all,
      }[_player.loopMode]!,
    ));
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> skipToNext() async {
    final currentIndex = _player.currentIndex ?? 0;
    final queueLength = queue.value.length;
    if (currentIndex >= queueLength - 1 && autoplayEnabled && _player.loopMode == LoopMode.off) {
      await _fetchAndAppendSuggestions();
    } else {
      await _player.seekToNext();
    }
  }

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index >= 0 && index < queue.value.length) {
      await _player.seek(Duration.zero, index: index);
    }
  }

  @override
  Future<void> addQueueItems(List<MediaItem> mediaItems) async {
    final currentQueue = queue.value;
    final updatedQueue = [...currentQueue, ...mediaItems];
    queue.add(updatedQueue);

    final audioSources = mediaItems.map((item) {
      return AudioSource.uri(
        Uri.parse(item.id),
        tag: item,
      );
    }).toList();

    if (_player.audioSource is ConcatenatingAudioSource) {
      final source = _player.audioSource as ConcatenatingAudioSource;
      await source.addAll(audioSources);
    } else {
      await setPlaylist(updatedQueue);
    }
  }
  
  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    switch (repeatMode) {
      case AudioServiceRepeatMode.none:
        await _player.setLoopMode(LoopMode.off);
        break;
      case AudioServiceRepeatMode.one:
        await _player.setLoopMode(LoopMode.one);
        break;
      case AudioServiceRepeatMode.all:
      case AudioServiceRepeatMode.group:
        await _player.setLoopMode(LoopMode.all);
        break;
    }
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    if (shuffleMode == AudioServiceShuffleMode.none) {
      await _player.setShuffleModeEnabled(false);
    } else {
      await _player.setShuffleModeEnabled(true);
    }
  }

  @override
  Future<void> click([MediaButton button = MediaButton.next]) async {
    // Standard skip logic
    super.click(button);
  }

  @override
  Future<void> seekForward(bool begin) async {
    if (begin) {
      final newPos = _player.position + const Duration(seconds: 10);
      await _player.seek(newPos);
    }
  }

  @override
  Future<void> seekBackward(bool begin) async {
    if (begin) {
      final newPos = _player.position - const Duration(seconds: 10);
      await _player.seek(newPos);
    }
  }

  // --- Volume & Speed Controls ---
  Future<void> setVolume(double volume) => _player.setVolume(volume.clamp(0.0, 1.0));

  Future<void> setPlaybackSpeed(double speed) => _player.setSpeed(speed);

  Stream<double> get speedStream => _player.speedStream;

  // --- Queue Manipulation ---
  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    final currentQueue = queue.value;
    if (oldIndex < 0 || oldIndex >= currentQueue.length ||
        newIndex < 0 || newIndex >= currentQueue.length) return;

    final item = currentQueue.removeAt(oldIndex);
    currentQueue.insert(newIndex, item);
    queue.add(currentQueue);

    if (_player.audioSource is ConcatenatingAudioSource) {
      final source = _player.audioSource as ConcatenatingAudioSource;
      await source.move(oldIndex, newIndex);
    }
  }

  @override
  Future<void> removeQueueItemAt(int index) async {
    final currentQueue = queue.value;
    if (index < 0 || index >= currentQueue.length) return;

    currentQueue.removeAt(index);
    queue.add(currentQueue);

    if (_player.audioSource is ConcatenatingAudioSource) {
      final source = _player.audioSource as ConcatenatingAudioSource;
      await source.removeAt(index);
    }
  }

  Future<void> insertAfterCurrent(MediaItem item) async {
    final currentIndex = _player.currentIndex ?? 0;
    final insertIndex = currentIndex + 1;

    final currentQueue = queue.value;
    currentQueue.insert(insertIndex, item);
    queue.add(currentQueue);

    if (_player.audioSource is ConcatenatingAudioSource) {
      final source = _player.audioSource as ConcatenatingAudioSource;
      await source.insert(insertIndex, AudioSource.uri(Uri.parse(item.id), tag: item));
    }
  }

  // Custom method to replace the entire queue and play a specific index
  Future<void> setPlaylist(List<MediaItem> mediaItems, {int initialIndex = 0}) async {
    // Reset autoplay tracking for new playlist
    _playedIds.clear();
    for (final item in mediaItems) {
      final id = item.extras?['jiosaavn_id'] as String?;
      if (id != null && id.isNotEmpty) {
        _playedIds.add(id);
      }
    }

    queue.add(mediaItems);

    final audioSource = ConcatenatingAudioSource(
      useLazyPreparation: true,
      children: mediaItems.map((item) {
        return AudioSource.uri(
          Uri.parse(item.id),
          tag: item,
        );
      }).toList(),
    );
    
    await _player.setAudioSource(audioSource, initialIndex: initialIndex);
    play();
  }

  // --- Autoplay / Dynamic Queue ---

  void _handleQueueEnd() {
    if (autoplayEnabled && _player.loopMode == LoopMode.off) {
      _fetchAndAppendSuggestions();
    } else {
      // Default behavior: stop and reset to start
      stop();
      _player.seek(Duration.zero, index: 0);
    }
  }

  Future<void> _fetchAndAppendSuggestions() async {
    if (_isFetchingMore) return;
    _isFetchingMore = true;

    try {
      final currentQueue = queue.value;
      if (currentQueue.isEmpty) return;

      // Collect candidate seed IDs — try last song first, then others from queue
      final candidates = currentQueue.reversed
          .map((item) => item.extras?['jiosaavn_id'] as String?)
          .where((id) => id != null && id.isNotEmpty)
          .cast<String>()
          .take(5)
          .toList();

      if (candidates.isEmpty) {
        await stop();
        return;
      }

      for (final songId in candidates) {
        final suggestions = await JioSaavnService().getSongSuggestions(songId);

        // Filter out already played/queued songs
        final newSongs = suggestions
            .where((s) => !_playedIds.contains(s.id))
            .take(10)
            .toList();

        if (newSongs.isNotEmpty) {
          final newItems = newSongs.map((s) => s.toMediaItem()).toList();
          final nextIndex = queue.value.length;
          await addQueueItems(newItems);
          await _player.seek(Duration.zero, index: nextIndex);
          await play();
          return;
        }
      }

      // No suggestions found from any seed song
      await stop();
    } catch (e) {
      debugPrint('Autoplay fetch error: $e');
      await stop();
    } finally {
      _isFetchingMore = false;
    }
  }
}
