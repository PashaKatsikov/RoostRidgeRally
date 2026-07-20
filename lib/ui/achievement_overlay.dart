import 'dart:async';

import 'package:flutter/material.dart';

import '../core/audio_service.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../core/models.dart';
import 'theme.dart';

/// Listens to the game and shows a transient banner whenever an achievement is
/// unlocked. Mounted above the navigator so it appears on every screen.
class AchievementOverlay extends StatefulWidget {
  const AchievementOverlay({super.key});

  @override
  State<AchievementOverlay> createState() => _AchievementOverlayState();
}

class _AchievementOverlayState extends State<AchievementOverlay> {
  Achievement? _current;
  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    game.addListener(_onGameChanged);
  }

  @override
  void dispose() {
    game.removeListener(_onGameChanged);
    _timer?.cancel();
    super.dispose();
  }

  void _onGameChanged() {
    if (_current == null && game.achievementQueue.isNotEmpty) {
      _showNext();
    }
  }

  void _showNext() {
    final Achievement? next = game.takeNextAchievement();
    if (next == null) return;
    setState(() {
      _current = next;
      _visible = true;
    });
    audio.playSfx(Sfx.achievement);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      setState(() => _visible = false);
      Timer(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        setState(() => _current = null);
        if (game.achievementQueue.isNotEmpty) _showNext();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final Achievement? a = _current;
    if (a == null) return const SizedBox.shrink();
    final double s = context.scale;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: AnimatedSlide(
            offset: _visible ? Offset.zero : const Offset(0, -1.5),
            duration: const Duration(milliseconds: 340),
            curve: Curves.easeOutBack,
            child: AnimatedOpacity(
              opacity: _visible ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: Container(
                margin: EdgeInsets.only(top: 8 * s),
                padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 10 * s),
                decoration: BoxDecoration(
                  gradient: AppGradients.goldButton,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x55000000), blurRadius: 12, offset: Offset(0, 4)),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(a.icon, color: AppColors.ink, size: 26 * s),
                    SizedBox(width: 10 * s),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Achievement Unlocked!',
                            style: fredoka(12 * s, weight: 600, color: AppColors.primaryDeep)),
                        Text(a.title,
                            style: fredoka(16 * s, weight: 700, color: AppColors.ink)),
                      ],
                    ),
                    SizedBox(width: 12 * s),
                    Text(
                      '+${formatNum(a.rewardAmount)} ${a.rewardCurrency.label}',
                      style: fredoka(14 * s, weight: 600, color: AppColors.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
