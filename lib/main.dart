import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/theme/app_theme.dart';
import 'ui/main_layout.dart';
import 'core/services/service_locator.dart';
import 'core/services/playlist_manager.dart';
import 'core/services/listening_stats_manager.dart';
import 'core/services/sleep_timer_manager.dart';
import 'core/services/gesture_control_manager.dart';
import 'core/services/download_manager.dart';
import 'core/services/app_mode_manager.dart';
import 'features/ads/data/ads_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("Firebase initialization failed: $e. Proceeding without Firebase.");
  }

  await setupServiceLocator();
  await getIt<PlaylistManager>().load();
  await getIt<ListeningStatsManager>().init();
  await getIt<GestureControlManager>().init();
  await getIt<DownloadManager>().init();
  await getIt<AppModeManager>().init();
  await AdsManager().init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: getIt<PlaylistManager>()),
        ChangeNotifierProvider.value(value: getIt<ListeningStatsManager>()),
        ChangeNotifierProvider.value(value: getIt<SleepTimerManager>()),
        ChangeNotifierProvider.value(value: getIt<GestureControlManager>()),
        ChangeNotifierProvider.value(value: getIt<DownloadManager>()),
        ChangeNotifierProvider.value(value: getIt<AppModeManager>()),
      ],
      child: const MusicApp(),
    ),
  );
}

class MusicApp extends StatelessWidget {
  const MusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aura Music',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const MainLayout(),
    );
  }
}
