import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/audio_service.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../core/models.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class RosterScreen extends StatelessWidget {
  const RosterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    final int cols = context.isTablet ? 4 : 3;
    return GameScaffold(
      title: 'Roster',
      titleIcon: Icons.pets_rounded,
      background: A.bgVertical,
      currencies: const [Currency.coins, Currency.eggs],
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          return GridView.builder(
            padding: EdgeInsets.only(bottom: 6 * s),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: 12 * s,
              crossAxisSpacing: 12 * s,
              childAspectRatio: 0.72,
            ),
            itemCount: kBreeds.length,
            itemBuilder: (context, i) => _BreedCard(breed: kBreeds[i], s: s),
          );
        },
      ),
    );
  }
}

class _BreedCard extends StatelessWidget {
  const _BreedCard({required this.breed, required this.s});
  final RoosterBreed breed;
  final double s;

  @override
  Widget build(BuildContext context) {
    final bool unlocked = game.unlockedBreeds.contains(breed.id);
    final bool selected = game.selectedBreedId == breed.id;
    final bool affordable = game.amountOf(breed.priceCurrency) >= breed.price;

    return Container(
      padding: EdgeInsets.all(10 * s),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppColors.greenDeep : Colors.white.withValues(alpha: 0.35),
          width: selected ? 3 : 1.5,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: unlocked ? 1 : 0.35,
                  child: RoosterImage(
                    tint: unlocked ? breed.tint : const Color(0xFF6B6B6B),
                    size: 200 * s,
                  ),
                ),
                if (!unlocked)
                  Icon(Icons.lock_rounded,
                      color: AppColors.ink.withValues(alpha: 0.8), size: 34 * s),
                if (selected)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.all(4 * s),
                      decoration: const BoxDecoration(
                        color: AppColors.greenDeep,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.check_rounded, color: Colors.white, size: 16 * s),
                    ),
                  ),
              ],
            ),
          ),
          FittedBox(
            child: Text(breed.name,
                style: fredoka(14 * s, weight: 700, color: AppColors.ink)),
          ),
          SizedBox(height: 4 * s),
          _MultRow(breed: breed, s: s),
          SizedBox(height: 8 * s),
          _action(context, unlocked, selected, affordable),
        ],
      ),
    );
  }

  Widget _action(BuildContext context, bool unlocked, bool selected, bool affordable) {
    if (selected) {
      return Container(
        height: 40 * s,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.greenDeep.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text('Active',
            style: fredoka(15 * s, weight: 700, color: AppColors.greenDeep)),
      );
    }
    if (unlocked) {
      return SizedBox(
        width: double.infinity,
        child: PrimaryButton(
          label: 'Select',
          height: 40,
          fontSize: 15,
          onTap: () => game.selectBreed(breed.id),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: PrimaryButton(
        label: formatNum(breed.price),
        iconWidget: Image.asset(breed.priceCurrency.icon, width: 18 * s, height: 18 * s),
        gradient: AppGradients.goldButton,
        textColor: AppColors.ink,
        enabled: affordable,
        height: 40,
        fontSize: 15,
        sfx: Sfx.coin,
        onTap: () {
          if (game.unlockBreed(breed.id)) {
            game.selectBreed(breed.id);
          }
        },
      ),
    );
  }
}

class _MultRow extends StatelessWidget {
  const _MultRow({required this.breed, required this.s});
  final RoosterBreed breed;
  final double s;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, double mul, Color color) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 5 * s, vertical: 2 * s),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('$label ${(mul * 100 - 100).toStringAsFixed(0)}%',
            style: fredoka(9 * s, weight: 600, color: color)),
      );
    }

    return Wrap(
      spacing: 3 * s,
      runSpacing: 3 * s,
      alignment: WrapAlignment.center,
      children: [
        chip('S', breed.speedMul, AppColors.primaryDeep),
        chip('E', breed.staminaMul, AppColors.danger),
        chip('A', breed.accelMul, AppColors.blue),
      ],
    );
  }
}
