import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../core/models.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    final int cols = context.isTablet ? 3 : 2;
    return GameScaffold(
      title: 'Achievements',
      titleIcon: Icons.emoji_events_rounded,
      background: A.bgHorizontal2,
      currencies: const [Currency.coins, Currency.eggs],
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          return GridView.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: 10 * s,
              crossAxisSpacing: 10 * s,
              mainAxisExtent: 108 * s,
            ),
            itemCount: kAchievements.length,
            itemBuilder: (context, i) =>
                _AchievementCard(achievement: kAchievements[i], s: s),
          );
        },
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.achievement, required this.s});
  final Achievement achievement;
  final double s;

  @override
  Widget build(BuildContext context) {
    final bool unlocked = game.isAchievementUnlocked(achievement.id);
    final double progress = game.achievementProgress(achievement);

    return Container(
      padding: EdgeInsets.all(10 * s),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unlocked ? AppColors.gold : Colors.white.withValues(alpha: 0.35),
          width: unlocked ? 2.5 : 1.5,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x2A000000), blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(9 * s),
            decoration: BoxDecoration(
              color: (unlocked ? AppColors.gold : AppColors.inkSoft)
                  .withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              unlocked ? Icons.check_circle_rounded : achievement.icon,
              color: unlocked ? AppColors.greenDeep : AppColors.inkSoft,
              size: 28 * s,
            ),
          ),
          SizedBox(width: 10 * s),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(achievement.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: fredoka(15 * s, weight: 700, color: AppColors.ink)),
                Text(achievement.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: fredoka(11 * s, weight: 400, color: AppColors.inkSoft)),
                SizedBox(height: 6 * s),
                _ProgressBar(progress: progress, s: s),
                SizedBox(height: 5 * s),
                Row(
                  children: [
                    Image.asset(achievement.rewardCurrency.icon,
                        width: 16 * s, height: 16 * s),
                    SizedBox(width: 4 * s),
                    Text('+${formatNum(achievement.rewardAmount)}',
                        style: fredoka(12 * s, weight: 600, color: AppColors.primaryDeep)),
                    const Spacer(),
                    if (!unlocked)
                      Text('${(progress * 100).toStringAsFixed(0)}%',
                          style: fredoka(11 * s, weight: 600, color: AppColors.inkSoft)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress, required this.s});
  final double progress;
  final double s;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 7 * s,
        color: AppColors.ink.withValues(alpha: 0.12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: progress.clamp(0.0, 1.0),
            child: Container(
              decoration: const BoxDecoration(gradient: AppGradients.goldButton),
            ),
          ),
        ),
      ),
    );
  }
}
