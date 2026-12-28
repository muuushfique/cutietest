import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/spotify_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';

Future<void> showSpotifyConnectSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SpotifyConnectSheet(),
  );
}

class _SpotifyConnectSheet extends StatefulWidget {
  const _SpotifyConnectSheet();

  @override
  State<_SpotifyConnectSheet> createState() => _SpotifyConnectSheetState();
}

class _SpotifyConnectSheetState extends State<_SpotifyConnectSheet> {
  late final TextEditingController _clientIdCtrl;
  final TextEditingController _manualCtrl = TextEditingController();
  final TextEditingController _importUrlCtrl = TextEditingController();
  bool _showManualFallback = false;
  bool _showSetupFields = false;

  static const Color _spotifyGreen = Color(0xFF1ED760);

  @override
  void initState() {
    super.initState();
    final sp = context.read<SpotifyProvider>();
    _clientIdCtrl = TextEditingController(text: sp.session.clientId);
    _showSetupFields = sp.session.clientId.trim().isEmpty;
  }

  @override
  void dispose() {
    _clientIdCtrl.dispose();
    _manualCtrl.dispose();
    _importUrlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<SpotifyProvider>();
    final profile = sp.profile;

    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return GlassContainer(
          borderRadius: 30,
          tintColor: _spotifyGreen,
          fillOpacity: 0.14,
          borderOpacity: 0.24,
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: _spotifyGreen,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.audioLines,
                      color: Colors.black,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sp.isConnected
                              ? 'Spotify Connected'
                              : 'Sign in with Spotify',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          sp.isConnected
                              ? 'Two-way playlist & Liked Songs sync active'
                              : 'Sync your playlists, Liked Songs & profile via official OAuth',
                          style: const TextStyle(
                            color: CutietestColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    size: 36,
                    iconSize: 17,
                    icon: LucideIcons.x,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              if (sp.isConnected && profile != null) ...[
                // Connected Profile Card
                GlassContainer(
                  borderRadius: 20,
                  padding: const EdgeInsets.all(14),
                  showShadow: false,
                  child: Row(
                    children: [
                      ArtworkImage(
                        url: profile.avatarUrl,
                        width: 56,
                        height: 56,
                        borderRadius: 28,
                        fallbackSeed: profile.displayName,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.displayName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (profile.email != null)
                              Text(
                                profile.email!,
                                style: const TextStyle(
                                  color: CutietestColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              '${sp.playlists.length} playlists • ${sp.likedTracks.length} liked songs synced',
                              style: const TextStyle(
                                color: _spotifyGreen,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: _spotifyGreen,
                  title: const Text(
                    'Two-Way Playlist & Likes Sync',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  subtitle: const Text(
                    'Creating playlists, adding songs, or liking tracks in Cutietest updates your Spotify account too.',
                    style: TextStyle(
                      color: CutietestColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: sp.session.twoWaySyncEnabled,
                  onChanged: sp.setTwoWaySyncEnabled,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    GlassPillButton(
                      label: sp.syncing ? 'Syncing...' : 'Sync Now',
                      icon: LucideIcons.refreshCw,
                      primary: true,
                      accentOverride: _spotifyGreen,
                      onTap: sp.syncing ? null : sp.syncAllData,
                    ),
                    const SizedBox(width: 10),
                    GlassPillButton(
                      label: 'Sign Out',
                      icon: LucideIcons.logOut,
                      onTap: sp.signOut,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Import a Spotify Playlist by Link',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _inputField(
                        controller: _importUrlCtrl,
                        hint: 'https://open.spotify.com/playlist/...',
                      ),
                    ),
                    const SizedBox(width: 8),
                    GlassPillButton(
                      label: 'Import',
                      compact: true,
                      primary: true,
                      accentOverride: _spotifyGreen,
                      onTap: () async {
                        try {
                          final pl = await sp
                              .importPlaylistByUrl(_importUrlCtrl.text);
                          if (context.mounted && pl != null) {
                            _importUrlCtrl.clear();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Imported "${pl.name}" from Spotify'),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  e.toString().replaceFirst('Exception: ', ''),
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ] else ...[
                // Clean 1-Tap Official Spotify Login Banner (Supports Email/Password, Google, Apple, Facebook!)
                if (!_showSetupFields) ...[
                  GlassContainer(
                    borderRadius: 18,
                    padding: const EdgeInsets.all(16),
                    showShadow: false,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sign in via Spotify\'s Official Login Page',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Supports Email & Password, Continue with Google, Continue with Apple, and Continue with Facebook — directly on accounts.spotify.com.',
                          style: TextStyle(
                            color: CutietestColors.textSecondary,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: GlassPillButton(
                      label: sp.authenticating
                          ? 'Opening Spotify Login...'
                          : 'Continue with Spotify (Email / Google / Apple)',
                      icon: LucideIcons.logIn,
                      primary: true,
                      accentOverride: _spotifyGreen,
                      onTap: sp.authenticating
                          ? null
                          : () => sp.startSpotifySignIn(_clientIdCtrl.text),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _showSetupFields = true),
                      child: const Text(
                        'Change Spotify Client ID / Redirect URI',
                        style: TextStyle(
                          color: CutietestColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  // One-time Client ID setup (needed once per Spotify Developer app; after saving, sign-in is 1-tap!)
                  GlassContainer(
                    borderRadius: 18,
                    padding: const EdgeInsets.all(14),
                    showShadow: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'One-Time Spotify App Setup (Then 1-Tap Sign-In Forever)',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Spotify\'s official login page supports Email/Password, Google, Apple & Facebook. To authorize your personal build once:\n'
                          '1. Open Spotify Developer Dashboard → Create App (choose "Web API").\n'
                          '2. Add this exact Redirect URI (Spotify requires 127.0.0.1, never localhost):\n'
                          '3. Paste your Client ID below — after this, sign-in is 1 tap!',
                          style: TextStyle(
                            color: CutietestColors.textSecondary,
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: sp.redirectUri));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text('Copied Redirect URI: ${sp.redirectUri}'),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _spotifyGreen.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    sp.redirectUri,
                                    style: const TextStyle(
                                      color: _spotifyGreen,
                                      fontFamily: 'monospace',
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  LucideIcons.copy,
                                  size: 15,
                                  color: _spotifyGreen,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        GlassPillButton(
                          label: 'Open Spotify Developer Dashboard',
                          icon: LucideIcons.externalLink,
                          compact: true,
                          onTap: () => launchUrl(
                            Uri.parse('https://developer.spotify.com/dashboard'),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _inputField(
                    controller: _clientIdCtrl,
                    hint: 'Paste your Spotify Client ID (32-char hex)',
                    label: 'Spotify Client ID',
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: GlassPillButton(
                      label: sp.authenticating
                          ? 'Opening Spotify Login...'
                          : 'Continue with Spotify (Email / Google / Apple)',
                      icon: LucideIcons.logIn,
                      primary: true,
                      accentOverride: _spotifyGreen,
                      onTap: sp.authenticating
                          ? null
                          : () => sp.startSpotifySignIn(_clientIdCtrl.text),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () =>
                      setState(() => _showManualFallback = !_showManualFallback),
                  child: Text(
                    _showManualFallback
                        ? 'Hide manual callback / token paste'
                        : 'Browser didn\'t redirect back? Paste callback URL or token',
                    style: const TextStyle(
                      color: CutietestColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                if (_showManualFallback) ...[
                  _inputField(
                    controller: _manualCtrl,
                    hint: 'cutietest://callback?code=... or Spotify access token',
                  ),
                  const SizedBox(height: 8),
                  GlassPillButton(
                    label: 'Complete Sign-In',
                    compact: true,
                    onTap: () async {
                      final ok = await sp
                          .completeManualCallbackOrToken(_manualCtrl.text);
                      if (ok && context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                  ),
                ],
              ],

              if (sp.errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  sp.errorMessage!,
                  style: const TextStyle(
                    color: CutietestColors.danger,
                    fontSize: 12.5,
                  ),
                ),
              ] else if (sp.statusMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  sp.statusMessage!,
                  style: const TextStyle(
                    color: _spotifyGreen,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    String? label,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: CutietestColors.textSecondary),
        hintText: hint,
        hintStyle: const TextStyle(color: CutietestColors.textMuted, fontSize: 13),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
      ),
    );
  }
}
