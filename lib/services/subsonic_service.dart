import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../models/playlist.dart';
import '../models/subsonic_config.dart';
import '../models/track.dart';

class SubsonicService {
  SubsonicService({http.Client? client}) : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 10);
  final http.Client _client;
  final Random _random = Random.secure();

  Map<String, String> _authParams(SubsonicConfig config) {
    final saltBytes = List<int>.generate(8, (_) => _random.nextInt(256));
    final salt = saltBytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final token = md5.convert(utf8.encode('${config.password}$salt')).toString();
    return {
      'u': config.username.trim(),
      't': token,
      's': salt,
      'v': '1.16.1',
      'c': 'Cutietest',
      'f': 'json',
    };
  }

  Uri _endpoint(
    SubsonicConfig config,
    String action, [
    Map<String, String>? extra,
  ]) {
    final base = config.normalizedUrl;
    return Uri.parse('$base/rest/$action.view').replace(
      queryParameters: {
        ..._authParams(config),
        ...?extra,
      },
    );
  }

  Future<Map<String, dynamic>> _call(
    SubsonicConfig config,
    String action, [
    Map<String, String>? extra,
  ]) async {
    final response = await _client
        .get(_endpoint(config, action, extra))
        .timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Subsonic server error (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final root = decoded['subsonic-response'] as Map<String, dynamic>?;
    if (root == null) {
      throw Exception('Invalid OpenSubsonic / Navidrome response');
    }
    if (root['status'] != 'ok') {
      final err = root['error'] as Map<String, dynamic>?;
      throw Exception(err?['message']?.toString() ?? 'Authentication failed');
    }
    return root;
  }

  Future<String> ping(SubsonicConfig config) async {
    final root = await _call(config, 'ping');
    final type = root['type']?.toString() ?? 'OpenSubsonic';
    final serverVersion = root['serverVersion']?.toString() ?? root['version']?.toString() ?? '';
    return '$type $serverVersion'.trim();
  }

  Future<List<CutietestPlaylist>> getAlbums(
    SubsonicConfig config, {
    String type = 'newest',
    int size = 20,
  }) async {
    if (!config.isConfigured) return const [];
    final root = await _call(config, 'getAlbumList2', {
      'type': type,
      'size': '$size',
    });
    final list =
        ((root['albumList2'] as Map<String, dynamic>?)?['album'] as List?) ??
            const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((a) => _parseAlbum(config, a))
        .toList();
  }

  Future<List<Track>> getAlbumTracks(
    SubsonicConfig config,
    String albumPlaylistId,
  ) async {
    if (!config.isConfigured) return const [];
    final rawId = albumPlaylistId.replaceFirst('subsonic_alb_', '');
    final root = await _call(config, 'getAlbum', {'id': rawId});
    final album = root['album'] as Map<String, dynamic>? ?? const {};
    final songs = album['song'] as List<dynamic>? ?? const [];
    return songs
        .whereType<Map<String, dynamic>>()
        .map((s) => _parseSong(config, s))
        .toList();
  }

  Future<({List<Track> tracks, List<CutietestPlaylist> albums})> search(
    SubsonicConfig config,
    String query,
  ) async {
    if (!config.isConfigured || query.trim().isEmpty) {
      return (tracks: const <Track>[], albums: const <CutietestPlaylist>[]);
    }
    final root = await _call(config, 'search3', {
      'query': query.trim(),
      'songCount': '25',
      'albumCount': '12',
      'artistCount': '0',
    });
    final result = root['searchResult3'] as Map<String, dynamic>? ?? const {};
    final songs = (result['song'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((s) => _parseSong(config, s))
        .toList();
    final albums = (result['album'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((a) => _parseAlbum(config, a))
        .toList();
    return (tracks: songs, albums: albums);
  }

  CutietestPlaylist _parseAlbum(SubsonicConfig config, Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final coverArt = json['coverArt']?.toString();
    return CutietestPlaylist(
      id: 'subsonic_alb_$id',
      name: json['name']?.toString() ?? json['title']?.toString() ?? 'Album',
      source: TrackSource.subsonic,
      subtitle: 'Navidrome • ${json['artist'] ?? 'Unknown Artist'}',
      artworkUrl: coverArt != null
          ? _endpoint(config, 'getCoverArt', {'id': coverArt, 'size': '600'})
              .toString()
          : null,
      creatorName: json['artist']?.toString(),
      isAlbum: true,
      releaseYear: (json['year'] as num?)?.toInt(),
      trackCount: (json['songCount'] as num?)?.toInt(),
    );
  }

  Track _parseSong(SubsonicConfig config, Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final suffix = (json['suffix']?.toString() ?? 'flac').toUpperCase();
    final isLossless =
        ['FLAC', 'WAV', 'ALAC', 'AIFF', 'DSF', 'WV'].contains(suffix);
    final coverArt = json['coverArt']?.toString();
    final streamUrl = _endpoint(config, 'stream', {
      'id': id,
      'format': 'raw',
    }).toString();
    final downloadUrl = _endpoint(config, 'download', {'id': id}).toString();

    return Track(
      id: 'subsonic_$id',
      title: json['title']?.toString() ?? 'Untitled',
      artist: json['artist']?.toString() ?? 'Unknown Artist',
      artistId: json['artistId'] != null ? 'subsonic_art_${json['artistId']}' : null,
      album: json['album']?.toString(),
      source: TrackSource.subsonic,
      streamUrl: streamUrl,
      losslessDownloadUrl: downloadUrl,
      artworkUrl: coverArt != null
          ? _endpoint(config, 'getCoverArt', {'id': coverArt, 'size': '600'})
              .toString()
          : null,
      duration: Duration(seconds: (json['duration'] as num?)?.toInt() ?? 0),
      releaseYear: (json['year'] as num?)?.toInt(),
      genre: json['genre']?.toString(),
      bpm: (json['bpm'] as num?)?.toDouble(),
      format: suffix,
      bitrateKbps: (json['bitRate'] as num?)?.toInt() ?? (isLossless ? 1024 : 320),
      bitDepth: (json['bitDepth'] as num?)?.toInt() ?? (isLossless ? 16 : null),
      sampleRateHz:
          (json['samplingRate'] as num?)?.toInt() ?? (isLossless ? 44100 : null),
      isLossless: isLossless,
      fileSizeBytes: (json['size'] as num?)?.toInt(),
    );
  }
}
