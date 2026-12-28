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
import '../state/spotify_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_detail_screen.dart';
import 'settings_screen.dart';
import 'spotify_connect_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onSwitchTab,
  });

  final ValueChanged<int> onSwitchTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _topFilter = 'All';

  static const _spotifyGreen = Color(0xFF1ED760);

  @override
  Widget build(BuildContext context) {
    final discovery = context.watch<DiscoveryProvider>();
    final library = context.watch<LibraryProvider>();
    final spotify = context.watch<SpotifyProvider>();
    final player = context.read<PlayerProvider>();
    final settings = context.watch<SettingsProvider>();
    final accent = settings.accentColor;

    // Build Spotify-authentic 2x4 compact recent grid items
    final quickItems = <_QuickGridItem>[
      _QuickGridItem(
        title: 'Liked Songs',
        isLikedCover: true,
        onTap: () => _openPlaylist(
          context,
          CutietestPlaylist(
            id: 'sys_liked',
            name: 'Liked Songs',
            source: TrackSource.local,
            creatorName: spotify.profile?.displayName ?? 'You',
            isSpotifySynced: spotify.isConnected,
            tracks: library.likedTracks,
          ),
        ),
      ),
      ...spotify.playlists.take(5).map(
            (pl) => _QuickGridItem(
              title: pl.name,
              artworkUrl: pl.effectiveArtwork,
              onTap: () => _openPlaylist(context, pl),
            ),
          ),
      if (spotify.playlists.length < 5)
        ...discovery.trendingPlaylists.take(5 - spotify.playlists.length).map(
              (pl) => _QuickGridItem(
                title: pl.name,
                artworkUrl: pl.effectiveArtwork,
                onTap: () => _openPlaylist(context, pl),
              ),
            ),
      _QuickGridItem(
        title: 'Offline Downloads',
        icon: LucideIcons.arrowDownToLine,
        iconBg: const Color(0xFF0E7490),
        onTap: () => _openPlaylist(
          context,
          CutietestPlaylist(
            id: 'sys_downloads',
            name: 'Offline Downloads',
            source: TrackSource.local,
            creatorName: 'On Device',
            tracks: library.downloadedTracks,
          ),
        ),
      ),
      _QuickGridItem(
        title: 'Recently Played',
        icon: LucideIcons.history,
        iconBg: const Color(0xFF4338CA),
        onTap: () => _openPlaylist(
          context,
          CutietestPlaylist(
            id: 'sys_recent',
            name: 'Recently Played',
            source: TrackSource.local,
            creatorName: 'History',
            tracks: spotify.recentlyPlayed.isNotEmpty
                ? spotify.recentlyPlayed
                : library.recentlyPlayed,
          ),
        ),
      ),
    ].take(8).toList();

    final jumpBackInTracks = <Track>[
      ...spotify.recentlyPlayed,
      ...library.recentlyPlayed,
    ];
    final uniqueJumpBack = <String, Track>{};
    for (final t in jumpBackInTracks) {
      uniqueJumpBack.putIfAbsent(t.id, () => t);
    }
    final recentList = uniqueJumpBack.values.take(14).toList();

    return RefreshIndicator(
      color: accent,
      backgroundColor: const Color(0xFF1F1F24),
      onRefresh: () async {
        await Future.wait([
          discovery.loadHomeFeed(),
          if (spotify.isConnected) spotify.syncAllData(),
        ]);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          // Authentic Spotify Top Header: Profile Avatar + Filter Chips + Spotify Sync Pill
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  children: [
                    // Profile Avatar -> Opens Settings & Account (Exact Spotify Pattern!)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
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
                    const SizedBox(width: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['All', 'Music', 'Lossless'].map((chip) {
                            final active = _topFilter == chip;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _topFilter = chip);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 7.5,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    color: active
                                        ? accent
                                        : Colors.white.withValues(alpha: 0.10),
                                  ),
                                  child: Text(
                                    chip,
                                    style: TextStyle(
                                      color: active ? Colors.black : Colors.white,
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
                    ),
                    // Spotify Account Quick Pill
                    GestureDetector(
                      onTap: () => showSpotifyConnectSheet(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6.5,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: spotify.isConnected
                              ? _spotifyGreen.withValues(alpha: 0.16)
                              : _spotifyGreen,
                          border: spotify.isConnected
                              ? Border.all(
                                  color: _spotifyGreen.withValues(alpha: 0.45),
                                )
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              spotify.isConnected
                                  ? LucideIcons.refreshCw
                                  : LucideIcons.logIn,
                              size: 13,
                              color: spotify.isConnected
                                  ? _spotifyGreen
                                  : Colors.black,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              spotify.isConnected ? 'Synced' : 'Spotify',
                              style: TextStyle(
                                color: spotify.isConnected
                                    ? _spotifyGreen
                                    : Colors.black,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Connect Spotify Banner (shown cleanly when not yet signed in)
          if (!spotify.isConnected)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: GestureDetector(
                  onTap: () => showSpotifyConnectSheet(context),
                  child: GlassContainer(
                    borderRadius: 14,
                    tintColor: _spotifyGreen,
                    fillOpacity: 0.13,
                    borderOpacity: 0.28,
                    showShadow: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: _spotifyGreen,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            LucideIcons.audioLines,
                            color: Colors.black,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sign in with Spotify',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Sync your playlists, Liked Songs & two-way edits',
                                style: TextStyle(
                                  color: CutietestColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          LucideIcons.chevronRight,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Spotify Signature 2x4 Compact Recent Grid
          if (_topFilter != 'Lossless')
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: quickItems.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent: 56,
                  ),
                  itemBuilder: (context, idx) {
                    final item = quickItems[idx];
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        item.onTap();
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Row(
                          children: [
                            if (item.isLikedCover)
                              Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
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
                                  size: 24,
                                ),
                              )
                            else if (item.icon != null)
                              Container(
                                width: 56,
                                height: 56,
                                color: item.iconBg ?? const Color(0xFF28282E),
                                child: Icon(
                                  item.icon,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              )
                            else
                              ArtworkImage(
                                url: item.artworkUrl,
                                width: 56,
                                height: 56,
                                borderRadius: 0,
                                fallbackSeed: item.title,
                              ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Text(
                                  item.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

          // Your Spotify Playlists Shelf (shown prominently when signed in!)
          if (spotify.isConnected &&
              spotify.playlists.isNotEmpty &&
              _topFilter != 'Lossless') ...[
            _sectionTitle('Your Spotify Playlists'),
            SliverToBoxAdapter(
              child: _spotifyPlaylistShelf(context, spotify.playlists),
            ),
          ],

          // Jump Back In
          if (recentList.isNotEmpty && _topFilter != 'Lossless') ...[
            _sectionTitle('Jump back in'),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 192,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: recentList.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, idx) {
                    final track = recentList[idx];
                    return GestureDetector(
                      onTap: () => player.playTracks(
                        recentList,
                        startIndex: idx,
                        context: 'Jump back in',
                      ),
                      child: SizedBox(
                        width: 138,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ArtworkImage(
                              url: track.artworkUrl,
                              width: 138,
                              height: 138,
                              borderRadius: 6,
                              fallbackSeed: track.title,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: CutietestColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          // Your Top Artists (from Spotify)
          if (spotify.isConnected &&
              spotify.topArtists.isNotEmpty &&
              _topFilter != 'Lossless') ...[
            _sectionTitle('Your top artists'),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 158,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: spotify.topArtists.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, idx) {
                    final artist = spotify.topArtists[idx];
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ArtistScreen(
                              artistId: artist.id,
                              artistName: artist.name,
                            ),
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 118,
                        child: Column(
                          children: [
                            ArtworkImage(
                              url: artist.avatarUrl,
                              width: 118,
                              height: 118,
                              borderRadius: 59,
                              fallbackSeed: artist.name,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              artist.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          // Your Navidrome Lossless Library (if configured)
          if (discovery.subsonicAlbums.isNotEmpty) ...[
            _sectionTitle('Your Navidrome Hi-Res'),
            SliverToBoxAdapter(
              child: _spotifyPlaylistShelf(context, discovery.subsonicAlbums),
            ),
          ],

          // Made for you / Curated Mixes
          if (discovery.trendingPlaylists.isNotEmpty &&
              _topFilter != 'Lossless') ...[
            _sectionTitle('Made for you'),
            SliverToBoxAdapter(
              child: _spotifyPlaylistShelf(context, discovery.trendingPlaylists),
            ),
          ],

          // Bangla Live Radio (Full-length live ad-free Bangla stations!)
          if (discovery.banglaRadioStations.isNotEmpty &&
              _topFilter != 'Lossless') ...[
            _sectionTitle('Bangla live radio'),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 152,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: discovery.banglaRadioStations.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    final station = discovery.banglaRadioStations[idx];
                    return GestureDetector(
                      onTap: () => player.playTracks(
                        discovery.banglaRadioStations,
                        startIndex: idx,
                        context: 'Bangla Live Radio',
                      ),
                      child: SizedBox(
                        width: 112,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                ArtworkImage(
                                  url: station.artworkUrl,
                                  width: 112,
                                  height: 112,
                                  borderRadius: 10,
                                  fallbackSeed: station.title,
                                ),
                                Positioned(
                                  top: 6,
                                  left: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE11D48),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'LIVE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              station.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          // Lossless FLAC Vault
          if (discovery.archiveAlbums.isNotEmpty || _topFilter == 'Lossless') ...[
            _sectionTitle(
              'Lossless FLAC Vault',
              trailing: discovery.archiveError != null
                  ? GestureDetector(
                      onTap: discovery.loadArchiveFeatured,
                      child: Text(
                        'Retry',
                        style: TextStyle(
                          color: accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : null,
            ),
            SliverToBoxAdapter(
              child: discovery.archiveAlbums.isNotEmpty
                  ? _spotifyPlaylistShelf(context, discovery.archiveAlbums)
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        discovery.archiveError ??
                            'Loading lossless Archive.org FLAC releases...',
                        style: const TextStyle(
                          color: CutietestColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
            ),
          ],

          // Top Tracks (Your Spotify Top Tracks when connected, else Audius Trending!)
          _sectionTitle(
            spotify.isConnected && spotify.topTracks.isNotEmpty
                ? 'Your top tracks right now'
                : 'Trending now',
            trailing: GestureDetector(
              onTap: () {
                final list = spotify.isConnected && spotify.topTracks.isNotEmpty
                    ? spotify.topTracks
                    : discovery.trendingTracks;
                if (list.isNotEmpty) {
                  player.playTracks(list, context: 'Home Mix');
                }
              },
              child: Text(
                'Play all',
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          Builder(
            builder: (context) {
              final tracks = spotify.isConnected && spotify.topTracks.isNotEmpty
                  ? spotify.topTracks
                  : discovery.trendingTracks;

              if (discovery.loadingHome && tracks.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 42),
                    child: Center(
                      child: CircularProgressIndicator(color: accent),
                    ),
                  ),
                );
              }

              return SliverPadding(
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
                        context: spotify.isConnected &&
                                spotify.topTracks.isNotEmpty
                            ? 'Your Top Tracks'
                            : 'Trending Now',
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _openPlaylist(BuildContext context, CutietestPlaylist playlist) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaylistDetailScreen(playlist: playlist),
      ),
    );
  }

  Widget _sectionTitle(String title, {Widget? trailing}) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  Widget _spotifyPlaylistShelf(
    BuildContext context,
    List<CutietestPlaylist> playlists,
  ) {
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: playlists.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, idx) {
          final pl = playlists[idx];
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              _openPlaylist(context, pl);
            },
            child: SizedBox(
              width: 144,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ArtworkImage(
                    url: pl.effectiveArtwork,
                    width: 144,
                    height: 144,
                    borderRadius: 6,
                    fallbackSeed: pl.name,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pl.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    pl.subtitle ?? pl.creatorName ?? pl.source.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CutietestColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _QuickGridItem {
  const _QuickGridItem({
    required this.title,
    required this.onTap,
    this.artworkUrl,
    this.icon,
    this.iconBg,
    this.isLikedCover = false,
  });

  final String title;
  final VoidCallback onTap;
  final String? artworkUrl;
  final IconData? icon;
  final Color? iconBg;
  final bool isLikedCover;
}
