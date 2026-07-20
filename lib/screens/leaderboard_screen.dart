import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../core/models.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class _Row {
  _Row(this.name, this.power, this.isPlayer);
  final String name;
  final double power;
  final bool isPlayer;
}

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return GameScaffold(
      title: 'Ridge Ranks',
      titleIcon: Icons.leaderboard_rounded,
      background: A.bgHorizontal,
      currencies: const [Currency.eggs],
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          final List<_Row> rows = [
            for (final e in kLadder) _Row(e.name, game.rivalPower(e), false),
            _Row('You', game.playerPower, true),
          ]..sort((a, b) => b.power.compareTo(a.power));

          return Column(
            children: [
              _buildHeader(s, rows),
              SizedBox(height: 10 * s),
              Expanded(
                child: GamePanel(
                  padding: EdgeInsets.all(8 * s),
                  child: ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => Divider(
                        height: 1, color: AppColors.ink.withValues(alpha: 0.08)),
                    itemBuilder: (context, i) =>
                        _buildRow(context, rows[i], i + 1, s),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(double s, List<_Row> rows) {
    final int rank = rows.indexWhere((r) => r.isPlayer) + 1;
    return GamePanel(
      color: AppColors.panelDark,
      padding: EdgeInsets.symmetric(horizontal: 18 * s, vertical: 12 * s),
      child: Row(
        children: [
          Image.asset(A.trophy, width: 40 * s, height: 40 * s),
          SizedBox(width: 12 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Your Global Rank',
                    style: fredoka(13 * s, weight: 500, color: AppColors.creamDim)),
                Text('#$rank of ${rows.length}',
                    style: fredoka(22 * s, weight: 700, color: AppColors.cream)),
              ],
            ),
          ),
          Text('Power ${formatNum(game.playerPower)}',
              style: fredoka(15 * s, weight: 600, color: AppColors.gold)),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, _Row row, int rank, double s) {
    final Color? medal = switch (rank) {
      1 => AppColors.gold,
      2 => const Color(0xFFC0C0C0),
      3 => const Color(0xFFCD7F32),
      _ => null,
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 8 * s),
      decoration: BoxDecoration(
        color: row.isPlayer
            ? AppColors.green.withValues(alpha: 0.22)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34 * s,
            child: medal != null
                ? Icon(Icons.emoji_events_rounded, color: medal, size: 26 * s)
                : Text('$rank',
                    textAlign: TextAlign.center,
                    style: fredoka(16 * s, weight: 700, color: AppColors.inkSoft)),
          ),
          SizedBox(width: 8 * s),
          Icon(row.isPlayer ? Icons.person_rounded : Icons.pets_rounded,
              color: row.isPlayer ? AppColors.greenDeep : AppColors.inkSoft,
              size: 22 * s),
          SizedBox(width: 8 * s),
          Expanded(
            child: Text(row.isPlayer ? 'You' : row.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: fredoka(16 * s,
                    weight: row.isPlayer ? 700 : 500,
                    color: row.isPlayer ? AppColors.greenDeep : AppColors.ink)),
          ),
          Text(formatNum(row.power),
              style: fredoka(15 * s, weight: 600, color: AppColors.primaryDeep)),
        ],
      ),
    );
  }
}
