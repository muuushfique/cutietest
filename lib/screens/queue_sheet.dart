import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/playing_bars.dart';

Future<void> showQueueSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _QueueSheet(),
  );
}

class _QueueSheet extends StatefulWidget {
  const _QueueSheet();

  @override
  State<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends State<_QueueSheet> {
  bool _multiSelectMode = false;
  final Set<String> _selectedIds = {};

  void _toggleSelect(String trackId) {
    setState(() {
      if (_selectedIds.contains(trackId)) {
        _selectedIds.remove(trackId);
      } else {
        _selectedIds.add(trackId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.read<LibraryProvider>();
    final settings = context.watch<SettingsProvider>();
    final accent = settings.accentColor;

    final current = player.currentTrack;
    final priority = player.priorityQueue;
    final upNext = player.upNextQueue;
    final hasQueuedItems = priority.isNotEmpty || upNext.isNotEmpty;

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.50,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return GlassContainer(
          borderRadius: 32,
          tintColor: settings.ambientPrimary,
          fillOpacity: 0.20,
          borderOpacity: 0.24,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Up Next Queue',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          'Drag to reorder • Swipe left to remove',
                          style: TextStyle(
                            color: CutietestColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasQueuedItems)
                    GlassPillButton(
                      label: _multiSelectMode ? 'Done' : 'Select',
                      compact: true,
                      onTap: () {
                        setState(() {
                          _multiSelectMode = !_multiSelectMode;
                          if (!_multiSelectMode) _selectedIds.clear();
                        });
                      },
                    ),
                  const SizedBox(width: 8),
                  GlassIconButton(
                    size: 36,
                    iconSize: 17,
                    icon: LucideIcons.x,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (hasQueuedItems)
                Row(
                  children: [
                    if (_multiSelectMode && _selectedIds.isNotEmpty)
                      GlassPillButton(
                        label: 'Remove (${_selectedIds.length})',
                        icon: LucideIcons.trash2,
                        compact: true,
                        accentOverride: CutietestColors.danger,
                        primary: true,
                        onTap: () {
                          player.removeMultipleByIds(_selectedIds);
                          setState(() {
                            _selectedIds.clear();
                            _multiSelectMode = false;
                          });
                        },
                      )
                    else ...[
                      GlassPillButton(
                        label: 'Clear Queue',
                        icon: LucideIcons.listX,
                        compact: true,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          player.clearQueue();
                        },
                      ),
                      const SizedBox(width: 8),
                      GlassPillButton(
                        label: 'Save as Playlist',
                        icon: LucideIcons.bookmarkPlus,
                        compact: true,
                        onTap: () async {
                          final tracks = player.snapshotFullQueue();
                          if (tracks.isEmpty) return;
                          final pl = await library.createPlaylist(
                            'Queue Mix ${DateTime.now().month}/${DateTime.now().day}',
                            initialTracks: tracks,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Saved ${tracks.length} tracks to "${pl.name}"',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    if (current != null) ...[
                      _sectionLabel('NOW PLAYING', accent),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: accent.withValues(alpha: 0.14),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.34),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            ArtworkImage(
                              url: current.artworkUrl,
                              width: 48,
                              height: 48,
                              borderRadius: 10,
                              fallbackSeed: current.title,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    current.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: accent,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  Text(
                                    current.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: CutietestColors.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PlayingBars(
                              color: accent,
                              isPlaying: player.isPlaying,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    if (priority.isNotEmpty) ...[
                      _sectionLabel('PLAY NEXT (PRIORITY)', accent),
                      const SizedBox(height: 6),
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: priority.length,
                        onReorderItem: player.reorderPriorityQueue,
                        itemBuilder: (context, idx) {
                          final track = priority[idx];
                          return _queueItem(
                            key: ValueKey('prio_${track.id}_$idx'),
                            track: track,
                            index: idx,
                            accent: accent,
                            onTap: () => _multiSelectMode
                                ? _toggleSelect(track.id)
                                : player.playFromPriorityIndex(idx),
                            onDismissed: () => player.removePriorityAt(idx),
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                    ],
                    if (upNext.isNotEmpty) ...[
                      _sectionLabel(
                        'NEXT FROM ${player.contextLabel.toUpperCase()}',
                        CutietestColors.textSecondary,
                      ),
                      const SizedBox(height: 6),
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: upNext.length,
                        onReorderItem: player.reorderUpNextQueue,
                        itemBuilder: (context, idx) {
                          final track = upNext[idx];
                          return _queueItem(
                            key: ValueKey('up_${track.id}_$idx'),
                            track: track,
                            index: idx,
                            accent: accent,
                            onTap: () => _multiSelectMode
                                ? _toggleSelect(track.id)
                                : player.playFromUpNextIndex(idx),
                            onDismissed: () => player.removeUpNextAt(idx),
                          );
                        },
                      ),
                    ],
                    if (!hasQueuedItems)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Column(
                          children: [
                            Icon(
                              LucideIcons.listMusic,
                              size: 40,
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Your queue is empty',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Use "Play Next" or "Add to Queue" on any track.',
                              style: TextStyle(
                                color: CutietestColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionLabel(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _queueItem({
    required Key key,
    required Track track,
    required int index,
    required Color accent,
    required VoidCallback onTap,
    required VoidCallback onDismissed,
  }) {
    final selected = _selectedIds.contains(track.id);

    return Dismissible(
      key: key,
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(vertical: 3),
        decoration: BoxDecoration(
          color: CutietestColors.danger.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(LucideIcons.trash2, color: CutietestColors.danger),
      ),
      onDismissed: (_) => onDismissed(),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: onTap,
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_multiSelectMode)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? accent : CutietestColors.textMuted,
                  size: 22,
                ),
              ),
            ArtworkImage(
              url: track.artworkUrl,
              width: 44,
              height: 44,
              borderRadius: 9,
              fallbackSeed: track.title,
            ),
          ],
        ),
        title: Text(
          track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${track.artist} • ${track.format}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: CutietestColors.textSecondary,
            fontSize: 12,
          ),
        ),
        trailing: ReorderableDragStartListener(
          index: index,
          child: const Padding(
            padding: EdgeInsets.all(8),
            child: Icon(
              LucideIcons.gripVertical,
              size: 18,
              color: CutietestColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
