import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutietest_theme.dart';
import 'artwork_image.dart';
import 'playing_bars.dart';
import 'track_options_sheet.dart';

/// Authentic Spotify-density track row: crisp artwork, bold title, clean artist
/// subtitle with subtle offline/lossless indicator, quick Like & options menu.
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
    final currentTrackId =
        context.select<PlayerProvider, String?>((p) => p.currentTrack?.id);
    final isPlaying = context.select<PlayerProvider, bool>((p) => p.isPlaying);
    final library = context.watch<LibraryProvider>();

    final isActive = currentTrackId == track.id;
    final isLiked = library.isLiked(track.id);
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
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            children: [
              if (indexNumber != null && !showArtwork)
                SizedBox(
                  width: 28,
                  child: isActive
                      ? Center(
                          child: PlayingBars(
                            color: accent,
                            isPlaying: isPlaying,
                            size: 13,
                          ),
                        )
                      : Text(
                          '$indexNumber',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: CutietestColors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              if (showArtwork) ...[
                ArtworkImage(
                  url: track.artworkUrl,
                  width: 48,
                  height: 48,
                  borderRadius: 6,
                  fallbackSeed: track.title,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isActive && showArtwork) ...[
                          PlayingBars(
                            color: accent,
                            isPlaying: isPlaying,
                            size: 12,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isActive ? accent : Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              letterSpacing: -0.15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (isDownloaded) ...[
                          Icon(
                            Icons.arrow_circle_down_rounded,
                            size: 13.5,
                            color: accent,
                          ),
                          const SizedBox(width: 4),
                        ],
                        if (track.isLossless) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.5,
                              vertical: 1,
                            ),
                            margin: const EdgeInsets.only(right: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              track.format.toUpperCase(),
                              style: const TextStyle(
                                color: CutietestColors.losslessGold,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                        Expanded(
                          child: Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CutietestColors.textSecondary,
                              fontSize: 13,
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
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 2,
                        color: accent,
                      ),
                    ),
                  )
                else
                  IconButton(
                    icon: Icon(
                      isLiked
                          ? Icons.favorite_rounded
                          : LucideIcons.heart,
                      size: 19,
                      color: isLiked ? accent : CutietestColors.textSecondary,
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      library.toggleLike(track);
                    },
                  ),
                IconButton(
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: CutietestColors.textSecondary,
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
