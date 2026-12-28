import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutiepy_theme.dart';
import '../widgets/liquid_glass.dart';

Future<void> showLyricsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _LyricsSheet(),
  );
}

class _LyricsSheet extends StatefulWidget {
  const _LyricsSheet();

  @override
  State<_LyricsSheet> createState() => _LyricsSheetState();
}

class _LyricsSheetState extends State<_LyricsSheet> {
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
    final targetOffset = (activeIndex * 66.0 - 140.0).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final settings = context.watch<SettingsProvider>();
    final accent = settings.accentColor;
    final track = player.currentTrack;
    final lyrics = player.lyrics;
    final activeIdx = player.activeLyricIndex;

    if (lyrics != null && lyrics.hasSynced) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _autoScrollTo(activeIdx);
      });
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      builder: (context, _) {
        return GlassContainer(
          borderRadius: 32,
          tintColor: settings.ambientPrimary,
          fillOpacity: 0.22,
          borderOpacity: 0.26,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.30),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Lyrics',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            if (lyrics?.hasSynced == true) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.20),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  'SYNCED',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (track != null)
                          Text(
                            '${track.title} • ${track.artist}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CutiepyColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    size: 38,
                    iconSize: 18,
                    icon: LucideIcons.x,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Builder(
                  builder: (_) {
                    if (player.loadingLyrics) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: accent),
                            const SizedBox(height: 14),
                            const Text(
                              'Finding synced lyrics via LRCLIB...',
                              style: TextStyle(
                                color: CutiepyColors.textSecondary,
                              ),
                            ),
                          ],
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
                              size: 44,
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No synced lyrics found for this track',
                              style: TextStyle(
                                color: CutiepyColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Independent mixes, live sets, and instrumentals often have no lyrics.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: CutiepyColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (lyrics.isInstrumental) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.music4,
                              size: 48,
                              color: accent,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Instrumental Track',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Sit back and enjoy the hi-res soundscape.',
                              style: TextStyle(
                                color: CutiepyColors.textSecondary,
                              ),
                            ),
                          ],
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
                          final isActive = idx == activeIdx;
                          final isPast = idx < activeIdx;

                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              player.seek(line.timestamp);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(
                                vertical: 11,
                                horizontal: 6,
                              ),
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 260),
                                style: TextStyle(
                                  fontSize: isActive ? 25 : 20,
                                  height: 1.32,
                                  fontWeight: isActive
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  letterSpacing: -0.4,
                                  color: isActive
                                      ? Colors.white
                                      : isPast
                                          ? Colors.white.withValues(alpha: 0.36)
                                          : Colors.white.withValues(alpha: 0.56),
                                  shadows: isActive
                                      ? [
                                          Shadow(
                                            color: accent.withValues(alpha: 0.55),
                                            blurRadius: 18,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Text(line.text),
                              ),
                            ),
                          );
                        },
                      );
                    }

                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        lyrics.plainLyrics ?? '',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 19,
                          height: 1.62,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                lyrics?.hasSynced == true
                    ? 'Tap any lyric line to jump straight there • Powered by LRCLIB'
                    : 'Powered by open LRCLIB lyrics',
                style: const TextStyle(
                  color: CutiepyColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
