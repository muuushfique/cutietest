import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/playlist.dart';
import '../models/track.dart';
import '../state/discovery_provider.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/mini_player.dart';
import '../widgets/track_tile.dart';

/// Authentic Spotify Playlist / Album screen (matching Spotishit playlist.png):
/// Centered square cover art with color wash, left-aligned bold title/creator/duration,
/// Download outline + Sort pill + Shuffle + big solid Play circle.
class PlaylistDetailScreen extends StatefulWidget {
  const PlaylistDetailScreen({
    super.key,
    required this.playlist,
  });

  final CutietestPlaylist playlist;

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

  String _totalDurationLabel(List<Track> tracks) {
    final totalMin =
        tracks.fold<int>(0, (sum, t) => sum + t.duration.inSeconds) ~/ 60;
    if (totalMin <= 0) return '${tracks.length} songs';
    final h = totalMin ~/ 60;
    final m = totalMin % 60;
    final durStr = h > 0 ? '${h}h ${m}m' : '$m min';
    return '$durStr • ${tracks.length} songs';
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final player = context.watch<PlayerProvider>();
    final settings = context.watch<SettingsProvider>();
    final accent = settings.accentColor;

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
    final isLikedCollection = livePlaylist.id == 'sys_liked';

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: AmbientAuroraBackground(
        intensity: 0.42,
        child: Stack(
          children: [
            CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: Colors.transparent,
                  leading: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  actions: [
                    IconButton(
                      icon: Icon(
                        LucideIcons.pin,
                        size: 20,
                        color: isPinned ? accent : Colors.white70,
                      ),
                      tooltip: isPinned ? 'Unpin' : 'Pin to Library',
                      onPressed: () => library.togglePin(livePlaylist.id),
                    ),
                  ],
                ),

                // Spotify Playlist Hero Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.50),
                                  blurRadius: 30,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: isLikedCollection
                                ? Container(
                                    width: 224,
                                    height: 224,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFF450AF5),
                                          Color(0xFF8E8EE5),
                                          Color(0xFFC4EFD9),
                                        ],
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.favorite_rounded,
                                      color: Colors.white,
                                      size: 86,
                                    ),
                                  )
                                : ArtworkImage(
                                    url: livePlaylist.effectiveArtwork ??
                                        (displayTracks.isNotEmpty
                                            ? displayTracks.first.artworkUrl
                                            : null),
                                    width: 224,
                                    height: 224,
                                    borderRadius: 12,
                                    fallbackSeed: livePlaylist.name,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Left-aligned bold Spotify title
                        Text(
                          livePlaylist.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                          ),
                        ),
                        if (livePlaylist.description != null &&
                            livePlaylist.description!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            livePlaylist.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CutietestColors.textSecondary,
                              fontSize: 13.5,
                              height: 1.3,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: livePlaylist.isSpotifySynced
                                    ? const Color(0xFF1ED760)
                                    : accent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                LucideIcons.audioLines,
                                size: 13,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              livePlaylist.creatorName ??
                                  livePlaylist.source.displayName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (livePlaylist.isSpotifySynced) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1ED760)
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: const Text(
                                  'Spotify Sync',
                                  style: TextStyle(
                                    color: Color(0xFF1ED760),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _totalDurationLabel(displayTracks),
                          style: const TextStyle(
                            color: CutietestColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Exact Spotify Action Row (matching playlist.png!)
                        Row(
                          children: [
                            // Circular Download Outline Button
                            GestureDetector(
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
                                                  : 'Tracks already offline or available on Android/iOS build',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    width: 1.5,
                                  ),
                                ),
                                child: Center(
                                  child: _batchDownloading
                                      ? const SizedBox(
                                          width: 15,
                                          height: 15,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          LucideIcons.arrowDownToLine,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            // Sort Pill
                            GestureDetector(
                              onTap: () => _pickSortMode(context),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'Sort',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // True Shuffle Icon
                            IconButton(
                              icon: const Icon(
                                LucideIcons.shuffle,
                                color: Colors.white,
                                size: 22,
                              ),
                              onPressed: displayTracks.isEmpty
                                  ? null
                                  : () => player.playTracks(
                                        displayTracks,
                                        context: livePlaylist.name,
                                        shuffle: true,
                                      ),
                            ),
                            const SizedBox(width: 6),
                            // Iconic BIG Spotify Play / Pause Circle!
                            Builder(
                              builder: (_) {
                                final isPlayingThis = player.isPlaying &&
                                    player.contextLabel == livePlaylist.name;
                                return GestureDetector(
                                  onTap: displayTracks.isEmpty
                                      ? null
                                      : () {
                                          HapticFeedback.mediumImpact();
                                          if (player.contextLabel ==
                                                  livePlaylist.name &&
                                              player.currentTrack != null) {
                                            player.togglePlayPause();
                                          } else {
                                            player.playTracks(
                                              displayTracks,
                                              startIndex: 0,
                                              context: livePlaylist.name,
                                            );
                                          }
                                        },
                                  child: Container(
                                    width: 54,
                                    height: 54,
                                    decoration: BoxDecoration(
                                      color: accent,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: accent.withValues(alpha: 0.35),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      isPlayingThis
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.black,
                                      size: 32,
                                    ),
                                  ),
                                );
                              },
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
                                color: CutietestColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            GlassPillButton(
                              label: 'Retry',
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
                        'No songs in this playlist yet.',
                        style: TextStyle(color: CutietestColors.textSecondary),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.only(bottom: 120),
                    sliver: SliverList.builder(
                      itemCount: displayTracks.length,
                      itemBuilder: (context, idx) {
                        final track = displayTracks[idx];
                        return TrackTile(
                          track: track,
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
              bottom: 16,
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
              borderRadius: 26,
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sort by',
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
