import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/audio_service.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../core/models.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class TrainingScreen extends StatelessWidget {
  const TrainingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return GameScaffold(
      title: 'Training',
      titleIcon: Icons.fitness_center_rounded,
      background: A.bgHorizontal,
      currencies: const [Currency.grain, Currency.coins],
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 4, child: _buildSummary(s)),
              SizedBox(width: 14 * s),
              Expanded(flex: 6, child: _buildUpgrades(context, s)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummary(double s) {
    return GamePanel(
      padding: EdgeInsets.all(14 * s),
      child: Column(
        children: [
          Expanded(
            child: FittedBox(
              child: RoosterImage(tint: game.breed.tint, size: 170 * s),
            ),
          ),
          SizedBox(height: 6 * s),
          Text(game.breed.name,
              style: fredoka(18 * s, weight: 700, color: AppColors.ink)),
          SizedBox(height: 8 * s),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 8 * s),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.speed_rounded, color: AppColors.primaryDeep, size: 22 * s),
                SizedBox(width: 8 * s),
                Text('Power ${formatNum(game.playerPower)}',
                    style: fredoka(18 * s, weight: 700, color: AppColors.primaryDeep)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpgrades(BuildContext context, double s) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              for (final k in StatKind.values) ...[
                _StatCard(kind: k, s: s),
                SizedBox(height: 10 * s),
              ],
              _CoopCard(s: s),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.kind, required this.s});
  final StatKind kind;
  final double s;

  @override
  Widget build(BuildContext context) {
    final double cost = game.statUpgradeCost(kind);
    final bool canAfford = game.grain >= cost;
    return GamePanel(
      padding: EdgeInsets.all(12 * s),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10 * s),
            decoration: BoxDecoration(
              color: kind.color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(kind.icon, color: kind.color, size: 26 * s),
          ),
          SizedBox(width: 12 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${kind.label}  •  Lv ${game.statLevel(kind)}',
                    style: fredoka(16 * s, weight: 700, color: AppColors.ink)),
                SizedBox(height: 4 * s),
                Text('Value ${formatNum(game.statValue(kind))}',
                    style: fredoka(13 * s, weight: 500, color: AppColors.inkSoft)),
              ],
            ),
          ),
          SizedBox(width: 8 * s),
          PrimaryButton(
            label: formatNum(cost),
            iconWidget: Image.asset(A.grain, width: 20 * s, height: 20 * s),
            enabled: canAfford,
            height: 46,
            fontSize: 15,
            sfx: Sfx.upgrade,
            onTap: () => game.upgradeStat(kind),
          ),
        ],
      ),
    );
  }
}

class _CoopCard extends StatelessWidget {
  const _CoopCard({required this.s});
  final double s;

  @override
  Widget build(BuildContext context) {
    final double cost = game.coopUpgradeCost;
    final bool canAfford = game.coins >= cost;
    return GamePanel(
      padding: EdgeInsets.all(12 * s),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10 * s),
            decoration: BoxDecoration(
              color: AppColors.green.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.home_rounded, color: AppColors.greenDeep, size: 26 * s),
          ),
          SizedBox(width: 12 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Coop  •  Lv ${game.coopLevel}',
                    style: fredoka(16 * s, weight: 700, color: AppColors.ink)),
                SizedBox(height: 4 * s),
                Text('Feeds +${formatNum(game.grainPerSec)} grain/s',
                    style: fredoka(13 * s, weight: 500, color: AppColors.inkSoft)),
              ],
            ),
          ),
          SizedBox(width: 8 * s),
          PrimaryButton(
            label: formatNum(cost),
            iconWidget: Image.asset(A.coin, width: 20 * s, height: 20 * s),
            gradient: AppGradients.greenButton,
            enabled: canAfford,
            height: 46,
            fontSize: 15,
            sfx: Sfx.upgrade,
            onTap: () => game.upgradeCoop(),
          ),
        ],
      ),
    );
  }
}
