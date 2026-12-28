import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/artist.dart';
import '../models/playlist.dart';
import '../models/track.dart';

class AudiusService {
  AudiusService({http.Client? client}) : _client = client ?? http.Client();

  static const String _baseUrl = 'https://api.audius.co/v1';
  static const String _appName = 'Cutietest';
  static const Duration _timeout = Duration(seconds: 12);

  final http.Client _client;

  Uri _uri(String path, [Map<String, String>? query]) {
    final params = <String, String>{
      'app_name': _appName,
      ...?query,
    };
    return Uri.parse('$_baseUrl$path').replace(queryParameters: params);
  }

  Future<dynamic> _getJson(String path, [Map<String, String>? query]) async {
    final response = await _client
        .get(_uri(path, query), headers: const {'Accept': 'application/json'})
        .timeout(_timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Audius API error (${response.statusCode})');
    }
    return jsonDecode(response.body);
  }

  Future<List<Track>> getTrendingTracks({
    String? genre,
    String time = 'week',
    int limit = 25,
  }) async {
    final query = <String, String>{
      'time': time,
      'limit': '$limit',
    };
    if (genre != null && genre.isNotEmpty && genre != 'All') {
      query['genre'] = genre;
    }
    final decoded = await _getJson('/tracks/trending', query);
    return _parseTrackList(decoded['data']);
  }

  Future<List<Track>> getUndergroundTrending({int limit = 20}) async {
    final decoded = await _getJson('/tracks/trending/underground', {
      'limit': '$limit',
    });
    return _parseTrackList(decoded['data']);
  }

  Future<List<CutietestPlaylist>> getTrendingPlaylists({
    String time = 'week',
    int limit = 14,
  }) async {
    final decoded = await _getJson('/playlists/trending', {
      'time': time,
      'limit': '$limit',
    });
    return _parsePlaylistList(decoded['data']);
  }

  Future<List<Track>> getPlaylistTracks(String playlistId) async {
    final rawId = playlistId.replaceFirst('audius_pl_', '');
    final decoded = await _getJson('/playlists/$rawId/tracks');
    return _parseTrackList(decoded['data']);
  }

  Future<List<Track>> searchTracks(String query, {int limit = 25}) async {
    if (query.trim().isEmpty) return const [];
    final decoded = await _getJson('/tracks/search', {
      'query': query.trim(),
      'limit': '$limit',
    });
    return _parseTrackList(decoded['data']);
  }

  Future<List<CutietestPlaylist>> searchPlaylists(
    String query, {
    int limit = 12,
  }) async {
    if (query.trim().isEmpty) return const [];
    final decoded = await _getJson('/playlists/search', {
      'query': query.trim(),
      'limit': '$limit',
    });
    return _parsePlaylistList(decoded['data']);
  }

  Future<List<ArtistProfile>> searchArtists(
    String query, {
    int limit = 12,
  }) async {
    if (query.trim().isEmpty) return const [];
    final decoded = await _getJson('/users/search', {
      'query': query.trim(),
      'limit': '$limit',
    });
    final list = decoded['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(_parseArtist)
        .toList();
  }

  Future<ArtistDiscography> getArtistDiscography(String artistId) async {
    final rawId = artistId.replaceFirst('audius_artist_', '');
    final results = await Future.wait<dynamic>([
      _getJson('/users/$rawId'),
      _getJson('/users/$rawId/tracks', {'limit': '50'}),
      _getJson('/users/$rawId/albums', {'limit': '30'}).catchError((_) => {'data': []}),
    ]);

    final profileData =
        results[0]['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final profile = _parseArtist(profileData);
    final allTracks = _parseTrackList(results[1]['data']);
    final albums = _parsePlaylistList(results[2]['data'], forceAlbum: true);

    final popular = List<Track>.from(allTracks)
      ..sort((a, b) => b.playCount.compareTo(a.playCount));

    final chronological = List<Track>.from(allTracks)
      ..sort((a, b) => (b.releaseYear ?? 0).compareTo(a.releaseYear ?? 0));

    final singles = chronological
        .where((t) => t.album == null || t.album!.isEmpty)
        .toList();

    return ArtistDiscography(
      profile: profile,
      popularTracks: popular,
      albums: albums,
      singlesAndEps: singles.isEmpty ? chronological : singles,
      allChronological: chronological,
    );
  }

  List<Track> _parseTrackList(dynamic raw) {
    final list = raw as List<dynamic>? ?? const [];
    final tracks = <Track>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) continue;
      if (item['is_stream_gated'] == true) continue;
      if (item['is_streamable'] == false) continue;
      final track = _parseTrack(item);
      if (track != null) tracks.add(track);
    }
    return tracks;
  }

  Track? _parseTrack(Map<String, dynamic> json) {
    final rawId = json['id']?.toString();
    if (rawId == null || rawId.isEmpty) return null;

    final user = json['user'] as Map<String, dynamic>? ?? const {};
    final artworkMap = json['artwork'] as Map<String, dynamic>?;
    final artworkUrl = _extractArtwork(artworkMap);
    final mirrors = _extractMirrors(artworkMap);

    final origFilename = (json['orig_filename']?.toString() ?? '').toLowerCase();
    final isOriginalAvailable = json['is_original_available'] == true;
    final hasLosslessOriginal = isOriginalAvailable &&
        (origFilename.endsWith('.wav') ||
            origFilename.endsWith('.flac') ||
            origFilename.endsWith('.aif') ||
            origFilename.endsWith('.aiff'));

    String format = 'MP3';
    int bitrate = 320;
    int? bitDepth;
    int? sampleRate;

    if (hasLosslessOriginal) {
      if (origFilename.endsWith('.flac')) {
        format = 'FLAC';
        bitrate = 1100;
        bitDepth = 24;
        sampleRate = 48000;
      } else {
        format = 'WAV';
        bitrate = 1411;
        bitDepth = 16;
        sampleRate = 44100;
      }
    }

    final streamObj = json['stream'] as Map<String, dynamic>?;
    final downloadObj = json['download'] as Map<String, dynamic>?;
    final directStreamUrl = streamObj?['url']?.toString();
    final fallbackStreamUrl =
        '$_baseUrl/tracks/$rawId/stream?app_name=$_appName';

    final losslessDownloadUrl = hasLosslessOriginal
        ? (downloadObj?['url']?.toString() ??
            '$_baseUrl/tracks/$rawId/download?app_name=$_appName&original=true')
        : null;

    final releaseDateStr = json['release_date']?.toString() ??
        json['created_at']?.toString();
    final releaseYear = _extractYear(releaseDateStr);

    final durationSec = (json['duration'] as num?)?.toInt() ?? 0;

    return Track(
      id: 'audius_$rawId',
      title: json['title']?.toString().trim().isNotEmpty == true
          ? json['title'].toString().trim()
          : 'Untitled Track',
      artist: user['name']?.toString().trim().isNotEmpty == true
          ? user['name'].toString().trim()
          : (user['handle']?.toString() ?? 'Unknown Artist'),
      artistId: user['id'] != null ? 'audius_artist_${user['id']}' : null,
      album: (json['album_backlink'] as Map<String, dynamic>?)?['playlist_name']
          ?.toString(),
      source: TrackSource.audius,
      streamUrl: (directStreamUrl != null && directStreamUrl.isNotEmpty)
          ? directStreamUrl
          : fallbackStreamUrl,
      artworkUrl: artworkUrl,
      artworkMirrors: mirrors,
      duration: Duration(seconds: durationSec),
      releaseYear: releaseYear,
      genre: json['genre']?.toString(),
      mood: json['mood']?.toString(),
      bpm: (json['bpm'] as num?)?.toDouble(),
      musicalKey: json['musical_key']?.toString(),
      playCount: (json['play_count'] as num?)?.toInt() ?? 0,
      format: format,
      bitrateKbps: bitrate,
      bitDepth: bitDepth,
      sampleRateHz: sampleRate,
      isLossless: hasLosslessOriginal,
      losslessDownloadUrl: losslessDownloadUrl,
    );
  }

  List<CutietestPlaylist> _parsePlaylistList(
    dynamic raw, {
    bool forceAlbum = false,
  }) {
    final list = raw as List<dynamic>? ?? const [];
    final playlists = <CutietestPlaylist>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) continue;
      final id = item['id']?.toString();
      if (id == null || id.isEmpty) continue;
      final user = item['user'] as Map<String, dynamic>? ?? const {};
      final artworkMap = item['artwork'] as Map<String, dynamic>?;
      final isAlbum = forceAlbum || item['is_album'] == true;
      playlists.add(
        CutietestPlaylist(
          id: 'audius_pl_$id',
          name: item['playlist_name']?.toString().trim().isNotEmpty == true
              ? item['playlist_name'].toString().trim()
              : 'Untitled Playlist',
          source: TrackSource.audius,
          subtitle: isAlbum
              ? 'Album • ${user['name'] ?? 'Artist'}'
              : 'Playlist • ${user['name'] ?? 'Curator'}',
          description: item['description']?.toString(),
          artworkUrl: _extractArtwork(artworkMap),
          creatorName: user['name']?.toString() ?? user['handle']?.toString(),
          isAlbum: isAlbum,
          releaseYear: _extractYear(
            item['release_date']?.toString() ?? item['created_at']?.toString(),
          ),
          trackCount: (item['track_count'] as num?)?.toInt() ??
              (item['playlist_contents'] as List<dynamic>?)?.length,
        ),
      );
    }
    return playlists;
  }

  ArtistProfile _parseArtist(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final avatarMap = json['profile_picture'] as Map<String, dynamic>?;
    final coverMap = json['cover_photo'] as Map<String, dynamic>?;
    return ArtistProfile(
      id: 'audius_artist_$id',
      name: json['name']?.toString() ?? json['handle']?.toString() ?? 'Artist',
      source: TrackSource.audius,
      handle: json['handle']?.toString(),
      bio: json['bio']?.toString(),
      avatarUrl: _extractArtwork(avatarMap),
      coverUrl: coverMap?['2000x']?.toString() ?? coverMap?['640x']?.toString(),
      followerCount: (json['follower_count'] as num?)?.toInt() ?? 0,
      trackCount: (json['track_count'] as num?)?.toInt() ?? 0,
      albumCount: (json['album_count'] as num?)?.toInt() ?? 0,
      isVerified: json['is_verified'] == true,
    );
  }

  String? _extractArtwork(Map<String, dynamic>? artwork) {
    if (artwork == null) return null;
    return artwork['480x480']?.toString() ??
        artwork['1000x1000']?.toString() ??
        artwork['150x150']?.toString();
  }

  List<String> _extractMirrors(Map<String, dynamic>? artwork) {
    if (artwork == null) return const [];
    final raw = artwork['mirrors'] as List<dynamic>?;
    if (raw == null) return const [];
    return raw.map((e) => e.toString()).toList();
  }

  int? _extractYear(String? dateStr) {
    if (dateStr == null || dateStr.length < 4) return null;
    return int.tryParse(dateStr.substring(0, 4));
  }
}
