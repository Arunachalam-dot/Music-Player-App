import 'dart:ui';
import 'dart:math' as math;
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:music_player_with_ads/features/ads/data/ads_manager.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/services/playlist_manager.dart';
import 'package:music_player_with_ads/core/services/listening_stats_manager.dart';
import 'package:music_player_with_ads/core/services/jiosaavn_service.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'equalizer_screen.dart';
import 'queue_screen.dart';
import 'package:music_player_with_ads/core/services/sleep_timer_manager.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/core/services/download_manager.dart';
import 'package:music_player_with_ads/core/models/jiosaavn_models.dart';

class FullPlayerScreen extends StatefulWidget {
  const FullPlayerScreen({super.key});

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen> with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _pulseController;
  late AnimationController _driftController;
  late AnimationController _flipController;
  late AnimationController _visualizerController;

  bool _isFlipped = false;
  bool _hasFlippedThisSong = false;
  int _flipCount = 0;
  int _maxFlipsForSong = 1;
  List<int> _flipTriggerSeconds = [];
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    // Enable Wakelock to keep screen on while player is active
    WakelockPlus.enable();

    _rotationController = AnimationController(vsync: this, duration: const Duration(seconds: 15))..repeat();
    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat(reverse: true);
    _driftController = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat(reverse: true);
    _flipController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _visualizerController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300))..repeat();

    // Monitor playback position for dynamic Neural Flips
    AudioService.position.listen((pos) {
      _checkForFlip(pos);
    });

    // Reset flip state and calculate triggers when song changes
    getIt<AudioHandler>().mediaItem.listen((item) {
      if (_isFlipped) _revertFlip();
      _flipCount = 0;
      _hasFlippedThisSong = false;
      _calculateFlipTriggers(item?.duration);
    });

    _loadBanner();
  }

  void _calculateFlipTriggers(Duration? duration) {
    if (duration == null || duration.inSeconds < 60) {
      _maxFlipsForSong = 0;
      _flipTriggerSeconds = [];
      return;
    }
    
    final durationMinutes = duration.inMinutes;
    _maxFlipsForSong = durationMinutes.clamp(1, 4); // 1 flip per minute, max 4
    
    // Distribute flips evenly across the song
    _flipTriggerSeconds = [];
    final interval = duration.inSeconds ~/ (_maxFlipsForSong + 1);
    for (int i = 1; i <= _maxFlipsForSong; i++) {
      _flipTriggerSeconds.add(interval * i);
    }
    debugPrint("Flip triggers for ${duration.inSeconds}s song: $_flipTriggerSeconds");
  }

  void _checkForFlip(Duration pos) {
    if (_flipCount >= _maxFlipsForSong || _isFlipped) return;
    
    for (int i = _flipCount; i < _flipTriggerSeconds.length; i++) {
      if (pos.inSeconds >= _flipTriggerSeconds[i]) {
        _triggerNeuralFlip();
        _flipCount++;
        break;
      }
    }
  }

  void _loadBanner() {
    _bannerAd = BannerAd(
      adUnitId: AdsManager.bannerId,
      size: AdSize.mediumRectangle,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _isBannerLoaded = true),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          debugPrint('BannerAd failed to load: $error');
        },
      ),
    )..load();
  }

  void _triggerNeuralFlip() {
    if (!mounted) return;
    setState(() => _isFlipped = true);
    _hasFlippedThisSong = true;
    _flipController.forward();
    
    // Auto-revert after 15 seconds
    Future.delayed(const Duration(seconds: 15), () {
      if (mounted) _revertFlip();
    });
  }

  void _revertFlip() {
    if (!mounted) return;
    setState(() => _isFlipped = false);
    _flipController.reverse();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _rotationController.dispose();
    _pulseController.dispose();
    _driftController.dispose();
    _flipController.dispose();
    _visualizerController.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audioHandler = getIt<AudioHandler>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        onVerticalDragEnd: (details) {
          if (details.primaryVelocity! > 500) Navigator.pop(context);
        },
        child: Stack(
          children: [
            // 1. Immersive Kinetic Background
            _buildLivingAura(),

            // 2. Main content layer
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: SafeArea(
                  child: Column(
                    children: [
                      _buildLuminousHeader(context, audioHandler),
                      // Neural Hub - flexible to fill available space
                      Expanded(
                        child: Center(
                          child: _buildNeuralFlipHub(audioHandler),
                        ),
                      ),
                      // Neural Nexus Dock (V6 Aether Lite)
                      _buildNeuralNexusDock(audioHandler),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLivingAura() {
    return AnimatedBuilder(
      animation: _driftController,
      builder: (context, child) {
        return Stack(
          children: [
            // Deep Cosmic Base
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF03001C), // Deep Space
                    Color(0xFF0B0033), // Obsidian Blue
                    Color(0xFF000000), // Pure Black
                  ],
                ),
              ),
            ),
            // Nebula 1: Aurora Indigo
            Positioned(
              top: -200 + (100 * _driftController.value),
              left: -150 + (80 * _driftController.value),
              child: _GlowSphere(
                color: const Color(0xFF301E67).withAlpha(100),
                size: 700,
                blur: 100,
              ),
            ),
            // Nebula 2: Neon Cyan
            Positioned(
              bottom: -150 - (60 * _driftController.value),
              right: -100 - (100 * _driftController.value),
              child: _GlowSphere(
                color: AuraColors.neonCyan.withAlpha(40),
                size: 600,
                blur: 120,
              ),
            ),
            // Nebula 3: Ethereal Magenta
            Positioned(
              top: MediaQuery.of(context).size.height * 0.4,
              right: -200 + (50 * _driftController.value),
              child: _GlowSphere(
                color: AuraColors.electricMagenta.withAlpha(25),
                size: 400,
                blur: 80,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLuminousHeader(BuildContext context, AudioHandler audioHandler) {
    return Padding(
      padding: const EdgeInsets.only(top: 72, left: 32, right: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(10),
              ),
              child: const Icon(Icons.close_fullscreen_rounded, color: Colors.white38, size: 20),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'NEURAL STREAM'.toUpperCase(),
                style: TextStyle(
                  color: AuraColors.neonCyan.withAlpha(200),
                  fontSize: 8,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 8.0,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'LUMINOUS HARMONY',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 1.5,
                  color: Colors.white60,
                ),
              ),
            ],
          ),
          _buildPremiumEqualizerButton(context),
        ],
      ),
    );
  }

  Widget _buildPremiumEqualizerButton(BuildContext context) {
    final isUnlocked = AdsManager().isEqualizerUnlocked;
    
    return GestureDetector(
      onTap: () {
        if (isUnlocked) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const EqualizerScreen()));
        } else {
          _showEqualizerUnlockPrompt(context);
        }
      },
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, _) => Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AuraColors.neonCyan.withAlpha(isUnlocked ? 60 : 30),
                AuraColors.auroraIndigo.withAlpha(isUnlocked ? 40 : 20),
              ],
            ),
            border: Border.all(
              color: AuraColors.neonCyan.withAlpha(isUnlocked ? (150 + (50 * _pulseController.value).toInt()) : 80),
              width: 1.5,
            ),
            boxShadow: isUnlocked ? [
              BoxShadow(
                color: AuraColors.neonCyan.withAlpha((40 + (30 * _pulseController.value)).toInt()),
                blurRadius: 15 + (10 * _pulseController.value),
                spreadRadius: -2,
              ),
            ] : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.graphic_eq_rounded,
                color: isUnlocked ? AuraColors.neonCyan : Colors.white38,
                size: 22,
              ),
              if (!isUnlocked)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: AuraColors.obsidian,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24, width: 0.5),
                    ),
                    child: const Icon(Icons.lock_rounded, size: 10, color: Colors.white54),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEqualizerUnlockPrompt(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AuraColors.obsidian,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(color: AuraColors.neonCyan.withAlpha(40), width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AuraColors.neonCyan.withAlpha(40), AuraColors.auroraIndigo.withAlpha(30)],
                ),
                border: Border.all(color: AuraColors.neonCyan.withAlpha(100), width: 2),
              ),
              child: const Icon(Icons.graphic_eq_rounded, size: 48, color: AuraColors.neonCyan),
            ),
            const SizedBox(height: 24),
            const Text(
              'Unlock Equalizer',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white, letterSpacing: 1),
            ),
            const SizedBox(height: 12),
            Text(
              'Watch a short video to unlock the premium equalizer for 3 hours!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.white54, height: 1.5),
            ),
            const SizedBox(height: 32),
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                AdsManager().showRewardedAd(context, onReward: () {
                  setState(() {}); // Refresh UI
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("🎉 Equalizer unlocked for 3 hours!")),
                  );
                });
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AuraColors.neonCyan, AuraColors.auroraIndigo],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.play_circle_filled_rounded, color: Colors.white, size: 24),
                    SizedBox(width: 12),
                    Text('Watch & Unlock', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildNeuralFlipHub(AudioHandler audioHandler) {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final mediaItem = snapshot.data;
        final songId = mediaItem?.extras?['id'] as int?;
        final networkImageUrl = mediaItem?.artUri?.toString()
            ?? mediaItem?.extras?['imageUrl'] as String?;

        return AnimatedBuilder(
          animation: _flipController,
          builder: (context, _) {
            return Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Neural Breathing effect decoupled to avoid full stack repaints
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, _) => Container(
                      width: 330,
                      height: 330,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AuraColors.neonCyan.withAlpha((40 + (30 * _pulseController.value)).toInt()),
                            blurRadius: 50 + (25 * _pulseController.value),
                            spreadRadius: 2,
                          ),
                          BoxShadow(
                            color: AuraColors.electricMagenta.withAlpha((20 + (20 * _pulseController.value)).toInt()),
                            blurRadius: 60,
                            spreadRadius: -10,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 3D Flip Container
                  Transform(
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(math.pi * _flipController.value),
                    alignment: Alignment.center,
                    child: _flipController.value < 0.5
                      ? _buildZenithArcHub(audioHandler, songId, networkImageUrl)
                      : Transform(
                          transform: Matrix4.identity()..rotateY(math.pi),
                          alignment: Alignment.center,
                          child: _buildAdSide(),
                        ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildZenithArcHub(AudioHandler audioHandler, int? songId, String? networkImageUrl) {
    return StreamBuilder<Duration>(
      stream: AudioService.position,
      builder: (context, snapshot) {
        final position = snapshot.data ?? Duration.zero;
        final duration = audioHandler.mediaItem.value?.duration ?? const Duration(seconds: 1);
        final progress = position.inMilliseconds / duration.inMilliseconds;

        // Determine artwork widget
        Widget artworkWidget;
        if (networkImageUrl != null && networkImageUrl.startsWith('http')) {
          artworkWidget = CachedNetworkImage(
            imageUrl: networkImageUrl,
            fit: BoxFit.cover,
            width: 260,
            height: 260,
            placeholder: (_, __) => _buildArtPlaceholder(),
            errorWidget: (_, __, ___) => _buildArtPlaceholder(),
          );
        } else if (songId != null) {
          artworkWidget = QueryArtworkWidget(
            key: ValueKey('song_art_v4_$songId'),
            id: songId,
            type: ArtworkType.AUDIO,
            artworkWidth: 300,
            artworkHeight: 300,
            nullArtworkWidget: _buildArtPlaceholder(),
            keepOldArtwork: true,
          );
        } else {
          artworkWidget = _buildArtPlaceholder();
        }

        return Stack(
          alignment: Alignment.center,
          children: [
            // 1. The Orbiting Progress Arc
            CustomPaint(
              size: const Size(310, 310),
              painter: ZenithArcPainter(
                progress: progress.clamp(0.0, 1.0),
                color: AuraColors.neonCyan,
              ),
            ),
            // 1.5. Mini Visualizer behind artwork
            StreamBuilder<PlaybackState>(
              stream: audioHandler.playbackState,
              builder: (context, playSnap) {
                final isPlaying = playSnap.data?.playing ?? false;
                return AnimatedBuilder(
                  animation: _visualizerController,
                  builder: (context, _) => CustomPaint(
                    size: const Size(290, 290),
                    painter: _VisualizerPainter(
                      isPlaying: isPlaying,
                      tick: _visualizerController.value,
                    ),
                  ),
                );
              },
            ),
            // 2. The Core Artwork
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) => Transform.scale(
                scale: 1.0 + (0.015 * _pulseController.value),
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 40,
                        offset: const Offset(0, 15),
                      ),
                      BoxShadow(
                        color: AuraColors.neonCyan.withAlpha(20),
                        blurRadius: 30,
                        spreadRadius: -10,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: RepaintBoundary(
                      child: artworkWidget,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAdSide() {
    return Container(
      width: 290,
      height: 290,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AuraColors.obsidian,
        border: Border.all(color: AuraColors.neonCyan.withAlpha(60), width: 8),
        boxShadow: [BoxShadow(color: AuraColors.neonCyan.withAlpha(40), blurRadius: 40)],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AuraColors.auroraIndigo, AuraColors.obsidian],
              ),
            ),
          ),
          
          // Real Ad or Placeholder
          if (_isBannerLoaded && _bannerAd != null)
            SizedBox(
              width: _bannerAd!.size.width.toDouble(),
              height: _bannerAd!.size.height.toDouble(),
              child: AdWidget(ad: _bannerAd!),
            )
          else
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.auto_awesome_mosaic_rounded, color: AuraColors.neonCyan, size: 72),
                const SizedBox(height: 20),
                Text(
                  'NEURAL LINK',
                  style: TextStyle(
                    color: Colors.white.withAlpha(220),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'OPTIMIZING SIGNAL...',
                  style: TextStyle(color: AuraColors.neonCyan, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildArtPlaceholder() {
    return Container(
      color: AuraColors.obsidian,
      child: Center(
        child: Icon(Icons.waves_rounded, size: 100, color: AuraColors.neonCyan.withAlpha(50)),
      ),
    );
  }


  Widget _buildTrackInfo(AudioHandler audioHandler) {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final mediaItem = snapshot.data;
        final jiosaavnId = mediaItem?.extras?['jiosaavn_id'] as String?;
        final isOnline = jiosaavnId != null && jiosaavnId.isNotEmpty;

        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    mediaItem?.title ?? 'AURA NODES',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    (mediaItem?.artist ?? 'Unknown Entity').toUpperCase(),
                    style: TextStyle(
                      color: AuraColors.neonCyan.withAlpha(150),
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 4,
                    ),
                  ),
                ],
              ),
            ),
            // Info button
            IconButton(
              icon: const Icon(Icons.info_outline_rounded, color: Colors.white24, size: 24),
              onPressed: () => _showSongInfoSheet(context, mediaItem),
            ),
            // Download button for online songs
            _buildDownloadButton(mediaItem),
            // Favorite button - handles both online and offline
            Consumer<PlaylistManager>(
              builder: (context, manager, _) {
                if (isOnline) {
                  final isFav = manager.isOnlineFavorite(jiosaavnId);
                  return IconButton(
                    icon: Icon(
                      isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: isFav ? AuraColors.electricMagenta : Colors.white24,
                      size: 30,
                    ),
                    onPressed: () {
                      final song = JioSong(
                        id: jiosaavnId,
                        name: mediaItem!.title,
                        duration: mediaItem.duration?.inSeconds ?? 0,
                        albumName: mediaItem.album,
                        primaryArtists: [
                          JioArtistInfo(id: '', name: mediaItem.artist ?? 'Unknown'),
                        ],
                        imageUrl: mediaItem.extras?['imageUrl'] as String?,
                        downloadUrl: mediaItem.id,
                      );
                      manager.toggleOnlineFavorite(jiosaavnId, song);
                    },
                  );
                } else {
                  final id = mediaItem?.extras?['id']?.toString() ?? mediaItem?.id ?? '';
                  final isFav = id.isNotEmpty && manager.isFavorite(id);
                  return IconButton(
                    icon: Icon(
                      isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: isFav ? AuraColors.electricMagenta : Colors.white24,
                      size: 30,
                    ),
                    onPressed: () {
                      if (id.isNotEmpty) manager.toggleFavorite(id);
                    },
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _showSongInfoSheet(BuildContext context, MediaItem? mediaItem) {
    if (mediaItem == null) return;
    final jiosaavnId = mediaItem.extras?['jiosaavn_id'] as String?;
    final isOnline = jiosaavnId != null && jiosaavnId.isNotEmpty;
    final statsManager = getIt<ListeningStatsManager>();
    final id = isOnline ? jiosaavnId : (mediaItem.extras?['id']?.toString() ?? mediaItem.id);
    final playCount = statsManager.getPlayCount(id);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AuraColors.obsidian,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: AuraColors.neonCyan.withAlpha(40)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Text('Song Info', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            _infoRow('Title', mediaItem.title),
            _infoRow('Artist', mediaItem.artist ?? 'Unknown'),
            _infoRow('Album', mediaItem.album ?? 'Unknown'),
            if (mediaItem.duration != null)
              _infoRow('Duration', _formatDuration(mediaItem.duration!)),
            _infoRow('Format', isOnline ? '320kbps M4A' : 'Local File'),
            if (playCount > 0)
              _infoRow('Play Count', '$playCount'),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(color: Colors.white38, fontSize: 13)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }



  Widget _buildDownloadButton(MediaItem? mediaItem) {
    final jiosaavnId = mediaItem?.extras?['jiosaavn_id'] as String?;
    // Only show for online songs
    if (jiosaavnId == null || jiosaavnId.isEmpty) return const SizedBox.shrink();

    return Consumer<DownloadManager>(
      builder: (context, dm, _) {
        final isDownloaded = dm.isDownloaded(jiosaavnId);
        final isDownloading = dm.isDownloading(jiosaavnId);
        final progress = dm.downloadProgress[jiosaavnId];

        if (isDownloading) {
          return SizedBox(
            width: 30,
            height: 30,
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 2.5,
                color: AuraColors.neonCyan,
              ),
            ),
          );
        }

        return IconButton(
          icon: Icon(
            isDownloaded ? Icons.download_done_rounded : Icons.download_rounded,
            color: isDownloaded ? Colors.greenAccent : AuraColors.neonCyan,
            size: 28,
          ),
          onPressed: isDownloaded
              ? null
              : () {
                  // Build JioSong from current media item
                  final song = JioSong(
                    id: jiosaavnId,
                    name: mediaItem!.title,
                    duration: mediaItem.duration?.inSeconds ?? 0,
                    albumName: mediaItem.album,
                    primaryArtists: [
                      JioArtistInfo(id: '', name: mediaItem.artist ?? 'Unknown'),
                    ],
                    imageUrl: mediaItem.extras?['imageUrl'] as String?,
                    downloadUrl: mediaItem.id, // The streaming URL
                  );
                  dm.downloadSong(song);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Downloading "${song.name}"...'),
                      backgroundColor: AuraColors.obsidian,
                    ),
                  );
                },
        );
      },
    );
  }

  Widget _buildNeuralNexusDock(AudioHandler audioHandler) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(8),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withAlpha(15), width: 0.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTrackInfo(audioHandler),
                const SizedBox(height: 16),
                _buildNexusSeeker(audioHandler),
                const SizedBox(height: 32),
                _buildAetherConsole(audioHandler),
                const SizedBox(height: 20),
                _buildModeControls(audioHandler),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNexusSeeker(AudioHandler audioHandler) {
    return StreamBuilder<Duration>(
      stream: AudioService.position,
      builder: (context, snapshot) {
        final position = snapshot.data ?? Duration.zero;
        final duration = audioHandler.mediaItem.value?.duration ?? const Duration(seconds: 1);
        return Column(
          children: [
            SliderTheme(
              data: SliderThemeData(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
                activeTrackColor: AuraColors.neonCyan,
                inactiveTrackColor: Colors.white.withAlpha(15),
                thumbColor: Colors.white,
                overlayColor: AuraColors.neonCyan.withAlpha(30),
              ),
              child: Slider(
                min: 0,
                max: duration.inMilliseconds.toDouble(),
                value: position.inMilliseconds.toDouble().clamp(0, duration.inMilliseconds.toDouble()),
                onChanged: (val) => audioHandler.seek(Duration(milliseconds: val.toInt())),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_formatDuration(position), style: const TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.w300)),
                  Text(_formatDuration(duration), style: const TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.w300)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAetherConsole(AudioHandler audioHandler) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildAetherSkipButton(Icons.skip_previous_rounded, () => audioHandler.skipToPrevious()),
        _buildAetherPlayButton(audioHandler),
        _buildAetherSkipButton(Icons.skip_next_rounded, () => audioHandler.skipToNext()),
      ],
    );
  }

  Widget _buildAetherSkipButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withAlpha(5),
          border: Border.all(color: Colors.white.withAlpha(10), width: 0.5),
        ),
        child: Icon(icon, size: 28, color: Colors.white54),
      ),
    );
  }

  Widget _buildAetherPlayButton(AudioHandler handler) {
    return StreamBuilder<PlaybackState>(
      stream: handler.playbackState,
      builder: (context, snapshot) {
        final playing = snapshot.data?.playing ?? false;
        return GestureDetector(
          onTap: () => playing ? handler.pause() : handler.play(),
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) => Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(playing ? 15 : 10),
                border: Border.all(
                  color: AuraColors.neonCyan.withAlpha((120 + (100 * _pulseController.value)).toInt()),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AuraColors.neonCyan.withAlpha((40 + (20 * _pulseController.value)).toInt()),
                    blurRadius: 20 + (15 * _pulseController.value),
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        );
      },
    );
  }


  Widget _buildModeControls(AudioHandler audioHandler) {
    final musicHandler = audioHandler as MusicHandler;
    return StreamBuilder<PlaybackState>(
      stream: audioHandler.playbackState,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final shuffle = state?.shuffleMode == AudioServiceShuffleMode.all;
        final repeat = state?.repeatMode ?? AudioServiceRepeatMode.none;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildModeToggle(Icons.shuffle_rounded, shuffle, () {
              audioHandler.setShuffleMode(shuffle ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all);
            }),
            _buildModeToggle(
              repeat == AudioServiceRepeatMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
              repeat != AudioServiceRepeatMode.none,
              () {
                final next = {
                  AudioServiceRepeatMode.none: AudioServiceRepeatMode.all,
                  AudioServiceRepeatMode.all: AudioServiceRepeatMode.one,
                  AudioServiceRepeatMode.one: AudioServiceRepeatMode.none,
                }[repeat] ?? AudioServiceRepeatMode.none;
                audioHandler.setRepeatMode(next);
              }
            ),
            // Autoplay toggle
            _buildModeToggle(
              Icons.motion_photos_auto_rounded,
              musicHandler.autoplayEnabled,
              () {
                setState(() {
                  musicHandler.autoplayEnabled = !musicHandler.autoplayEnabled;
                });
              },
            ),
            // Lyrics button (online songs only)
            StreamBuilder<MediaItem?>(
              stream: audioHandler.mediaItem,
              builder: (context, snap) {
                final item = snap.data;
                final jiosaavnId = item?.extras?['jiosaavn_id'] as String?;
                if (jiosaavnId == null || jiosaavnId.isEmpty) {
                  return const SizedBox(width: 30);
                }
                return IconButton(
                  icon: const Icon(Icons.lyrics_rounded, color: Colors.white38, size: 26),
                  onPressed: () => _showLyricsSheet(context, jiosaavnId),
                );
              },
            ),
            // Queue button
            IconButton(
              icon: const Icon(Icons.layers_rounded, color: Colors.white38, size: 30),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const QueueScreen()));
              },
            ),
            // Speed button
            _buildSpeedButton(musicHandler),
            // Sleep timer button
            _buildSleepTimerButton(context),
          ],
        );
      },
    );
  }

  void _showLyricsSheet(BuildContext context, String songId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: AuraColors.obsidian,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: AuraColors.neonCyan.withAlpha(40)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Lyrics', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<String?>(
                  future: JioSaavnService().getLyrics(songId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: AuraColors.neonCyan),
                      );
                    }
                    final lyrics = snapshot.data;
                    if (lyrics == null || lyrics.isEmpty) {
                      return const Center(
                        child: Text('No lyrics available',
                            style: TextStyle(color: Colors.white38, fontSize: 15)),
                      );
                    }
                    return SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                      child: Text(
                        lyrics,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          height: 1.8,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _speeds = [1.0, 1.25, 1.5, 2.0, 0.75];

  Widget _buildSpeedButton(MusicHandler handler) {
    return StreamBuilder<double>(
      stream: handler.speedStream,
      builder: (context, snapshot) {
        final speed = snapshot.data ?? 1.0;
        final isNormal = speed == 1.0;
        return GestureDetector(
          onTap: () {
            final currentIdx = _speeds.indexOf(speed);
            final nextIdx = (currentIdx + 1) % _speeds.length;
            handler.setPlaybackSpeed(_speeds[nextIdx]);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: isNormal ? Colors.transparent : AuraColors.neonCyan.withAlpha(20),
              border: isNormal ? null : Border.all(color: AuraColors.neonCyan.withAlpha(60), width: 0.5),
            ),
            child: Text(
              '${speed}x',
              style: TextStyle(
                color: isNormal ? Colors.white24 : AuraColors.neonCyan,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSleepTimerButton(BuildContext context) {
    final sleepManager = getIt<SleepTimerManager>();
    return ListenableBuilder(
      listenable: sleepManager,
      builder: (context, _) {
        final isActive = sleepManager.isActive;
        return IconButton(
          icon: Icon(
            Icons.bedtime_rounded,
            color: isActive ? AuraColors.electricMagenta : Colors.white24,
            size: 26,
          ),
          onPressed: () => _showSleepTimerSheet(context),
        );
      },
    );
  }

  void _showSleepTimerSheet(BuildContext context) {
    final sleepManager = getIt<SleepTimerManager>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => ListenableBuilder(
        listenable: sleepManager,
        builder: (context, _) => Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AuraColors.obsidian,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: AuraColors.electricMagenta.withAlpha(40)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bedtime_rounded, color: AuraColors.electricMagenta, size: 36),
              const SizedBox(height: 16),
              const Text('Sleep Timer', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (sleepManager.isActive) ...[
                Text(
                  sleepManager.remainingFormatted,
                  style: const TextStyle(color: AuraColors.electricMagenta, fontSize: 32, fontWeight: FontWeight.bold),
                ),
                if (sleepManager.isFading)
                  const Text('Fading out...', style: TextStyle(color: Colors.white38, fontSize: 12)),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () { sleepManager.cancel(); Navigator.pop(context); },
                  child: const Text('Cancel Timer', style: TextStyle(color: Colors.redAccent)),
                ),
              ] else ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildTimerOption(context, '15 min', () { sleepManager.startTimer(15); Navigator.pop(context); }),
                    _buildTimerOption(context, '30 min', () { sleepManager.startTimer(30); Navigator.pop(context); }),
                    _buildTimerOption(context, '45 min', () { sleepManager.startTimer(45); Navigator.pop(context); }),
                    _buildTimerOption(context, '1 hour', () { sleepManager.startTimer(60); Navigator.pop(context); }),
                    _buildTimerOption(context, 'End of song', () { sleepManager.startEndOfSong(); Navigator.pop(context); }),
                  ],
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimerOption(BuildContext context, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: AuraColors.electricMagenta.withAlpha(15),
          border: Border.all(color: AuraColors.electricMagenta.withAlpha(60)),
        ),
        child: Text(label, style: const TextStyle(color: AuraColors.electricMagenta, fontWeight: FontWeight.w600, fontSize: 14)),
      ),
    );
  }

  Widget _buildModeToggle(IconData icon, bool active, VoidCallback onTap) {
    return IconButton(
      icon: Icon(icon, color: active ? AuraColors.neonCyan : Colors.white24, size: 30),
      onPressed: onTap,
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class ZenithArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  ZenithArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 1.2;

    // 1. Inactive Track (Subtle)
    final trackPaint = Paint()
      ..color = Colors.white.withAlpha(15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // 2. Glowing Arc
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );

    // 3. Dot Indicator
    if (progress > 0) {
      final angle = (2 * math.pi * progress) - (math.pi / 2);
      final dotPos = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      
      final dotPaint = Paint()..color = Colors.white;
      canvas.drawCircle(dotPos, 3, dotPaint);
      
      final glowPaint = Paint()
        ..color = color.withAlpha(150)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(dotPos, 6, glowPaint);
    }
  }

  @override
  bool shouldRepaint(ZenithArcPainter oldDelegate) => oldDelegate.progress != progress;
}

class _VisualizerPainter extends CustomPainter {
  final bool isPlaying;
  final double tick;
  static final math.Random _rng = math.Random(42);
  static final List<double> _seeds = List.generate(12, (_) => _rng.nextDouble());

  _VisualizerPainter({required this.isPlaying, required this.tick});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const barCount = 12;
    const barWidth = 3.0;

    final paint = Paint()
      ..color = AuraColors.neonCyan.withAlpha(40)
      ..strokeWidth = barWidth
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < barCount; i++) {
      final angle = (2 * math.pi / barCount) * i - math.pi / 2;
      final seed = _seeds[i];

      double barHeight;
      if (isPlaying) {
        barHeight = 8 + 18 * ((math.sin(tick * math.pi * 2 + seed * math.pi * 4) + 1) / 2);
      } else {
        barHeight = 4;
      }

      final startR = radius - 2;
      final endR = startR + barHeight;
      final start = Offset(center.dx + startR * math.cos(angle), center.dy + startR * math.sin(angle));
      final end = Offset(center.dx + endR * math.cos(angle), center.dy + endR * math.sin(angle));
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(_VisualizerPainter old) => old.tick != tick || old.isPlaying != isPlaying;
}

class _GlowSphere extends StatelessWidget {
  final Color color;
  final double size;
  final double blur;
  const _GlowSphere({required this.color, required this.size, this.blur = 50});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, Colors.transparent],
        ),
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(50),
            blurRadius: blur,
            spreadRadius: 20,
          ),
        ],
      ),
    );
  }
}

