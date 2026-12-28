import 'playlist.dart';
import 'track.dart';

class ArtistProfile {
  const ArtistProfile({
    required this.id,
    required this.name,
    required this.source,
    this.handle,
    this.bio,
    this.avatarUrl,
    this.coverUrl,
    this.followerCount = 0,
    this.trackCount = 0,
    this.albumCount = 0,
    this.isVerified = false,
  });

  final String id;
  final String name;
  final TrackSource source;
  final String? handle;
  final String? bio;
  final String? avatarUrl;
  final String? coverUrl;
  final int followerCount;
  final int trackCount;
  final int albumCount;
  final bool isVerified;
}

class ArtistDiscography {
  const ArtistDiscography({
    required this.profile,
    required this.popularTracks,
    required this.albums,
    required this.singlesAndEps,
    required this.allChronological,
  });

  final ArtistProfile profile;
  final List<Track> popularTracks;
  final List<CutietestPlaylist> albums;
  final List<Track> singlesAndEps;
  final List<Track> allChronological;
}
