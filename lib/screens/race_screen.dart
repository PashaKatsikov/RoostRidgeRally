import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/audio_service.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../core/models.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class RaceScreen extends StatefulWidget {
  const RaceScreen({super.key});

  @override
  State<RaceScreen> createState() => _RaceScreenState();
}

enum _Phase { ready, racing, done }

class _RaceScreenState extends State<RaceScreen> with TickerProviderStateMixin {
  late final AnimationController _run;
  late final AnimationController _stride;
  late final ConfettiController _confetti;

  _Phase _phase = _Phase.ready;
  RaceResult? _result;
  List<RacerResult> _lanes = [];
  bool _rewardApplied = false;

  @override
  void initState() {
    super.initState();
    _run = AnimationController(vsync: this);
    _stride = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _confetti = ConfettiController(duration: const Duration(seconds: 2));
    _run.addStatusListener((status) {
      if (status == AnimationStatus.completed) _onRaceComplete();
    });
    audio.playRaceMusic();
  }

  @override
  void dispose() {
    _run.dispose();
    _stride.dispose();
    _confetti.dispose();
    audio.playMenuMusic();
    super.dispose();
  }

  void _startRace() {
    audio.playSfx(Sfx.raceStart);
    final RaceResult result = game.resolveRace();
    // Player lane on top, opponents beneath (keeps the player easy to track).
    final RacerResult player = result.racers.firstWhere((r) => r.isPlayer);
    final List<RacerResult> others = result.racers
        .where((r) => !r.isPlayer)
        .toList();
    setState(() {
      _result = result;
      _lanes = [player, ...others];
      _phase = _Phase.racing;
      _rewardApplied = false;
    });
    _run
      ..duration = result.duration
      ..forward(from: 0);
    _stride.repeat();
  }

  void _skip() {
    _run.animateTo(1.0, duration: const Duration(milliseconds: 250));
  }

  Future<void> _onRaceComplete() async {
    _stride.stop();
    if (_rewardApplied) return;
    _rewardApplied = true;
    final RaceResult result = _result!;
    game.applyRaceResult(result);
    setState(() => _phase = _Phase.done);
    if (result.playerWon) {
      _confetti.play();
      audio.playSfx(Sfx.win);
    } else {
      audio.playSfx(Sfx.coin);
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    await _showResultDialog(result);
  }

  Future<void> _showResultDialog(RaceResult result) async {
    final double s = context.scale;
    final bool won = result.playerWon;
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      // The player must tap Back or Race Again -- tapping outside the card
      // (or the Android back gesture) must not silently dismiss the result.
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(20 * s),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 460 * s),
                child: GamePanel(
                  padding: EdgeInsets.all(22 * s),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (won)
                        Image.asset(A.trophy, width: 84 * s, height: 84 * s),
                      Text(
                        won ? 'Victory!' : _placeText(result.playerPlacement),
                        style: fredoka(
                          26 * s,
                          weight: 700,
                          color: won
                              ? AppColors.greenDeep
                              : AppColors.primaryDeep,
                        ),
                      ),
                      SizedBox(height: 6 * s),
                      Text(
                        'You finished ${_ordinal(result.playerPlacement)} of ${result.racers.length}',
                        style: fredoka(
                          15 * s,
                          weight: 500,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      SizedBox(height: 12 * s),
                      if (result.reward.coins > 0)
                        _rewardRow(A.coin, result.reward.coins, s),
                      if (result.reward.eggs > 0)
                        _rewardRow(A.egg, result.reward.eggs, s),
                      SizedBox(height: 16 * s),
                      Row(
                        children: [
                          Expanded(
                            child: PrimaryButton(
                              label: 'Back',
                              gradient: AppGradients.woodPanel,
                              onTap: () {
                                Navigator.of(context).pop();
                                Navigator.of(context).maybePop();
                              },
                            ),
                          ),
                          SizedBox(width: 12 * s),
                          Expanded(
                            child: PrimaryButton(
                              label: 'Race Again',
                              icon: Icons.replay_rounded,
                              gradient: AppGradients.greenButton,
                              onTap: () {
                                Navigator.of(context).pop();
                                setState(() => _phase = _Phase.ready);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rewardRow(String icon, double amount, double s) => Padding(
    padding: EdgeInsets.symmetric(vertical: 4 * s),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(icon, width: 30 * s, height: 30 * s),
        SizedBox(width: 8 * s),
        Text(
          '+${formatNum(amount)}',
          style: fredoka(22 * s, weight: 700, color: AppColors.ink),
        ),
      ],
    ),
  );

  String _placeText(int p) => p == 1 ? 'Victory!' : 'Race Over';
  String _ordinal(int n) {
    switch (n) {
      case 1:
        return '1st';
      case 2:
        return '2nd';
      case 3:
        return '3rd';
      default:
        return '${n}th';
    }
  }

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return Stack(
      children: [
        GameScaffold(
          title: 'Rally Race',
          titleIcon: Icons.sports_score_rounded,
          background: A.bgHorizontal2,
          currencies: const [Currency.coins, Currency.eggs],
          body: Column(
            children: [
              Expanded(child: _buildArena(s)),
              SizedBox(height: 12 * s),
              _buildControls(s),
            ],
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confetti,
            blastDirection: math.pi / 2,
            emissionFrequency: 0.05,
            numberOfParticles: 20,
            maxBlastForce: 24,
            minBlastForce: 8,
            gravity: 0.3,
            colors: const [
              AppColors.gold,
              AppColors.primary,
              AppColors.green,
              AppColors.blue,
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildArena(double s) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.woodDark, width: 5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 0,
            offset: Offset(0, 6),
          ),
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(A.track, fit: BoxFit.cover),
            Container(color: Colors.black.withValues(alpha: 0.06)),
            if (_phase == _Phase.ready)
              _buildReadyOverlay(s)
            else
              _buildLanes(s),
          ],
        ),
      ),
    );
  }

  Widget _buildReadyOverlay(double s) {
    return Center(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Scale everything to the arena's actual height so the card never
          // overflows on shorter landscape screens (e.g. iPhone SE).
          final double maxH = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 260;
          final double roosterSize = (maxH * 0.36).clamp(56.0, 110.0 * s);
          final double vPad = (maxH * 0.06).clamp(8.0, 18.0 * s);

          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: GamePanel(
                padding: EdgeInsets.symmetric(
                  horizontal: 26 * s,
                  vertical: vPad,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RoosterImage(tint: game.breed.tint, size: roosterSize),
                    Text(
                      game.breed.name,
                      style: fredoka(20 * s, weight: 700, color: AppColors.ink),
                    ),
                    SizedBox(height: 4 * s),
                    Text(
                      'Power ${formatNum(game.playerPower)}  •  Rank #${game.leaderboardRank}',
                      style: fredoka(
                        14 * s,
                        weight: 500,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    SizedBox(height: 6 * s),
                    Text(
                      'Beat 3 rivals across the ridge!',
                      style: fredoka(
                        13 * s,
                        weight: 400,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLanes(double s) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double h = constraints.maxHeight;
        final double w = constraints.maxWidth;
        final int n = _lanes.length;
        final double laneH = h / n;
        final double roosterSize = (laneH * 0.82).clamp(28.0, 120.0);
        const double flagW = 16.0;
        final double travel = (w - roosterSize - flagW - 8).clamp(1.0, w);

        return AnimatedBuilder(
          animation: Listenable.merge([_run, _stride]),
          builder: (context, _) {
            final double winnerTime = _lanes
                .map((r) => r.finishTime)
                .reduce((a, b) => a < b ? a : b);
            final double t = Curves.easeInOut.transform(_run.value);
            final bool wingsUp = _stride.value < 0.5;

            return Stack(
              children: [
                // Finish flag on the right.
                Positioned(
                  right: 2,
                  top: 0,
                  bottom: 0,
                  child: CustomPaint(
                    size: Size(flagW, h),
                    painter: _CheckeredFlagPainter(),
                  ),
                ),
                for (int i = 0; i < n; i++)
                  _buildLaneRacer(
                    _lanes[i],
                    i,
                    laneH,
                    roosterSize,
                    travel,
                    winnerTime,
                    t,
                    wingsUp,
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildLaneRacer(
    RacerResult racer,
    int lane,
    double laneH,
    double roosterSize,
    double travel,
    double winnerTime,
    double t,
    bool wingsUp,
  ) {
    final double endFrac = winnerTime / racer.finishTime; // winner == 1.0
    final double progress = (endFrac * t).clamp(0.0, 1.0);
    final double left = progress * travel;
    final double bob = _phase == _Phase.racing
        ? math.sin(t * math.pi * 12 + lane) * 3
        : 0;
    final double top = lane * laneH + (laneH - roosterSize) / 2 + bob;

    return Positioned(
      left: 4 + left,
      top: top,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (racer.isPlayer)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.primaryDeep,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'YOU',
                style: fredoka(9, weight: 700, color: Colors.white),
              ),
            ),
          RoosterImage(tint: racer.tint, size: roosterSize, wingsUp: wingsUp),
        ],
      ),
    );
  }

  Widget _buildControls(double s) {
    switch (_phase) {
      case _Phase.ready:
        return SizedBox(
          width: double.infinity,
          child: PrimaryButton(
            label: 'START RACE',
            iconWidget: Image.asset(A.trophy, width: 26 * s, height: 26 * s),
            height: 58,
            fontSize: 20,
            sfx: null,
            onTap: _startRace,
          ),
        );
      case _Phase.racing:
        return SizedBox(
          width: double.infinity,
          child: PrimaryButton(
            label: 'Skip',
            icon: Icons.fast_forward_rounded,
            gradient: AppGradients.woodPanel,
            height: 50,
            fontSize: 17,
            onTap: _skip,
          ),
        );
      case _Phase.done:
        return SizedBox(height: 50 * s);
    }
  }
}

class _CheckeredFlagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double cell = 8;
    final Paint dark = Paint()..color = const Color(0xFF2A2A2A);
    final Paint light = Paint()..color = Colors.white;
    final int rows = (size.height / cell).ceil();
    final int cols = (size.width / cell).ceil();
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final bool even = (r + c) % 2 == 0;
        canvas.drawRect(
          Rect.fromLTWH(c * cell, r * cell, cell, cell),
          even ? dark : light,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckeredFlagPainter oldDelegate) => false;
}
