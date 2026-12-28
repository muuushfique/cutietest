import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../models/app_settings.dart';
import '../services/download_service.dart';
import '../state/discovery_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutiepy_theme.dart';
import '../widgets/liquid_glass.dart';
import 'equalizer_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _passCtrl;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<SettingsProvider>().subsonicConfig;
    _urlCtrl = TextEditingController(text: cfg.serverUrl);
    _userCtrl = TextEditingController(text: cfg.username);
    _passCtrl = TextEditingController(text: cfg.password);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsProv = context.watch<SettingsProvider>();
    final discovery = context.read<DiscoveryProvider>();
    final s = settingsProv.settings;
    final sub = settingsProv.subsonicConfig;
    final storage = settingsProv.storageBreakdown;
    final accent = settingsProv.accentColor;

    final totalLimitBytes = s.cacheLimitMb * 1024 * 1024;
    final cacheRatio = totalLimitBytes > 0
        ? (storage.cacheBytes / totalLimitBytes).clamp(0.0, 1.0)
        : 0.0;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 175),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Settings',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // APPEARANCE & LIQUID GLASS
                  _sectionTitle('OBSIDIAN LIQUID GLASS THEME'),
                  const SizedBox(height: 8),
                  GlassContainer(
                    borderRadius: 22,
                    padding: const EdgeInsets.all(16),
                    showShadow: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Accent Glow',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: AccentPreset.values.map((preset) {
                            final selected = s.accentPreset == preset;
                            return GestureDetector(
                              onTap: () => settingsProv.setAccentPreset(preset),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(99),
                                  color: selected
                                      ? preset.primary.withValues(alpha: 0.22)
                                      : Colors.white.withValues(alpha: 0.06),
                                  border: Border.all(
                                    color: selected
                                        ? preset.primary
                                        : Colors.white.withValues(alpha: 0.12),
                                    width: selected ? 1.4 : 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: preset.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      preset.label,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Dynamic Album-Art Accent',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                          subtitle: const Text(
                            'Adapts ambient glow & highlights to the playing track artwork',
                            style: TextStyle(
                              color: CutiepyColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          activeTrackColor: accent,
                          value: s.dynamicAlbumAccent,
                          onChanged: settingsProv.setDynamicAlbumAccent,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Glass Blur Intensity',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: GlassIntensity.values.map((g) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GlassPillButton(
                                label: g.label,
                                compact: true,
                                primary: s.glassIntensity == g,
                                onTap: () => settingsProv.setGlassIntensity(g),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // HI-RES AUDIO ENGINE
                  _sectionTitle('HI-RES AUDIO ENGINE'),
                  const SizedBox(height: 8),
                  GlassContainer(
                    borderRadius: 22,
                    padding: const EdgeInsets.all(16),
                    showShadow: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Streaming Quality',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: StreamingQualityPref.values.map((pref) {
                            return GlassPillButton(
                              label: pref.label,
                              compact: true,
                              primary: s.streamingQuality == pref,
                              onTap: () => settingsProv.setStreamingQuality(pref),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Download Lossless Masters When Available',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: const Text(
                            'Saves untouched 24-bit/16-bit FLAC or WAV originals',
                            style: TextStyle(
                              color: CutiepyColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          activeTrackColor: accent,
                          value: s.preferLosslessDownloads,
                          onChanged: settingsProv.setPreferLosslessDownloads,
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Offline Mode Only',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: const Text(
                            'Play exclusively from downloaded & local files',
                            style: TextStyle(
                              color: CutiepyColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          activeTrackColor: accent,
                          value: s.offlineModeOnly,
                          onChanged: settingsProv.setOfflineModeOnly,
                        ),
                        const SizedBox(height: 8),
                        GlassPillButton(
                          label: 'Open 10-Band EQ & Crossfade',
                          icon: LucideIcons.slidersVertical,
                          onTap: () => showEqualizerSheet(context),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // NAVIDROME / SUBSONIC / OPENSUBSONIC
                  _sectionTitle('PERSONAL HI-RES SERVER (NAVIDROME / SUBSONIC)'),
                  const SizedBox(height: 8),
                  GlassContainer(
                    borderRadius: 22,
                    padding: const EdgeInsets.all(16),
                    showShadow: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.server,
                              size: 19,
                              color: sub.isConfigured
                                  ? CutiepyColors.hiResMint
                                  : CutiepyColors.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                sub.isConfigured
                                    ? 'Connected: ${sub.serverName ?? sub.normalizedUrl}'
                                    : 'Stream & download your own bit-perfect FLAC server',
                                style: TextStyle(
                                  color: sub.isConfigured
                                      ? CutiepyColors.hiResMint
                                      : CutiepyColors.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _glassField(
                          controller: _urlCtrl,
                          label: 'Server URL (e.g. https://music.yourdomain.com)',
                        ),
                        const SizedBox(height: 10),
                        _glassField(
                          controller: _userCtrl,
                          label: 'Username',
                        ),
                        const SizedBox(height: 10),
                        _glassField(
                          controller: _passCtrl,
                          label: 'Password (MD5 salted token auth)',
                          obscure: true,
                        ),
                        if (settingsProv.subsonicStatusMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            settingsProv.subsonicStatusMessage!,
                            style: TextStyle(
                              color: sub.isConfigured
                                  ? CutiepyColors.hiResMint
                                  : CutiepyColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            GlassPillButton(
                              label: settingsProv.testingSubsonic
                                  ? 'Connecting...'
                                  : 'Test & Connect',
                              icon: LucideIcons.plugZap,
                              primary: true,
                              compact: true,
                              onTap: settingsProv.testingSubsonic
                                  ? null
                                  : () async {
                                      final ok = await settingsProv
                                          .saveAndTestSubsonic(
                                        serverUrl: _urlCtrl.text,
                                        username: _userCtrl.text,
                                        password: _passCtrl.text,
                                      );
                                      if (ok) {
                                        await discovery.refreshSubsonicAlbums();
                                      }
                                    },
                            ),
                            if (sub.isConfigured) ...[
                              const SizedBox(width: 8),
                              GlassPillButton(
                                label: 'Disconnect',
                                compact: true,
                                onTap: () async {
                                  await settingsProv.disconnectSubsonic();
                                  await discovery.refreshSubsonicAlbums();
                                },
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // SMART STORAGE & CACHE MANAGER (Solving Reddit lossless cache bloat!)
                  _sectionTitle('STORAGE & SMART CACHE MANAGER'),
                  const SizedBox(height: 8),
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
                            Text(
                              'Offline Downloads (${storage.downloadCount} tracks)',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              DownloadService.formatBytes(
                                storage.downloadsBytes,
                              ),
                              style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Temporary Cache',
                              style: TextStyle(
                                color: CutiepyColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '${DownloadService.formatBytes(storage.cacheBytes)} / ${s.cacheLimitMb} MB',
                              style: const TextStyle(
                                color: CutiepyColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: cacheRatio,
                            minHeight: 6,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.10),
                            valueColor: AlwaysStoppedAnimation<Color>(accent),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Cache Limit',
                          style: TextStyle(
                            color: CutiepyColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [256, 512, 1024, 2048].map((mb) {
                            return GlassPillButton(
                              label: mb >= 1024 ? '${mb ~/ 1024} GB' : '$mb MB',
                              compact: true,
                              primary: s.cacheLimitMb == mb,
                              onTap: () => settingsProv.setCacheLimitMb(mb),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        GlassPillButton(
                          label: 'Clear Cache (Keep Offline Downloads)',
                          icon: LucideIcons.sparkles,
                          compact: true,
                          onTap: () async {
                            await settingsProv.clearCachePreservingDownloads();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Cleared temporary cache — offline downloads preserved!',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ABOUT CUTIEPY
                  _sectionTitle('ABOUT CUTIEPY'),
                  const SizedBox(height: 8),
                  GlassContainer(
                    borderRadius: 22,
                    padding: const EdgeInsets.all(16),
                    showShadow: false,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cutiepy v1.0.0',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Pure Music • Zero Ads • Unlimited Skips • True Fisher–Yates Shuffle • Play Next Queue • Song-Level Blocking • Unlimited Pins • Synced LRCLIB Lyrics • Hi-Res FLAC/WAV Offline Downloads.',
                          style: TextStyle(
                            color: CutiepyColors.textSecondary,
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: CutiepyColors.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.0,
      ),
    );
  }

  Widget _glassField({
    required TextEditingController controller,
    required String label,
    bool obscure = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: CutiepyColors.textSecondary,
          fontSize: 12.5,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}
