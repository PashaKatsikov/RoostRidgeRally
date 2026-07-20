import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

enum ChestKind { wooden, golden, eggCrate }

extension ChestMeta on ChestKind {
  String get title {
    switch (this) {
      case ChestKind.wooden:
        return 'Wooden Crate';
      case ChestKind.golden:
        return 'Golden Chest';
      case ChestKind.eggCrate:
        return 'Roost Vault';
    }
  }

  String get subtitle {
    switch (this) {
      case ChestKind.wooden:
        return 'A handful of coins & grain.';
      case ChestKind.golden:
        return 'Big coins and a few eggs.';
      case ChestKind.eggCrate:
        return 'A chance at a new rooster!';
    }
  }

  double get price {
    switch (this) {
      case ChestKind.wooden:
        return 500;
      case ChestKind.golden:
        return 4000;
      case ChestKind.eggCrate:
        return 12;
    }
  }

  Currency get currency =>
      this == ChestKind.eggCrate ? Currency.eggs : Currency.coins;
}

class WheelSegment {
  const WheelSegment(this.label, this.currency, this.color);
  final String label;
  final Currency currency;
  final Color color;
}

class WheelSpinResult {
  const WheelSpinResult(this.index, this.reward);
  final int index;
  final Reward reward;
}

/// A named AI competitor on the global leaderboard ladder.
///
/// Rivals are NOT fixed absolute numbers. Each rival's power is
/// `baseMultiplier * GameState.rivalScale`, so the whole ladder is always
/// spread out relative to the player: a few rivals stay just behind (so a
/// new player is never stuck dead last) and a few stay just ahead (so there
/// is always a next target). [GameState.rivalScale] only grows through
/// active-play milestones (ascending, racing) -- never with idle time or
/// unspent currency -- so a returning player never finds themselves
/// hopelessly behind, and a dedicated player can eventually out-grow every
/// rival and take #1.
class LadderEntry {
  const LadderEntry(this.name, this.baseMultiplier);
  final String name;
  final double baseMultiplier;
}

const List<LadderEntry> kLadder = [
  LadderEntry('Pip', 0.15),
  LadderEntry('Nugget', 0.30),
  LadderEntry('Clucky', 0.48),
  LadderEntry('Dash', 0.68),
  LadderEntry('Scarlet', 0.90),
  LadderEntry('Bolt', 1.15),
  LadderEntry('Rocket', 1.45),
  LadderEntry('Blaze', 1.85),
  LadderEntry('Turbo', 2.35),
  LadderEntry('Vortex', 3.00),
  LadderEntry('Talon', 3.80),
  LadderEntry('Phoenix', 4.90),
  LadderEntry('Comet', 6.20),
  LadderEntry('Titan', 8.00),
];

const List<String> _opponentNames = [
  'Feather', 'Cluckles', 'Gizzard', 'Drumstick', 'Wattle', 'Beaky',
  'Sparky', 'Peck', 'Cogburn', 'Zoomer', 'Hensen', 'Talons',
];

const List<Color> _opponentTints = [
  Color(0xFFE0662E),
  Color(0xFF41A6E0),
  Color(0xFF3FBE6B),
  Color(0xFF9A6BD6),
  Color(0xFFF5451F),
  Color(0xFF6A6480),
  Color(0xFFFFC531),
];

const List<WheelSegment> kWheelSegments = [
  WheelSegment('Grain', Currency.grain, Color(0xFFE0A93B)),
  WheelSegment('Coins', Currency.coins, Color(0xFFFF9A2E)),
  WheelSegment('Eggs', Currency.eggs, Color(0xFFF5C542)),
  WheelSegment('Grain', Currency.grain, Color(0xFFCF8F2E)),
  WheelSegment('Coins', Currency.coins, Color(0xFFE1521D)),
  WheelSegment('Jackpot', Currency.coins, Color(0xFF9A6BD6)),
  WheelSegment('Grain', Currency.grain, Color(0xFFE0A93B)),
  WheelSegment('Eggs', Currency.eggs, Color(0xFFF5C542)),
];

class GameState extends ChangeNotifier {
  GameState();

  // ---- Resources ----
  double grain = 0;
  double coins = 0;
  double eggs = 0;

  // ---- Progression ----
  int coopLevel = 1;
  int speedLevel = 1;
  int staminaLevel = 1;
  int accelLevel = 1;

  // ---- Roster ----
  Set<String> unlockedBreeds = {'classic'};
  String selectedBreedId = 'classic';

  // ---- Prestige ----
  int ascensionPoints = 0;
  int ascensions = 0;
  double lifetimeCoins = 0;

  // ---- Stats / counters ----
  int tapCount = 0;
  int chestsOpened = 0;
  int racesWon = 0;
  int totalRaces = 0;
  double maxGrainHeld = 0;

  // Races/wins *since the last Ascension*, used to pace rival difficulty.
  // Unlike the lifetime totals above, these reset on `ascend()` so rivals
  // start each new prestige season close to the player's freshly-reset
  // power instead of staying pinned to how much the player had raced
  // before resetting.
  int racesSinceAscend = 0;
  int winsSinceAscend = 0;

  // ---- Achievements ----
  Set<String> unlockedAchievements = {};
  final List<Achievement> achievementQueue = [];

  // ---- Daily wheel ----
  String lastSpinIso = '';

  // ---- Settings ----
  bool hapticsEnabled = true;
  bool musicEnabled = true;
  bool sfxEnabled = true;
  double musicVolume = 0.7;
  double sfxVolume = 0.85;

  int _lastTickMs = 0;
  Timer? _ticker;
  int _ticksSinceSave = 0;
  final math.Random _rng = math.Random();

  static const String _prefsKey = 'rrr_save_v1';

  // ---------------------------------------------------------------------------
  // Derived values
  // ---------------------------------------------------------------------------
  RoosterBreed get breed => breedById(selectedBreedId);

  double get ascMultiplier => 1.0 + ascensionPoints * 0.10;

  double get tapValue =>
      (1.0 + coopLevel * 0.5) * ascMultiplier * breed.grainMul;

  double get grainPerSec =>
      coopLevel * 0.8 * ascMultiplier * breed.grainMul;

  int statLevel(StatKind kind) {
    switch (kind) {
      case StatKind.speed:
        return speedLevel;
      case StatKind.stamina:
        return staminaLevel;
      case StatKind.accel:
        return accelLevel;
    }
  }

  double statValue(StatKind kind) {
    switch (kind) {
      case StatKind.speed:
        return (8 + speedLevel * 4) * breed.speedMul;
      case StatKind.stamina:
        return (8 + staminaLevel * 4) * breed.staminaMul;
      case StatKind.accel:
        return (8 + accelLevel * 4) * breed.accelMul;
    }
  }

  double get playerPower =>
      statValue(StatKind.speed) * 1.0 +
      statValue(StatKind.accel) * 0.7 +
      statValue(StatKind.stamina) * 0.5;

  double statUpgradeCost(StatKind kind) {
    final int level = statLevel(kind);
    return (50 * math.pow(1.15, level)).roundToDouble();
  }

  double get coopUpgradeCost =>
      (120 * math.pow(1.18, coopLevel - 1)).roundToDouble();

  /// Baseline scale for every rival on the global ladder (see [LadderEntry]).
  /// This is intentionally a slower, long-term curve -- it is fine for it to
  /// take a while to climb back after Ascending, since the ladder is a
  /// long-run status symbol rather than something you need to win *right
  /// now*. It never depends on the player's own current Power (which would
  /// make #1 mathematically unreachable) or on real-world clock time.
  double get rivalScale =>
      24.0 +
      ascensionPoints * 15.0 +
      math.min(totalRaces, 600) * 0.4 +
      math.min(racesWon, 400) * 0.7;

  /// Baseline scale for the 3 opponents in an actual race. Unlike
  /// [rivalScale], this deliberately ignores `ascensionPoints` and uses
  /// races-*since*-the-last-Ascension: races need to feel fair right away,
  /// so opponents reset to a friendly baseline the moment the player's own
  /// stats reset, then creep up gently as the player races more within the
  /// current season -- always beatable, never a multiple of the player's
  /// own live Power.
  double get raceRivalScale =>
      24.0 +
      math.min(racesSinceAscend, 600) * 0.4 +
      math.min(winsSinceAscend, 400) * 0.7;

  double rivalPower(LadderEntry e) => e.baseMultiplier * rivalScale;

  int get leaderboardRank {
    int rank = 1;
    for (final e in kLadder) {
      if (rivalPower(e) > playerPower) rank++;
    }
    return rank;
  }

  int get nextAscensionPoints =>
      math.sqrt(lifetimeCoins / 50000).floor().clamp(0, 100000);

  int get ascensionPointsGain =>
      math.max(0, nextAscensionPoints - ascensionPoints);

  bool get canAscend => ascensionPointsGain >= 1;

  bool get canSpinToday => lastSpinIso != _todayIso();

  double amountOf(Currency c) {
    switch (c) {
      case Currency.grain:
        return grain;
      case Currency.coins:
        return coins;
      case Currency.eggs:
        return eggs;
    }
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------
  Future<void> init() async {
    await _load();
    _startTicking();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startTicking() {
    _lastTickMs = DateTime.now().millisecondsSinceEpoch;
    _ticker ??= Timer.periodic(const Duration(milliseconds: 500), _onTick);
  }

  /// Stops the idle income ticker entirely. Called whenever the app leaves
  /// the foreground so grain/coins are only ever earned while the player is
  /// actively in the game -- by design, there is no offline/idle income.
  void pauseTicking() {
    _ticker?.cancel();
    _ticker = null;
    save();
  }

  /// Resumes the ticker after returning to the foreground. Intentionally
  /// resets the tick clock rather than crediting any elapsed time.
  void resumeTicking() {
    if (_ticker != null) return;
    _startTicking();
  }

  void _onTick(Timer timer) {
    final int now = DateTime.now().millisecondsSinceEpoch;
    final double dt = (now - _lastTickMs) / 1000.0;
    _lastTickMs = now;
    if (dt > 0 && grainPerSec > 0) {
      grain += grainPerSec * dt;
    }
    if (grain > maxGrainHeld) maxGrainHeld = grain;
    _checkAchievements();
    notifyListeners();

    _ticksSinceSave++;
    if (_ticksSinceSave >= 20) {
      // Persist roughly every 10 seconds.
      _ticksSinceSave = 0;
      save();
    }
  }

  void hapt([bool heavy = false]) {
    if (!hapticsEnabled) return;
    if (heavy) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  // ---------------------------------------------------------------------------
  // Core actions
  // ---------------------------------------------------------------------------
  void tap() {
    grain += tapValue;
    tapCount++;
    if (grain > maxGrainHeld) maxGrainHeld = grain;
    hapt();
    _checkAchievements();
    notifyListeners();
  }

  bool upgradeStat(StatKind kind) {
    final double cost = statUpgradeCost(kind);
    if (grain < cost) return false;
    grain -= cost;
    switch (kind) {
      case StatKind.speed:
        speedLevel++;
        break;
      case StatKind.stamina:
        staminaLevel++;
        break;
      case StatKind.accel:
        accelLevel++;
        break;
    }
    hapt(true);
    _checkAchievements();
    notifyListeners();
    save();
    return true;
  }

  bool upgradeCoop() {
    if (coins < coopUpgradeCost) return false;
    coins -= coopUpgradeCost;
    coopLevel++;
    hapt(true);
    _checkAchievements();
    notifyListeners();
    save();
    return true;
  }

  bool unlockBreed(String id) {
    if (unlockedBreeds.contains(id)) return false;
    final RoosterBreed b = breedById(id);
    if (amountOf(b.priceCurrency) < b.price) return false;
    _spend(b.priceCurrency, b.price);
    unlockedBreeds.add(id);
    hapt(true);
    _checkAchievements();
    notifyListeners();
    save();
    return true;
  }

  void selectBreed(String id) {
    if (!unlockedBreeds.contains(id)) return;
    selectedBreedId = id;
    hapt();
    notifyListeners();
    save();
  }

  void _spend(Currency c, double amount) {
    switch (c) {
      case Currency.grain:
        grain -= amount;
        break;
      case Currency.coins:
        coins -= amount;
        break;
      case Currency.eggs:
        eggs -= amount;
        break;
    }
  }

  void _grant(Reward r) {
    grain += r.grain;
    coins += r.coins;
    eggs += r.eggs;
    lifetimeCoins += r.coins;
    if (r.breedId != null) unlockedBreeds.add(r.breedId!);
    if (grain > maxGrainHeld) maxGrainHeld = grain;
  }

  // ---------------------------------------------------------------------------
  // Racing
  // ---------------------------------------------------------------------------
  RaceResult resolveRace() {
    final double p = math.max(1.0, playerPower);
    final List<RacerResult> racers = [];

    // Player racer.
    final double playerTime = 1000.0 / (p * _noise(0.92, 1.08));
    racers.add(RacerResult(
      name: 'You',
      tint: breed.tint,
      isPlayer: true,
      finishTime: playerTime,
      placement: 0,
    ));

    // Three opponents scaled off `raceRivalScale` rather than off the
    // player's OWN live power. That distinction matters a lot: if opponents
    // were a fixed multiple of the player's current power, the top rival
    // would *always* stay ~20% ahead no matter how much the player trains,
    // making 1st place mathematically unreachable. Since raceRivalScale
    // instead only creeps up through milestones (races raced/won this
    // Ascension season) while the player's own power can be pushed much
    // further through active training, a dedicated player can and will
    // out-grow every rival and take 1st.
    final double rs = math.max(1.0, raceRivalScale);
    final List<double> factors = [0.55, 0.85, 1.20];
    final List<int> nameIdx = _pickDistinct(_opponentNames.length, 3);
    for (int i = 0; i < 3; i++) {
      final double oppPower =
          math.max(1.0, rs * factors[i] * _noise(0.85, 1.16));
      final double t = 1000.0 / (oppPower * _noise(0.9, 1.1));
      racers.add(RacerResult(
        name: _opponentNames[nameIdx[i]],
        tint: _opponentTints[(nameIdx[i]) % _opponentTints.length],
        isPlayer: false,
        finishTime: t,
        placement: 0,
      ));
    }

    racers.sort((a, b) => a.finishTime.compareTo(b.finishTime));
    for (int i = 0; i < racers.length; i++) {
      racers[i].placement = i + 1;
    }
    final int playerPlacement =
        racers.firstWhere((r) => r.isPlayer).placement;

    // Reward scales with power and placement.
    final double baseCoins = math.max(25.0, p * 0.5);
    const List<double> placementMult = [1.0, 0.55, 0.30, 0.15];
    final double coinReward =
        (baseCoins * placementMult[playerPlacement - 1] * ascMultiplier)
            .roundToDouble();
    double eggReward = 0;
    if (playerPlacement == 1 && _rng.nextDouble() < 0.45) {
      eggReward = 1;
    }

    const Duration dur = Duration(milliseconds: 5200);

    return RaceResult(
      racers: racers,
      playerPlacement: playerPlacement,
      reward: Reward(coins: coinReward, eggs: eggReward),
      duration: dur,
    );
  }

  void applyRaceResult(RaceResult result) {
    totalRaces++;
    racesSinceAscend++;
    if (result.playerWon) {
      racesWon++;
      winsSinceAscend++;
    }
    _grant(result.reward);
    hapt(true);
    _checkAchievements();
    notifyListeners();
    save();
  }

  double _noise(double lo, double hi) => lo + _rng.nextDouble() * (hi - lo);

  List<int> _pickDistinct(int n, int count) {
    final List<int> pool = List.generate(n, (i) => i)..shuffle(_rng);
    return pool.take(count).toList();
  }

  // ---------------------------------------------------------------------------
  // Chests
  // ---------------------------------------------------------------------------
  Reward? openChest(ChestKind kind) {
    if (amountOf(kind.currency) < kind.price) return null;
    _spend(kind.currency, kind.price);
    chestsOpened++;
    final double p = math.max(50.0, playerPower);
    Reward reward;
    switch (kind) {
      case ChestKind.wooden:
        final double base = math.max(300.0, p * 0.6);
        reward = Reward(
          coins: (base * _noise(0.6, 1.6)).roundToDouble(),
          grain: (base * _noise(0.5, 1.4)).roundToDouble(),
          eggs: _rng.nextDouble() < 0.15 ? 1 : 0,
        );
        break;
      case ChestKind.golden:
        final double base = math.max(3000.0, p * 3.0);
        reward = Reward(
          coins: (base * _noise(0.8, 1.8)).roundToDouble(),
          eggs: 1 + _rng.nextInt(3).toDouble(),
        );
        break;
      case ChestKind.eggCrate:
        final List<String> locked = kBreeds
            .map((b) => b.id)
            .where((id) => !unlockedBreeds.contains(id))
            .toList();
        if (locked.isNotEmpty && _rng.nextDouble() < 0.6) {
          reward = Reward(breedId: locked[_rng.nextInt(locked.length)]);
        } else {
          reward = Reward(
            coins: (math.max(8000.0, p * 6) * _noise(0.9, 1.7)).roundToDouble(),
            eggs: 2 + _rng.nextInt(4).toDouble(),
          );
        }
        break;
    }
    _grant(reward);
    hapt(true);
    _checkAchievements();
    notifyListeners();
    save();
    return reward;
  }

  // ---------------------------------------------------------------------------
  // Daily wheel
  // ---------------------------------------------------------------------------
  WheelSpinResult spinWheel() {
    // Weighted segment selection (eggs / jackpot are rarer).
    const List<double> weights = [18, 18, 6, 14, 14, 4, 18, 8];
    final double total = weights.fold(0.0, (a, b) => a + b);
    double roll = _rng.nextDouble() * total;
    int index = 0;
    for (int i = 0; i < weights.length; i++) {
      if (roll < weights[i]) {
        index = i;
        break;
      }
      roll -= weights[i];
    }

    final WheelSegment seg = kWheelSegments[index];
    final double p = math.max(50.0, playerPower);
    Reward reward;
    switch (seg.currency) {
      case Currency.grain:
        reward = Reward(grain: (math.max(500.0, p * 2) * _noise(0.8, 1.6)).roundToDouble());
        break;
      case Currency.coins:
        final double mult = seg.label == 'Jackpot' ? 6.0 : 1.5;
        reward = Reward(coins: (math.max(400.0, p * mult) * _noise(0.8, 1.6)).roundToDouble());
        break;
      case Currency.eggs:
        reward = Reward(eggs: seg.label == 'Eggs' ? (2 + _rng.nextInt(3)).toDouble() : 1);
        break;
    }

    lastSpinIso = _todayIso();
    _grant(reward);
    hapt(true);
    _checkAchievements();
    notifyListeners();
    save();
    return WheelSpinResult(index, reward);
  }

  // ---------------------------------------------------------------------------
  // Prestige
  // ---------------------------------------------------------------------------
  bool ascend() {
    if (!canAscend) return false;
    ascensionPoints = nextAscensionPoints;
    ascensions++;
    grain = 0;
    coins = 0;
    coopLevel = 1;
    speedLevel = 1;
    staminaLevel = 1;
    accelLevel = 1;
    maxGrainHeld = 0;
    racesSinceAscend = 0;
    winsSinceAscend = 0;
    hapt(true);
    _checkAchievements();
    notifyListeners();
    save();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Achievements
  // ---------------------------------------------------------------------------
  GameSnapshot _snapshot() => GameSnapshot(
        tapCount: tapCount,
        maxGrainHeld: maxGrainHeld,
        lifetimeCoins: lifetimeCoins,
        speedLevel: speedLevel,
        staminaLevel: staminaLevel,
        accelLevel: accelLevel,
        racesWon: racesWon,
        breedsUnlocked: unlockedBreeds.length,
        chestsOpened: chestsOpened,
        ascensions: ascensions,
      );

  void _checkAchievements() {
    final GameSnapshot snap = _snapshot();
    for (final Achievement a in kAchievements) {
      if (unlockedAchievements.contains(a.id)) continue;
      if (a.progress(snap) >= a.target) {
        unlockedAchievements.add(a.id);
        switch (a.rewardCurrency) {
          case Currency.grain:
            grain += a.rewardAmount;
            break;
          case Currency.coins:
            coins += a.rewardAmount;
            lifetimeCoins += a.rewardAmount;
            break;
          case Currency.eggs:
            eggs += a.rewardAmount;
            break;
        }
        achievementQueue.add(a);
      }
    }
  }

  Achievement? takeNextAchievement() {
    if (achievementQueue.isEmpty) return null;
    return achievementQueue.removeAt(0);
  }

  double achievementProgress(Achievement a) =>
      (a.progress(_snapshot()) / a.target).clamp(0.0, 1.0);

  bool isAchievementUnlocked(String id) => unlockedAchievements.contains(id);

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------
  void setHaptics(bool value) {
    hapticsEnabled = value;
    notifyListeners();
    save();
  }

  void setMusicEnabled(bool value) {
    musicEnabled = value;
    notifyListeners();
    save();
  }

  void setSfxEnabled(bool value) {
    sfxEnabled = value;
    notifyListeners();
    save();
  }

  void setMusicVolume(double value) {
    musicVolume = value.clamp(0.0, 1.0);
    notifyListeners();
    save();
  }

  void setSfxVolume(double value) {
    sfxVolume = value.clamp(0.0, 1.0);
    notifyListeners();
    save();
  }

  Future<void> resetProgress() async {
    grain = 0;
    coins = 0;
    eggs = 0;
    coopLevel = 1;
    speedLevel = 1;
    staminaLevel = 1;
    accelLevel = 1;
    unlockedBreeds = {'classic'};
    selectedBreedId = 'classic';
    ascensionPoints = 0;
    ascensions = 0;
    lifetimeCoins = 0;
    tapCount = 0;
    chestsOpened = 0;
    racesWon = 0;
    totalRaces = 0;
    racesSinceAscend = 0;
    winsSinceAscend = 0;
    maxGrainHeld = 0;
    unlockedAchievements = {};
    achievementQueue.clear();
    lastSpinIso = '';
    notifyListeners();
    await save();
  }

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------
  String _todayIso() {
    final DateTime now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Map<String, dynamic> _toJson() => {
        'grain': grain,
        'coins': coins,
        'eggs': eggs,
        'coopLevel': coopLevel,
        'speedLevel': speedLevel,
        'staminaLevel': staminaLevel,
        'accelLevel': accelLevel,
        'unlockedBreeds': unlockedBreeds.toList(),
        'selectedBreedId': selectedBreedId,
        'ascensionPoints': ascensionPoints,
        'ascensions': ascensions,
        'lifetimeCoins': lifetimeCoins,
        'tapCount': tapCount,
        'chestsOpened': chestsOpened,
        'racesWon': racesWon,
        'totalRaces': totalRaces,
        'racesSinceAscend': racesSinceAscend,
        'winsSinceAscend': winsSinceAscend,
        'maxGrainHeld': maxGrainHeld,
        'unlockedAchievements': unlockedAchievements.toList(),
        'lastSpinIso': lastSpinIso,
        'hapticsEnabled': hapticsEnabled,
        'musicEnabled': musicEnabled,
        'sfxEnabled': sfxEnabled,
        'musicVolume': musicVolume,
        'sfxVolume': sfxVolume,
      };

  Future<void> save() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(_toJson()));
    } catch (_) {
      // Persistence failures should never crash the game.
    }
  }

  Future<void> _load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_prefsKey);
      if (raw == null) return;
      final Map<String, dynamic> j = jsonDecode(raw) as Map<String, dynamic>;
      grain = _d(j['grain']);
      coins = _d(j['coins']);
      eggs = _d(j['eggs']);
      coopLevel = _i(j['coopLevel'], 1);
      speedLevel = _i(j['speedLevel'], 1);
      staminaLevel = _i(j['staminaLevel'], 1);
      accelLevel = _i(j['accelLevel'], 1);
      unlockedBreeds = ((j['unlockedBreeds'] as List?)?.cast<String>() ?? ['classic']).toSet();
      if (unlockedBreeds.isEmpty) unlockedBreeds = {'classic'};
      selectedBreedId = (j['selectedBreedId'] as String?) ?? 'classic';
      if (!unlockedBreeds.contains(selectedBreedId)) selectedBreedId = 'classic';
      ascensionPoints = _i(j['ascensionPoints'], 0);
      ascensions = _i(j['ascensions'], 0);
      lifetimeCoins = _d(j['lifetimeCoins']);
      tapCount = _i(j['tapCount'], 0);
      chestsOpened = _i(j['chestsOpened'], 0);
      racesWon = _i(j['racesWon'], 0);
      totalRaces = _i(j['totalRaces'], 0);
      // Fall back to lifetime totals for saves created before this field
      // existed, so existing players don't face an unfair difficulty spike.
      racesSinceAscend = _i(j['racesSinceAscend'], totalRaces);
      winsSinceAscend = _i(j['winsSinceAscend'], racesWon);
      maxGrainHeld = _d(j['maxGrainHeld']);
      unlockedAchievements =
          ((j['unlockedAchievements'] as List?)?.cast<String>() ?? []).toSet();
      lastSpinIso = (j['lastSpinIso'] as String?) ?? '';
      hapticsEnabled = (j['hapticsEnabled'] as bool?) ?? true;
      musicEnabled = (j['musicEnabled'] as bool?) ?? true;
      sfxEnabled = (j['sfxEnabled'] as bool?) ?? true;
      musicVolume = j.containsKey('musicVolume') ? _d(j['musicVolume']) : 0.7;
      sfxVolume = j.containsKey('sfxVolume') ? _d(j['sfxVolume']) : 0.85;
    } catch (_) {
      // Corrupt save: start fresh but do not crash.
    }
  }

  static double _d(dynamic v) => v is num ? v.toDouble() : 0.0;
  static int _i(dynamic v, int fallback) => v is num ? v.toInt() : fallback;
}

/// Global game instance, initialized in `main()` before the app runs.
final GameState game = GameState();
