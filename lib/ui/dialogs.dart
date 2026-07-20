import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/audio_service.dart';
import '../core/format.dart';
import '../core/models.dart';
import 'theme.dart';
import 'widgets.dart';

class _RewardRow extends StatelessWidget {
  const _RewardRow({required this.currency, required this.amount});
  final Currency currency;
  final double amount;

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5 * s),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(currency.icon, width: 34 * s, height: 34 * s),
          SizedBox(width: 10 * s),
          Text('+${formatNum(amount)}',
              style: fredoka(24 * s, weight: 700, color: AppColors.ink)),
          SizedBox(width: 8 * s),
          Text(currency.label,
              style: fredoka(16 * s, weight: 500, color: AppColors.inkSoft)),
        ],
      ),
    );
  }
}

/// Shows a celebratory reward popup for chests, the wheel, etc.
Future<void> showRewardDialog(
  BuildContext context, {
  required String title,
  required Reward reward,
  String? breedName,
}) {
  audio.playSfx(reward.breedId != null ? Sfx.achievement : Sfx.coin);
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (context) {
      final double s = context.scale;
      return Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 420 * s),
            child: Padding(
              padding: EdgeInsets.all(24 * s),
              child: GamePanel(
                padding: EdgeInsets.all(22 * s),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        textAlign: TextAlign.center,
                        style: fredoka(24 * s, weight: 700, color: AppColors.primaryDeep)),
                    SizedBox(height: 14 * s),
                    if (reward.breedId != null) ...[
                      RoosterImage(
                        tint: breedById(reward.breedId!).tint,
                        size: 92 * s,
                      ),
                      SizedBox(height: 8 * s),
                      Text('New Rooster Unlocked!',
                          style: fredoka(17 * s, weight: 600, color: AppColors.green)),
                      Text(breedName ?? breedById(reward.breedId!).name,
                          style: fredoka(20 * s, weight: 700, color: AppColors.ink)),
                    ],
                    if (reward.coins > 0)
                      _RewardRow(currency: Currency.coins, amount: reward.coins),
                    if (reward.grain > 0)
                      _RewardRow(currency: Currency.grain, amount: reward.grain),
                    if (reward.eggs > 0)
                      _RewardRow(currency: Currency.eggs, amount: reward.eggs),
                    SizedBox(height: 16 * s),
                    PrimaryButton(
                      label: 'Collect',
                      icon: Icons.check_rounded,
                      gradient: AppGradients.greenButton,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ).animate().scale(
            duration: 260.ms,
            curve: Curves.easeOutBack,
            begin: const Offset(0.7, 0.7),
            end: const Offset(1, 1),
          );
    },
  );
}

/// Generic confirm dialog. Resolves to true when confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool danger = false,
}) async {
  final double s = context.scale;
  final bool? result = await showDialog<bool>(
    context: context,
    builder: (context) {
      return Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 440 * s),
            child: Padding(
              padding: EdgeInsets.all(24 * s),
              child: GamePanel(
                padding: EdgeInsets.all(22 * s),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        textAlign: TextAlign.center,
                        style: fredoka(22 * s, weight: 700, color: AppColors.ink)),
                    SizedBox(height: 10 * s),
                    Text(message,
                        textAlign: TextAlign.center,
                        style: fredoka(15 * s, weight: 400, color: AppColors.inkSoft)),
                    SizedBox(height: 18 * s),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: cancelLabel,
                            gradient: const LinearGradient(
                              colors: [Color(0xFFBDA893), Color(0xFF9C8571)],
                            ),
                            onTap: () => Navigator.of(context).pop(false),
                          ),
                        ),
                        SizedBox(width: 12 * s),
                        Expanded(
                          child: PrimaryButton(
                            label: confirmLabel,
                            gradient: danger
                                ? const LinearGradient(
                                    colors: [Color(0xFFE86A6A), Color(0xFFC53030)],
                                  )
                                : AppGradients.greenButton,
                            onTap: () => Navigator.of(context).pop(true),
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
      );
    },
  );
  return result ?? false;
}
