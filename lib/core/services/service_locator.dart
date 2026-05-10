import 'package:get_it/get_it.dart';
import 'package:audio_service/audio_service.dart';
import 'audio_handler.dart';
import 'playlist_manager.dart';
import 'listening_stats_manager.dart';
import 'sleep_timer_manager.dart';
import 'gesture_control_manager.dart';
import 'jiosaavn_service.dart';
import 'download_manager.dart';
import 'app_mode_manager.dart';

final getIt = GetIt.instance;

Future<void> setupServiceLocator() async {
  final audioHandler = await initAudioService();
  getIt.registerSingleton<AudioHandler>(audioHandler);
  getIt.registerSingleton<PlaylistManager>(PlaylistManager());

  final musicHandler = audioHandler as MusicHandler;
  getIt.registerSingleton<ListeningStatsManager>(ListeningStatsManager(audioHandler));
  getIt.registerSingleton<SleepTimerManager>(SleepTimerManager(musicHandler));
  getIt.registerSingleton<GestureControlManager>(GestureControlManager(audioHandler));

  // Online mode services
  getIt.registerSingleton<JioSaavnService>(JioSaavnService());
  getIt.registerSingleton<DownloadManager>(DownloadManager());
  getIt.registerSingleton<AppModeManager>(AppModeManager());
}
