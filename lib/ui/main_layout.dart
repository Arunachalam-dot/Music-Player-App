import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audio_session/audio_session.dart';
import 'package:audio_service/audio_service.dart';
import 'package:provider/provider.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/library/presentation/library_screen.dart';
import '../../features/online/presentation/online_home_screen.dart';
import '../../features/online/presentation/online_search_screen.dart';
import '../../features/online/presentation/online_library_screen.dart';
import '../../features/player/presentation/mini_player.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/services/app_mode_manager.dart';
import 'package:music_player_with_ads/features/ads/data/ads_manager.dart';
import 'package:music_player_with_ads/features/player/presentation/equalizer_screen.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;
  StreamSubscription? _audioRouteSubscription;
  bool _wasPlayingBeforeDisconnect = false;
  
  @override
  void initState() {
    super.initState();
    _setupAudioRouteListener();
  }

  Future<void> _setupAudioRouteListener() async {
    final session = await AudioSession.instance;
    
    _audioRouteSubscription = session.devicesChangedEventStream.listen((event) {
      // Check if new devices were connected
      if (event.devicesAdded.isNotEmpty) {
        final addedDevice = event.devicesAdded.first;
        if (addedDevice.type == AudioDeviceType.wiredHeadphones ||
            addedDevice.type == AudioDeviceType.wiredHeadset ||
            addedDevice.type == AudioDeviceType.bluetoothA2dp ||
            addedDevice.type == AudioDeviceType.bluetoothLe ||
            addedDevice.type == AudioDeviceType.bluetoothSco) {
          _onHeadphonesConnected(addedDevice.name);
        }
      }
      
      // Check if devices were removed (headphones unplugged)
      if (event.devicesRemoved.isNotEmpty) {
        final removedDevice = event.devicesRemoved.first;
        if (removedDevice.type == AudioDeviceType.wiredHeadphones ||
            removedDevice.type == AudioDeviceType.wiredHeadset ||
            removedDevice.type == AudioDeviceType.bluetoothA2dp) {
          _onHeadphonesDisconnected();
        }
      }
    });
  }

  void _onHeadphonesConnected(String deviceName) {
    final audioHandler = getIt<AudioHandler>();
    final isPlaying = audioHandler.playbackState.value.playing;
    
    // Auto-resume if was paused
    if (!isPlaying && _wasPlayingBeforeDisconnect) {
      audioHandler.play();
    }
    
    // Show connection dialog - guaranteed interactive
    if (mounted) {
      showDialog(
        context: context,
        barrierColor: Colors.black54,
        barrierDismissible: true,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          alignment: Alignment.bottomCenter,
          insetPadding: const EdgeInsets.only(bottom: 200, left: 24, right: 24),
          child: GestureDetector(
            onTap: () {
              Navigator.pop(dialogContext);
              _openEqualizerWithAdCheck();
            },
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF1a1a2e),
                    const Color(0xFF16213e),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AuraColors.neonCyan.withAlpha(100), width: 2),
                boxShadow: [
                  BoxShadow(color: AuraColors.neonCyan.withAlpha(60), blurRadius: 30, spreadRadius: -5),
                  BoxShadow(color: Colors.black.withAlpha(150), blurRadius: 20, offset: const Offset(0, 10)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AuraColors.neonCyan, AuraColors.auroraIndigo],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.headphones_rounded, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              deviceName.isNotEmpty ? deviceName : 'Headphones Connected',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 17),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              '✨ Tap to optimize your audio experience',
                              style: TextStyle(fontSize: 13, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AuraColors.neonCyan, AuraColors.auroraIndigo]),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 22),
                        SizedBox(width: 10),
                        Text('Open Equalizer', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 15)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      
      // Auto-dismiss after 8 seconds
      Future.delayed(const Duration(seconds: 8), () {
        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      });
    }
  }

  void _onHeadphonesDisconnected() {
    final audioHandler = getIt<AudioHandler>();
    _wasPlayingBeforeDisconnect = audioHandler.playbackState.value.playing;
    // System automatically pauses audio on disconnect - we just track the state
  }

  void _openEqualizerWithAdCheck() {
    if (AdsManager().isEqualizerUnlocked) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const EqualizerScreen()));
    } else {
      AdsManager().showRewardedAd(context, onReward: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const EqualizerScreen()));
      });
    }
  }

  @override
  void dispose() {
    _audioRouteSubscription?.cancel();
    super.dispose();
  }
  
  Widget _getScreen(int index, bool isOnline) {
    if (isOnline) {
      switch (index) {
        case 0: return const OnlineHomeScreen();
        case 1: return const OnlineSearchScreen();
        case 2: return const OnlineLibraryScreen();
        default: return const OnlineHomeScreen();
      }
    }
    switch (index) {
      case 0: return const HomeScreen();
      case 1: return const SearchScreen();
      case 2: return const LibraryScreen();
      default: return const HomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppModeManager>(
      builder: (context, appMode, _) {
        final isOnline = appMode.isOnlineMode;
        return Scaffold(
          extendBody: true,
          body: Stack(
            children: [
              // 1. Background Aura Effect
              const AuraBackground(),

              // 2. Main Content
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: KeyedSubtree(
                  key: ValueKey('${isOnline ? "online" : "local"}_$_currentIndex'),
                  child: _getScreen(_currentIndex, isOnline),
                ),
              ),

              // 3. Mini Player (Floating Glass Pill)
              Positioned(
                left: 16,
                right: 16,
                bottom: 152, // Above the toggle + dock
                child: const MiniPlayer(),
              ),

              // 4. Mode Toggle — prominent, above the nav dock
              Positioned(
                left: 24,
                right: 24,
                bottom: 94,
                child: _buildModeToggle(appMode),
              ),

              // 5. Floating Glass Dock (Navigation)
              Positioned(
                left: 24,
                right: 24,
                bottom: 24,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                    child: Container(
                      height: 64,
                      decoration: AppTheme.glassDecoration(
                        opacity: 0.1,
                        borderRadius: 30,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildNavItem(0, Icons.grid_view_rounded, "Explore"),
                          _buildNavItem(1, Icons.search_rounded, "Search"),
                          _buildNavItem(2, Icons.library_music_rounded, "Library"),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModeToggle(AppModeManager appMode) {
    final isOnline = appMode.isOnlineMode;
    final activeColor = isOnline ? AuraColors.electricMagenta : AuraColors.neonCyan;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(12),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: activeColor.withAlpha(60),
              width: 1.5,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final halfWidth = constraints.maxWidth / 2;
              return Stack(
                children: [
                  // Sliding highlight pill
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    left: isOnline ? halfWidth + 3 : 3,
                    top: 3,
                    bottom: 3,
                    width: halfWidth - 6,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(25),
                        gradient: LinearGradient(
                          colors: isOnline
                              ? [AuraColors.electricMagenta.withAlpha(80), AuraColors.deepPurple.withAlpha(60)]
                              : [AuraColors.neonCyan.withAlpha(80), AuraColors.deepPurple.withAlpha(60)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: activeColor.withAlpha(60),
                            blurRadius: 16,
                            spreadRadius: -2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Labels
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => appMode.setMode(false),
                          behavior: HitTestBehavior.opaque,
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.phone_android_rounded,
                                  size: 18,
                                  color: !isOnline ? AuraColors.neonCyan : Colors.white30,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Offline',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: !isOnline ? AuraColors.neonCyan : Colors.white30,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => appMode.setMode(true),
                          behavior: HitTestBehavior.opaque,
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.language_rounded,
                                  size: 18,
                                  color: isOnline ? AuraColors.electricMagenta : Colors.white30,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Online',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: isOnline ? AuraColors.electricMagenta : Colors.white30,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: isSelected 
              ? BoxDecoration(
                  color: AuraColors.neonCyan.withAlpha(38), // 38 is ~0.15 * 255
                  borderRadius: BorderRadius.circular(12),
                )
              : null,
            child: Icon(
              icon,
              color: isSelected ? AuraColors.neonCyan : Colors.white38,
              size: 26,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isSelected ? AuraColors.neonCyan : Colors.white38,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class AuraBackground extends StatelessWidget {
  const AuraBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(color: AuraColors.obsidian),
        // Glow Blob 1
        Positioned(
          top: -100,
          right: -50,
          child: _GlowBlob(
            color: AuraColors.deepPurple.withAlpha(102), // 102 is 0.4 * 255
            size: 400,
          ),
        ),
        // Glow Blob 2
        Positioned(
          bottom: -50,
          left: -100,
          child: _GlowBlob(
            color: AuraColors.neonCyan.withAlpha(51), // 51 is 0.2 * 255
            size: 350,
          ),
        ),
      ],
    );
  }
}

class _GlowBlob extends StatelessWidget {
  final Color color;
  final double size;

  const _GlowBlob({required this.color, required this.size});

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
    );
  }
}
