import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/audio_service.dart';
import 'core/game_state.dart';
import 'screens/splash_screen.dart';
import 'ui/achievement_overlay.dart';
import 'ui/theme.dart';

Future<void> lockLandscape() => SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

Future<void> allowAllOrientations() =>
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // Splash may appear in portrait or landscape; the game locks to landscape
  // once loading completes.
  await allowAllOrientations();
  await game.init();
  await audio.init();
  runApp(const RoostRidgeRallyApp());
}

class RoostRidgeRallyApp extends StatefulWidget {
  const RoostRidgeRallyApp({super.key});

  @override
  State<RoostRidgeRallyApp> createState() => _RoostRidgeRallyAppState();
}

class _RoostRidgeRallyAppState extends State<RoostRidgeRallyApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // No income is ever earned while the player isn't actively in the
        // game -- stop the ticker immediately rather than crediting any
        // time spent away, and pause music so nothing plays in the
        // background.
        game.pauseTicking();
        audio.pauseMusic();
        break;
      case AppLifecycleState.resumed:
        game.resumeTicking();
        audio.resumeMusicIfEnabled();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Roost Ridge Rally',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const SplashScreen(),
      builder: (context, child) {
        // Lock text scaling so accessibility font sizes never break the HUD.
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: const TextScaler.linear(1.0)),
          child: Stack(
            children: [
              ?child,
              const AchievementOverlay(),
            ],
          ),
        );
      },
    );
  }
}
