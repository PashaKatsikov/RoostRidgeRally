import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_assets.dart';
import '../core/audio_service.dart';
import '../core/format.dart';
import '../core/game_state.dart';
import '../ui/dialogs.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'how_to_play_screen.dart';
import 'web_view_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const String privacyUrl = 'https://roostridgerally.com/privacy-policy.html';
  static const String supportUrl = 'https://roostridgerally.com/support.html';
  static const String appStoreUrl =
      'https://apps.apple.com/app/id6792508869?action=write-review';

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return GameScaffold(
      title: 'Settings',
      titleIcon: Icons.settings_rounded,
      background: A.bgVertical,
      currencies: const [],
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: _buildPrestige(context, s)),
              SizedBox(width: 14 * s),
              Expanded(flex: 5, child: _buildOptions(context, s)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPrestige(BuildContext context, double s) {
    final int gain = game.ascensionPointsGain;
    final double nextThreshold =
        math.pow(game.ascensionPoints + 1, 2).toDouble() * 50000;
    final double progress = (game.lifetimeCoins / nextThreshold).clamp(0.0, 1.0);
    final int currentBonus = (game.ascensionPoints * 10);

    return GamePanel(
      padding: EdgeInsets.all(16 * s),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: AppColors.purple, size: 28 * s),
              SizedBox(width: 8 * s),
              Expanded(
                child: Text('Ridge Ascension',
                    style: fredoka(20 * s, weight: 700, color: AppColors.ink)),
              ),
            ],
          ),
          SizedBox(height: 8 * s),
          // Scrollable so this never overflows on shorter landscape screens
          // (e.g. iPhone SE), while the Ascend button below stays reachable.
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reset your grain, coins and training to earn Ascension Points. '
                    'Each point boosts all grain, coin and tap gains by +10% — forever. '
                    'Your roosters and awards are kept.',
                    style: fredoka(13 * s, weight: 400, color: AppColors.inkSoft),
                  ),
                  SizedBox(height: 12 * s),
                  Container(
                    padding: EdgeInsets.all(12 * s),
                    decoration: BoxDecoration(
                      color: AppColors.purple.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Ascension Points',
                                style: fredoka(14 * s, weight: 500, color: AppColors.inkSoft)),
                            Text('${game.ascensionPoints}',
                                style: fredoka(18 * s, weight: 700, color: AppColors.purple)),
                          ],
                        ),
                        SizedBox(height: 4 * s),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Current Bonus',
                                style: fredoka(14 * s, weight: 500, color: AppColors.inkSoft)),
                            Text('+$currentBonus%',
                                style: fredoka(18 * s, weight: 700, color: AppColors.greenDeep)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12 * s),
                  if (game.canAscend)
                    Text('Ascend now to gain +$gain point${gain == 1 ? '' : 's'}!',
                        textAlign: TextAlign.center,
                        style: fredoka(14 * s, weight: 600, color: AppColors.greenDeep))
                  else ...[
                    Text('Progress to next point',
                        style: fredoka(12 * s, weight: 500, color: AppColors.inkSoft)),
                    SizedBox(height: 4 * s),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 8 * s,
                        color: AppColors.ink.withValues(alpha: 0.12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progress,
                            child: Container(
                              decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                      colors: [Color(0xFFB58BE0), Color(0xFF7A5C9E)])),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 4 * s),
                    Text('${formatNum(game.lifetimeCoins)} / ${formatNum(nextThreshold)} lifetime coins',
                        style: fredoka(11 * s, weight: 500, color: AppColors.inkSoft)),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: 10 * s),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: 'Ascend',
              icon: Icons.auto_awesome_rounded,
              gradient: const LinearGradient(
                  colors: [Color(0xFFB58BE0), Color(0xFF7A5C9E)]),
              enabled: game.canAscend,
              sfx: Sfx.upgrade,
              onTap: () => _confirmAscend(context, gain),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAscend(BuildContext context, int gain) async {
    final bool ok = await showConfirmDialog(
      context,
      title: 'Ascend the Ridge?',
      message:
          'You will gain +$gain Ascension Point${gain == 1 ? '' : 's'} and a permanent bonus, '
          'but your grain, coins and training levels will reset.',
      confirmLabel: 'Ascend',
    );
    if (ok) game.ascend();
  }

  Widget _buildOptions(BuildContext context, double s) {
    return GamePanel(
      padding: EdgeInsets.all(10 * s),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _SettingTile(
            icon: Icons.music_note_rounded,
            label: 'Music',
            trailing: Switch(
              value: game.musicEnabled,
              activeThumbColor: AppColors.greenDeep,
              onChanged: (v) {
                game.setMusicEnabled(v);
                audio.setMusicEnabled(v);
              },
            ),
            s: s,
          ),
          _VolumeSlider(
            value: game.musicVolume,
            enabled: game.musicEnabled,
            s: s,
            onChanged: (v) {
              game.setMusicVolume(v);
              audio.setMusicVolume(v);
            },
          ),
          _SettingTile(
            icon: Icons.volume_up_rounded,
            label: 'Sound Effects',
            trailing: Switch(
              value: game.sfxEnabled,
              activeThumbColor: AppColors.greenDeep,
              onChanged: (v) => game.setSfxEnabled(v),
            ),
            s: s,
          ),
          _VolumeSlider(
            value: game.sfxVolume,
            enabled: game.sfxEnabled,
            s: s,
            onChanged: (v) => game.setSfxVolume(v),
            onChangeEnd: (v) => audio.previewSfxVolume(v),
          ),
          _SettingTile(
            icon: Icons.vibration_rounded,
            label: 'Haptics',
            trailing: Switch(
              value: game.hapticsEnabled,
              activeThumbColor: AppColors.greenDeep,
              onChanged: (v) => game.setHaptics(v),
            ),
            s: s,
          ),
          _SettingTile(
            icon: Icons.help_outline_rounded,
            label: 'How to Play',
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft, size: 22 * s),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const HowToPlayScreen(),
            )),
            s: s,
          ),
          _SettingTile(
            icon: Icons.star_rounded,
            label: 'Rate Roost Ridge Rally',
            trailing: Icon(Icons.open_in_new_rounded, color: AppColors.inkSoft, size: 20 * s),
            onTap: () => _openExternal(appStoreUrl),
            s: s,
          ),
          _SettingTile(
            icon: Icons.privacy_tip_rounded,
            label: 'Privacy Policy',
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft, size: 22 * s),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const WebViewScreen(
                  title: 'Privacy Policy', url: privacyUrl),
            )),
            s: s,
          ),
          _SettingTile(
            icon: Icons.support_agent_rounded,
            label: 'Support',
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft, size: 22 * s),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  const WebViewScreen(title: 'Support', url: supportUrl),
            )),
            s: s,
          ),
          _SettingTile(
            icon: Icons.delete_forever_rounded,
            label: 'Reset Progress',
            labelColor: AppColors.danger,
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.danger, size: 22 * s),
            onTap: () => _confirmReset(context),
            s: s,
          ),
          SizedBox(height: 8 * s),
          Center(
            child: Text('Roost Ridge Rally  •  v1.0.0',
                style: fredoka(12 * s, weight: 500, color: AppColors.inkSoft)),
          ),
        ],
      ),
    );
  }

  Future<void> _openExternal(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _confirmReset(BuildContext context) async {
    final bool ok = await showConfirmDialog(
      context,
      title: 'Reset Everything?',
      message:
          'This permanently deletes all progress, roosters, coins and awards. '
          'This cannot be undone.',
      confirmLabel: 'Reset',
      danger: true,
    );
    if (ok) await game.resetProgress();
  }
}

/// A compact volume slider row shown right under a Music/SFX toggle.
class _VolumeSlider extends StatelessWidget {
  const _VolumeSlider({
    required this.value,
    required this.enabled,
    required this.s,
    required this.onChanged,
    this.onChangeEnd,
  });

  final double value;
  final bool enabled;
  final double s;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(10 * s, 0, 10 * s, 4 * s),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.4,
        child: Row(
          children: [
            SizedBox(width: 36 * s),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 5 * s,
                  thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8 * s),
                  overlayShape: RoundSliderOverlayShape(overlayRadius: 16 * s),
                ),
                child: Slider(
                  value: value.clamp(0.0, 1.0),
                  activeColor: AppColors.greenDeep,
                  inactiveColor: AppColors.ink.withValues(alpha: 0.12),
                  onChanged: enabled ? onChanged : null,
                  onChangeEnd: enabled ? onChangeEnd : null,
                ),
              ),
            ),
            SizedBox(
              width: 38 * s,
              child: Text('${(value * 100).round()}%',
                  textAlign: TextAlign.right,
                  style: fredoka(12 * s, weight: 500, color: AppColors.inkSoft)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.label,
    required this.trailing,
    required this.s,
    this.onTap,
    this.labelColor = AppColors.ink,
  });

  final IconData icon;
  final String label;
  final Widget trailing;
  final double s;
  final VoidCallback? onTap;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap == null
          ? null
          : () {
              game.hapt();
              onTap!();
            },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 9 * s),
        child: Row(
          children: [
            Icon(icon, color: labelColor, size: 24 * s),
            SizedBox(width: 12 * s),
            Expanded(
              child: Text(label,
                  style: fredoka(16 * s, weight: 600, color: labelColor)),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
