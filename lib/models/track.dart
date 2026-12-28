enum TrackSource {
  spotify('Spotify'),
  globalCatalog('Global Catalog'),
  liveRadio('Live Radio'),
  audius('Audius'),
  internetArchive('Archive FLAC'),
  subsonic('Navidrome'),
  local('Local');

  const TrackSource(this.displayName);
  final String displayName;

  static TrackSource fromName(String? name) {
    return TrackSource.values.firstWhere(
      (e) => e.name == name,
      orElse: () => TrackSource.audius,
    );
  }
}

enum AudioQualityTier {
  hiResLossless('HI-RES LOSSLESS'),
  lossless('LOSSLESS'),
  high('320 KBPS'),
  standard('HIGH');

  const AudioQualityTier(this.badgeText);
  final String badgeText;

  static AudioQualityTier fromName(String? name) {
    return AudioQualityTier.values.firstWhere(
      (e) => e.name == name,
      orElse: () => AudioQualityTier.high,
    );
  }
}

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.source,
    required this.streamUrl,
    this.artistId,
    this.album,
    this.artworkUrl,
    this.artworkMirrors = const [],
    this.duration = Duration.zero,
    this.releaseYear,
    this.genre,
    this.mood,
    this.bpm,
    this.musicalKey,
    this.playCount = 0,
    this.format = 'MP3',
    this.bitrateKbps = 320,
    this.bitDepth,
    this.sampleRateHz,
    this.isLossless = false,
    this.losslessDownloadUrl,
    this.localFilePath,
    this.fileSizeBytes,
    this.addedAtEpochMs,
    this.spotifyId,
    this.spotifyUri,
    this.previewUrl,
    this.isrc,
    this.resolvedFromSource,
  });

  final String id;
  final String title;
  final String artist;
  final String? artistId;
  final String? album;
  final TrackSource source;
  final String streamUrl;
  final String? artworkUrl;
  final List<String> artworkMirrors;
  final Duration duration;
  final int? releaseYear;
  final String? genre;
  final String? mood;
  final double? bpm;
  final String? musicalKey;
  final int playCount;
  final String format;
  final int bitrateKbps;
  final int? bitDepth;
  final int? sampleRateHz;
  final bool isLossless;
  final String? losslessDownloadUrl;
  final String? localFilePath;
  final int? fileSizeBytes;
  final int? addedAtEpochMs;
  final String? spotifyId;
  final String? spotifyUri;
  final String? previewUrl;
  final String? isrc;
  final String? resolvedFromSource;

  bool get isLocalOnly => source == TrackSource.local;
  bool get isSpotifyTrack =>
      source == TrackSource.spotify || (spotifyId != null && spotifyId!.isNotEmpty);

  AudioQualityTier get qualityTier {
    if (isLossless && ((bitDepth ?? 16) >= 24 || (sampleRateHz ?? 44100) > 48000)) {
      return AudioQualityTier.hiResLossless;
    }
    if (isLossless ||
        format.toUpperCase() == 'FLAC' ||
        format.toUpperCase() == 'WAV' ||
        format.toUpperCase() == 'ALAC') {
      return AudioQualityTier.lossless;
    }
    if (bitrateKbps >= 256) {
      return AudioQualityTier.high;
    }
    return AudioQualityTier.standard;
  }

  String get qualitySummary {
    final fmt = format.toUpperCase();
    if (qualityTier == AudioQualityTier.hiResLossless) {
      final depth = bitDepth ?? 24;
      final rate = ((sampleRateHz ?? 96000) / 1000).toStringAsFixed(
        (sampleRateHz ?? 96000) % 1000 == 0 ? 0 : 1,
      );
      return '$fmt $depth-BIT / ${rate}kHz';
    }
    if (qualityTier == AudioQualityTier.lossless) {
      if (bitDepth != null && sampleRateHz != null) {
        final rate = (sampleRateHz! / 1000).toStringAsFixed(1);
        return '$fmt $bitDepth-BIT / ${rate}kHz';
      }
      return '$fmt LOSSLESS';
    }
    return '$fmt • $bitrateKbps KBPS';
  }

  String get preferredDownloadUrl => losslessDownloadUrl ?? streamUrl;

  String get preferredFileExtension {
    final fmt = format.toLowerCase();
    if (['flac', 'wav', 'alac', 'm4a', 'ogg', 'opus', 'aac', 'mp3']
        .contains(fmt)) {
      return fmt;
    }
    return isLossless ? 'flac' : 'mp3';
  }

  Track copyWith({
    String? id,
    String? title,
    String? artist,
    String? artistId,
    String? album,
    TrackSource? source,
    String? streamUrl,
    String? artworkUrl,
    List<String>? artworkMirrors,
    Duration? duration,
    int? releaseYear,
    String? genre,
    String? mood,
    double? bpm,
    String? musicalKey,
    int? playCount,
    String? format,
    int? bitrateKbps,
    int? bitDepth,
    int? sampleRateHz,
    bool? isLossless,
    String? losslessDownloadUrl,
    String? localFilePath,
    int? fileSizeBytes,
    int? addedAtEpochMs,
    String? spotifyId,
    String? spotifyUri,
    String? previewUrl,
    String? isrc,
    String? resolvedFromSource,
  }) {
    return Track(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      artistId: artistId ?? this.artistId,
      album: album ?? this.album,
      source: source ?? this.source,
      streamUrl: streamUrl ?? this.streamUrl,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      artworkMirrors: artworkMirrors ?? this.artworkMirrors,
      duration: duration ?? this.duration,
      releaseYear: releaseYear ?? this.releaseYear,
      genre: genre ?? this.genre,
      mood: mood ?? this.mood,
      bpm: bpm ?? this.bpm,
      musicalKey: musicalKey ?? this.musicalKey,
      playCount: playCount ?? this.playCount,
      format: format ?? this.format,
      bitrateKbps: bitrateKbps ?? this.bitrateKbps,
      bitDepth: bitDepth ?? this.bitDepth,
      sampleRateHz: sampleRateHz ?? this.sampleRateHz,
      isLossless: isLossless ?? this.isLossless,
      losslessDownloadUrl: losslessDownloadUrl ?? this.losslessDownloadUrl,
      localFilePath: localFilePath ?? this.localFilePath,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      addedAtEpochMs: addedAtEpochMs ?? this.addedAtEpochMs,
      spotifyId: spotifyId ?? this.spotifyId,
      spotifyUri: spotifyUri ?? this.spotifyUri,
      previewUrl: previewUrl ?? this.previewUrl,
      isrc: isrc ?? this.isrc,
      resolvedFromSource: resolvedFromSource ?? this.resolvedFromSource,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'artistId': artistId,
        'album': album,
        'source': source.name,
        'streamUrl': streamUrl,
        'artworkUrl': artworkUrl,
        'artworkMirrors': artworkMirrors,
        'durationMs': duration.inMilliseconds,
        'releaseYear': releaseYear,
        'genre': genre,
        'mood': mood,
        'bpm': bpm,
        'musicalKey': musicalKey,
        'playCount': playCount,
        'format': format,
        'bitrateKbps': bitrateKbps,
        'bitDepth': bitDepth,
        'sampleRateHz': sampleRateHz,
        'isLossless': isLossless,
        'losslessDownloadUrl': losslessDownloadUrl,
        'localFilePath': localFilePath,
        'fileSizeBytes': fileSizeBytes,
        'addedAtEpochMs': addedAtEpochMs,
        'spotifyId': spotifyId,
        'spotifyUri': spotifyUri,
        'previewUrl': previewUrl,
        'isrc': isrc,
        'resolvedFromSource': resolvedFromSource,
      };

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled',
      artist: json['artist']?.toString() ?? 'Unknown Artist',
      artistId: json['artistId']?.toString(),
      album: json['album']?.toString(),
      source: TrackSource.fromName(json['source']?.toString()),
      streamUrl: json['streamUrl']?.toString() ?? '',
      artworkUrl: json['artworkUrl']?.toString(),
      artworkMirrors: (json['artworkMirrors'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      duration:
          Duration(milliseconds: (json['durationMs'] as num?)?.toInt() ?? 0),
      releaseYear: (json['releaseYear'] as num?)?.toInt(),
      genre: json['genre']?.toString(),
      mood: json['mood']?.toString(),
      bpm: (json['bpm'] as num?)?.toDouble(),
      musicalKey: json['musicalKey']?.toString(),
      playCount: (json['playCount'] as num?)?.toInt() ?? 0,
      format: json['format']?.toString() ?? 'MP3',
      bitrateKbps: (json['bitrateKbps'] as num?)?.toInt() ?? 320,
      bitDepth: (json['bitDepth'] as num?)?.toInt(),
      sampleRateHz: (json['sampleRateHz'] as num?)?.toInt(),
      isLossless: json['isLossless'] == true,
      losslessDownloadUrl: json['losslessDownloadUrl']?.toString(),
      localFilePath: json['localFilePath']?.toString(),
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt(),
      addedAtEpochMs: (json['addedAtEpochMs'] as num?)?.toInt(),
      spotifyId: json['spotifyId']?.toString(),
      spotifyUri: json['spotifyUri']?.toString(),
      previewUrl: json['previewUrl']?.toString(),
      isrc: json['isrc']?.toString(),
      resolvedFromSource: json['resolvedFromSource']?.toString(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Track && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
