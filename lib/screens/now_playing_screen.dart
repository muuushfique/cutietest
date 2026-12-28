import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutiepy_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/quality_badge.dart';
import '../widgets/track_options_sheet.dart';
import 'artist_screen.dart';
import 'equalizer_sheet.dart';
import 'lyrics_sheet.dart';
import 'queue_sheet.dart';

Future<void> openNowPlayingScreen(BuildContext context) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 300),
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

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  double? _dragSeekMs;
  bool _showRemainingTime = false;

  String _formatDuration(Duration d) {
    final totalSec = d.inSeconds.clamp(0, 99999);
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();
    final settings = context.watch<SettingsProvider>();
    final track = player.currentTrack;

    if (track == null) {
      return Scaffold(
        backgroundColor: CutiepyColors.obsidian,
        body: Center(
          child: GlassPillButton(
            label: 'Back to Cutiepy',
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
        player.position.inMilliseconds.toDouble().clamp(0.0, totalMs > 0 ? totalMs : 1.0);
    final displayPos = Duration(milliseconds: currentMs.round());
    final remaining = player.duration - displayPos;

    return Scaffold(
      backgroundColor: CutiepyColors.obsidian,
      body: GestureDetector(
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) > 650) {
            Navigator.pop(context);
          }
        },
        child: AmbientAuroraBackground(
          intensity: 0.44,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                children: [
                  const SizedBox(height: 6),
                  // Top Bar
                  Row(
                    children: [
                      GlassIconButton(
                        size: 40,
                        iconSize: 20,
                        icon: LucideIcons.chevronDown,
                        onTap: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            const Text(
                              'PLAYING FROM',
                              style: TextStyle(
                                color: CutiepyColors.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              player.contextLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: CutiepyColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GlassIconButton(
                        size: 40,
                        iconSize: 19,
                        icon: LucideIcons.ellipsis,
                        onTap: () => showTrackOptionsSheet(context, track),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Swipeable Hero Artwork with Apple-Music play/pause spring scale
                  GestureDetector(
                    onHorizontalDragEnd: (details) {
                      final v = details.primaryVelocity ?? 0;
                      if (v < -250) {
                        HapticFeedback.mediumImpact();
                        player.skipNext();
                      } else if (v > 250) {
                        HapticFeedback.mediumImpact();
                        player.skipPrevious();
                      }
                    },
                    child: AnimatedScale(
                      scale: player.isPlaying ? 1.0 : 0.90,
                      duration: const Duration(milliseconds: 360),
                      curve: Curves.easeOutBack,
                      child: Container(
                        constraints: const BoxConstraints(
                          maxWidth: 340,
                          maxHeight: 340,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: settings.ambientPrimary
                                  .withValues(alpha: player.isPlaying ? 0.36 : 0.16),
                              blurRadius: player.isPlaying ? 46 : 22,
                              spreadRadius: -4,
                              offset: const Offset(0, 18),
                            ),
                          ],
                        ),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Hero(
                            tag: 'cutiepy_now_playing_art',
                            child: ArtworkImage(
                              url: track.artworkUrl,
                              borderRadius: 28,
                              fallbackSeed: track.title,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Tappable Live Hi-Res Quality Pill
                  GestureDetector(
                    onTap: () => showEqualizerSheet(context),
                    child: QualityBadge(
                      track: track,
                      isOffline: isDownloaded,
                      expanded: true,
                    ),
                  ),
                  const Spacer(),
                  // Track Title, Artist, Like & One-Tap Download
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
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            GestureDetector(
                              onTap: track.artistId != null &&
                                      track.source == TrackSource.audius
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
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (dlProgress != null)
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                value: dlProgress,
                                strokeWidth: 2.5,
                                color: accent,
                              ),
                            ),
                          ),
                        )
                      else
                        GlassIconButton(
                          size: 40,
                          iconSize: 19,
                          active: isDownloaded,
                          icon: isDownloaded
                              ? LucideIcons.circleCheck
                              : LucideIcons.arrowDownToLine,
                          tooltip: isDownloaded ? 'Downloaded Offline' : 'Download Offline',
                          onTap: track.isLocalOnly
                              ? null
                              : () async {
                                  if (isDownloaded) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Available offline in your Library'),
                                      ),
                                    );
                                    return;
                                  }
                                  try {
                                    await library.downloadTrack(
                                      track,
                                      preferLossless:
                                          settings.settings.preferLosslessDownloads,
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Downloaded "${track.title}" offline',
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
                      const SizedBox(width: 8),
                      GlassIconButton(
                        size: 40,
                        iconSize: 20,
                        active: isLiked,
                        icon: isLiked
                            ? Icons.favorite_rounded
                            : LucideIcons.heart,
                        onTap: () => library.toggleLike(track),
                      ),
                    ],
                  ),
                  if (player.errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      player.errorMessage!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CutiepyColors.danger,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // Liquid Glass Scrubber
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: Colors.white,
                      inactiveTrackColor: Colors.white.withValues(alpha: 0.18),
                      thumbColor: Colors.white,
                      overlayColor: accent.withValues(alpha: 0.25),
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6.5,
                      ),
                    ),
                    child: Slider(
                      value: totalMs > 0 ? currentMs.clamp(0.0, totalMs) : 0.0,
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
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(displayPos),
                          style: const TextStyle(
                            color: CutiepyColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(
                            () => _showRemainingTime = !_showRemainingTime,
                          ),
                          child: Text(
                            _showRemainingTime
                                ? '-${_formatDuration(remaining)}'
                                : _formatDuration(player.duration),
                            style: const TextStyle(
                              color: CutiepyColors.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Floating Liquid Glass Transport Row (Unlimited Skips, True Shuffle!)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassIconButton(
                        size: 44,
                        iconSize: 19,
                        active: player.shuffleEnabled,
                        icon: LucideIcons.shuffle,
                        tooltip: 'True Random Shuffle',
                        onTap: player.toggleShuffle,
                      ),
                      GlassIconButton(
                        size: 54,
                        iconSize: 24,
                        icon: LucideIcons.skipBack,
                        onTap: player.skipPrevious,
                      ),
                      // Flagship Liquid Glass Play / Pause Orb
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          player.togglePlayPause();
                        },
                        child: Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.white,
                                Color.lerp(Colors.white, accent, 0.25) ?? Colors.white,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.42),
                                blurRadius: 28,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Center(
                            child: player.isLoading
                                ? const SizedBox(
                                    width: 26,
                                    height: 26,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.8,
                                      color: Colors.black,
                                    ),
                                  )
                                : Icon(
                                    player.isPlaying
                                        ? LucideIcons.pause
                                        : LucideIcons.play,
                                    color: Colors.black,
                                    size: 30,
                                  ),
                          ),
                        ),
                      ),
                      GlassIconButton(
                        size: 54,
                        iconSize: 24,
                        icon: LucideIcons.skipForward,
                        onTap: player.skipNext,
                      ),
                      GlassIconButton(
                        size: 44,
                        iconSize: 19,
                        active: player.repeatMode != CutiepyRepeatMode.off,
                        icon: player.repeatMode == CutiepyRepeatMode.one
                            ? LucideIcons.repeat1
                            : LucideIcons.repeat,
                        tooltip: 'Repeat Mode',
                        onTap: player.cycleRepeatMode,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  // Bottom Floating Liquid Glass Utility Dock
                  GlassContainer(
                    borderRadius: 26,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    fillOpacity: 0.10,
                    showShadow: false,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _dockAction(
                          icon: LucideIcons.micVocal,
                          label: 'Lyrics',
                          active: player.lyrics?.hasSynced == true,
                          accent: accent,
                          onTap: () => showLyricsSheet(context),
                        ),
                        _dockAction(
                          icon: LucideIcons.listOrdered,
                          label: 'Queue',
                          active: player.priorityQueue.isNotEmpty,
                          accent: accent,
                          onTap: () => showQueueSheet(context),
                        ),
                        _dockAction(
                          icon: LucideIcons.slidersVertical,
                          label: 'EQ',
                          active: settings.settings.eqEnabled,
                          accent: accent,
                          onTap: () => showEqualizerSheet(context),
                        ),
                        _dockAction(
                          icon: LucideIcons.moonStar,
                          label: player.sleepRemaining != null
                              ? '${player.sleepRemaining!.inMinutes + 1}m'
                              : (player.sleepAfterCurrentTrack
                                  ? '1 Track'
                                  : 'Sleep'),
                          active: player.hasSleepTimer,
                          accent: accent,
                          onTap: () => _showSleepTimerSheet(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dockAction({
    required IconData icon,
    required String label,
    required bool active,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: active ? accent : CutiepyColors.textSecondary,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: active ? accent : CutiepyColors.textSecondary,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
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
              borderRadius: 28,
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sleep Timer',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Gently fades audio out before pausing',
                    style: TextStyle(
                      color: CutiepyColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),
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
                        label: 'End of Track',
                        compact: true,
                        onTap: () {
                          player.setSleepTimer(null, endOfTrack: true);
                          Navigator.pop(ctx);
                        },
                      ),
                      if (player.hasSleepTimer)
                        GlassPillButton(
                          label: 'Turn Off',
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
