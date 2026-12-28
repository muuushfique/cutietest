import 'dart:async';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/discovery_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../state/spotify_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_detail_screen.dart';
import 'settings_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;

  // Authentic Spotify "Browse all" vibrant tiles (matching search.png!)
  static const _browseCategories = <({
    String title,
    String query,
    Color color,
    Color cardAccent,
    IconData icon,
  })>[
    (
      title: 'Bangla Hits',
      query: 'Coke Studio Bangla',
      color: Color(0xFF006A4E),
      cardAccent: Color(0xFFF42A41),
      icon: LucideIcons.music2,
    ),
    (
      title: 'Bangla Rock',
      query: 'Artcell Warfaze',
      color: Color(0xFFB91C1C),
      cardAccent: Color(0xFFFBBF24),
      icon: LucideIcons.guitar,
    ),
    (
      title: 'Music',
      query: 'top hits',
      color: Color(0xFFDC148C),
      cardAccent: Color(0xFFFFD600),
      icon: LucideIcons.music2,
    ),
    (
      title: 'Lossless FLAC',
      query: 'live flac',
      color: Color(0xFF1E3264),
      cardAccent: Color(0xFF38BDF8),
      icon: LucideIcons.audioWaveform,
    ),
    (
      title: 'Made For You',
      query: 'chill mix',
      color: Color(0xFF8D67AB),
      cardAccent: Color(0xFF22D3EE),
      icon: LucideIcons.sparkles,
    ),
    (
      title: 'New Releases',
      query: 'new music 2026',
      color: Color(0xFFE8115B),
      cardAccent: Color(0xFFFDE047),
      icon: LucideIcons.flame,
    ),
    (
      title: 'Pop',
      query: 'pop',
      color: Color(0xFF8D67AB),
      cardAccent: Color(0xFFF472B6),
      icon: LucideIcons.star,
    ),
    (
      title: 'Hip-Hop',
      query: 'hip hop',
      color: Color(0xFF509BF5),
      cardAccent: Color(0xFF111827),
      icon: LucideIcons.micVocal,
    ),
    (
      title: 'Rock',
      query: 'rock',
      color: Color(0xFFE91429),
      cardAccent: Color(0xFFFB923C),
      icon: LucideIcons.guitar,
    ),
    (
      title: 'Electronic',
      query: 'electronic',
      color: Color(0xFF0D73EC),
      cardAccent: Color(0xFF34D399),
      icon: LucideIcons.zap,
    ),
    (
      title: 'R&B',
      query: 'r&b soul',
      color: Color(0xFFBA5D07),
      cardAccent: Color(0xFFFBBF24),
      icon: LucideIcons.heart,
    ),
    (
      title: 'Lo-Fi Chill',
      query: 'lofi',
      color: Color(0xFF148A08),
      cardAccent: Color(0xFFA7F3D0),
      icon: LucideIcons.coffee,
    ),
    (
      title: 'Indie',
      query: 'indie',
      color: Color(0xFFE13300),
      cardAccent: Color(0xFFFCA5A5),
      icon: LucideIcons.disc3,
    ),
    (
      title: 'Jazz',
      query: 'jazz',
      color: Color(0xFF477D95),
      cardAccent: Color(0xFFFDE68A),
      icon: LucideIcons.headphones,
    ),
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        context.read<DiscoveryProvider>().performSearch(value);
      }
    });
    setState(() {});
  }

  void _runInstantSearch(String q) {
    _controller.text = q;
    setState(() {});
    context.read<DiscoveryProvider>().performSearch(q);
  }

  @override
  Widget build(BuildContext context) {
    final discovery = context.watch<DiscoveryProvider>();
    final spotify = context.watch<SpotifyProvider>();
    final player = context.read<PlayerProvider>();
    final accent = context.select<SettingsProvider, Color>((s) => s.accentColor);
    final hasQuery = _controller.text.trim().isNotEmpty;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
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
                                width: 32,
                                height: 32,
                                borderRadius: 16,
                                fallbackSeed: spotify.profile!.displayName,
                              )
                            : Container(
                                width: 32,
                                height: 32,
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
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Search',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Authentic Spotify Pill Search Bar ("What do you want to listen to?")
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF282633),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.search,
                          color: Colors.white70,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            onChanged: _onQueryChanged,
                            onSubmitted: (v) =>
                                discovery.performSearch(v, recordHistory: true),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'What do you want to listen to?',
                              hintStyle: TextStyle(
                                color: Color(0xFFB3B0C0),
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        if (hasQuery)
                          GestureDetector(
                            onTap: () {
                              _controller.clear();
                              discovery.performSearch('');
                              setState(() {});
                            },
                            child: const Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: Colors.white70,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (hasQuery) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: SearchSourceFilter.values.map((filter) {
                          final selected = discovery.searchFilter == filter;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => discovery.setSearchFilter(filter),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 6.5,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: selected
                                      ? accent
                                      : Colors.white.withValues(alpha: 0.10),
                                ),
                                child: Text(
                                  filter.label,
                                  style: TextStyle(
                                    color: selected ? Colors.black : Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        if (!hasQuery) ...[
          if (discovery.recentSearches.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent searches',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        GestureDetector(
                          onTap: discovery.clearRecentSearches,
                          child: const Text(
                            'Clear',
                            style: TextStyle(
                              color: CutietestColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: discovery.recentSearches.map((q) {
                        return GestureDetector(
                          onTap: () => _runInstantSearch(q),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              q,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(
                'Browse all',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),

          // Exact Spotify "Browse all" 2-column tilted-cover cards (like search.png!)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 175),
            sliver: SliverGrid.builder(
              itemCount: _browseCategories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.72,
              ),
              itemBuilder: (context, idx) {
                final cat = _browseCategories[idx];
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _runInstantSearch(cat.query);
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      color: cat.color,
                      child: Stack(
                        children: [
                          // Tilted mini-album art peeking from bottom-right corner
                          Positioned(
                            right: -12,
                            bottom: -8,
                            child: Transform.rotate(
                              angle: 0.42,
                              child: Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      cat.cardAccent,
                                      Colors.black.withValues(alpha: 0.7),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.35),
                                      blurRadius: 10,
                                      offset: const Offset(-2, 4),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  cat.icon,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 54, 12),
                            child: Text(
                              cat.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ] else if (discovery.searching)
          SliverFillRemaining(
            child: Center(child: CircularProgressIndicator(color: accent)),
          )
        else ...[
          if (discovery.searchArtists.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text(
                  'Artists',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 118,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: discovery.searchArtists.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, idx) {
                    final artist = discovery.searchArtists[idx];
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
                        width: 82,
                        child: Column(
                          children: [
                            ArtworkImage(
                              url: artist.avatarUrl,
                              width: 76,
                              height: 76,
                              borderRadius: 38,
                              fallbackSeed: artist.name,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              artist.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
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
          if (discovery.searchPlaylists.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text(
                  'Albums & Playlists',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 182,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: discovery.searchPlaylists.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    final pl = discovery.searchPlaylists[idx];
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PlaylistDetailScreen(playlist: pl),
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 132,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ArtworkImage(
                              url: pl.effectiveArtwork,
                              width: 132,
                              height: 132,
                              borderRadius: 6,
                              fallbackSeed: pl.name,
                            ),
                            const SizedBox(height: 6),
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
                            Text(
                              pl.subtitle ?? pl.source.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: CutietestColors.textSecondary,
                                fontSize: 11.5,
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
          if (discovery.searchTracks.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  'Songs',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 175),
              sliver: SliverList.builder(
                itemCount: discovery.searchTracks.length,
                itemBuilder: (context, idx) {
                  final track = discovery.searchTracks[idx];
                  return TrackTile(
                    track: track,
                    onTap: () => player.playTracks(
                      discovery.searchTracks,
                      startIndex: idx,
                      context: 'Search: ${discovery.searchQuery}',
                    ),
                  );
                },
              ),
            ),
          ] else if (discovery.searchPlaylists.isEmpty &&
              discovery.searchArtists.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Text(
                  'No results found — try another song or sign in with Spotify.',
                  style: TextStyle(color: CutietestColors.textSecondary),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
