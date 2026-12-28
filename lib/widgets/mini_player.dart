import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../screens/now_playing_screen.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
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
        if (v < -220) {
          HapticFeedback.selectionClick();
          player.skipNext();
        } else if (v > 220) {
          HapticFeedback.selectionClick();
          player.skipPrevious();
        }
      },
      child: GlassContainer(
        borderRadius: 20,
        tintColor: settings.ambientPrimary,
        fillOpacity: 0.22,
        borderOpacity: 0.24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 8, 12, 8),
              child: Row(
                children: [
                  Hero(
                    tag: 'cutietest_now_playing_art',
                    child: ArtworkImage(
                      url: track.artworkUrl,
                      width: 44,
                      height: 44,
                      borderRadius: 10,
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
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Output / Hi-Res indicator
                  Icon(
                    track.isLossless
                        ? LucideIcons.audioWaveform
                        : LucideIcons.headphones,
                    size: 17,
                    color: accent,
                  ),
                  const SizedBox(width: 12),
                  // Spotify-style Saved Checkmark / Add Circle
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      library.toggleLike(track);
                    },
                    child: Icon(
                      isLiked
                          ? Icons.check_circle_rounded
                          : Icons.add_circle_outline_rounded,
                      size: 22,
                      color: isLiked ? accent : Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Clean crisp white Play/Pause (just like Spotify & Spotishit!)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      player.togglePlayPause();
                    },
                    child: player.isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            player.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 28,
                            color: Colors.white,
                          ),
                  ),
                ],
              ),
            ),
            // Ultra-thin Spotify bottom progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: SizedBox(
                  height: 2,
                  child: LinearProgressIndicator(
                    value: player.isLoading ? null : progress,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
          ],
        ),
      ),
    );
  }
}
