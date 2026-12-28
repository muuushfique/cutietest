import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../models/app_settings.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/liquid_glass.dart';

Future<void> showEqualizerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _EqualizerSheet(),
  );
}

class _EqualizerSheet extends StatelessWidget {
  const _EqualizerSheet();

  @override
  Widget build(BuildContext context) {
    final settingsProv = context.watch<SettingsProvider>();
    final player = context.watch<PlayerProvider>();
    final s = settingsProv.settings;
    final accent = settingsProv.accentColor;
    final track = player.currentTrack;

    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.6,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return GlassContainer(
          borderRadius: 32,
          tintColor: settingsProv.ambientPrimary,
          fillOpacity: 0.20,
          borderOpacity: 0.25,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hi-Res Audio & EQ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          '10-band studio equalizer, crossfade & signal path',
                          style: TextStyle(
                            color: CutietestColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: s.eqEnabled,
                    activeTrackColor: accent,
                    onChanged: settingsProv.setEqEnabled,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (track != null)
                GlassContainer(
                  borderRadius: 20,
                  padding: const EdgeInsets.all(14),
                  showShadow: false,
                  child: Row(
                    children: [
                      Icon(LucideIcons.audioWaveform, color: accent, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ACTIVE SIGNAL PATH',
                              style: TextStyle(
                                color: CutietestColors.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${track.source.displayName} → ${track.qualitySummary}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              settingsProv.supportsHardwareEqualizer
                                  ? 'Hardware ExoPlayer DSP Active'
                                  : 'Native High-Resolution Audio Pipeline',
                              style: const TextStyle(
                                color: CutietestColors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              const Text(
                'Presets',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: EqPreset.values
                      .where((p) => p != EqPreset.custom || s.eqPreset == EqPreset.custom)
                      .map((preset) {
                    final active = s.eqEnabled && s.eqPreset == preset;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GlassPillButton(
                        label: preset.label,
                        compact: true,
                        primary: active,
                        onTap: () => settingsProv.selectEqPreset(preset),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 18),
              GlassContainer(
                borderRadius: 22,
                padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
                showShadow: false,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '+12 dB',
                          style: TextStyle(
                            color: CutietestColors.textMuted,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          s.eqEnabled ? '10-Band Active' : 'Bypassed (Bit-Perfect)',
                          style: TextStyle(
                            color: s.eqEnabled ? accent : CutietestColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          '-12 dB',
                          style: TextStyle(
                            color: CutietestColors.textMuted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 195,
                      child: Row(
                        children: List.generate(10, (i) {
                          final gain = s.eqBandsDb[i];
                          return Expanded(
                            child: Column(
                              children: [
                                Text(
                                  gain >= 0
                                      ? '+${gain.toStringAsFixed(0)}'
                                      : gain.toStringAsFixed(0),
                                  style: TextStyle(
                                    color: s.eqEnabled
                                        ? Colors.white
                                        : CutietestColors.textMuted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Expanded(
                                  child: RotatedBox(
                                    quarterTurns: 3,
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 3,
                                        activeTrackColor: s.eqEnabled
                                            ? accent
                                            : CutietestColors.textMuted,
                                        thumbColor: s.eqEnabled
                                            ? Colors.white
                                            : CutietestColors.textMuted,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 6,
                                        ),
                                        overlayShape:
                                            SliderComponentShape.noOverlay,
                                      ),
                                      child: Slider(
                                        value: gain,
                                        min: -12,
                                        max: 12,
                                        onChanged: (val) =>
                                            settingsProv.setEqBand(i, val),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  AppSettings.eqBandLabels[i],
                                  style: const TextStyle(
                                    color: CutietestColors.textSecondary,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GlassContainer(
                borderRadius: 22,
                padding: const EdgeInsets.all(16),
                showShadow: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Crossfade',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          s.crossfadeSeconds == 0
                              ? 'Off (Gapless)'
                              : '${s.crossfadeSeconds}s smooth blend',
                          style: TextStyle(
                            color: accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: s.crossfadeSeconds.toDouble(),
                      min: 0,
                      max: 12,
                      divisions: 12,
                      activeColor: accent,
                      onChanged: (v) =>
                          settingsProv.setCrossfadeSeconds(v.round()),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Playback Speed',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${s.playbackSpeed.toStringAsFixed(2)}x',
                          style: TextStyle(
                            color: accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [0.75, 0.9, 1.0, 1.15, 1.25, 1.5].map((spd) {
                        final active = (s.playbackSpeed - spd).abs() < 0.03;
                        return GlassPillButton(
                          label: '${spd}x',
                          compact: true,
                          primary: active,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            settingsProv.setPlaybackSpeed(spd);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
