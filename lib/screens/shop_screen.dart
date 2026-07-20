import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/audio_service.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../core/models.dart';
import '../ui/dialogs.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return GameScaffold(
      title: 'Chest Shop',
      titleIcon: Icons.storefront_rounded,
      background: A.bgVertical,
      currencies: const [Currency.coins, Currency.eggs],
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < ChestKind.values.length; i++) ...[
                if (i > 0) SizedBox(width: 12 * s),
                Expanded(child: _ChestCard(kind: ChestKind.values[i], s: s)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ChestCard extends StatefulWidget {
  const _ChestCard({required this.kind, required this.s});
  final ChestKind kind;
  final double s;

  @override
  State<_ChestCard> createState() => _ChestCardState();
}

class _ChestCardState extends State<_ChestCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_busy) return;
    final bool affordable =
        game.amountOf(widget.kind.currency) >= widget.kind.price;
    if (!affordable) return;
    setState(() => _busy = true);
    game.hapt(true);
    audio.playSfx(Sfx.chest);
    await _shake.forward(from: 0);
    final Reward? reward = game.openChest(widget.kind);
    if (!mounted) return;
    setState(() => _busy = false);
    if (reward != null) {
      await showRewardDialog(
        context,
        title: '${widget.kind.title} Opened!',
        reward: reward,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double s = widget.s;
    final bool affordable =
        game.amountOf(widget.kind.currency) >= widget.kind.price;

    return GamePanel(
      padding: EdgeInsets.all(12 * s),
      child: Column(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: _shake,
              builder: (context, child) {
                final double t = _shake.value;
                final double dx = math.sin(t * math.pi * 8) * 8 * (1 - t);
                return Transform.translate(offset: Offset(dx, 0), child: child);
              },
              child: FittedBox(
                child: Image.asset(A.chest, width: 150 * s, height: 150 * s),
              ),
            ),
          ),
          SizedBox(height: 6 * s),
          FittedBox(
            child: Text(widget.kind.title,
                style: fredoka(17 * s, weight: 700, color: AppColors.ink)),
          ),
          SizedBox(height: 2 * s),
          Text(
            widget.kind.subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: fredoka(12 * s, weight: 400, color: AppColors.inkSoft),
          ),
          SizedBox(height: 10 * s),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: formatNum(widget.kind.price),
              iconWidget:
                  Image.asset(widget.kind.currency.icon, width: 20 * s, height: 20 * s),
              gradient: AppGradients.goldButton,
              textColor: AppColors.ink,
              enabled: affordable && !_busy,
              height: 48,
              fontSize: 16,
              sfx: null,
              onTap: _open,
            ),
          ),
        ],
      ),
    );
  }
}
