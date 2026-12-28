import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/playlist.dart';
import '../models/track.dart';
import '../services/download_service.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../state/spotify_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/track_tile.dart';
import 'playlist_detail_screen.dart';
import 'settings_screen.dart';
import 'spotify_connect_sheet.dart';

enum _LibraryFilter {
  playlists('Playlists'),
  liked('Liked'),
  downloads('Downloads'),
  local('Local'),
  blocked('Blocked');

  const _LibraryFilter(this.label);
  final String label;
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  _LibraryFilter _filter = _LibraryFilter.playlists;
  LibrarySortMode _sortMode = LibrarySortMode.dateAdded;
  bool _gridView = false;

  static const _spotifyGreen = Color(0xFF1ED760);

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final spotify = context.watch<SpotifyProvider>();
    final settings = context.watch<SettingsProvider>();
    final player = context.read<PlayerProvider>();
    final accent = settings.accentColor;

    final allPlaylists = library.allPlaylists;
    final sortedPlaylists = List<CutietestPlaylist>.from(allPlaylists)
      ..sort((a, b) {
        final aPin = library.isPinned(a.id) ? 1 : 0;
        final bPin = library.isPinned(b.id) ? 1 : 0;
        if (aPin != bPin) return bPin.compareTo(aPin);
        return 0;
      });

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Authentic Spotify Your Library Header
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SettingsScreen(),
                            ),
                          );
                        },
                        child: spotify.profile?.avatarUrl != null
                            ? ArtworkImage(
                                url: spotify.profile!.avatarUrl,
                                width: 34,
                                height: 34,
                                borderRadius: 17,
                                fallbackSeed: spotify.profile!.displayName,
                              )
                            : Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: accent,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    (spotify.profile?.displayName.isNotEmpty == true
                                            ? spotify.profile!.displayName[0]
                                            : 'C')
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Your Library',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          LucideIcons.folderPlus,
                          color: Colors.white,
                          size: 21,
                        ),
                        tooltip: 'Import Local FLAC / WAV / MP3',
                        onPressed: () => _importLocal(context),
                      ),
                      IconButton(
                        icon: const Icon(
                          LucideIcons.plus,
                          color: Colors.white,
                          size: 24,
                        ),
                        tooltip: spotify.isConnected
                            ? 'Create Playlist (Syncs to Spotify)'
                            : 'Create Playlist',
                        onPressed: () => _createPlaylistDialog(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Compact Spotify Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _LibraryFilter.values.map((f) {
                        final selected = _filter == f;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _filter = f);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: selected
                                    ? accent
                                    : Colors.white.withValues(alpha: 0.10),
                              ),
                              child: Text(
                                f.label,
                                style: TextStyle(
                                  color: selected ? Colors.black : Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Sort + Grid/List View Bar (Exact Spotify Library bar!)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => _pickSortMode(context),
                        child: Row(
                          children: [
                            const Icon(
                              LucideIcons.arrowUpDown,
                              size: 15,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              _sortMode.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_filter == _LibraryFilter.playlists)
                        GestureDetector(
                          onTap: () => setState(() => _gridView = !_gridView),
                          child: Icon(
                            _gridView
                                ? LucideIcons.list
                                : LucideIcons.layoutGrid,
                            size: 19,
                            color: Colors.white70,
                          ),
                        )
                      else if (_filter == _LibraryFilter.downloads)
                        Text(
                          DownloadService.formatBytes(
                            settings.storageBreakdown.downloadsBytes,
                          ),
                          style: const TextStyle(
                            color: CutietestColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        ...switch (_filter) {
          _LibraryFilter.playlists => _buildPlaylistsSlivers(
              context,
              library: library,
              spotify: spotify,
              playlists: sortedPlaylists,
              accent: accent,
            ),
          _LibraryFilter.liked => _buildTracksSlivers(
              context,
              tracks: LibraryProvider.sortTracks(
                library.likedTracks,
                _sortMode,
              ),
              label: 'Liked Songs',
              emptyTitle: 'Songs you like will appear here',
              emptySubtitle:
                  'Sign in with Spotify to sync your Spotify Liked Songs automatically.',
              player: player,
            ),
          _LibraryFilter.downloads => _buildTracksSlivers(
              context,
              tracks: LibraryProvider.sortTracks(
                library.downloadedTracks,
                _sortMode,
              ),
              label: 'Offline Downloads',
              emptyTitle: 'No offline downloads yet',
              emptySubtitle:
                  'Download any song or playlist in highest available quality.',
              player: player,
            ),
          _LibraryFilter.local => _buildTracksSlivers(
              context,
              tracks: LibraryProvider.sortTracks(
                library.localTracks,
                _sortMode,
              ),
              label: 'Local Hi-Res',
              emptyTitle: 'No local FLAC / WAV files imported',
              emptySubtitle:
                  'Tap the folder icon in the top-right to import device audio.',
              player: player,
            ),
          _LibraryFilter.blocked => _buildBlockedSlivers(context, library),
        },
      ],
    );
  }

  List<Widget> _buildPlaylistsSlivers(
    BuildContext context, {
    required LibraryProvider library,
    required SpotifyProvider spotify,
    required List<CutietestPlaylist> playlists,
    required Color accent,
  }) {
    final likedPlaylist = CutietestPlaylist(
      id: 'sys_liked',
      name: 'Liked Songs',
      source: TrackSource.local,
      creatorName: spotify.profile?.displayName ?? 'You',
      isSpotifySynced: spotify.isConnected,
      tracks: library.likedTracks,
    );

    return [
      if (!spotify.isConnected)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: GestureDetector(
              onTap: () => showSpotifyConnectSheet(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: _spotifyGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _spotifyGreen.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      LucideIcons.refreshCw,
                      size: 16,
                      color: _spotifyGreen,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Connect Spotify to load your playlists & enable two-way sync',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

      // Pinned Liked Songs row (Iconic Spotify purple-blue gradient heart!)
      if (!_gridView)
        SliverToBoxAdapter(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            leading: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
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
                size: 26,
              ),
            ),
            title: const Text(
              'Liked Songs',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Row(
              children: [
                Icon(LucideIcons.pin, size: 12, color: accent),
                const SizedBox(width: 5),
                Text(
                  'Playlist • ${library.likedTracks.length} songs',
                  style: const TextStyle(
                    color: CutietestColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlaylistDetailScreen(playlist: likedPlaylist),
                ),
              );
            },
          ),
        ),

      if (_gridView)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 175),
          sliver: SliverGrid.builder(
            itemCount: playlists.length + 1,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, idx) {
              if (idx == 0) {
                return GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            PlaylistDetailScreen(playlist: likedPlaylist),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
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
                            size: 46,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Liked Songs',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${library.likedTracks.length} songs',
                        style: const TextStyle(
                          color: CutietestColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              }
              final pl = playlists[idx - 1];
              return GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PlaylistDetailScreen(playlist: pl),
                    ),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ArtworkImage(
                        url: pl.effectiveArtwork,
                        width: double.infinity,
                        borderRadius: 8,
                        fallbackSeed: pl.name,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pl.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${pl.isSpotifySynced ? 'Spotify' : 'Cutietest'} • ${pl.effectiveTrackCount} songs',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CutietestColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.only(bottom: 175),
          sliver: SliverList.builder(
            itemCount: playlists.length,
            itemBuilder: (context, idx) {
              final pl = playlists[idx];
              final pinned = library.isPinned(pl.id);
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                leading: ArtworkImage(
                  url: pl.effectiveArtwork,
                  width: 58,
                  height: 58,
                  borderRadius: 6,
                  fallbackSeed: pl.name,
                ),
                title: Text(
                  pl.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Row(
                  children: [
                    if (pinned) ...[
                      Icon(LucideIcons.pin, size: 12, color: accent),
                      const SizedBox(width: 4),
                    ],
                    if (pl.isSpotifySynced) ...[
                      Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: const BoxDecoration(
                          color: _spotifyGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                    Expanded(
                      child: Text(
                        'Playlist • ${pl.creatorName ?? pl.source.displayName} • ${pl.effectiveTrackCount} songs',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CutietestColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                trailing: IconButton(
                  icon: Icon(
                    LucideIcons.pin,
                    size: 17,
                    color: pinned ? accent : CutietestColors.textMuted,
                  ),
                  onPressed: () => library.togglePin(pl.id),
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PlaylistDetailScreen(playlist: pl),
                    ),
                  );
                },
              );
            },
          ),
        ),
    ];
  }

  List<Widget> _buildTracksSlivers(
    BuildContext context, {
    required List<Track> tracks,
    required String label,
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
                Text(
                  emptyTitle,
                  textAlign: TextAlign.center,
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
                    color: CutietestColors.textSecondary,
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
        padding: const EdgeInsets.only(bottom: 175),
        sliver: SliverList.builder(
          itemCount: tracks.length,
          itemBuilder: (context, idx) {
            final track = tracks[idx];
            return TrackTile(
              track: track,
              onTap: () => player.playTracks(
                tracks,
                startIndex: idx,
                context: label,
              ),
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _buildBlockedSlivers(
    BuildContext context,
    LibraryProvider library,
  ) {
    if (library.blockedTracks.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: EdgeInsets.fromLTRB(28, 0, 28, 175),
              child: Text(
                'No blocked songs — block individual tracks from any song\'s menu.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CutietestColors.textSecondary),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.only(bottom: 175),
        sliver: SliverList.builder(
          itemCount: library.blockedTracks.length,
          itemBuilder: (context, idx) {
            final track = library.blockedTracks[idx];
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
    try {
      final count = await context.read<LibraryProvider>().importLocalAudioFiles();
      if (context.mounted && count > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $count local hi-res file(s)')),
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
    final spotify = context.read<SpotifyProvider>();
    bool syncToSpotify = spotify.isConnected && spotify.session.twoWaySyncEnabled;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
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
                  borderRadius: 26,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Give your playlist a name',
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
                          hintText: 'My Playlist #1',
                          hintStyle:
                              const TextStyle(color: CutietestColors.textMuted),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.08),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      if (spotify.isConnected) ...[
                        const SizedBox(height: 8),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: _spotifyGreen,
                          title: const Text(
                            'Also create on Spotify',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          value: syncToSpotify,
                          onChanged: (v) =>
                              setSheetState(() => syncToSpotify = v),
                        ),
                      ],
                      const SizedBox(height: 12),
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
                              final pl = await library.createPlaylist(
                                controller.text,
                                syncToSpotify: syncToSpotify,
                              );
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      pl.isSpotifySynced
                                          ? 'Created "${pl.name}" in Cutietest & synced to Spotify!'
                                          : 'Created "${pl.name}"',
                                    ),
                                  ),
                                );
                              }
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
