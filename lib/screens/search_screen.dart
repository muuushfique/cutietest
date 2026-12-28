import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../state/discovery_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutiepy_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;

  static const _browseMoods = <({String title, String query, List<Color> colors, IconData icon})>[
    (
      title: 'Electronic',
      query: 'electronic',
      colors: [Color(0xFF0EA5E9), Color(0xFF6366F1)],
      icon: LucideIcons.zap,
    ),
    (
      title: 'Lo-Fi Chill',
      query: 'lofi chill',
      colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
      icon: LucideIcons.coffee,
    ),
    (
      title: 'Hip-Hop',
      query: 'hip hop',
      colors: [Color(0xFFF97316), Color(0xFFDC2626)],
      icon: LucideIcons.flame,
    ),
    (
      title: 'Synthwave',
      query: 'synthwave',
      colors: [Color(0xFFD946EF), Color(0xFF3B82F6)],
      icon: LucideIcons.sparkles,
    ),
    (
      title: 'Deep House',
      query: 'deep house',
      colors: [Color(0xFF10B981), Color(0xFF0D9488)],
      icon: LucideIcons.disc3,
    ),
    (
      title: 'Ambient',
      query: 'ambient',
      colors: [Color(0xFF06B6D4), Color(0xFF1E3A8A)],
      icon: LucideIcons.cloudMoon,
    ),
    (
      title: 'Indie & Alt',
      query: 'indie',
      colors: [Color(0xFFE11D48), Color(0xFFFB7185)],
      icon: LucideIcons.guitar,
    ),
    (
      title: 'Jazz & Soul',
      query: 'jazz soul',
      colors: [Color(0xFFD97706), Color(0xFF78350F)],
      icon: LucideIcons.music2,
    ),
    (
      title: 'Live FLAC',
      query: 'live concert',
      colors: [Color(0xFFEAB308), Color(0xFFCA8A04)],
      icon: LucideIcons.audioWaveform,
    ),
    (
      title: 'Acoustic',
      query: 'acoustic',
      colors: [Color(0xFF22C55E), Color(0xFF15803D)],
      icon: LucideIcons.feather,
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
    _debounce = Timer(const Duration(milliseconds: 360), () {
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
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Search',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Floating Liquid Glass Search Bar
                  GlassContainer(
                    borderRadius: 20,
                    fillOpacity: 0.12,
                    borderOpacity: 0.24,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    showShadow: false,
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.search,
                          color: CutiepyColors.textSecondary,
                          size: 19,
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
                              hintText: 'Songs, artists, FLAC albums, or local...',
                              hintStyle: TextStyle(
                                color: CutiepyColors.textMuted,
                                fontSize: 14.5,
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
                              LucideIcons.circleX,
                              size: 19,
                              color: CutiepyColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Source Filter Pills
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: SearchSourceFilter.values.map((filter) {
                        final selected = discovery.searchFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GlassPillButton(
                            label: filter.label,
                            compact: true,
                            primary: selected,
                            onTap: () => discovery.setSearchFilter(filter),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        if (!hasQuery) ...[
          if (discovery.recentSearches.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Searches',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        GestureDetector(
                          onTap: discovery.clearRecentSearches,
                          child: Text(
                            'Clear',
                            style: TextStyle(
                              color: accent,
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
                        return GlassPillButton(
                          label: q,
                          icon: LucideIcons.history,
                          compact: true,
                          onTap: () => _runInstantSearch(q),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Text(
                'Browse Music Vibes',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 175),
            sliver: SliverGrid.builder(
              itemCount: _browseMoods.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.85,
              ),
              itemBuilder: (context, idx) {
                final item = _browseMoods[idx];
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _runInstantSearch(item.query);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: item.colors,
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                        width: 0.8,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -8,
                          bottom: -8,
                          child: Icon(
                            item.icon,
                            size: 62,
                            color: Colors.white.withValues(alpha: 0.20),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            item.title,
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
                padding: EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: Text(
                  'Artists',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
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
                        width: 80,
                        child: Column(
                          children: [
                            ArtworkImage(
                              url: artist.avatarUrl,
                              width: 72,
                              height: 72,
                              borderRadius: 36,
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
                padding: EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: Text(
                  'Albums & Playlists',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 180,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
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
                              borderRadius: 14,
                              fallbackSeed: pl.name,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              pl.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              pl.source.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: CutiepyColors.textSecondary,
                                fontSize: 11,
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
                padding: EdgeInsets.fromLTRB(18, 12, 18, 6),
                child: Text(
                  'Songs',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 175),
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
                  'No matches found — try another track, genre, or source.',
                  style: TextStyle(color: CutiepyColors.textSecondary),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
