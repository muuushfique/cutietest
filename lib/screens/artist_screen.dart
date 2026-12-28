import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../models/artist.dart';
import '../state/discovery_provider.dart';
import '../state/player_provider.dart';
import '../state/settings_provider.dart';
import '../theme/cutietest_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/mini_player.dart';
import '../widgets/track_tile.dart';
import 'playlist_detail_screen.dart';

class ArtistScreen extends StatefulWidget {
  const ArtistScreen({
    super.key,
    required this.artistId,
    required this.artistName,
  });

  final String artistId;
  final String artistName;

  @override
  State<ArtistScreen> createState() => _ArtistScreenState();
}

class _ArtistScreenState extends State<ArtistScreen> {
  ArtistDiscography? _discography;
  bool _loading = true;
  String? _error;
  int _selectedSegment = 0;

  static const _segments = ['Popular', 'Albums', 'Singles', 'Chronological'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context
          .read<DiscoveryProvider>()
          .loadArtistDiscography(widget.artistId);
      if (mounted) {
        setState(() {
          _discography = data;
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

  @override
  Widget build(BuildContext context) {
    final accent = context.select<SettingsProvider, Color>((s) => s.accentColor);
    final player = context.read<PlayerProvider>();
    final profile = _discography?.profile;

    return Scaffold(
      backgroundColor: CutietestColors.obsidian,
      body: AmbientAuroraBackground(
        intensity: 0.34,
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 270,
                  pinned: true,
                  backgroundColor: CutietestColors.obsidian.withValues(alpha: 0.85),
                  leading: Padding(
                    padding: const EdgeInsets.all(8),
                    child: GlassIconButton(
                      size: 38,
                      iconSize: 18,
                      icon: LucideIcons.arrowLeft,
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    background: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 46, 20, 14),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            ArtworkImage(
                              url: profile?.avatarUrl,
                              width: 112,
                              height: 112,
                              borderRadius: 56,
                              fallbackSeed: widget.artistName,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    profile?.name ?? widget.artistName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ),
                                if (profile?.isVerified == true) ...[
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.verified_rounded,
                                    color: accent,
                                    size: 20,
                                  ),
                                ],
                              ],
                            ),
                            if (profile != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${profile.followerCount} followers • ${profile.trackCount} tracks',
                                style: const TextStyle(
                                  color: CutietestColors.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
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
                      child: GlassPillButton(
                        label: 'Retry',
                        icon: LucideIcons.refreshCw,
                        onTap: _load,
                      ),
                    ),
                  )
                else if (_discography != null) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GlassPillButton(
                                label: 'Play Top',
                                icon: LucideIcons.play,
                                primary: true,
                                onTap: _discography!.popularTracks.isEmpty
                                    ? null
                                    : () => player.playTracks(
                                          _discography!.popularTracks,
                                          context: _discography!.profile.name,
                                        ),
                              ),
                              const SizedBox(width: 10),
                              GlassPillButton(
                                label: 'True Shuffle',
                                icon: LucideIcons.shuffle,
                                onTap: _discography!.allChronological.isEmpty
                                    ? null
                                    : () => player.playTracks(
                                          _discography!.allChronological,
                                          context: _discography!.profile.name,
                                          shuffle: true,
                                        ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Clean Discography Tabs (Solving Reddit's #1 Artist Page Complaint)
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: List.generate(_segments.length, (i) {
                                final active = _selectedSegment == i;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GlassPillButton(
                                    label: _segments[i],
                                    compact: true,
                                    primary: active,
                                    onTap: () =>
                                        setState(() => _selectedSegment = i),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ..._buildDiscographySlivers(context),
                ],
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

  List<Widget> _buildDiscographySlivers(BuildContext context) {
    final d = _discography!;
    final player = context.read<PlayerProvider>();

    if (_selectedSegment == 1) {
      if (d.albums.isEmpty) {
        return const [
          SliverFillRemaining(
            child: Center(
              child: Text(
                'No separate albums listed — check Singles or Chronological.',
                style: TextStyle(color: CutietestColors.textSecondary),
              ),
            ),
          ),
        ];
      }
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          sliver: SliverGrid.builder(
            itemCount: d.albums.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, idx) {
              final album = d.albums[idx];
              return GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PlaylistDetailScreen(playlist: album),
                    ),
                  );
                },
                child: GlassContainer(
                  borderRadius: 18,
                  padding: const EdgeInsets.all(10),
                  showShadow: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ArtworkImage(
                          url: album.artworkUrl,
                          width: double.infinity,
                          borderRadius: 12,
                          fallbackSeed: album.name,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        album.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        album.releaseYear?.toString() ?? 'Album',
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
      ];
    }

    final list = switch (_selectedSegment) {
      0 => d.popularTracks,
      2 => d.singlesAndEps,
      _ => d.allChronological,
    };

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 120),
        sliver: SliverList.builder(
          itemCount: list.length,
          itemBuilder: (context, idx) {
            final track = list[idx];
            return TrackTile(
              track: track,
              indexNumber: idx + 1,
              onTap: () => player.playTracks(
                list,
                startIndex: idx,
                context: d.profile.name,
              ),
            );
          },
        ),
      ),
    ];
  }
}
