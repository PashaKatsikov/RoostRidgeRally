import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../main.dart';
import '../relay/models/relay_models.dart';
import '../relay/pages/offline_page.dart';
import '../relay/pages/permit_gate.dart';
import '../relay/pages/relay_portal.dart';
import '../relay/relay_router.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'menu_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.relayRouter});

  final RelayRouter? relayRouter;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _dotsController;
  bool _navigated = false;
  RelayDestination? _destination;
  // Live progress driven by the router pipeline (0..1). The bar tweens toward
  // this value; it only reaches 1.0 when the destination has actually been
  // resolved — never earlier, never later.
  double _routerProgress = 0;
  Timer? _deadline;
  // Bar fill tween duration — must match `_LoadingBar`'s TweenAnimationBuilder
  // so we can wait for the visual fill to actually reach the edge before we
  // navigate away from the splash.
  static const Duration _barFillDuration = Duration(milliseconds: 320);
  // A short "held full" beat AFTER the bar visually reaches 100%, so the user
  // gets to see the completed bar before the next screen fades in. Total UX:
  // bar reaches the end → this pause (~½ s) → app launches.
  static const Duration _fullBarHold = Duration(milliseconds: 500);

  @override
  void initState() {
    super.initState();

    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    // Safety net: never hang on the splash if the pipeline stalls (bad DNS,
    // AppsFlyer stuck, etc.). Falls through to the white game.
    _deadline = Timer(const Duration(seconds: 12), () {
      if (_navigated) return;
      _destination ??= const NativeLane();
      _routerProgress = 1;
      if (mounted) setState(() {});
      _maybeFinish();
    });

    _resolveRelay();
  }

  Future<void> _resolveRelay() async {
    final router = widget.relayRouter;
    if (router == null) {
      _destination = const NativeLane();
      if (mounted) setState(() => _routerProgress = 1);
      _maybeFinish();
      return;
    }
    try {
      _destination = await router.resolve(
        onProgress: (value) {
          if (!mounted) return;
          final clamped = value.clamp(0.0, 1.0);
          // Progress is monotonic — never let it visually go backwards.
          if (clamped > _routerProgress) {
            setState(() => _routerProgress = clamped);
          }
        },
      );
    } catch (_) {
      _destination = const NativeLane();
    }
    if (mounted) setState(() => _routerProgress = 1);
    _maybeFinish();
  }

  // Timing contract:
  //   • router resolves → we set `_routerProgress = 1`
  //   • bar tween fills the remaining distance in `_barFillDuration`
  //   • we hold the full bar for `_fullBarHold`
  //   • navigate.
  // No arbitrary min-splash floor — a fast pipeline should feel fast; the
  // tween itself gives the bar time to sweep across (~320 ms).
  Future<void> _maybeFinish() async {
    if (_navigated || _destination == null) return;

    // Wait for the bar fill tween to actually reach the edge visually.
    await Future<void>.delayed(_barFillDuration);
    if (!mounted || _navigated) return;

    // Held-full beat — the deliberate ~½-second pause the user sees between
    // "bar reached the end" and "next screen starts fading in".
    await Future<void>.delayed(_fullBarHold);
    if (!mounted || _navigated) return;

    _route(_destination!);
  }

  Future<void> _route(RelayDestination destination) async {
    if (_navigated) return;
    _navigated = true;
    _deadline?.cancel();
    final router = widget.relayRouter;

    // Organic / gate disabled → white game (original behaviour: lock landscape
    // then fade into the menu).
    if (router == null || destination is NativeLane) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      await lockLandscape();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, _, _) => const MenuScreen(),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
      return;
    }

    if (destination is OfflineLane) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OfflinePage(
            probe: router.probe,
            retryBuilder: (_) => SplashScreen(relayRouter: router),
          ),
        ),
      );
      return;
    }

    if (destination is PortalLane) {
      Widget portalBuilder(BuildContext _) => RelayPortal(
            url: destination.url,
            coldLaunch: destination.coldLaunch,
            vault: router.vault,
            probe: router.probe,
            signals: router.signals,
            client: router.client,
          );
      if (router.vault.shouldShowPushInvite &&
          await router.signals.canOfferPermission()) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => PermitGate(
              vault: router.vault,
              signals: router.signals,
              nextBuilder: portalBuilder,
            ),
          ),
        );
      } else {
        if (!mounted) return;
        Navigator.of(context)
            .pushReplacement(MaterialPageRoute<void>(builder: portalBuilder));
      }
    }
  }

  @override
  void dispose() {
    _deadline?.cancel();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final bool portrait = size.height >= size.width;
    final String bg = portrait ? A.bgVertical : A.bgHorizontal;
    final double logoSize =
        (portrait ? size.width * 0.62 : size.height * 0.5).clamp(140.0, 360.0);
    final double barWidth = (size.width * 0.6).clamp(200.0, 520.0);
    final double s = context.scale;

    return Scaffold(
      body: Stack(
        children: [
          AppBackground(image: bg, scrim: false),
          Positioned.fill(
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  Image.asset(A.logo, width: logoSize, fit: BoxFit.contain),
                  const Spacer(flex: 2),
                  SizedBox(
                    width: barWidth,
                    child: _LoadingBar(
                      progress: _routerProgress,
                      height: 20 * s,
                    ),
                  ),
                  SizedBox(height: 14 * s),
                  AnimatedBuilder(
                    animation: _dotsController,
                    builder: (context, _) {
                      final int dots = (_dotsController.value * 4).floor() % 4;
                      return Text(
                        'Loading${'.' * dots}',
                        style: fredoka(18 * s,
                            weight: 600,
                            color: AppColors.cream,
                            shadows: kTextGlow),
                      );
                    },
                  ),
                  const Spacer(flex: 1),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingBar extends StatelessWidget {
  const _LoadingBar({required this.progress, required this.height});

  /// Target progress in the [0, 1] range. The bar tweens toward this value
  /// over 320 ms so router step-ups (0.28 → 0.48 → 0.72 → 1.0) glide instead
  /// of snapping. Fill can only reach 1.0 when the router actually reports
  /// completion — the visual is no longer time-based.
  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    final target = progress.clamp(0.0, 1.0);
    return Container(
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.panelDark,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Align(
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            // Must match `_SplashScreenState._barFillDuration` — the splash
            // waits for the tween to finish before triggering the hand-off,
            // so both values are locked together.
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOut,
            tween: Tween<double>(begin: 0, end: target),
            builder: (context, value, _) {
              return FractionallySizedBox(
                // Keep a hairline of fill visible even at 0 so the empty state
                // matches the previous look (no completely empty bar frame).
                widthFactor: value <= 0 ? 0.001 : value,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: AppGradients.goldButton,
                    borderRadius: BorderRadius.all(Radius.circular(30)),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
