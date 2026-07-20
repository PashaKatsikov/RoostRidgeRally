import 'package:flutter/material.dart';

import 'app_assets.dart';

enum Currency { grain, coins, eggs }

extension CurrencyMeta on Currency {
  String get label {
    switch (this) {
      case Currency.grain:
        return 'Grain';
      case Currency.coins:
        return 'Coins';
      case Currency.eggs:
        return 'Eggs';
    }
  }

  String get icon {
    switch (this) {
      case Currency.grain:
        return A.grain;
      case Currency.coins:
        return A.coin;
      case Currency.eggs:
        return A.egg;
    }
  }
}

/// A recolorable rooster breed. The base sprite is light gray/white and is
/// tinted at runtime with [tint] using [BlendMode.modulate].
class RoosterBreed {
  const RoosterBreed({
    required this.id,
    required this.name,
    required this.tagline,
    required this.tint,
    required this.price,
    required this.priceCurrency,
    required this.speedMul,
    required this.staminaMul,
    required this.accelMul,
    this.grainMul = 1.0,
    this.startsUnlocked = false,
  });

  final String id;
  final String name;
  final String tagline;
  final Color tint;
  final double price;
  final Currency priceCurrency;
  final double speedMul;
  final double staminaMul;
  final double accelMul;
  final double grainMul;
  final bool startsUnlocked;

  double get powerMul => (speedMul + staminaMul + accelMul) / 3.0;
}

const List<RoosterBreed> kBreeds = [
  RoosterBreed(
    id: 'classic',
    name: 'Classic Cluck',
    tagline: 'The dependable farm favorite.',
    tint: Color(0xFFFFFFFF),
    price: 0,
    priceCurrency: Currency.coins,
    speedMul: 1.0,
    staminaMul: 1.0,
    accelMul: 1.0,
    startsUnlocked: true,
  ),
  RoosterBreed(
    id: 'rusty',
    name: 'Rusty Runner',
    tagline: 'A fiery little sprinter.',
    tint: Color(0xFFE0662E),
    price: 750,
    priceCurrency: Currency.coins,
    speedMul: 1.10,
    staminaMul: 1.02,
    accelMul: 1.04,
  ),
  RoosterBreed(
    id: 'sunny',
    name: 'Sunny Streak',
    tagline: 'Explosive off the starting line.',
    tint: Color(0xFFFFC531),
    price: 4000,
    priceCurrency: Currency.coins,
    speedMul: 1.06,
    staminaMul: 1.06,
    accelMul: 1.16,
    grainMul: 1.05,
  ),
  RoosterBreed(
    id: 'emerald',
    name: 'Emerald Endurance',
    tagline: 'Never runs out of steam.',
    tint: Color(0xFF3FBE6B),
    price: 22000,
    priceCurrency: Currency.coins,
    speedMul: 1.08,
    staminaMul: 1.22,
    accelMul: 1.06,
  ),
  RoosterBreed(
    id: 'sky',
    name: 'Sky Blitz',
    tagline: 'Fast as a mountain gust.',
    tint: Color(0xFF41A6E0),
    price: 120000,
    priceCurrency: Currency.coins,
    speedMul: 1.20,
    staminaMul: 1.08,
    accelMul: 1.10,
  ),
  RoosterBreed(
    id: 'violet',
    name: 'Violet Vortex',
    tagline: 'Balanced brilliance in every stat.',
    tint: Color(0xFF9A6BD6),
    price: 650000,
    priceCurrency: Currency.coins,
    speedMul: 1.16,
    staminaMul: 1.16,
    accelMul: 1.16,
    grainMul: 1.1,
  ),
  RoosterBreed(
    id: 'shadow',
    name: 'Shadow Talon',
    tagline: 'A rare, elusive night racer.',
    tint: Color(0xFF6A6480),
    price: 30,
    priceCurrency: Currency.eggs,
    speedMul: 1.20,
    staminaMul: 1.20,
    accelMul: 1.20,
    grainMul: 1.15,
  ),
  RoosterBreed(
    id: 'inferno',
    name: 'Inferno Crest',
    tagline: 'The legendary champion of the ridge.',
    tint: Color(0xFFF5451F),
    price: 90,
    priceCurrency: Currency.eggs,
    speedMul: 1.28,
    staminaMul: 1.28,
    accelMul: 1.28,
    grainMul: 1.25,
  ),
];

RoosterBreed breedById(String id) =>
    kBreeds.firstWhere((b) => b.id == id, orElse: () => kBreeds.first);

/// One of the three trainable racing stats.
enum StatKind { speed, stamina, accel }

extension StatMeta on StatKind {
  String get label {
    switch (this) {
      case StatKind.speed:
        return 'Speed';
      case StatKind.stamina:
        return 'Stamina';
      case StatKind.accel:
        return 'Acceleration';
    }
  }

  IconData get icon {
    switch (this) {
      case StatKind.speed:
        return Icons.bolt_rounded;
      case StatKind.stamina:
        return Icons.favorite_rounded;
      case StatKind.accel:
        return Icons.rocket_launch_rounded;
    }
  }

  Color get color {
    switch (this) {
      case StatKind.speed:
        return const Color(0xFFFFB020);
      case StatKind.stamina:
        return const Color(0xFFE0533A);
      case StatKind.accel:
        return const Color(0xFF6FB7FF);
    }
  }
}

/// Definition of an unlockable achievement.
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.rewardCurrency,
    required this.rewardAmount,
    required this.progress,
    required this.target,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Currency rewardCurrency;
  final double rewardAmount;

  /// Returns current progress value given the game state.
  final double Function(GameSnapshot s) progress;
  final double target;
}

/// Lightweight read-only view of the values achievements care about, so the
/// definitions do not depend on the full [GameState] implementation.
class GameSnapshot {
  const GameSnapshot({
    required this.tapCount,
    required this.maxGrainHeld,
    required this.lifetimeCoins,
    required this.speedLevel,
    required this.staminaLevel,
    required this.accelLevel,
    required this.racesWon,
    required this.breedsUnlocked,
    required this.chestsOpened,
    required this.ascensions,
  });

  final int tapCount;
  final double maxGrainHeld;
  final double lifetimeCoins;
  final int speedLevel;
  final int staminaLevel;
  final int accelLevel;
  final int racesWon;
  final int breedsUnlocked;
  final int chestsOpened;
  final int ascensions;
}

final List<Achievement> kAchievements = [
  Achievement(
    id: 'first_taps',
    title: 'First Pecks',
    description: 'Tap the rooster 100 times.',
    icon: Icons.touch_app_rounded,
    rewardCurrency: Currency.coins,
    rewardAmount: 250,
    progress: (s) => s.tapCount.toDouble(),
    target: 100,
  ),
  Achievement(
    id: 'grain_hoard',
    title: 'Grain Hoarder',
    description: 'Hold 10,000 grain at once.',
    icon: Icons.grass_rounded,
    rewardCurrency: Currency.eggs,
    rewardAmount: 3,
    progress: (s) => s.maxGrainHeld,
    target: 10000,
  ),
  Achievement(
    id: 'coin_baron',
    title: 'Coin Baron',
    description: 'Earn 100,000 coins in total.',
    icon: Icons.savings_rounded,
    rewardCurrency: Currency.eggs,
    rewardAmount: 5,
    progress: (s) => s.lifetimeCoins,
    target: 100000,
  ),
  Achievement(
    id: 'speed_demon',
    title: 'Speed Demon',
    description: 'Reach Speed level 25.',
    icon: Icons.bolt_rounded,
    rewardCurrency: Currency.coins,
    rewardAmount: 5000,
    progress: (s) => s.speedLevel.toDouble(),
    target: 25,
  ),
  Achievement(
    id: 'marathoner',
    title: 'Marathoner',
    description: 'Reach Stamina level 25.',
    icon: Icons.favorite_rounded,
    rewardCurrency: Currency.coins,
    rewardAmount: 5000,
    progress: (s) => s.staminaLevel.toDouble(),
    target: 25,
  ),
  Achievement(
    id: 'quick_start',
    title: 'Quick Starter',
    description: 'Reach Acceleration level 25.',
    icon: Icons.rocket_launch_rounded,
    rewardCurrency: Currency.coins,
    rewardAmount: 5000,
    progress: (s) => s.accelLevel.toDouble(),
    target: 25,
  ),
  Achievement(
    id: 'champion',
    title: 'Ridge Champion',
    description: 'Win 10 races.',
    icon: Icons.emoji_events_rounded,
    rewardCurrency: Currency.eggs,
    rewardAmount: 4,
    progress: (s) => s.racesWon.toDouble(),
    target: 10,
  ),
  Achievement(
    id: 'legend',
    title: 'Living Legend',
    description: 'Win 100 races.',
    icon: Icons.military_tech_rounded,
    rewardCurrency: Currency.eggs,
    rewardAmount: 15,
    progress: (s) => s.racesWon.toDouble(),
    target: 100,
  ),
  Achievement(
    id: 'collector',
    title: 'Breed Collector',
    description: 'Unlock 4 different roosters.',
    icon: Icons.pets_rounded,
    rewardCurrency: Currency.coins,
    rewardAmount: 10000,
    progress: (s) => s.breedsUnlocked.toDouble(),
    target: 4,
  ),
  Achievement(
    id: 'full_roost',
    title: 'Full Roost',
    description: 'Unlock every rooster breed.',
    icon: Icons.workspace_premium_rounded,
    rewardCurrency: Currency.eggs,
    rewardAmount: 25,
    progress: (s) => s.breedsUnlocked.toDouble(),
    target: kBreeds.length.toDouble(),
  ),
  Achievement(
    id: 'chest_opener',
    title: 'Treasure Hunter',
    description: 'Open 10 chests.',
    icon: Icons.inventory_2_rounded,
    rewardCurrency: Currency.coins,
    rewardAmount: 8000,
    progress: (s) => s.chestsOpened.toDouble(),
    target: 10,
  ),
  Achievement(
    id: 'ascended',
    title: 'Ridge Ascension',
    description: 'Perform your first ascension.',
    icon: Icons.auto_awesome_rounded,
    rewardCurrency: Currency.eggs,
    rewardAmount: 10,
    progress: (s) => s.ascensions.toDouble(),
    target: 1,
  ),
];

/// A single reward payout (used by chests, the wheel and races).
class Reward {
  const Reward({this.grain = 0, this.coins = 0, this.eggs = 0, this.breedId});

  final double grain;
  final double coins;
  final double eggs;
  final String? breedId;

  bool get isEmpty => grain == 0 && coins == 0 && eggs == 0 && breedId == null;
}

/// One racer's outcome in a resolved race.
class RacerResult {
  RacerResult({
    required this.name,
    required this.tint,
    required this.isPlayer,
    required this.finishTime,
    required this.placement,
  });

  final String name;
  final Color tint;
  final bool isPlayer;
  final double finishTime;
  int placement;
}

/// The full resolved outcome of a race.
class RaceResult {
  RaceResult({
    required this.racers,
    required this.playerPlacement,
    required this.reward,
    required this.duration,
  });

  final List<RacerResult> racers;
  final int playerPlacement;
  final Reward reward;

  /// Visual duration of the animated race.
  final Duration duration;

  bool get playerWon => playerPlacement == 1;
}
