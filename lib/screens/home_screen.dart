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
import '../widgets/track_tile.dart';
import 'equalizer_sheet.dart';
import 'playlist_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onSwitchTab,
  });

  final ValueChanged<int> onSwitchTab;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final discovery = context.watch<DiscoveryProvider>();
    final library = context.watch<LibraryProvider>();
    final player = context.read<PlayerProvider>();
    final settings = context.watch<SettingsProvider>();
    final accent = settings.accentColor;

    return RefreshIndicator(
      color: accent,
      backgroundColor: CutiepyColors.obsidianCard,
      onRefresh: discovery.loadHomeFeed,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          // Top Header
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                _greeting(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Cutiepy Pure Music • Ad-Free Hi-Res',
                                style: TextStyle(
                                  color: CutiepyColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    GlassIconButton(
                      size: 40,
                      iconSize: 18,
                      active: settings.settings.eqEnabled,
                      icon: LucideIcons.slidersVertical,
                      tooltip: '10-Band EQ & Audio',
                      onTap: () => showEqualizerSheet(context),
                    ),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      size: 40,
                      iconSize: 18,
                      icon: LucideIcons.search,
                      tooltip: 'Search Music',
                      onTap: () => onSwitchTab(1),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Genre Filter Liquid Glass Pills
          SliverToBoxAdapter(
            child: SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                itemCount: DiscoveryProvider.homeGenres.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final genre = DiscoveryProvider.homeGenres[idx];
                  final selected = discovery.selectedGenre == genre;
                  return GlassPillButton(
                    label: genre,
                    compact: true,
                    primary: selected,
                    onTap: () => discovery.selectGenre(genre),
                  );
                },
              ),
            ),
          ),

          // Spotify-Familiar 2x3 Quick Access Glass Grid
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
              child: GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 9,
                crossAxisSpacing: 9,
                childAspectRatio: 3.1,
                children: [
                  _quickTile(
                    context,
                    title: 'Liked Songs',
                    subtitle: '${library.likedTracks.length} tracks',
                    icon: Icons.favorite_rounded,
                    gradientColors: [accent, settings.secondaryAccentColor],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlaylistDetailScreen(
                            playlist: CutiepyPlaylist(
                              id: 'sys_liked',
                              name: 'Liked Songs',
                              source: TrackSource.local,
                              creatorName: 'You',
                              tracks: library.likedTracks,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  _quickTile(
                    context,
                    title: 'Downloads',
                    subtitle: '${library.downloadedTracks.length} offline',
                    icon: LucideIcons.arrowDownToLine,
                    gradientColors: const [Color(0xFF0EA5E9), Color(0xFF2563EB)],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlaylistDetailScreen(
                            playlist: CutiepyPlaylist(
                              id: 'sys_downloads',
                              name: 'Offline Downloads',
                              source: TrackSource.local,
                              creatorName: 'On Device',
                              tracks: library.downloadedTracks,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  _quickTile(
                    context,
                    title: 'Shuffle All',
                    subtitle: 'True random',
                    icon: LucideIcons.shuffle,
                    gradientColors: const [Color(0xFFEC4899), Color(0xFF8B5CF6)],
                    onTap: () {
                      final pool = discovery.trendingTracks.isNotEmpty
                          ? discovery.trendingTracks
                          : library.allOfflineTracks;
                      if (pool.isNotEmpty) {
                        player.playTracks(
                          pool,
                          context: 'Cutiepy True Shuffle',
                          shuffle: true,
                        );
                      }
                    },
                  ),
                  _quickTile(
                    context,
                    title: 'Underground',
                    subtitle: 'Fresh picks',
                    icon: LucideIcons.sparkles,
                    gradientColors: const [Color(0xFFF59E0B), Color(0xFFEF4444)],
                    onTap: () {
                      if (discovery.undergroundTracks.isNotEmpty) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PlaylistDetailScreen(
                              playlist: CutiepyPlaylist(
                                id: 'sys_underground',
                                name: 'Underground Gems',
                                source: TrackSource.audius,
                                creatorName: 'Cutiepy Curated',
                                tracks: discovery.undergroundTracks,
                              ),
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  _quickTile(
                    context,
                    title: 'Local Hi-Res',
                    subtitle: '${library.localTracks.length} files',
                    icon: LucideIcons.hardDrive,
                    gradientColors: const [Color(0xFF14B8A6), Color(0xFF0F766E)],
                    onTap: () => onSwitchTab(2),
                  ),
                  _quickTile(
                    context,
                    title: 'Recently Played',
                    subtitle: '${library.recentlyPlayed.length} songs',
                    icon: LucideIcons.history,
                    gradientColors: const [Color(0xFF6366F1), Color(0xFF4338CA)],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlaylistDetailScreen(
                            playlist: CutiepyPlaylist(
                              id: 'sys_recent',
                              name: 'Recently Played',
                              source: TrackSource.local,
                              creatorName: 'Your History',
                              tracks: library.recentlyPlayed,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Recently Played Horizontal Strip
          if (library.recentlyPlayed.isNotEmpty) ...[
            _sectionHeader('Jump Back In'),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 174,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: library.recentlyPlayed.take(12).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    final track = library.recentlyPlayed[idx];
                    return _trackSquareCard(
                      context,
                      track: track,
                      onTap: () => player.playTracks(
                        library.recentlyPlayed,
                        startIndex: idx,
                        context: 'Recently Played',
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          // Personal Navidrome / Subsonic Hi-Res Library (when connected)
          if (discovery.subsonicAlbums.isNotEmpty) ...[
            _sectionHeader('Your Navidrome Hi-Res Library'),
            SliverToBoxAdapter(
              child: _playlistCarousel(context, discovery.subsonicAlbums),
            ),
          ],

          // Curated Playlists & Albums from Audius
          if (discovery.trendingPlaylists.isNotEmpty) ...[
            _sectionHeader('Curated Mixes & Albums'),
            SliverToBoxAdapter(
              child: _playlistCarousel(context, discovery.trendingPlaylists),
            ),
          ],

          // Lossless FLAC Vault (Internet Archive)
          _sectionHeader(
            'Lossless FLAC Vault',
            badge: '24-BIT / 16-BIT',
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
            child: discovery.loadingArchive
                ? const SizedBox(
                    height: 120,
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : discovery.archiveAlbums.isNotEmpty
                    ? _playlistCarousel(context, discovery.archiveAlbums)
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: GlassContainer(
                          borderRadius: 18,
                          padding: const EdgeInsets.all(14),
                          showShadow: false,
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.disc3,
                                color: CutiepyColors.losslessGold,
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  discovery.archiveError ??
                                      'Open Archive.org FLAC vault — tap retry to load lossless live albums.',
                                  style: const TextStyle(
                                    color: CutiepyColors.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GlassPillButton(
                                label: 'Retry',
                                compact: true,
                                onTap: discovery.loadArchiveFeatured,
                              ),
                            ],
                          ),
                        ),
                      ),
          ),

          // Trending Now Track Feed
          _sectionHeader(
            discovery.selectedGenre == 'All'
                ? 'Trending Hi-Res & Stream'
                : 'Trending in ${discovery.selectedGenre}',
            trailing: discovery.trendingTracks.isNotEmpty
                ? GestureDetector(
                    onTap: () => player.playTracks(
                      discovery.trendingTracks,
                      context: 'Trending ${discovery.selectedGenre}',
                    ),
                    child: Text(
                      'Play All',
                      style: TextStyle(
                        color: accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : null,
          ),

          if (discovery.loadingHome && discovery.trendingTracks.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator(color: accent)),
              ),
            )
          else if (discovery.homeError != null && discovery.trendingTracks.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: GlassContainer(
                  borderRadius: 22,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        LucideIcons.wifiOff,
                        color: CutiepyColors.textSecondary,
                        size: 32,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        discovery.homeError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: CutiepyColors.textSecondary,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      GlassPillButton(
                        label: 'Retry',
                        icon: LucideIcons.refreshCw,
                        primary: true,
                        onTap: discovery.loadHomeFeed,
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 175),
              sliver: SliverList.builder(
                itemCount: discovery.trendingTracks.length,
                itemBuilder: (context, idx) {
                  final track = discovery.trendingTracks[idx];
                  return TrackTile(
                    track: track,
                    onTap: () => player.playTracks(
                      discovery.trendingTracks,
                      startIndex: idx,
                      context: discovery.selectedGenre == 'All'
                          ? 'Trending on Cutiepy'
                          : discovery.selectedGenre,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, {String? badge, Widget? trailing}) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 10),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.45,
                      ),
                    ),
                  ),
                  if (badge != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: CutiepyColors.losslessGold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color:
                              CutiepyColors.losslessGold.withValues(alpha: 0.45),
                          width: 0.7,
                        ),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          color: CutiepyColors.losslessGold,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  Widget _quickTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: GlassContainer(
        borderRadius: 14,
        showShadow: false,
        fillOpacity: 0.09,
        padding: const EdgeInsets.only(right: 10),
        child: Row(
          children: [
            Container(
              width: 52,
              height: double.infinity,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(13),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradientColors,
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CutiepyColors.textSecondary,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trackSquareCard(
    BuildContext context, {
    required Track track,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 126,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ArtworkImage(
              url: track.artworkUrl,
              width: 126,
              height: 126,
              borderRadius: 16,
              fallbackSeed: track.title,
            ),
            const SizedBox(height: 7),
            Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CutiepyColors.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _playlistCarousel(
    BuildContext context,
    List<CutiepyPlaylist> playlists,
  ) {
    return SizedBox(
      height: 204,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: playlists.length,
        separatorBuilder: (_, _) => const SizedBox(width: 13),
        itemBuilder: (context, idx) {
          final pl = playlists[idx];
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlaylistDetailScreen(playlist: pl),
                ),
              );
            },
            child: SizedBox(
              width: 148,
              child: GlassContainer(
                borderRadius: 18,
                padding: const EdgeInsets.all(9),
                showShadow: false,
                fillOpacity: 0.08,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ArtworkImage(
                      url: pl.effectiveArtwork,
                      width: 130,
                      height: 130,
                      borderRadius: 13,
                      fallbackSeed: pl.name,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pl.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pl.creatorName ?? pl.source.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CutiepyColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
