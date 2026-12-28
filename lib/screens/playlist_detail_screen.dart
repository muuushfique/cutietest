import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../models/playlist.dart';
import '../models/track.dart';
import '../state/discovery_provider.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutiepy_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/mini_player.dart';
import '../widgets/track_tile.dart';

class PlaylistDetailScreen extends StatefulWidget {
  const PlaylistDetailScreen({
    super.key,
    required this.playlist,
  });

  final CutiepyPlaylist playlist;

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  List<Track> _tracks = [];
  bool _loading = true;
  bool _batchDownloading = false;
  String? _error;
  LibrarySortMode _sortMode = LibrarySortMode.dateAdded;

  @override
  void initState() {
    super.initState();
    _loadTracks();
  }

  Future<void> _loadTracks() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resolved = await context
          .read<DiscoveryProvider>()
          .resolvePlaylistTracks(widget.playlist);
      if (mounted) {
        setState(() {
          _tracks = resolved;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  List<Track> get _sortedTracks {
    final library = context.read<LibraryProvider>();
    final unblocked = library.filterUnblocked(_tracks);
    if (_sortMode == LibrarySortMode.dateAdded) return unblocked;
    return LibraryProvider.sortTracks(unblocked, _sortMode);
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final player = context.read<PlayerProvider>();
    final settings = context.watch<SettingsProvider>();
    final accent = settings.accentColor;

    // If it's a user playlist, reflect live edits from LibraryProvider
    final livePlaylist = widget.playlist.isUserCreated
        ? library.userPlaylists.firstWhere(
            (p) => p.id == widget.playlist.id,
            orElse: () => widget.playlist,
          )
        : widget.playlist;
    if (widget.playlist.isUserCreated && !_loading) {
      _tracks = livePlaylist.tracks;
    }

    final displayTracks = _sortedTracks;
    final isPinned = library.isPinned(livePlaylist.id);

    return Scaffold(
      backgroundColor: CutiepyColors.obsidian,
      body: AmbientAuroraBackground(
        intensity: 0.34,
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 310,
                  pinned: true,
                  backgroundColor: CutiepyColors.obsidian.withValues(alpha: 0.85),
                  leading: Padding(
                    padding: const EdgeInsets.all(8),
                    child: GlassIconButton(
                      size: 38,
                      iconSize: 18,
                      icon: LucideIcons.arrowLeft,
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
                  actions: [
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GlassIconButton(
                        size: 38,
                        iconSize: 18,
                        active: isPinned,
                        icon: LucideIcons.pin,
                        tooltip: isPinned ? 'Unpin' : 'Pin to Library (Unlimited)',
                        onTap: () async {
                          final pinned =
                              await library.togglePin(livePlaylist.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  pinned
                                      ? 'Pinned "${livePlaylist.name}" to Library'
                                      : 'Unpinned "${livePlaylist.name}"',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 48, 20, 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 28,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: ArtworkImage(
                                url: livePlaylist.effectiveArtwork ??
                                    (displayTracks.isNotEmpty
                                        ? displayTracks.first.artworkUrl
                                        : null),
                                width: 164,
                                height: 164,
                                borderRadius: 20,
                                fallbackSeed: livePlaylist.name,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              livePlaylist.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                livePlaylist.creatorName ?? livePlaylist.source.displayName,
                                if (livePlaylist.releaseYear != null)
                                  '${livePlaylist.releaseYear}',
                                '${displayTracks.length} tracks',
                              ].join(' • '),
                              style: const TextStyle(
                                color: CutiepyColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Action Row: Play, True Shuffle, Download All, Sort
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GlassPillButton(
                              label: 'Play',
                              icon: LucideIcons.play,
                              primary: true,
                              onTap: displayTracks.isEmpty
                                  ? null
                                  : () => player.playTracks(
                                        displayTracks,
                                        startIndex: 0,
                                        context: livePlaylist.name,
                                      ),
                            ),
                            const SizedBox(width: 8),
                            GlassPillButton(
                              label: 'Shuffle',
                              icon: LucideIcons.shuffle,
                              onTap: displayTracks.isEmpty
                                  ? null
                                  : () => player.playTracks(
                                        displayTracks,
                                        context: livePlaylist.name,
                                        shuffle: true,
                                      ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GlassIconButton(
                              size: 40,
                              iconSize: 18,
                              active: _batchDownloading,
                              icon: _batchDownloading
                                  ? LucideIcons.loaderCircle
                                  : LucideIcons.arrowDownToLine,
                              tooltip: 'Download All Offline',
                              onTap: displayTracks.isEmpty || _batchDownloading
                                  ? null
                                  : () async {
                                      setState(() => _batchDownloading = true);
                                      final count =
                                          await library.downloadTracksBatch(
                                        displayTracks,
                                        preferLossless: settings
                                            .settings.preferLosslessDownloads,
                                      );
                                      if (mounted) {
                                        setState(
                                            () => _batchDownloading = false);
                                      }
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              count > 0
                                                  ? 'Downloaded $count tracks offline'
                                                  : 'Tracks already offline or unavailable on web',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                            ),
                            const SizedBox(width: 8),
                            GlassIconButton(
                              size: 40,
                              iconSize: 18,
                              active: _sortMode != LibrarySortMode.dateAdded,
                              icon: LucideIcons.arrowUpDown,
                              tooltip: 'Sort Tracks',
                              onTap: () => _pickSortMode(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (_loading)
                  SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(color: accent),
                    ),
                  )
                else if (_error != null)
                  SliverFillRemaining(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: CutiepyColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            GlassPillButton(
                              label: 'Retry',
                              icon: LucideIcons.refreshCw,
                              onTap: _loadTracks,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (displayTracks.isEmpty)
                  const SliverFillRemaining(
                    child: Center(
                      child: Text(
                        'No tracks in this collection yet.',
                        style: TextStyle(color: CutiepyColors.textSecondary),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 120),
                    sliver: SliverList.builder(
                      itemCount: displayTracks.length,
                      itemBuilder: (context, idx) {
                        final track = displayTracks[idx];
                        return TrackTile(
                          track: track,
                          indexNumber: idx + 1,
                          onTap: () => player.playTracks(
                            displayTracks,
                            startIndex: idx,
                            context: livePlaylist.name,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
            const Positioned(
              left: 14,
              right: 14,
              bottom: 18,
              child: SafeArea(
                top: false,
                child: FloatingMiniPlayer(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickSortMode(BuildContext context) async {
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
                    'Sort Tracks By',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final mode in LibrarySortMode.values)
                    ListTile(
                      dense: true,
                      title: Text(
                        mode.label,
                        style: TextStyle(
                          color: _sortMode == mode ? accent : Colors.white,
                          fontWeight: _sortMode == mode
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      trailing: _sortMode == mode
                          ? Icon(LucideIcons.check, color: accent, size: 18)
                          : null,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _sortMode = mode);
                        Navigator.pop(ctx);
                      },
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
