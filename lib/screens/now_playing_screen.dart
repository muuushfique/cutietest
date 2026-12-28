import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/track_options_sheet.dart';
import 'artist_screen.dart';
import 'equalizer_sheet.dart';
import 'lyrics_sheet.dart';
import 'queue_sheet.dart';

Future<void> openNowPlayingScreen(BuildContext context) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => const NowPlayingScreen(),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    ),
  );
}

/// Authentic Spotify Now Playing screen with full-bleed cover color wash,
/// clean Spotify transport controls, swipe-to-skip artwork, and inline Lyrics card.
class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  double? _dragSeekMs;
  bool _showRemaining = false;

  String _fmt(Duration d) {
    final s = d.inSeconds.clamp(0, 99999);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();
    final settings = context.watch<SettingsProvider>();
    final track = player.currentTrack;

    if (track == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: Center(
          child: GlassPillButton(
            label: 'Back',
            onTap: () => Navigator.pop(context),
          ),
        ),
      );
    }

    final accent = settings.accentColor;
    final isLiked = library.isLiked(track.id);
    final isDownloaded = library.isDownloaded(track.id) || track.isLocalOnly;
    final dlProgress = library.downloadProgressFor(track.id);

    final totalMs = player.duration.inMilliseconds.toDouble();
    final currentMs = _dragSeekMs ??
        player.position.inMilliseconds
            .toDouble()
            .clamp(0.0, totalMs > 0 ? totalMs : 1.0);
    final displayPos = Duration(milliseconds: currentMs.round());
    final remaining = player.duration - displayPos;
    final lyrics = player.lyrics;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: GestureDetector(
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) > 700) {
            Navigator.pop(context);
          }
        },
        child: Stack(
          children: [
            // Full-bleed atmospheric cover-tinted Spotify gradient
            Positioned.fill(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 650),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.lerp(settings.ambientPrimary, Colors.black, 0.42) ??
                          const Color(0xFF282828),
                      Color.lerp(settings.ambientSecondary, Colors.black, 0.72) ??
                          const Color(0xFF161618),
                      const Color(0xFF121212),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  children: [
                    const SizedBox(height: 6),
                    // Top Bar (matching Spotify / Spotishit now-playing.png!)
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                'PLAYING FROM',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.70),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                player.contextLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          onPressed: () => showTrackOptionsSheet(context, track),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Large Swipeable Square Artwork
                    GestureDetector(
                      onHorizontalDragEnd: (details) {
                        final v = details.primaryVelocity ?? 0;
                        if (v < -220) {
                          HapticFeedback.mediumImpact();
                          player.skipNext();
                        } else if (v > 220) {
                          HapticFeedback.mediumImpact();
                          player.skipPrevious();
                        }
                      },
                      child: AnimatedScale(
                        scale: player.isPlaying ? 1.0 : 0.94,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 360),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 32,
                                offset: const Offset(0, 16),
                              ),
                            ],
                          ),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Hero(
                              tag: 'cutietest_now_playing_art',
                              child: ArtworkImage(
                                url: track.artworkUrl,
                                borderRadius: 12,
                                fallbackSeed: track.title,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Left-aligned Bold Title + Artist + Spotify (+) / (✓) Save Button
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              GestureDetector(
                                onTap: track.artistId != null
                                    ? () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => ArtistScreen(
                                              artistId: track.artistId!,
                                              artistName: track.artist,
                                            ),
                                          ),
                                        );
                                      }
                                    : null,
                                child: Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.74),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            library.toggleLike(track);
                          },
                          child: Icon(
                            isLiked
                                ? Icons.check_circle_rounded
                                : Icons.add_circle_outline_rounded,
                            size: 30,
                            color: isLiked ? accent : Colors.white,
                          ),
                        ),
                      ],
                    ),

                    // Subtle Audio Quality / Resolved Source Line
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GestureDetector(
                        onTap: () => showEqualizerSheet(context),
                        child: Text(
                          [
                            if (isDownloaded) 'OFFLINE',
                            track.qualitySummary,
                            if (track.resolvedFromSource != null)
                              track.resolvedFromSource!,
                          ].join(' • '),
                          style: TextStyle(
                            color: track.isLossless
                                ? CutietestColors.losslessGold
                                : Colors.white.withValues(alpha: 0.56),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),

                    if (player.errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        player.errorMessage!,
                        style: const TextStyle(
                          color: CutietestColors.danger,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),

                    // Authentic Thin White Spotify Scrubber
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: Colors.white,
                        inactiveTrackColor: Colors.white.withValues(alpha: 0.22),
                        thumbColor: Colors.white,
                        overlayColor: Colors.white.withValues(alpha: 0.16),
                        trackHeight: 3.5,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: SliderComponentShape.noOverlay,
                      ),
                      child: Slider(
                        value:
                            totalMs > 0 ? currentMs.clamp(0.0, totalMs) : 0.0,
                        min: 0.0,
                        max: totalMs > 0 ? totalMs : 1.0,
                        onChanged: totalMs > 0
                            ? (v) => setState(() => _dragSeekMs = v)
                            : null,
                        onChangeEnd: (v) async {
                          await player.seek(Duration(milliseconds: v.round()));
                          if (mounted) setState(() => _dragSeekMs = null);
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmt(displayPos),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.68),
                            fontSize: 12,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(
                            () => _showRemaining = !_showRemaining,
                          ),
                          child: Text(
                            _showRemaining
                                ? '-${_fmt(remaining)}'
                                : _fmt(player.duration),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.68),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Iconic Spotify Transport Row (matching now-playing.png!)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(
                            LucideIcons.shuffle,
                            size: 22,
                            color: player.shuffleEnabled
                                ? accent
                                : Colors.white.withValues(alpha: 0.85),
                          ),
                          onPressed: player.toggleShuffle,
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            size: 38,
                            color: Colors.white,
                          ),
                          onPressed: player.skipPrevious,
                        ),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            player.togglePlayPause();
                          },
                          child: Container(
                            width: 66,
                            height: 66,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: player.isLoading
                                  ? const SizedBox(
                                      width: 26,
                                      height: 26,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.6,
                                        color: Colors.black,
                                      ),
                                    )
                                  : Icon(
                                      player.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.black,
                                      size: 38,
                                    ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            size: 38,
                            color: Colors.white,
                          ),
                          onPressed: player.skipNext,
                        ),
                        IconButton(
                          icon: Icon(
                            player.repeatMode == CutietestRepeatMode.one
                                ? LucideIcons.repeat1
                                : LucideIcons.repeat,
                            size: 22,
                            color: player.repeatMode != CutietestRepeatMode.off
                                ? accent
                                : Colors.white.withValues(alpha: 0.85),
                          ),
                          onPressed: player.cycleRepeatMode,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Utility Icon Bar (Download, EQ, Sleep Timer, Queue)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: dlProgress != null
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    value: dlProgress,
                                    strokeWidth: 2,
                                    color: accent,
                                  ),
                                )
                              : Icon(
                                  isDownloaded
                                      ? Icons.arrow_circle_down_rounded
                                      : LucideIcons.arrowDownToLine,
                                  size: 21,
                                  color: isDownloaded
                                      ? accent
                                      : Colors.white.withValues(alpha: 0.8),
                                ),
                          tooltip: isDownloaded ? 'Downloaded' : 'Download Offline',
                          onPressed: track.isLocalOnly
                              ? null
                              : () async {
                                  if (isDownloaded) return;
                                  try {
                                    await library.downloadTrack(
                                      track,
                                      preferLossless: settings
                                          .settings.preferLosslessDownloads,
                                    );
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            e.toString().replaceFirst(
                                                'UnsupportedError: ', ''),
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                        ),
                        IconButton(
                          icon: Icon(
                            LucideIcons.slidersVertical,
                            size: 20,
                            color: settings.settings.eqEnabled
                                ? accent
                                : Colors.white.withValues(alpha: 0.8),
                          ),
                          tooltip: '10-Band EQ',
                          onPressed: () => showEqualizerSheet(context),
                        ),
                        IconButton(
                          icon: Icon(
                            LucideIcons.moonStar,
                            size: 20,
                            color: player.hasSleepTimer
                                ? accent
                                : Colors.white.withValues(alpha: 0.8),
                          ),
                          tooltip: 'Sleep Timer',
                          onPressed: () => _showSleepTimerSheet(context),
                        ),
                        IconButton(
                          icon: Icon(
                            LucideIcons.listOrdered,
                            size: 21,
                            color: player.priorityQueue.isNotEmpty
                                ? accent
                                : Colors.white.withValues(alpha: 0.8),
                          ),
                          tooltip: 'Up Next Queue',
                          onPressed: () => showQueueSheet(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Authentic Spotify Scrollable Inline Lyrics Card!
                    GestureDetector(
                      onTap: () => showLyricsSheet(context),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: Color.lerp(
                                settings.ambientPrimary,
                                const Color(0xFF1F1F26),
                                0.55,
                              ) ??
                              const Color(0xFF23232B),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Lyrics',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.28),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'EXPAND',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                      SizedBox(width: 4),
                                      Icon(
                                        LucideIcons.maximize2,
                                        size: 11,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (player.loadingLyrics)
                              Text(
                                'Loading synced lyrics...',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            else if (lyrics != null && lyrics.hasSynced)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: List.generate(
                                  3.clamp(0, lyrics.syncedLines.length),
                                  (offset) {
                                    final start = player.activeLyricIndex < 0
                                        ? 0
                                        : player.activeLyricIndex;
                                    final idx = (start + offset).clamp(
                                      0,
                                      lyrics.syncedLines.length - 1,
                                    );
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Text(
                                        lyrics.syncedLines[idx].text,
                                        style: TextStyle(
                                          color: offset == 0
                                              ? Colors.white
                                              : Colors.white
                                                  .withValues(alpha: 0.58),
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                          height: 1.25,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                            else if (lyrics != null && lyrics.hasPlain)
                              Text(
                                lyrics.plainLyrics!
                                    .split('\n')
                                    .take(4)
                                    .join('\n'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
                                ),
                              )
                            else
                              Text(
                                'Tap to open full-screen lyrics view',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSleepTimerSheet(BuildContext context) async {
    final player = context.read<PlayerProvider>();
    final accent = context.read<SettingsProvider>().accentColor;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: GlassContainer(
              borderRadius: 26,
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sleep timer',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final mins in [5, 15, 30, 45, 60])
                        GlassPillButton(
                          label: '$mins min',
                          compact: true,
                          onTap: () {
                            player.setSleepTimer(Duration(minutes: mins));
                            Navigator.pop(ctx);
                          },
                        ),
                      GlassPillButton(
                        label: 'End of track',
                        compact: true,
                        onTap: () {
                          player.setSleepTimer(null, endOfTrack: true);
                          Navigator.pop(ctx);
                        },
                      ),
                      if (player.hasSleepTimer)
                        GlassPillButton(
                          label: 'Turn off',
                          compact: true,
                          primary: true,
                          accentOverride: accent,
                          onTap: () {
                            player.cancelSleepTimer();
                            Navigator.pop(ctx);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
