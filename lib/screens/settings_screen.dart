import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/app_settings.dart';
import '../services/download_service.dart';
import '../state/discovery_provider.dart';
import '../state/settings_provider.dart';
import '../state/spotify_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import 'equalizer_sheet.dart';
import 'spotify_connect_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _passCtrl;

  static const _spotifyGreen = Color(0xFF1ED760);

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
    final spotify = context.watch<SpotifyProvider>();
    final discovery = context.read<DiscoveryProvider>();
    final s = settingsProv.settings;
    final sub = settingsProv.subsonicConfig;
    final storage = settingsProv.storageBreakdown;
    final accent = settingsProv.accentColor;

    final totalLimitBytes = s.cacheLimitMb * 1024 * 1024;
    final cacheRatio = totalLimitBytes > 0
        ? (storage.cacheBytes / totalLimitBytes).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        title: const Text(
          'Settings',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
        children: [
          // SPOTIFY ACCOUNT & TWO-WAY SYNC (Top of Settings!)
          _sectionTitle('SPOTIFY ACCOUNT & TWO-WAY SYNC'),
          const SizedBox(height: 8),
          GlassContainer(
            borderRadius: 20,
            tintColor: _spotifyGreen,
            fillOpacity: 0.12,
            borderOpacity: 0.25,
            showShadow: false,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (spotify.profile?.avatarUrl != null)
                      ArtworkImage(
                        url: spotify.profile!.avatarUrl,
                        width: 48,
                        height: 48,
                        borderRadius: 24,
                        fallbackSeed: spotify.profile!.displayName,
                      )
                    else
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: _spotifyGreen,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          LucideIcons.audioLines,
                          color: Colors.black,
                          size: 24,
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            spotify.isConnected
                                ? spotify.profile!.displayName
                                : 'Sign in with Spotify',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            spotify.isConnected
                                ? '${spotify.playlists.length} playlists • ${spotify.likedTracks.length} liked songs synced'
                                : 'Access your playlists, Liked Songs & two-way playlist sync',
                            style: TextStyle(
                              color: spotify.isConnected
                                  ? _spotifyGreen
                                  : CutietestColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    GlassPillButton(
                      label: spotify.isConnected
                          ? 'Manage Spotify Sync'
                          : 'Sign in with Spotify',
                      icon: spotify.isConnected
                          ? LucideIcons.refreshCw
                          : LucideIcons.logIn,
                      primary: true,
                      compact: true,
                      accentOverride: _spotifyGreen,
                      onTap: () => showSpotifyConnectSheet(context),
                    ),
                    if (spotify.isConnected) ...[
                      const SizedBox(width: 8),
                      GlassPillButton(
                        label: 'Sign Out',
                        compact: true,
                        onTap: spotify.signOut,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // APPEARANCE & LIQUID GLASS
          _sectionTitle('INTERFACE & LIQUID GLASS'),
          const SizedBox(height: 8),
          GlassContainer(
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            showShadow: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Accent Colour',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AccentPreset.values.map((preset) {
                    final selected = s.accentPreset == preset;
                    return GestureDetector(
                      onTap: () => settingsProv.setAccentPreset(preset),
                      child: Container(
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
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 11,
                              height: 11,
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
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Dynamic Album-Art Accent',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: const Text(
                    'Adapts glow & active controls to the playing song cover',
                    style: TextStyle(
                      color: CutietestColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  activeTrackColor: accent,
                  value: s.dynamicAlbumAccent,
                  onChanged: settingsProv.setDynamicAlbumAccent,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Liquid Glass Blur',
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

          // AUDIO ENGINE
          _sectionTitle('HI-RES AUDIO & PLAYBACK'),
          const SizedBox(height: 8),
          GlassContainer(
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            showShadow: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Download Lossless Masters',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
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
                  activeTrackColor: accent,
                  value: s.offlineModeOnly,
                  onChanged: settingsProv.setOfflineModeOnly,
                ),
                const SizedBox(height: 8),
                GlassPillButton(
                  label: '10-Band Equalizer & Crossfade',
                  icon: LucideIcons.slidersVertical,
                  compact: true,
                  onTap: () => showEqualizerSheet(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // PERSONAL NAVIDROME / SUBSONIC SERVER
          _sectionTitle('PERSONAL HI-RES SERVER (NAVIDROME / SUBSONIC)'),
          const SizedBox(height: 8),
          GlassContainer(
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            showShadow: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sub.isConfigured
                      ? 'Connected: ${sub.serverName ?? sub.normalizedUrl}'
                      : 'Stream & match your Spotify playlists against your own lossless FLAC server',
                  style: TextStyle(
                    color: sub.isConfigured
                        ? CutietestColors.hiResMint
                        : CutietestColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 10),
                _field(_urlCtrl, 'Server URL'),
                const SizedBox(height: 8),
                _field(_userCtrl, 'Username'),
                const SizedBox(height: 8),
                _field(_passCtrl, 'Password', obscure: true),
                if (settingsProv.subsonicStatusMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    settingsProv.subsonicStatusMessage!,
                    style: TextStyle(
                      color: sub.isConfigured
                          ? CutietestColors.hiResMint
                          : CutietestColors.danger,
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
                      primary: true,
                      compact: true,
                      onTap: settingsProv.testingSubsonic
                          ? null
                          : () async {
                              final ok = await settingsProv.saveAndTestSubsonic(
                                serverUrl: _urlCtrl.text,
                                username: _userCtrl.text,
                                password: _passCtrl.text,
                              );
                              if (ok) await discovery.refreshSubsonicAlbums();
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

          // STORAGE & CACHE
          _sectionTitle('STORAGE & SMART CACHE'),
          const SizedBox(height: 8),
          GlassContainer(
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            showShadow: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Offline Downloads (${storage.downloadCount})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      DownloadService.formatBytes(storage.downloadsBytes),
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cache',
                      style: TextStyle(color: CutietestColors.textSecondary),
                    ),
                    Text(
                      '${DownloadService.formatBytes(storage.cacheBytes)} / ${s.cacheLimitMb} MB',
                      style: const TextStyle(
                        color: CutietestColors.textSecondary,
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
                    minHeight: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.10),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
                const SizedBox(height: 12),
                GlassPillButton(
                  label: 'Clear Cache (Keep Downloads)',
                  compact: true,
                  onTap: () async {
                    await settingsProv.clearCachePreservingDownloads();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Cache cleared — downloads untouched'),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          const Center(
            child: Text(
              'Cutietest v2.0.0 • Spotify Sync + Obsidian Liquid Glass',
              style: TextStyle(
                color: CutietestColors.textMuted,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: CutietestColors.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.0,
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    bool obscure = false,
  }) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: CutietestColors.textSecondary,
          fontSize: 12.5,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}
