import 'package:flutter/material.dart';

/// Warm farm-rally palette: barn wood, straw, sunset orange and ridge green.
class AppColors {
  AppColors._();

  static const Color ink = Color(0xFF321D12);
  static const Color inkSoft = Color(0xFF6A4531);
  static const Color cream = Color(0xFFFFF4DD);
  static const Color creamDim = Color(0xFFF5D9A7);

  static const Color primary = Color(0xFFFF7D22);
  static const Color primaryDeep = Color(0xFFC83D18);
  static const Color gold = Color(0xFFFFC84C);
  static const Color green = Color(0xFF55B84D);
  static const Color greenDeep = Color(0xFF2D7E36);
  static const Color blue = Color(0xFF3E9FC7);
  static const Color purple = Color(0xFF875BA8);
  static const Color danger = Color(0xFFD64545);

  static const Color barnRed = Color(0xFFB83D1E);
  static const Color barnRedDark = Color(0xFF6E2517);
  static const Color wood = Color(0xFF8B4B24);
  static const Color woodDark = Color(0xFF4A2817);
  static const Color straw = Color(0xFFF5BE52);
  static const Color parchment = Color(0xFFFFE9BF);
  static const Color track = Color(0xFFC86D28);

  static const Color panel = Color(0xF7FFE7B8);
  static const Color panelDark = Color(0xE64A2817);
  static const Color panelStroke = Color(0xFF9C5A2D);
}

/// Fredoka text style helper. Uses static per-weight font files (rather than
/// the variable font + [FontVariation]) to avoid known Impeller/iOS rendering
/// glitches with variable fonts. [decoration] is always explicitly set to
/// none so buttons/labels never pick up a stray underline.
TextStyle fredoka(
  double size, {
  double weight = 500,
  Color color = AppColors.ink,
  double? height,
  double? letterSpacing,
  List<Shadow>? shadows,
}) {
  return TextStyle(
    fontFamily: 'Fredoka',
    fontWeight: _closestWeight(weight),
    fontSize: size,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    shadows: shadows,
    decoration: TextDecoration.none,
  );
}

FontWeight _closestWeight(double w) {
  if (w >= 650) return FontWeight.w700;
  if (w >= 550) return FontWeight.w600;
  if (w >= 450) return FontWeight.w500;
  if (w >= 350) return FontWeight.w400;
  return FontWeight.w300;
}

/// Soft outline shadow used to keep white text legible over bright artwork.
const List<Shadow> kTextGlow = [
  Shadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 2)),
];

/// Reusable gradients.
class AppGradients {
  AppGradients._();

  static const LinearGradient primaryButton = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFB33D), Color(0xFFFF7422), Color(0xFFC83D18)],
    stops: [0.0, 0.52, 1.0],
  );

  static const LinearGradient goldButton = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFE188), Color(0xFFFFC84C), Color(0xFFE59320)],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient greenButton = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF7ADB62), Color(0xFF44A63E), Color(0xFF2D7E36)],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient woodPanel = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B4B24), Color(0xFF633619), Color(0xFF4A2817)],
  );

  static const LinearGradient parchmentPanel = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF0C9), Color(0xFFFFE2A9), Color(0xFFF5CA81)],
  );

  static const LinearGradient barnHeader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFB83D1E), Color(0xFF7A2A18), Color(0xFF4A2817)],
  );

  static const LinearGradient topScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x66000000), Color(0x00000000)],
  );
}

/// Responsive scaling based on the device's shortest side (works well across
/// iPhone and iPad in landscape).
extension Responsive on BuildContext {
  double get scale {
    final double shortest = MediaQuery.sizeOf(this).shortestSide;
    return (shortest / 375).clamp(0.85, 1.6);
  }

  Size get screen => MediaQuery.sizeOf(this);
  bool get isTablet => MediaQuery.sizeOf(this).shortestSide >= 600;
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Fredoka',
    scaffoldBackgroundColor: const Color(0xFF2A1A12),
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
}
