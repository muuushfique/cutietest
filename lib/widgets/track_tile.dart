import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutiepy_theme.dart';
import 'artwork_image.dart';
import 'playing_bars.dart';
import 'quality_badge.dart';
import 'track_options_sheet.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
    this.indexNumber,
    this.trailingOverride,
    this.showArtwork = true,
  });

  final Track track;
  final VoidCallback onTap;
  final int? indexNumber;
  final Widget? trailingOverride;
  final bool showArtwork;

  @override
  Widget build(BuildContext context) {
    final accent = context.select<SettingsProvider, Color>((s) => s.accentColor);
    final preferLossless = context.select<SettingsProvider, bool>(
      (s) => s.settings.preferLosslessDownloads,
    );
    final currentTrackId =
        context.select<PlayerProvider, String?>((p) => p.currentTrack?.id);
    final isPlaying = context.select<PlayerProvider, bool>((p) => p.isPlaying);
    final library = context.watch<LibraryProvider>();

    final isActive = currentTrackId == track.id;
    final isDownloaded = library.isDownloaded(track.id) || track.isLocalOnly;
    final progress = library.downloadProgressFor(track.id);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          showTrackOptionsSheet(context, track);
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: isActive
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: accent.withValues(alpha: 0.10),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.22),
                    width: 0.7,
                  ),
                )
              : null,
          child: Row(
            children: [
              if (indexNumber != null)
                SizedBox(
                  width: 28,
                  child: isActive
                      ? Center(
                          child: PlayingBars(
                            color: accent,
                            isPlaying: isPlaying,
                            size: 14,
                          ),
                        )
                      : Text(
                          '$indexNumber',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: CutiepyColors.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              if (showArtwork) ...[
                Stack(
                  alignment: Alignment.center,
                  children: [
                    ArtworkImage(
                      url: track.artworkUrl,
                      width: 50,
                      height: 50,
                      borderRadius: 10,
                      fallbackSeed: track.title,
                    ),
                    if (isActive && indexNumber == null)
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: PlayingBars(
                            color: accent,
                            isPlaying: isPlaying,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isActive ? accent : CutiepyColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        letterSpacing: -0.15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (isDownloaded) ...[
                          Icon(
                            LucideIcons.circleCheck,
                            size: 12.5,
                            color: accent,
                          ),
                          const SizedBox(width: 4),
                        ],
                        QualityBadge(track: track),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            track.releaseYear != null
                                ? '${track.artist} • ${track.releaseYear}'
                                : track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CutiepyColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (trailingOverride != null)
                trailingOverride!
              else ...[
                if (progress != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 2.2,
                        color: accent,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                  )
                else if (!isDownloaded)
                  IconButton(
                    icon: const Icon(
                      LucideIcons.arrowDownToLine,
                      size: 18,
                      color: CutiepyColors.textSecondary,
                    ),
                    tooltip: 'Download offline',
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      try {
                        await library.downloadTrack(
                          track,
                          preferLossless: preferLossless,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Downloaded "${track.title}" (${track.qualitySummary})',
                              ),
                            ),
                          );
                        }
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
                    },
                  ),
                IconButton(
                  icon: const Icon(
                    LucideIcons.ellipsisVertical,
                    size: 18,
                    color: CutiepyColors.textSecondary,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showTrackOptionsSheet(context, track),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
