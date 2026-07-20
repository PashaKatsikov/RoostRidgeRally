import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/audio_service.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'achievements_screen.dart';
import 'how_to_play_screen.dart';
import 'leaderboard_screen.dart';
import 'race_screen.dart';
import 'roster_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'training_screen.dart';
import 'wheel_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final List<_Floater> _floaters = [];
  int _floaterId = 0;
  double _bounce = 1.0;

  @override
  void initState() {
    super.initState();
    audio.playMenuMusic();
  }

  void _onTapFeed(TapDownDetails d) {
    game.tap();
    audio.playSfx(Sfx.tap);
    setState(() {
      _bounce = 0.92;
      _floaters.add(
        _Floater(
          id: _floaterId++,
          position: d.localPosition,
          text: '+${formatNum(game.tapValue)}',
        ),
      );
    });
    Future<void>.delayed(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _bounce = 1.0);
    });
  }

  void _removeFloater(int id) {
    if (!mounted) return;
    setState(() => _floaters.removeWhere((f) => f.id == id));
  }

  void _go(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return GameScaffold(
      title: 'Roost Ridge Rally',
      titleIcon: Icons.landscape_rounded,
      showBack: false,
      background: A.bgHorizontal,
      trailing: CircleIconButton(
        icon: Icons.help_outline_rounded,
        onTap: () => _go(const HowToPlayScreen()),
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 5, child: _buildTapArea(s)),
          SizedBox(width: 14 * s),
          Expanded(flex: 6, child: _buildNav(s)),
        ],
      ),
    );
  }

  Widget _buildTapArea(double s) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        return GamePanel(
          padding: EdgeInsets.all(14 * s),
          child: Column(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: _onTapFeed,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Soft glow disc behind the rooster.
                      Container(
                        width: 200 * s,
                        height: 200 * s,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.gold.withValues(alpha: 0.35),
                              AppColors.gold.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                      AnimatedScale(
                        scale: _bounce,
                        duration: const Duration(milliseconds: 90),
                        child: RoosterImage(
                          tint: game.breed.tint,
                          size: 190 * s,
                        ),
                      ),
                      Positioned(
                        bottom: 6 * s,
                        child: Text(
                          'Tap to feed!',
                          style: fredoka(
                            15 * s,
                            weight: 600,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                      for (final f in _floaters)
                        _FloatingText(
                          key: ValueKey(f.id),
                          data: f,
                          onDone: () => _removeFloater(f.id),
                        ),
                    ],
                  ),
                ),
              ),
              _CoopBar(s: s),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNav(double s) {
    final List<_Dest> dests = [
      _Dest(
        'Train',
        Icons.fitness_center_rounded,
        AppColors.primary,
        () => _go(const TrainingScreen()),
      ),
      _Dest(
        'Roster',
        Icons.pets_rounded,
        AppColors.green,
        () => _go(const RosterScreen()),
      ),
      _Dest(
        'Shop',
        Icons.storefront_rounded,
        AppColors.purple,
        () => _go(const ShopScreen()),
      ),
      _Dest(
        'Daily Spin',
        Icons.casino_rounded,
        AppColors.blue,
        () => _go(const WheelScreen()),
      ),
      _Dest(
        'Ranks',
        Icons.leaderboard_rounded,
        AppColors.gold,
        () => _go(const LeaderboardScreen()),
      ),
      _Dest(
        'Awards',
        Icons.emoji_events_rounded,
        AppColors.primaryDeep,
        () => _go(const AchievementsScreen()),
      ),
    ];

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: PrimaryButton(
            label: 'RACE',
            iconWidget: Image.asset(A.trophy, width: 30 * s, height: 30 * s),
            height: 64,
            fontSize: 24,
            onTap: () => _go(const RaceScreen()),
          ),
        ),
        SizedBox(height: 12 * s),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const int cols = 3;
              const double spacing = 12;
              final double cellW =
                  (constraints.maxWidth - spacing * (cols - 1) * s) / cols;
              final double cellH = (constraints.maxHeight - spacing * s) / 2;
              final double ratio = cellW / cellH.clamp(1.0, double.infinity);
              return GridView.count(
                crossAxisCount: cols,
                mainAxisSpacing: spacing * s,
                crossAxisSpacing: spacing * s,
                childAspectRatio: ratio,
                physics: const NeverScrollableScrollPhysics(),
                children: [for (final d in dests) _NavCard(dest: d, s: s)],
              );
            },
          ),
        ),
        SizedBox(height: 12 * s),
        SizedBox(
          width: double.infinity,
          child: PrimaryButton(
            label: 'Settings',
            icon: Icons.settings_rounded,
            gradient: AppGradients.woodPanel,
            height: 46,
            fontSize: 16,
            onTap: () => _go(const SettingsScreen()),
          ),
        ),
      ],
    );
  }
}

class _CoopBar extends StatelessWidget {
  const _CoopBar({required this.s});
  final double s;

  @override
  Widget build(BuildContext context) {
    final bool canUpgrade = game.coins >= game.coopUpgradeCost;
    return Container(
      padding: EdgeInsets.all(10 * s),
      decoration: BoxDecoration(
        gradient: AppGradients.parchmentPanel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.panelStroke, width: 1.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44000000),
            blurRadius: 0,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Image.asset(A.grain, width: 30 * s, height: 30 * s),
          SizedBox(width: 8 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Coop Lv ${game.coopLevel}',
                  style: fredoka(15 * s, weight: 700, color: AppColors.ink),
                ),
                Text(
                  '+${formatNum(game.grainPerSec)}/s  •  +${formatNum(game.tapValue)}/tap',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: fredoka(12 * s, weight: 500, color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
          SizedBox(width: 8 * s),
          PrimaryButton(
            label: formatNum(game.coopUpgradeCost),
            iconWidget: Image.asset(A.coin, width: 20 * s, height: 20 * s),
            gradient: AppGradients.greenButton,
            enabled: canUpgrade,
            height: 44,
            fontSize: 15,
            sfx: Sfx.upgrade,
            onTap: () => game.upgradeCoop(),
          ),
        ],
      ),
    );
  }
}

class _Dest {
  _Dest(this.label, this.icon, this.color, this.onTap);
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class _NavCard extends StatelessWidget {
  const _NavCard({required this.dest, required this.s});
  final _Dest dest;
  final double s;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        game.hapt();
        dest.onTap();
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: AppGradients.parchmentPanel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.panelStroke, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55000000),
              blurRadius: 0,
              offset: Offset(0, 5),
            ),
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 9,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(8 * s),
                decoration: BoxDecoration(
                  color: dest.color.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: dest.color.withValues(alpha: 0.45),
                    width: 1.4,
                  ),
                ),
                child: Icon(dest.icon, color: dest.color, size: 23 * s),
              ),
              SizedBox(height: 6 * s),
              Flexible(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4 * s),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      dest.label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: fredoka(
                        18 * s,
                        weight: 700,
                        color: AppColors.ink,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Floater {
  _Floater({required this.id, required this.position, required this.text});
  final int id;
  final Offset position;
  final String text;
}

class _FloatingText extends StatefulWidget {
  const _FloatingText({super.key, required this.data, required this.onDone});
  final _Floater data;
  final VoidCallback onDone;

  @override
  State<_FloatingText> createState() => _FloatingTextState();
}

class _FloatingTextState extends State<_FloatingText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final double _drift;

  @override
  void initState() {
    super.initState();
    _drift = (math.Random().nextDouble() - 0.5) * 40;
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final double t = _c.value;
        return Positioned(
          left: widget.data.position.dx + _drift * t,
          top: widget.data.position.dy - 70 * t,
          child: Opacity(
            opacity: (1 - t).clamp(0.0, 1.0),
            child: Text(
              widget.data.text,
              style: fredoka(
                22 * s,
                weight: 700,
                color: AppColors.greenDeep,
                shadows: kTextGlow,
              ),
            ),
          ),
        );
      },
    );
  }
}
