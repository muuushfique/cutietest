import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../models/playlist.dart';
import '../models/track.dart';
import '../services/download_service.dart';
import '../state/discovery_provider.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutiepy_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/track_tile.dart';
import 'playlist_detail_screen.dart';

enum _LibraryTab {
  playlists('Playlists'),
  liked('Liked'),
  downloads('Downloads'),
  local('Local Hi-Res'),
  blocked('Blocked');

  const _LibraryTab(this.label);
  final String label;
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  _LibraryTab _tab = _LibraryTab.playlists;
  LibrarySortMode _sortMode = LibrarySortMode.dateAdded;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final discovery = context.watch<DiscoveryProvider>();
    final settings = context.watch<SettingsProvider>();
    final player = context.read<PlayerProvider>();
    final accent = settings.accentColor;

    // Unlimited pinned playlists (no Spotify 4-pin cap!)
    final allKnownPlaylists = <CutiepyPlaylist>[
      ...library.userPlaylists,
      ...discovery.trendingPlaylists,
      ...discovery.archiveAlbums,
      ...discovery.subsonicAlbums,
    ];
    final pinnedPlaylists = library.pinnedIds
        .map(
          (id) => allKnownPlaylists
              .where((p) => p.id == id)
              .firstOrNull,
        )
        .whereType<CutiepyPlaylist>()
        .toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Your Library',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ),
                      GlassIconButton(
                        size: 40,
                        iconSize: 18,
                        icon: LucideIcons.folderPlus,
                        tooltip: 'Import Local FLAC / WAV / MP3',
                        onTap: () => _importLocal(context),
                      ),
                      const SizedBox(width: 8),
                      GlassIconButton(
                        size: 40,
                        iconSize: 18,
                        active: true,
                        icon: LucideIcons.plus,
                        tooltip: 'Create Playlist',
                        onTap: () => _createPlaylistDialog(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _LibraryTab.values.map((t) {
                        final selected = _tab == t;
                        final count = switch (t) {
                          _LibraryTab.playlists => library.userPlaylists.length,
                          _LibraryTab.liked => library.likedTracks.length,
                          _LibraryTab.downloads =>
                            library.downloadedTracks.length,
                          _LibraryTab.local => library.localTracks.length,
                          _LibraryTab.blocked => library.blockedTracks.length,
                        };
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GlassPillButton(
                            label: '${t.label} ($count)',
                            compact: true,
                            primary: selected,
                            onTap: () => setState(() => _tab = t),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  if (_tab == _LibraryTab.liked ||
                      _tab == _LibraryTab.downloads ||
                      _tab == _LibraryTab.local) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () => _pickSortMode(context),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.arrowUpDown,
                                size: 14,
                                color: accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _sortMode.label,
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_tab == _LibraryTab.downloads)
                          Text(
                            DownloadService.formatBytes(
                              settings.storageBreakdown.downloadsBytes,
                            ),
                            style: const TextStyle(
                              color: CutiepyColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        ...switch (_tab) {
          _LibraryTab.playlists => _buildPlaylistsTab(
              context,
              library,
              pinnedPlaylists,
              accent,
            ),
          _LibraryTab.liked => _buildTrackListTab(
              context,
              tracks: LibraryProvider.sortTracks(
                library.likedTracks,
                _sortMode,
              ),
              contextLabel: 'Liked Songs',
              emptyIcon: LucideIcons.heart,
              emptyTitle: 'No liked songs yet',
              emptySubtitle:
                  'Tap the heart on any track to save it here forever.',
              player: player,
            ),
          _LibraryTab.downloads => _buildTrackListTab(
              context,
              tracks: LibraryProvider.sortTracks(
                library.downloadedTracks,
                _sortMode,
              ),
              contextLabel: 'Offline Downloads',
              emptyIcon: LucideIcons.arrowDownToLine,
              emptyTitle: 'No offline downloads yet',
              emptySubtitle:
                  'Tap the download arrow on any song or album for ad-free offline playback.',
              player: player,
            ),
          _LibraryTab.local => _buildLocalTab(context, library, player),
          _LibraryTab.blocked => _buildBlockedTab(context, library),
        },
      ],
    );
  }

  List<Widget> _buildPlaylistsTab(
    BuildContext context,
    LibraryProvider library,
    List<CutiepyPlaylist> pinnedPlaylists,
    Color accent,
  ) {
    final items = <Widget>[];

    if (pinnedPlaylists.isNotEmpty) {
      items.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
            child: Row(
              children: [
                Icon(LucideIcons.pin, size: 14, color: accent),
                const SizedBox(width: 6),
                Text(
                  'PINNED (${pinnedPlaylists.length} • UNLIMITED)',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      items.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          sliver: SliverList.builder(
            itemCount: pinnedPlaylists.length,
            itemBuilder: (context, idx) =>
                _playlistRow(context, pinnedPlaylists[idx], pinned: true),
          ),
        ),
      );
    }

    items.add(
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 16, 18, 6),
          child: Text(
            'YOUR PLAYLISTS',
            style: TextStyle(
              color: CutiepyColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
        ),
      ),
    );

    if (library.userPlaylists.isEmpty) {
      items.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 175),
            child: GlassContainer(
              borderRadius: 22,
              padding: const EdgeInsets.all(22),
              showShadow: false,
              child: Column(
                children: [
                  Icon(
                    LucideIcons.listMusic,
                    size: 38,
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Create your first Cutiepy playlist',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Mix Audius streams, Archive.org lossless FLAC, Navidrome, and local files together seamlessly.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: CutiepyColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  GlassPillButton(
                    label: 'New Playlist',
                    icon: LucideIcons.plus,
                    primary: true,
                    onTap: () => _createPlaylistDialog(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } else {
      items.add(
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 175),
          sliver: SliverList.builder(
            itemCount: library.userPlaylists.length,
            itemBuilder: (context, idx) {
              final pl = library.userPlaylists[idx];
              return _playlistRow(
                context,
                pl,
                pinned: library.isPinned(pl.id),
              );
            },
          ),
        ),
      );
    }

    return items;
  }

  Widget _playlistRow(
    BuildContext context,
    CutiepyPlaylist playlist, {
    required bool pinned,
  }) {
    final library = context.read<LibraryProvider>();
    final accent = context.read<SettingsProvider>().accentColor;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: ArtworkImage(
        url: playlist.effectiveArtwork,
        width: 54,
        height: 54,
        borderRadius: 11,
        fallbackSeed: playlist.name,
      ),
      title: Text(
        playlist.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
      subtitle: Row(
        children: [
          if (pinned) ...[
            Icon(LucideIcons.pin, size: 12, color: accent),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Text(
              '${playlist.creatorName ?? playlist.source.displayName} • ${playlist.effectiveTrackCount} tracks',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CutiepyColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(
              LucideIcons.pin,
              size: 17,
              color: pinned ? accent : CutiepyColors.textMuted,
            ),
            onPressed: () => library.togglePin(playlist.id),
          ),
          if (playlist.isUserCreated)
            IconButton(
              icon: const Icon(
                LucideIcons.trash2,
                size: 17,
                color: CutiepyColors.textMuted,
              ),
              onPressed: () => library.deletePlaylist(playlist.id),
            ),
        ],
      ),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PlaylistDetailScreen(playlist: playlist),
          ),
        );
      },
    );
  }

  List<Widget> _buildTrackListTab(
    BuildContext context, {
    required List<Track> tracks,
    required String contextLabel,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptySubtitle,
    required PlayerProvider player,
  }) {
    if (tracks.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 32, 28, 175),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  emptyIcon,
                  size: 42,
                  color: Colors.white.withValues(alpha: 0.28),
                ),
                const SizedBox(height: 12),
                Text(
                  emptyTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  emptySubtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: CutiepyColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
          child: Row(
            children: [
              GlassPillButton(
                label: 'Play All',
                icon: LucideIcons.play,
                primary: true,
                compact: true,
                onTap: () => player.playTracks(tracks, context: contextLabel),
              ),
              const SizedBox(width: 8),
              GlassPillButton(
                label: 'True Shuffle',
                icon: LucideIcons.shuffle,
                compact: true,
                onTap: () => player.playTracks(
                  tracks,
                  context: contextLabel,
                  shuffle: true,
                ),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 175),
        sliver: SliverList.builder(
          itemCount: tracks.length,
          itemBuilder: (context, idx) {
            final track = tracks[idx];
            return TrackTile(
              track: track,
              onTap: () => player.playTracks(
                tracks,
                startIndex: idx,
                context: contextLabel,
              ),
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _buildLocalTab(
    BuildContext context,
    LibraryProvider library,
    PlayerProvider player,
  ) {
    final tracks = LibraryProvider.sortTracks(library.localTracks, _sortMode);
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
          child: GlassContainer(
            borderRadius: 18,
            padding: const EdgeInsets.all(14),
            showShadow: false,
            child: Row(
              children: [
                const Icon(
                  LucideIcons.hardDrive,
                  color: CutiepyColors.hiResMint,
                  size: 22,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Import Device Hi-Res Audio',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        'Supports FLAC, WAV, ALAC, OGG, Opus & MP3',
                        style: TextStyle(
                          color: CutiepyColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                GlassPillButton(
                  label: 'Import',
                  icon: LucideIcons.plus,
                  compact: true,
                  primary: true,
                  onTap: () => _importLocal(context),
                ),
              ],
            ),
          ),
        ),
      ),
      ..._buildTrackListTab(
        context,
        tracks: tracks,
        contextLabel: 'Local Hi-Res',
        emptyIcon: LucideIcons.fileAudio,
        emptyTitle: 'No local audio imported yet',
        emptySubtitle:
            'Tap Import above to add your own FLAC, WAV, or MP3 collection from your device.',
        player: player,
      ),
    ];
  }

  List<Widget> _buildBlockedTab(
    BuildContext context,
    LibraryProvider library,
  ) {
    final blocked = library.blockedTracks;
    if (blocked.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(28, 32, 28, 175),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  LucideIcons.shieldCheck,
                  size: 42,
                  color: CutiepyColors.hiResMint,
                ),
                SizedBox(height: 12),
                Text(
                  'No blocked songs',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Unlike Spotify, Cutiepy lets you block any individual song from ever appearing in shuffles, feeds, or searches.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: CutiepyColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 175),
        sliver: SliverList.builder(
          itemCount: blocked.length,
          itemBuilder: (context, idx) {
            final track = blocked[idx];
            return TrackTile(
              track: track,
              onTap: () {},
              trailingOverride: GlassPillButton(
                label: 'Unblock',
                compact: true,
                onTap: () => library.unblockTrack(track.id),
              ),
            );
          },
        ),
      ),
    ];
  }

  Future<void> _importLocal(BuildContext context) async {
    final library = context.read<LibraryProvider>();
    try {
      final count = await library.importLocalAudioFiles();
      if (context.mounted && count > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $count local audio file(s)')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('UnsupportedError: ', '')),
          ),
        );
      }
    }
  }

  Future<void> _createPlaylistDialog(BuildContext context) async {
    final controller = TextEditingController();
    final library = context.read<LibraryProvider>();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              0,
              12,
              MediaQuery.of(ctx).viewInsets.bottom + 12,
            ),
            child: GlassContainer(
              borderRadius: 28,
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'New Cutiepy Playlist',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Late Night Lossless...',
                      hintStyle:
                          const TextStyle(color: CutiepyColors.textMuted),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GlassPillButton(
                        label: 'Cancel',
                        compact: true,
                        onTap: () => Navigator.pop(ctx),
                      ),
                      const SizedBox(width: 8),
                      GlassPillButton(
                        label: 'Create',
                        primary: true,
                        compact: true,
                        onTap: () async {
                          await library.createPlaylist(controller.text);
                          if (ctx.mounted) Navigator.pop(ctx);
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
    controller.dispose();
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
                    'Sort Library By',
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
