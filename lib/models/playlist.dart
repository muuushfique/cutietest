import 'track.dart';

class CutietestPlaylist {
  const CutietestPlaylist({
    required this.id,
    required this.name,
    required this.source,
    this.subtitle,
    this.description,
    this.artworkUrl,
    this.creatorName,
    this.isAlbum = false,
    this.isUserCreated = false,
    this.isSpotifySynced = false,
    this.spotifyId,
    this.releaseYear,
    this.trackCount,
    this.tracks = const [],
    this.createdAtEpochMs,
  });

  final String id;
  final String name;
  final TrackSource source;
  final String? subtitle;
  final String? description;
  final String? artworkUrl;
  final String? creatorName;
  final bool isAlbum;
  final bool isUserCreated;
  final bool isSpotifySynced;
  final String? spotifyId;
  final int? releaseYear;
  final int? trackCount;
  final List<Track> tracks;
  final int? createdAtEpochMs;

  String? get effectiveArtwork =>
      artworkUrl ?? (tracks.isNotEmpty ? tracks.first.artworkUrl : null);

  int get effectiveTrackCount =>
      tracks.isNotEmpty ? tracks.length : (trackCount ?? 0);

  CutietestPlaylist copyWith({
    String? id,
    String? name,
    TrackSource? source,
    String? subtitle,
    String? description,
    String? artworkUrl,
    String? creatorName,
    bool? isAlbum,
    bool? isUserCreated,
    bool? isSpotifySynced,
    String? spotifyId,
    int? releaseYear,
    int? trackCount,
    List<Track>? tracks,
    int? createdAtEpochMs,
  }) {
    return CutietestPlaylist(
      id: id ?? this.id,
      name: name ?? this.name,
      source: source ?? this.source,
      subtitle: subtitle ?? this.subtitle,
      description: description ?? this.description,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      creatorName: creatorName ?? this.creatorName,
      isAlbum: isAlbum ?? this.isAlbum,
      isUserCreated: isUserCreated ?? this.isUserCreated,
      isSpotifySynced: isSpotifySynced ?? this.isSpotifySynced,
      spotifyId: spotifyId ?? this.spotifyId,
      releaseYear: releaseYear ?? this.releaseYear,
      trackCount: trackCount ?? this.trackCount,
      tracks: tracks ?? this.tracks,
      createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'source': source.name,
        'subtitle': subtitle,
        'description': description,
        'artworkUrl': artworkUrl,
        'creatorName': creatorName,
        'isAlbum': isAlbum,
        'isUserCreated': isUserCreated,
        'isSpotifySynced': isSpotifySynced,
        'spotifyId': spotifyId,
        'releaseYear': releaseYear,
        'trackCount': trackCount,
        'tracks': tracks.map((t) => t.toJson()).toList(),
        'createdAtEpochMs': createdAtEpochMs,
      };

  factory CutietestPlaylist.fromJson(Map<String, dynamic> json) {
    return CutietestPlaylist(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Untitled Playlist',
      source: TrackSource.fromName(json['source']?.toString()),
      subtitle: json['subtitle']?.toString(),
      description: json['description']?.toString(),
      artworkUrl: json['artworkUrl']?.toString(),
      creatorName: json['creatorName']?.toString(),
      isAlbum: json['isAlbum'] == true,
      isUserCreated: json['isUserCreated'] == true,
      isSpotifySynced: json['isSpotifySynced'] == true,
      spotifyId: json['spotifyId']?.toString(),
      releaseYear: (json['releaseYear'] as num?)?.toInt(),
      trackCount: (json['trackCount'] as num?)?.toInt(),
      tracks: (json['tracks'] as List<dynamic>?)
              ?.map((e) => Track.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      createdAtEpochMs: (json['createdAtEpochMs'] as num?)?.toInt(),
    );
  }
}
