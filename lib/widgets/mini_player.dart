import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../screens/now_playing_screen.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutiepy_theme.dart';
import 'artwork_image.dart';
import 'liquid_glass.dart';

class FloatingMiniPlayer extends StatelessWidget {
  const FloatingMiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final track = player.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final settings = context.watch<SettingsProvider>();
    final library = context.watch<LibraryProvider>();
    final accent = settings.accentColor;
    final isLiked = library.isLiked(track.id);

    final totalMs = player.duration.inMilliseconds;
    final progress = totalMs > 0
        ? (player.position.inMilliseconds / totalMs).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        openNowPlayingScreen(context);
      },
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v < -250) {
          HapticFeedback.selectionClick();
          player.skipNext();
        } else if (v > 250) {
          HapticFeedback.selectionClick();
          player.skipPrevious();
        }
      },
      child: GlassContainer(
        borderRadius: 22,
        tintColor: settings.ambientPrimary,
        fillOpacity: 0.16,
        borderOpacity: 0.28,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
              child: Row(
                children: [
                  Hero(
                    tag: 'cutiepy_now_playing_art',
                    child: ArtworkImage(
                      url: track.artworkUrl,
                      width: 46,
                      height: 46,
                      borderRadius: 11,
                      fallbackSeed: track.title,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CutiepyColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: track.isLossless
                                    ? CutiepyColors.losslessGold
                                    : accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '${track.artist} • ${track.format}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: CutiepyColors.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isLiked ? Icons.favorite_rounded : LucideIcons.heart,
                      size: 19,
                      color: isLiked ? accent : CutiepyColors.textSecondary,
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      library.toggleLike(track);
                    },
                  ),
                  const SizedBox(width: 2),
                  GlassIconButton(
                    size: 40,
                    iconSize: 19,
                    active: true,
                    icon: player.isLoading
                        ? LucideIcons.loaderCircle
                        : (player.isPlaying
                            ? LucideIcons.pause
                            : LucideIcons.play),
                    onTap: player.togglePlayPause,
                  ),
                ],
              ),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(22),
              ),
              child: SizedBox(
                height: 2.5,
                child: LinearProgressIndicator(
                  value: player.isLoading ? null : progress,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
