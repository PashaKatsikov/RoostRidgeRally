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
  late final AnimationController _progressController;
  late final Animation<double> _progress;
  late final AnimationController _dotsController;
  bool _navigated = false;
  bool _animDone = false;
  RelayDestination? _destination;
  Timer? _deadline;

  @override
  void initState() {
    super.initState();

    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2900),
    );

    // The bar eases toward ~90%, briefly holds, then completes to 100% only
    // in the final moment right before the game launches.
    _progress = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 0.9).chain(CurveTween(curve: Curves.easeOut)),
        weight: 78,
      ),
      TweenSequenceItem(tween: ConstantTween(0.9), weight: 10),
      TweenSequenceItem(
        tween: Tween(begin: 0.9, end: 1.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 12,
      ),
    ]).animate(_progressController);

    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animDone = true;
        _maybeFinish();
      }
    });
    _progressController.forward();

    // Safety net: never hang on the splash if the pipeline stalls.
    _deadline = Timer(const Duration(seconds: 8), () {
      _destination ??= const NativeLane();
      _animDone = true;
      _maybeFinish();
    });

    _resolveRelay();
  }

  Future<void> _resolveRelay() async {
    final router = widget.relayRouter;
    if (router == null) {
      _destination = const NativeLane();
      _maybeFinish();
      return;
    }
    try {
      _destination = await router.resolve(onProgress: (_) {});
    } catch (_) {
      _destination = const NativeLane();
    }
    _maybeFinish();
  }

  // Navigate only once BOTH the loading animation has finished (preserves the
  // original splash timing/visuals) AND the gray-flow router has resolved.
  void _maybeFinish() {
    if (_navigated || !_animDone || _destination == null) return;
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
    _progressController.dispose();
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
                    child: _LoadingBar(progress: _progress, height: 20 * s),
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

  final Animation<double> progress;
  final double height;

  @override
  Widget build(BuildContext context) {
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
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, _) {
              return FractionallySizedBox(
                widthFactor: progress.value.clamp(0.0, 1.0),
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
