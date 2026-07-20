import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class _Tip {
  const _Tip(this.icon, this.color, this.title, this.body);
  final IconData icon;
  final Color color;
  final String title;
  final String body;
}

const List<_Tip> _tips = [
  _Tip(
    Icons.touch_app_rounded,
    AppColors.primary,
    'Feed Your Rooster',
    'Tap the rooster on the Hub screen to collect grain by hand. '
        'Your Coop also produces a little grain every second on its own -- '
        'upgrade the Coop to boost both.',
  ),
  _Tip(
    Icons.fitness_center_rounded,
    AppColors.primaryDeep,
    'Train Your Stats',
    'Spend grain on Speed, Stamina and Acceleration in Training. Higher '
        'stats mean more Power, and Power decides how well you do in races.',
  ),
  _Tip(
    Icons.sports_score_rounded,
    AppColors.greenDeep,
    'Race for Coins & Eggs',
    'Races resolve automatically based on Power plus a little luck. '
        'Placing higher pays out more coins, and 1st place has a solid '
        'chance to drop a rare egg. Race often -- it is your main income!',
  ),
  _Tip(
    Icons.pets_rounded,
    AppColors.green,
    'Collect Roosters',
    'Unlock new breeds in the Roster with coins or eggs. Each breed has its '
        'own Speed/Stamina/Acceleration bonuses and a unique color -- pick '
        'the one that fits your playstyle and switch anytime for free.',
  ),
  _Tip(
    Icons.storefront_rounded,
    AppColors.purple,
    'Open Chests',
    'The Shop sells three chests for coins or eggs, each with better odds '
        'at bigger rewards -- and the Roost Vault can drop a brand new '
        'rooster breed outright.',
  ),
  _Tip(
    Icons.casino_rounded,
    AppColors.blue,
    'Spin Once a Day',
    'The Daily Spin gives one free prize every day -- grain, coins or '
        'golden eggs, including a rare Jackpot. It always resets at midnight, '
        'so check in daily.',
  ),
  _Tip(
    Icons.leaderboard_rounded,
    AppColors.gold,
    'Climb the Ridge Ranks',
    'Rivals on the leaderboard scale to your own progress: some are always '
        'a little behind you, some a little ahead. Keep training and racing '
        'to close the gap and claim #1.',
  ),
  _Tip(
    Icons.emoji_events_rounded,
    AppColors.danger,
    'Earn Achievements',
    'Achievements unlock automatically as you play and hand out bonus '
        'grain, coins or eggs -- keep an eye on the banner at the top of '
        'the screen.',
  ),
  _Tip(
    Icons.auto_awesome_rounded,
    AppColors.purple,
    'Ascend for Permanent Power',
    'Once you have earned enough lifetime coins, Ridge Ascension in '
        'Settings lets you reset your grain, coins and training for a '
        'permanent +10% bonus per point -- your roosters and awards are '
        'always kept.',
  ),
];

class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    final int cols = context.isTablet ? 2 : 1;
    return GameScaffold(
      title: 'How to Play',
      titleIcon: Icons.help_outline_rounded,
      background: A.bgHorizontal2,
      currencies: const [],
      body: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: 10 * s,
          crossAxisSpacing: 10 * s,
          mainAxisExtent: cols == 1 ? 108 * s : 138 * s,
        ),
        itemCount: _tips.length,
        itemBuilder: (context, i) => _TipCard(tip: _tips[i], s: s),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip, required this.s});
  final _Tip tip;
  final double s;

  @override
  Widget build(BuildContext context) {
    return GamePanel(
      padding: EdgeInsets.all(12 * s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(9 * s),
            decoration: BoxDecoration(
              color: tip.color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(tip.icon, color: tip.color, size: 24 * s),
          ),
          SizedBox(width: 10 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tip.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: fredoka(15 * s, weight: 700, color: AppColors.ink)),
                SizedBox(height: 3 * s),
                Flexible(
                  child: Text(
                    tip.body,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: fredoka(12 * s, weight: 400, color: AppColors.inkSoft, height: 1.25),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
