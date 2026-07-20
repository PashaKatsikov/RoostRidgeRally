import 'package:audioplayers/audioplayers.dart';

import 'game_state.dart';

/// One-shot sound effect identifiers. All clips are procedurally synthesized
/// (see tool/gen_audio.py) -- no third-party samples, so there are no
/// copyright concerns whatsoever.
enum Sfx { tap, button, coin, upgrade, chest, raceStart, win, achievement, tick }

const Map<Sfx, String> _sfxAssets = {
  Sfx.tap: 'audio/tap.wav',
  Sfx.button: 'audio/button.wav',
  Sfx.coin: 'audio/coin.wav',
  Sfx.upgrade: 'audio/upgrade.wav',
  Sfx.chest: 'audio/chest_open.wav',
  Sfx.raceStart: 'audio/race_start.wav',
  Sfx.win: 'audio/win.wav',
  Sfx.achievement: 'audio/achievement.wav',
  Sfx.tick: 'audio/tick.wav',
};

const String _menuMusicAsset = 'audio/menu_music.wav';
const String _raceMusicAsset = 'audio/race_music.wav';

/// Thin wrapper around `audioplayers` that plays a pool of short sound
/// effects plus a single looping music track, respecting the player's
/// music/SFX toggles in [GameState].
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final List<AudioPlayer> _sfxPool =
      List.generate(6, (_) => AudioPlayer(playerId: 'sfx_pool_${DateTime.now().microsecondsSinceEpoch}_'));
  int _poolIndex = 0;
  final AudioPlayer _music = AudioPlayer(playerId: 'music_player');
  String? _currentMusicAsset;
  bool _ready = false;

  Future<void> init() async {
    try {
      for (final p in _sfxPool) {
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setPlayerMode(PlayerMode.lowLatency);
      }
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setPlayerMode(PlayerMode.mediaPlayer);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> playSfx(Sfx sfx) async {
    if (!_ready || !game.sfxEnabled || game.sfxVolume <= 0) return;
    final String path = _sfxAssets[sfx]!;
    final AudioPlayer player = _sfxPool[_poolIndex];
    _poolIndex = (_poolIndex + 1) % _sfxPool.length;
    try {
      await player.stop();
      await player.setVolume(game.sfxVolume);
      await player.play(AssetSource(path));
    } catch (_) {
      // Never let audio failures interrupt gameplay.
    }
  }

  Future<void> _playMusic(String asset) async {
    _currentMusicAsset = asset;
    if (!_ready || !game.musicEnabled) return;
    try {
      await _music.stop();
      await _music.setVolume(game.musicVolume);
      await _music.play(AssetSource(asset));
    } catch (_) {}
  }

  Future<void> playMenuMusic() => _playMusic(_menuMusicAsset);
  Future<void> playRaceMusic() => _playMusic(_raceMusicAsset);

  /// Called when the player toggles the music switch in Settings.
  Future<void> setMusicEnabled(bool enabled) async {
    if (!_ready) return;
    try {
      if (enabled) {
        await _music.setVolume(game.musicVolume);
        await _music.play(AssetSource(_currentMusicAsset ?? _menuMusicAsset));
      } else {
        await _music.pause();
      }
    } catch (_) {}
  }

  /// Live volume update while the Settings slider is being dragged.
  Future<void> setMusicVolume(double value) async {
    if (!_ready) return;
    try {
      await _music.setVolume(value);
    } catch (_) {}
  }

  /// Plays a short preview blip so the SFX slider gives instant feedback.
  Future<void> previewSfxVolume(double value) async {
    if (!_ready || !game.sfxEnabled || value <= 0) return;
    final AudioPlayer player = _sfxPool[_poolIndex];
    _poolIndex = (_poolIndex + 1) % _sfxPool.length;
    try {
      await player.stop();
      await player.setVolume(value);
      await player.play(AssetSource(_sfxAssets[Sfx.tick]!));
    } catch (_) {}
  }

  /// Called when the app is backgrounded / foregrounded so no music plays
  /// while the player isn't actually in the game.
  Future<void> pauseMusic() async {
    if (!_ready) return;
    try {
      await _music.pause();
    } catch (_) {}
  }

  Future<void> resumeMusicIfEnabled() async {
    if (!_ready || !game.musicEnabled) return;
    try {
      await _music.resume();
    } catch (_) {}
  }
}

final AudioService audio = AudioService.instance;
