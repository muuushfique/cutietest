import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/track.dart';
import '../screens/artist_screen.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutietest_theme.dart';
import 'artwork_image.dart';
import 'liquid_glass.dart';
import 'quality_badge.dart';

Future<void> showTrackOptionsSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _TrackOptionsSheet(track: track),
  );
}

class _TrackOptionsSheet extends StatelessWidget {
  const _TrackOptionsSheet({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final player = context.read<PlayerProvider>();
    final settings = context.watch<SettingsProvider>();
    final accent = settings.accentColor;

    final isLiked = library.isLiked(track.id);
    final isDownloaded = library.isDownloaded(track.id);
    final isDownloading = library.isDownloading(track.id);
    final isBlocked = library.isBlocked(track.id);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: GlassContainer(
          borderRadius: 28,
          fillOpacity: 0.14,
          borderOpacity: 0.24,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  ArtworkImage(
                    url: track.artworkUrl,
                    width: 56,
                    height: 56,
                    borderRadius: 12,
                    fallbackSeed: track.title,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CutietestColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CutietestColors.textSecondary,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            QualityBadge(
                              track: track,
                              isOffline: isDownloaded || track.isLocalOnly,
                              expanded: true,
                            ),
                            if (track.bpm != null && track.bpm! > 0)
                              _metaChip('${track.bpm!.round()} BPM'),
                            if (track.musicalKey != null &&
                                track.musicalKey!.isNotEmpty)
                              _metaChip(track.musicalKey!),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(color: Colors.white.withValues(alpha: 0.10), height: 1),
              const SizedBox(height: 6),
              _optionTile(
                icon: LucideIcons.listStart,
                label: 'Play Next',
                subtitle: 'Plays immediately after current track',
                accent: accent,
                onTap: () {
                  player.playNext(track);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Playing "${track.title}" next')),
                  );
                },
              ),
              _optionTile(
                icon: LucideIcons.listPlus,
                label: 'Add to Queue',
                onTap: () {
                  player.addToQueue(track);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Added "${track.title}" to queue')),
                  );
                },
              ),
              _optionTile(
                icon: isLiked ? LucideIcons.heartOff : LucideIcons.heart,
                label: isLiked ? 'Remove from Liked Songs' : 'Add to Liked Songs',
                accent: isLiked ? CutietestColors.danger : accent,
                onTap: () async {
                  await library.toggleLike(track);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
              if (!track.isLocalOnly)
                _optionTile(
                  icon: isDownloaded
                      ? LucideIcons.trash2
                      : (isDownloading
                          ? LucideIcons.circleX
                          : LucideIcons.arrowDownToLine),
                  label: isDownloaded
                      ? 'Remove Offline Download'
                      : (isDownloading
                          ? 'Cancel Download'
                          : 'Download Offline (${track.isLossless ? track.format : '320kbps'})'),
                  accent: isDownloaded ? CutietestColors.danger : accent,
                  onTap: () async {
                    Navigator.pop(context);
                    if (isDownloaded) {
                      await library.removeDownload(track.id);
                    } else if (isDownloading) {
                      library.cancelDownload(track.id);
                    } else {
                      try {
                        await library.downloadTrack(
                          track,
                          preferLossless:
                              settings.settings.preferLosslessDownloads,
                        );
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                e.toString().replaceFirst('UnsupportedError: ', ''),
                              ),
                            ),
                          );
                        }
                      }
                    }
                  },
                ),
              _optionTile(
                icon: LucideIcons.listMusic,
                label: 'Add to Playlist',
                onTap: () {
                  Navigator.pop(context);
                  _showAddToPlaylistDialog(context, track);
                },
              ),
              if (track.artistId != null &&
                  (track.source == TrackSource.audius ||
                      track.source == TrackSource.spotify))
                _optionTile(
                  icon: LucideIcons.userRound,
                  label: 'Go to Artist Discography',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ArtistScreen(
                          artistId: track.artistId!,
                          artistName: track.artist,
                        ),
                      ),
                    );
                  },
                ),
              _optionTile(
                icon: LucideIcons.share2,
                label: 'Share Track',
                onTap: () {
                  Navigator.pop(context);
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          'Listening to "${track.title}" by ${track.artist} in ${track.qualitySummary} on Cutietest',
                    ),
                  );
                },
              ),
              _optionTile(
                icon: LucideIcons.ban,
                label: isBlocked ? 'Unblock This Song' : 'Block This Song',
                subtitle: isBlocked
                    ? 'Allow back in shuffles & discovery'
                    : 'Permanently hide from shuffles & mixes',
                accent: CutietestColors.danger,
                onTap: () async {
                  if (isBlocked) {
                    await library.unblockTrack(track.id);
                  } else {
                    await library.blockTrack(track);
                  }
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isBlocked
                              ? 'Unblocked "${track.title}"'
                              : 'Blocked "${track.title}" — hidden from shuffles & feeds',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: CutietestColors.textSecondary,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _optionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    String? subtitle,
    Color? accent,
  }) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Icon(icon, size: 20, color: accent ?? CutietestColors.textPrimary),
      title: Text(
        label,
        style: TextStyle(
          color: accent == CutietestColors.danger
              ? CutietestColors.danger
              : CutietestColors.textPrimary,
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: const TextStyle(
                color: CutietestColors.textMuted,
                fontSize: 11.5,
              ),
            )
          : null,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}

Future<void> _showAddToPlaylistDialog(BuildContext context, Track track) async {
  final library = context.read<LibraryProvider>();
  final controller = TextEditingController();

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            0,
            12,
            MediaQuery.of(ctx).viewInsets.bottom + 12,
          ),
          child: GlassContainer(
            borderRadius: 28,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add to Playlist',
                  style: TextStyle(
                    color: CutietestColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Create new playlist...',
                          hintStyle:
                              const TextStyle(color: CutietestColors.textMuted),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.07),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GlassPillButton(
                      label: 'Create',
                      primary: true,
                      compact: true,
                      onTap: () async {
                        final pl = await library.createPlaylist(
                          controller.text.isEmpty ? 'My Cutietest Mix' : controller.text,
                          initialTracks: [track],
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added to new playlist "${pl.name}"'),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
                if (library.allPlaylists.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: library.allPlaylists.length,
                      itemBuilder: (_, idx) {
                        final pl = library.allPlaylists[idx];
                        return ListTile(
                          leading: ArtworkImage(
                            url: pl.effectiveArtwork,
                            width: 42,
                            height: 42,
                            borderRadius: 6,
                            fallbackSeed: pl.name,
                          ),
                          title: Text(
                            pl.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${pl.isSpotifySynced ? 'Spotify Sync • ' : ''}${pl.effectiveTrackCount} songs',
                            style: const TextStyle(
                              color: CutietestColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          onTap: () async {
                            final added =
                                await library.addTrackToPlaylist(pl.id, track);
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    added
                                        ? (pl.isSpotifySynced
                                            ? 'Added to "${pl.name}" & synced to Spotify'
                                            : 'Added to "${pl.name}"')
                                        : 'Already in "${pl.name}"',
                                  ),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
  controller.dispose();
}
