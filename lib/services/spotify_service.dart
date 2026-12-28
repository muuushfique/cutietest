import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/artist.dart';
import '../models/playlist.dart';
import '../models/spotify_session.dart';
import '../models/track.dart';

class SpotifyService {
  SpotifyService({http.Client? client}) : _client = client ?? http.Client();

  static const String _authHost = 'accounts.spotify.com';
  static const String _apiHost = 'api.spotify.com';
  static const Duration _timeout = Duration(seconds: 12);

  static const List<String> scopes = [
    'user-read-private',
    'user-read-email',
    'user-library-read',
    'user-library-modify',
    'playlist-read-private',
    'playlist-read-collaborative',
    'playlist-modify-public',
    'playlist-modify-private',
    'user-read-recently-played',
    'user-top-read',
    'user-follow-read',
  ];

  final http.Client _client;
  final Random _random = Random.secure();

  static const String defaultClientId =
      String.fromEnvironment('SPOTIFY_CLIENT_ID', defaultValue: '');

  static String get redirectUri {
    if (kIsWeb) {
      final base = Uri.base;
      // Spotify strictly blocks "localhost" and requires explicit IPv4 "127.0.0.1"
      final host = base.host == 'localhost' ? '127.0.0.1' : base.host;
      final port = base.hasPort ? ':${base.port}' : '';
      return '${base.scheme}://$host$port/';
    }
    return 'cutietest://callback';
  }

  String generateCodeVerifier() {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    return List<String>.generate(
      64,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }

  String generateState() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List<String>.generate(
      24,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }

  String buildCodeChallenge(String verifier) {
    final digest = sha256.convert(utf8.encode(verifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  Uri buildAuthorizeUri({
    required String clientId,
    required String codeVerifier,
    required String state,
  }) {
    final challenge = buildCodeChallenge(codeVerifier);
    return Uri.https(_authHost, '/authorize', {
      'client_id': clientId.trim(),
      'response_type': 'code',
      'redirect_uri': redirectUri,
      'code_challenge_method': 'S256',
      'code_challenge': challenge,
      'state': state,
      'scope': scopes.join(' '),
      'show_dialog': 'true',
    });
  }

  Future<SpotifySession> exchangeCodeForToken({
    required String clientId,
    required String code,
    required String codeVerifier,
  }) async {
    final res = await _client
        .post(
          Uri.https(_authHost, '/api/token'),
          headers: const {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'client_id': clientId.trim(),
            'grant_type': 'authorization_code',
            'code': code,
            'redirect_uri': redirectUri,
            'code_verifier': codeVerifier,
          },
        )
        .timeout(_timeout);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(_extractError(res.body, 'Spotify token exchange failed'));
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final accessToken = data['access_token']?.toString() ?? '';
    final refreshToken = data['refresh_token']?.toString();
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
    final expiresAt =
        DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000);

    final profile = await getCurrentUser(accessToken);
    return SpotifySession(
      clientId: clientId.trim(),
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAtEpochMs: expiresAt,
      profile: profile,
      twoWaySyncEnabled: true,
    );
  }

  Future<SpotifySession> refreshAccessToken(SpotifySession session) async {
    if (session.refreshToken == null ||
        session.refreshToken!.isEmpty ||
        session.clientId.isEmpty) {
      return session;
    }

    final res = await _client
        .post(
          Uri.https(_authHost, '/api/token'),
          headers: const {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'client_id': session.clientId,
            'grant_type': 'refresh_token',
            'refresh_token': session.refreshToken!,
          },
        )
        .timeout(_timeout);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(_extractError(res.body, 'Spotify session refresh failed'));
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final accessToken = data['access_token']?.toString() ?? session.accessToken;
    final refreshToken =
        data['refresh_token']?.toString() ?? session.refreshToken;
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
    final expiresAt =
        DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000);

    return session.copyWith(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAtEpochMs: expiresAt,
    );
  }

  Map<String, String> _authHeaders(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

  Future<Map<String, dynamic>> _get(
    String token,
    String path, [
    Map<String, String>? query,
  ]) async {
    final res = await _client
        .get(Uri.https(_apiHost, path, query), headers: _authHeaders(token))
        .timeout(_timeout);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(_extractError(res.body, 'Spotify API error (${res.statusCode})'));
    }
    if (res.body.isEmpty) return const {};
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<SpotifyUserProfile> getCurrentUser(String token) async {
    final data = await _get(token, '/v1/me');
    final images = data['images'] as List<dynamic>? ?? const [];
    final avatar = images.isNotEmpty && images.first is Map
        ? (images.first as Map)['url']?.toString()
        : null;
    final followers =
        ((data['followers'] as Map<String, dynamic>?)?['total'] as num?)
                ?.toInt() ??
            0;
    return SpotifyUserProfile(
      id: data['id']?.toString() ?? '',
      displayName: data['display_name']?.toString() ??
          data['id']?.toString() ??
          'Spotify User',
      email: data['email']?.toString(),
      avatarUrl: avatar,
      product: data['product']?.toString(),
      followers: followers,
    );
  }

  Future<List<CutietestPlaylist>> getUserPlaylists(
    String token, {
    int limit = 50,
  }) async {
    final data = await _get(token, '/v1/me/playlists', {'limit': '$limit'});
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(_parsePlaylist)
        .toList();
  }

  Future<CutietestPlaylist> getPlaylistById(String token, String playlistId) async {
    final cleanId = _extractSpotifyId(playlistId);
    final data = await _get(token, '/v1/playlists/$cleanId');
    final playlist = _parsePlaylist(data);
    final tracksObj = data['tracks'] as Map<String, dynamic>?;
    final items = tracksObj?['items'] as List<dynamic>? ?? const [];
    final tracks = _parsePlaylistTrackItems(items);
    return playlist.copyWith(tracks: tracks, trackCount: tracks.length);
  }

  Future<List<Track>> getPlaylistTracks(
    String token,
    String playlistId, {
    int limit = 100,
  }) async {
    final cleanId = _extractSpotifyId(playlistId);
    final data = await _get(
      token,
      '/v1/playlists/$cleanId/tracks',
      {'limit': '$limit'},
    );
    final items = data['items'] as List<dynamic>? ?? const [];
    return _parsePlaylistTrackItems(items);
  }

  Future<List<Track>> getLikedTracks(String token, {int limit = 50}) async {
    final data = await _get(token, '/v1/me/tracks', {'limit': '$limit'});
    final items = data['items'] as List<dynamic>? ?? const [];
    return _parsePlaylistTrackItems(items);
  }

  Future<List<Track>> getRecentlyPlayed(String token, {int limit = 30}) async {
    final data = await _get(
      token,
      '/v1/me/player/recently-played',
      {'limit': '$limit'},
    );
    final items = data['items'] as List<dynamic>? ?? const [];
    final seen = <String>{};
    final tracks = <Track>[];
    for (final item in items) {
      if (item is! Map<String, dynamic>) continue;
      final trackJson = item['track'] as Map<String, dynamic>?;
      if (trackJson == null) continue;
      final parsed = _parseTrack(trackJson);
      if (parsed != null && seen.add(parsed.id)) {
        tracks.add(parsed);
      }
    }
    return tracks;
  }

  Future<List<Track>> getTopTracks(String token, {int limit = 25}) async {
    final data = await _get(
      token,
      '/v1/me/top/tracks',
      {'limit': '$limit', 'time_range': 'short_term'},
    );
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(_parseTrack)
        .whereType<Track>()
        .toList();
  }

  Future<List<ArtistProfile>> getTopArtists(
    String token, {
    int limit = 15,
  }) async {
    final data = await _get(
      token,
      '/v1/me/top/artists',
      {'limit': '$limit', 'time_range': 'short_term'},
    );
    final items = data['items'] as List<dynamic>? ?? const [];
    return items.whereType<Map<String, dynamic>>().map(_parseArtist).toList();
  }

  Future<({
    List<Track> tracks,
    List<CutietestPlaylist> playlists,
    List<ArtistProfile> artists,
  })> search(String token, String query, {int limit = 20}) async {
    final data = await _get(token, '/v1/search', {
      'q': query.trim(),
      'type': 'track,artist,album,playlist',
      'limit': '$limit',
    });

    final trackItems =
        ((data['tracks'] as Map<String, dynamic>?)?['items'] as List?) ??
            const [];
    final artistItems =
        ((data['artists'] as Map<String, dynamic>?)?['items'] as List?) ??
            const [];
    final albumItems =
        ((data['albums'] as Map<String, dynamic>?)?['items'] as List?) ??
            const [];
    final playlistItems =
        ((data['playlists'] as Map<String, dynamic>?)?['items'] as List?) ??
            const [];

    final tracks = trackItems
        .whereType<Map<String, dynamic>>()
        .map(_parseTrack)
        .whereType<Track>()
        .toList();
    final artists = artistItems
        .whereType<Map<String, dynamic>>()
        .map(_parseArtist)
        .toList();
    final albums = albumItems
        .whereType<Map<String, dynamic>>()
        .map(_parseAlbum)
        .toList();
    final playlists = playlistItems
        .whereType<Map<String, dynamic>>()
        .map(_parsePlaylist)
        .toList();

    return (
      tracks: tracks,
      playlists: [...albums, ...playlists],
      artists: artists,
    );
  }

  Future<List<Track>> getAlbumTracks(
    String token,
    String albumId, {
    String? albumArtworkUrl,
    String? albumName,
  }) async {
    final cleanId = _extractSpotifyId(albumId);
    final albumData = await _get(token, '/v1/albums/$cleanId');
    final images = albumData['images'] as List<dynamic>? ?? const [];
    final art = albumArtworkUrl ??
        (images.isNotEmpty && images.first is Map
            ? (images.first as Map)['url']?.toString()
            : null);
    final name = albumName ?? albumData['name']?.toString();
    final releaseDate = albumData['release_date']?.toString();
    final items =
        ((albumData['tracks'] as Map<String, dynamic>?)?['items'] as List?) ??
            const [];

    return items
        .whereType<Map<String, dynamic>>()
        .map(
          (t) => _parseTrack({
            ...t,
            'album': {
              'name': name,
              'release_date': releaseDate,
              'images': art != null ? [{'url': art}] : [],
            },
          }),
        )
        .whereType<Track>()
        .toList();
  }

  Future<ArtistDiscography> getArtistDiscography(
    String token,
    String artistId,
  ) async {
    final cleanId = _extractSpotifyId(artistId);
    final results = await Future.wait<Map<String, dynamic>>([
      _get(token, '/v1/artists/$cleanId'),
      _get(token, '/v1/artists/$cleanId/top-tracks'),
      _get(token, '/v1/artists/$cleanId/albums', {
        'include_groups': 'album,single',
        'limit': '30',
      }),
    ]);

    final profile = _parseArtist(results[0]);
    final topRaw = results[1]['tracks'] as List<dynamic>? ?? const [];
    final popularTracks = topRaw
        .whereType<Map<String, dynamic>>()
        .map(_parseTrack)
        .whereType<Track>()
        .toList();

    final albumRaw = results[2]['items'] as List<dynamic>? ?? const [];
    final albums = albumRaw
        .whereType<Map<String, dynamic>>()
        .where((a) => a['album_group'] == 'album' || a['album_type'] == 'album')
        .map(_parseAlbum)
        .toList();

    final chronological = List<Track>.from(popularTracks)
      ..sort((a, b) => (b.releaseYear ?? 0).compareTo(a.releaseYear ?? 0));

    return ArtistDiscography(
      profile: profile,
      popularTracks: popularTracks,
      albums: albums,
      singlesAndEps: popularTracks,
      allChronological: chronological,
    );
  }

  // ---- TWO-WAY WRITE SYNC TO SPOTIFY ----

  Future<CutietestPlaylist> createPlaylist({
    required String token,
    required String userId,
    required String name,
    String? description,
    bool isPublic = false,
  }) async {
    final res = await _client
        .post(
          Uri.https(_apiHost, '/v1/users/$userId/playlists'),
          headers: _authHeaders(token),
          body: jsonEncode({
            'name': name.trim().isEmpty ? 'Cutietest Mix' : name.trim(),
            'description': description ?? 'Created & synced with Cutietest',
            'public': isPublic,
          }),
        )
        .timeout(_timeout);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
        _extractError(res.body, 'Failed to create Spotify playlist'),
      );
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return _parsePlaylist(decoded).copyWith(
      isUserCreated: true,
      isSpotifySynced: true,
    );
  }

  Future<void> addTracksToPlaylist({
    required String token,
    required String spotifyPlaylistId,
    required List<String> spotifyUris,
  }) async {
    final validUris =
        spotifyUris.where((u) => u.startsWith('spotify:track:')).toList();
    if (validUris.isEmpty) return;

    final cleanId = _extractSpotifyId(spotifyPlaylistId);
    final res = await _client
        .post(
          Uri.https(_apiHost, '/v1/playlists/$cleanId/tracks'),
          headers: _authHeaders(token),
          body: jsonEncode({'uris': validUris}),
        )
        .timeout(_timeout);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
        _extractError(res.body, 'Failed to add tracks to Spotify playlist'),
      );
    }
  }

  Future<void> removeTrackFromPlaylist({
    required String token,
    required String spotifyPlaylistId,
    required String spotifyUri,
  }) async {
    if (!spotifyUri.startsWith('spotify:track:')) return;
    final cleanId = _extractSpotifyId(spotifyPlaylistId);
    final req = http.Request(
      'DELETE',
      Uri.https(_apiHost, '/v1/playlists/$cleanId/tracks'),
    )
      ..headers.addAll(_authHeaders(token))
      ..body = jsonEncode({
        'tracks': [
          {'uri': spotifyUri},
        ],
      });
    final streamed = await _client.send(req).timeout(_timeout);
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      final body = await streamed.stream.bytesToString();
      throw Exception(
        _extractError(body, 'Failed to remove track from Spotify playlist'),
      );
    }
  }

  Future<void> saveTrackToLibrary(String token, String spotifyTrackId) async {
    final res = await _client
        .put(
          Uri.https(_apiHost, '/v1/me/tracks', {'ids': spotifyTrackId}),
          headers: _authHeaders(token),
        )
        .timeout(_timeout);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(_extractError(res.body, 'Failed to sync Like to Spotify'));
    }
  }

  Future<void> removeTrackFromLibrary(
    String token,
    String spotifyTrackId,
  ) async {
    final res = await _client
        .delete(
          Uri.https(_apiHost, '/v1/me/tracks', {'ids': spotifyTrackId}),
          headers: _authHeaders(token),
        )
        .timeout(_timeout);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
        _extractError(res.body, 'Failed to sync Unlike to Spotify'),
      );
    }
  }

  static String? extractPlaylistIdFromUrl(String input) {
    final trimmed = input.trim();
    final urlMatch =
        RegExp(r'open\.spotify\.com/playlist/([a-zA-Z0-9]+)').firstMatch(trimmed);
    if (urlMatch != null) return urlMatch.group(1);
    final uriMatch =
        RegExp(r'spotify:playlist:([a-zA-Z0-9]+)').firstMatch(trimmed);
    if (uriMatch != null) return uriMatch.group(1);
    if (RegExp(r'^[a-zA-Z0-9]{22}$').hasMatch(trimmed)) return trimmed;
    return null;
  }

  // ---- Parsers ----

  List<Track> _parsePlaylistTrackItems(List<dynamic> items) {
    final tracks = <Track>[];
    for (final item in items) {
      if (item is! Map<String, dynamic>) continue;
      final trackObj = item['track'];
      if (trackObj is! Map<String, dynamic>) continue;
      final parsed = _parseTrack(trackObj);
      if (parsed != null) tracks.add(parsed);
    }
    return tracks;
  }

  Track? _parseTrack(Map<String, dynamic> json) {
    final rawId = json['id']?.toString();
    if (rawId == null || rawId.isEmpty) return null;

    final artistsRaw = json['artists'] as List<dynamic>? ?? const [];
    final artistNames = artistsRaw
        .whereType<Map<String, dynamic>>()
        .map((a) => a['name']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    final primaryArtistId = artistsRaw.isNotEmpty && artistsRaw.first is Map
        ? (artistsRaw.first as Map)['id']?.toString()
        : null;

    final albumObj = json['album'] as Map<String, dynamic>? ?? const {};
    final images = albumObj['images'] as List<dynamic>? ?? const [];
    final artworkUrl = images.isNotEmpty && images.first is Map
        ? (images.first as Map)['url']?.toString()
        : null;

    final releaseDate = albumObj['release_date']?.toString();
    final year = releaseDate != null && releaseDate.length >= 4
        ? int.tryParse(releaseDate.substring(0, 4))
        : null;

    final extIds = json['external_ids'] as Map<String, dynamic>?;
    final previewUrl = json['preview_url']?.toString();

    return Track(
      id: 'spotify_$rawId',
      spotifyId: rawId,
      spotifyUri: json['uri']?.toString() ?? 'spotify:track:$rawId',
      title: json['name']?.toString() ?? 'Untitled',
      artist: artistNames.isNotEmpty ? artistNames.join(', ') : 'Unknown Artist',
      artistId:
          primaryArtistId != null ? 'spotify_artist_$primaryArtistId' : null,
      album: albumObj['name']?.toString(),
      source: TrackSource.spotify,
      streamUrl: previewUrl ?? '',
      previewUrl: previewUrl,
      artworkUrl: artworkUrl,
      duration: Duration(milliseconds: (json['duration_ms'] as num?)?.toInt() ?? 0),
      releaseYear: year,
      format: 'HI-RES',
      bitrateKbps: 320,
      isrc: extIds?['isrc']?.toString(),
    );
  }

  CutietestPlaylist _parsePlaylist(Map<String, dynamic> json) {
    final rawId = json['id']?.toString() ?? '';
    final images = json['images'] as List<dynamic>? ?? const [];
    final artworkUrl = images.isNotEmpty && images.first is Map
        ? (images.first as Map)['url']?.toString()
        : null;
    final owner = json['owner'] as Map<String, dynamic>? ?? const {};
    final tracksObj = json['tracks'] as Map<String, dynamic>?;
    return CutietestPlaylist(
      id: 'spotify_pl_$rawId',
      spotifyId: rawId,
      name: json['name']?.toString() ?? 'Spotify Playlist',
      source: TrackSource.spotify,
      subtitle: 'Playlist • ${owner['display_name'] ?? 'Spotify'}',
      description: _stripHtml(json['description']?.toString()),
      artworkUrl: artworkUrl,
      creatorName: owner['display_name']?.toString() ?? 'Spotify',
      isAlbum: false,
      isSpotifySynced: true,
      trackCount: (tracksObj?['total'] as num?)?.toInt(),
    );
  }

  CutietestPlaylist _parseAlbum(Map<String, dynamic> json) {
    final rawId = json['id']?.toString() ?? '';
    final images = json['images'] as List<dynamic>? ?? const [];
    final artworkUrl = images.isNotEmpty && images.first is Map
        ? (images.first as Map)['url']?.toString()
        : null;
    final artists = (json['artists'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((a) => a['name']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .join(', ');
    final releaseDate = json['release_date']?.toString();
    final year = releaseDate != null && releaseDate.length >= 4
        ? int.tryParse(releaseDate.substring(0, 4))
        : null;
    return CutietestPlaylist(
      id: 'spotify_alb_$rawId',
      spotifyId: rawId,
      name: json['name']?.toString() ?? 'Album',
      source: TrackSource.spotify,
      subtitle: 'Album • $artists',
      artworkUrl: artworkUrl,
      creatorName: artists.isNotEmpty ? artists : 'Artist',
      isAlbum: true,
      isSpotifySynced: true,
      releaseYear: year,
      trackCount: (json['total_tracks'] as num?)?.toInt(),
    );
  }

  ArtistProfile _parseArtist(Map<String, dynamic> json) {
    final rawId = json['id']?.toString() ?? '';
    final images = json['images'] as List<dynamic>? ?? const [];
    final avatar = images.isNotEmpty && images.first is Map
        ? (images.first as Map)['url']?.toString()
        : null;
    final followers =
        ((json['followers'] as Map<String, dynamic>?)?['total'] as num?)
                ?.toInt() ??
            0;
    return ArtistProfile(
      id: 'spotify_artist_$rawId',
      name: json['name']?.toString() ?? 'Artist',
      source: TrackSource.spotify,
      avatarUrl: avatar,
      followerCount: followers,
      isVerified: true,
    );
  }

  String _extractSpotifyId(String prefixed) {
    return prefixed
        .replaceFirst('spotify_pl_', '')
        .replaceFirst('spotify_alb_', '')
        .replaceFirst('spotify_artist_', '')
        .replaceFirst('spotify_', '');
  }

  String? _stripHtml(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    return raw.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  String _extractError(String body, String fallback) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final err = decoded['error'];
        if (err is Map<String, dynamic> && err['message'] != null) {
          return err['message'].toString();
        }
        if (decoded['error_description'] != null) {
          return decoded['error_description'].toString();
        }
      }
    } catch (_) {}
    return fallback;
  }
}
