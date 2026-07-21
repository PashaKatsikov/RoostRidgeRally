import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/audio_service.dart';
import 'core/game_state.dart';
import 'relay/config/relay_config.dart';
import 'relay/infra/lane_vault.dart';
import 'relay/infra/masked_client.dart';
import 'relay/infra/reach_probe.dart';
import 'relay/infra/relay_dispatch.dart';
import 'relay/infra/signal_relay.dart';
import 'relay/infra/track_attribution.dart';
import 'relay/relay_router.dart';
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
  // once loading completes. The gray flow stays flexible.
  await allowAllOrientations();

  // White-part game state.
  await game.init();
  await audio.init();

  // Gray-flow services.
  final vault = LaneVault();
  final client = MaskedClient();
  await Future.wait<void>(<Future<void>>[
    vault.initialize(),
    client.prepare(),
  ]);

  var productionServicesReady = false;
  if (RelayConfig.grayCredentialsReady) {
    try {
      await Firebase.initializeApp();
      productionServicesReady = true;
    } catch (error) {
      assert(() {
        debugPrint('[RRR.BOOT] Firebase.initializeApp failed: $error');
        return true;
      }());
    }
    if (productionServicesReady) {
      try {
        await FirebaseAppCheck.instance.activate(
          providerApple: kDebugMode
              ? const AppleDebugProvider()
              : const AppleAppAttestWithDeviceCheckFallbackProvider(),
        );
      } catch (error) {
        // App Check must never block FCM / gray routing.
        assert(() {
          debugPrint('[RRR.BOOT] AppCheck skipped: $error');
          return true;
        }());
      }
    }
  }

  final probe = ReachProbe();
  // Attribution + config POST must run even if Firebase failed; only push
  // needs productionServicesReady.
  final signals = SignalRelay(vault, enabled: productionServicesReady);
  final attribution = TrackAttribution(client);
  final router = RelayRouter(
    vault: vault,
    probe: probe,
    attribution: attribution,
    dispatch: RelayDispatch(client, vault),
    signals: signals,
    client: client,
    runtimeEnabled: RelayConfig.grayCredentialsReady,
  );

  runApp(RoostRidgeRallyApp(relayRouter: router));
}

class RoostRidgeRallyApp extends StatefulWidget {
  const RoostRidgeRallyApp({super.key, this.relayRouter});

  final RelayRouter? relayRouter;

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
      home: SplashScreen(relayRouter: widget.relayRouter),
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
