import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/audio_service.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../core/models.dart';
import 'theme.dart';

/// A recolored rooster sprite. White/light areas take on [tint] while the dark
/// outline is preserved, thanks to [BlendMode.modulate].
class RoosterImage extends StatelessWidget {
  const RoosterImage({
    super.key,
    required this.tint,
    required this.size,
    this.wingsUp = false,
  });

  final Color tint;
  final double size;
  final bool wingsUp;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(tint, BlendMode.modulate),
        child: Image.asset(
          wingsUp ? A.henWingsUp : A.hen,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

/// Full-bleed background image with an optional dark scrim for text contrast.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.image, this.scrim = true});

  final String image;
  final bool scrim;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(image, fit: BoxFit.cover),
          if (scrim)
            const DecoratedBox(
              decoration: BoxDecoration(gradient: AppGradients.topScrim),
            ),
        ],
      ),
    );
  }
}

/// Rounded parchment card with a chunky farm-game outline.
class GamePanel extends StatelessWidget {
  const GamePanel({
    super.key,
    required this.child,
    this.padding,
    this.color = AppColors.panel,
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: color == AppColors.panel
            ? AppGradients.parchmentPanel
            : color == AppColors.panelDark
            ? AppGradients.woodPanel
            : null,
        color: color == AppColors.panel || color == AppColors.panelDark
            ? null
            : color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.panelStroke, width: 2.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 0,
            offset: Offset(0, 5),
          ),
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x66FFFFFF),
            blurRadius: 0,
            offset: Offset(0, -1),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Small title pill shown in the top bar.
class TitlePill extends StatelessWidget {
  const TitlePill(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 7 * s),
      decoration: BoxDecoration(
        gradient: AppGradients.barnHeader,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: AppColors.straw.withValues(alpha: 0.55),
          width: 1.6,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 0,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.gold, size: 18 * s),
            SizedBox(width: 6 * s),
          ],
          Text(
            text,
            style: fredoka(
              17 * s,
              weight: 700,
              color: AppColors.cream,
              shadows: kTextGlow,
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact reactive currency pill (icon + formatted amount).
class CurrencyChip extends StatelessWidget {
  const CurrencyChip({super.key, required this.currency});

  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        return Container(
          padding: EdgeInsets.only(
            left: 6 * s,
            right: 12 * s,
            top: 4 * s,
            bottom: 4 * s,
          ),
          decoration: BoxDecoration(
            gradient: AppGradients.woodPanel,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: AppColors.straw.withValues(alpha: 0.45),
              width: 1.4,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 0,
                offset: Offset(0, 3),
              ),
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(currency.icon, width: 24 * s, height: 24 * s),
              SizedBox(width: 5 * s),
              Text(
                formatNum(game.amountOf(currency)),
                style: fredoka(15 * s, weight: 600, color: AppColors.cream),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Row of currency chips.
class CurrencyBar extends StatelessWidget {
  const CurrencyBar({super.key, this.currencies = Currency.values});

  final List<Currency> currencies;

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < currencies.length; i++) ...[
          if (i > 0) SizedBox(width: 8 * s),
          CurrencyChip(currency: currencies[i]),
        ],
      ],
    );
  }
}

/// Circular icon button (used for back / secondary actions).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color = AppColors.panelDark,
    this.iconColor = AppColors.cream,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return GestureDetector(
      onTap: () {
        game.hapt();
        audio.playSfx(Sfx.button);
        onTap();
      },
      child: Container(
        width: 40 * s,
        height: 40 * s,
        decoration: BoxDecoration(
          gradient: color == AppColors.panelDark
              ? AppGradients.woodPanel
              : null,
          color: color == AppColors.panelDark ? null : color,
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.straw.withValues(alpha: 0.42),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 0,
              offset: Offset(0, 3),
            ),
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: iconColor, size: 22 * s),
      ),
    );
  }
}

/// Standard screen layout: background, safe-area, top bar and body.
class GameScaffold extends StatelessWidget {
  const GameScaffold({
    super.key,
    required this.title,
    required this.body,
    this.background = A.bgHorizontal,
    this.showBack = true,
    this.titleIcon,
    this.currencies = Currency.values,
    this.trailing,
  });

  final String title;
  final Widget body;
  final String background;
  final bool showBack;
  final IconData? titleIcon;
  final List<Currency> currencies;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return Scaffold(
      body: Stack(
        children: [
          AppBackground(image: background),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(14 * s, 10 * s, 14 * s, 10 * s),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (showBack)
                        CircleIconButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      if (showBack) SizedBox(width: 10 * s),
                      Flexible(child: TitlePill(title, icon: titleIcon)),
                      if (trailing != null) ...[
                        SizedBox(width: 10 * s),
                        trailing!,
                      ],
                      const Spacer(),
                      CurrencyBar(currencies: currencies),
                    ],
                  ),
                  SizedBox(height: 12 * s),
                  Expanded(child: body),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chunky gradient action button with press feedback and haptics.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.gradient = AppGradients.primaryButton,
    this.enabled = true,
    this.textColor = Colors.white,
    this.fontSize = 18,
    this.height = 54,
    this.iconWidget,
    this.sfx = Sfx.button,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? iconWidget;
  final Gradient gradient;
  final bool enabled;
  final Color textColor;
  final double fontSize;
  final double height;

  /// Sound played on tap. Pass `null` to stay silent (e.g. when the call
  /// site already plays a more specific effect).
  final Sfx? sfx;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    final bool on = widget.enabled;
    return GestureDetector(
      onTapDown: on ? (_) => setState(() => _down = true) : null,
      onTapCancel: on ? () => setState(() => _down = false) : null,
      onTapUp: on
          ? (_) {
              setState(() => _down = false);
              game.hapt();
              if (widget.sfx != null) audio.playSfx(widget.sfx!);
              widget.onTap();
            }
          : null,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Opacity(
          opacity: on ? 1.0 : 0.5,
          child: Container(
            height: widget.height * s,
            padding: EdgeInsets.symmetric(horizontal: 18 * s),
            decoration: BoxDecoration(
              gradient: widget.gradient,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.cream.withValues(alpha: 0.65),
                width: 1.8,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 0,
                  offset: Offset(0, 5),
                ),
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 9,
                  offset: Offset(0, 5),
                ),
                BoxShadow(
                  color: Color(0x55FFFFFF),
                  blurRadius: 0,
                  offset: Offset(0, -1),
                ),
              ],
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.iconWidget != null) ...[
                    widget.iconWidget!,
                    SizedBox(width: 8 * s),
                  ] else if (widget.icon != null) ...[
                    Icon(
                      widget.icon,
                      color: widget.textColor,
                      size: widget.fontSize * s + 4,
                    ),
                    SizedBox(width: 8 * s),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: fredoka(
                        widget.fontSize * s,
                        weight: 600,
                        color: widget.textColor,
                        shadows: const [
                          Shadow(
                            color: Color(0x33000000),
                            blurRadius: 2,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
