import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../widgets/artwork_image.dart';
import 'equalizer_sheet.dart';

/// Full-screen Spotify / Spicy-Lyrics style word/line-synced lyrics with
/// progressive depth-of-field Gaussian blur on surrounding lines.
Future<void> showLyricsSheet(BuildContext context) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 340),
      pageBuilder: (_, _, _) => const _FullScreenLyricsView(),
      transitionsBuilder: (_, animation, _, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      },
    ),
  );
}

class _FullScreenLyricsView extends StatefulWidget {
  const _FullScreenLyricsView();

  @override
  State<_FullScreenLyricsView> createState() => _FullScreenLyricsViewState();
}

class _FullScreenLyricsViewState extends State<_FullScreenLyricsView> {
  final ScrollController _scrollController = ScrollController();
  int _lastScrolledIndex = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _autoScrollTo(int activeIndex) {
    if (activeIndex < 0 || activeIndex == _lastScrolledIndex) return;
    _lastScrolledIndex = activeIndex;
    if (!_scrollController.hasClients) return;
    final targetOffset = (activeIndex * 76.0 - 110.0).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOutCubic,
    );
  }

  String _fmt(Duration d) {
    final s = d.inSeconds.clamp(0, 99999);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final settings = context.watch<SettingsProvider>();
    final track = player.currentTrack;
    final lyrics = player.lyrics;
    final activeIdx = player.activeLyricIndex;

    if (lyrics != null && lyrics.hasSynced) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _autoScrollTo(activeIdx);
      });
    }

    final totalMs = player.duration.inMilliseconds.toDouble();
    final currentMs = player.position.inMilliseconds
        .toDouble()
        .clamp(0.0, totalMs > 0 ? totalMs : 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0E130F),
      body: Stack(
        children: [
          // Deep cover-tinted gradient background (matching Spotishit lyrics.png!)
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 700),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(settings.ambientPrimary, Colors.black, 0.62) ??
                        const Color(0xFF1A251B),
                    Color.lerp(settings.ambientSecondary, Colors.black, 0.78) ??
                        const Color(0xFF121212),
                    const Color(0xFF0A0A0D),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  // Compact Top Header (artwork + title + artist, like lyrics.png!)
                  Row(
                    children: [
                      if (track != null) ...[
                        ArtworkImage(
                          url: track.artworkUrl,
                          width: 54,
                          height: 54,
                          borderRadius: 10,
                          fallbackSeed: track.title,
                        ),
                        const SizedBox(width: 14),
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
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Lyrics Viewport with Progressive Depth-of-Field Blur!
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        if (player.loadingLyrics) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          );
                        }
                        if (lyrics == null || lyrics.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.micOff,
                                  size: 40,
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No synced lyrics available for this track',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        if (lyrics.isInstrumental) {
                          return const Center(
                            child: Text(
                              '♫ Instrumental',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          );
                        }

                        if (lyrics.hasSynced) {
                          return ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            itemCount: lyrics.syncedLines.length,
                            itemBuilder: (context, idx) {
                              final line = lyrics.syncedLines[idx];
                              final dist =
                                  activeIdx < 0 ? idx : (idx - activeIdx).abs();
                              final isActive = idx == activeIdx;
                              final blurSigma = isActive
                                  ? 0.0
                                  : (dist == 1 ? 1.1 : (dist == 2 ? 2.2 : 3.2));

                              final textWidget = Text(
                                line.text,
                                style: TextStyle(
                                  fontSize: isActive ? 29 : 25,
                                  height: 1.28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  color: isActive
                                      ? Colors.white
                                      : Colors.white.withValues(
                                          alpha: dist == 1 ? 0.52 : 0.32,
                                        ),
                                ),
                              );

                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  player.seek(line.timestamp);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: blurSigma > 0
                                      ? ImageFiltered(
                                          imageFilter: ImageFilter.blur(
                                            sigmaX: blurSigma,
                                            sigmaY: blurSigma,
                                          ),
                                          child: textWidget,
                                        )
                                      : textWidget,
                                ),
                              );
                            },
                          );
                        }

                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            lyrics.plainLyrics ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              height: 1.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Bottom Scrubber & Minimal Spotify Controls (matching lyrics.png!)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmt(player.position),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 11.5,
                          ),
                        ),
                        Text(
                          _fmt(player.duration),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: Colors.white,
                      inactiveTrackColor: Colors.white.withValues(alpha: 0.22),
                      thumbColor: Colors.white,
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 5.5,
                      ),
                      overlayShape: SliderComponentShape.noOverlay,
                    ),
                    child: Slider(
                      value: totalMs > 0 ? currentMs : 0,
                      min: 0,
                      max: totalMs > 0 ? totalMs : 1,
                      onChanged: totalMs > 0
                          ? (v) =>
                              player.seek(Duration(milliseconds: v.round()))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(
                          LucideIcons.slidersHorizontal,
                          color: Colors.white,
                          size: 22,
                        ),
                        onPressed: () => showEqualizerSheet(context),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.skip_previous_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                        onPressed: player.skipPrevious,
                      ),
                      GestureDetector(
                        onTap: player.togglePlayPause,
                        child: Container(
                          width: 62,
                          height: 62,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            player.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.black,
                            size: 34,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.skip_next_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                        onPressed: player.skipNext,
                      ),
                      IconButton(
                        icon: const Icon(
                          LucideIcons.minimize2,
                          color: Colors.white,
                          size: 22,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
