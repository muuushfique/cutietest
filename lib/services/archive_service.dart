import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/playlist.dart';
import '../models/track.dart';

class ArchiveService {
  ArchiveService({http.Client? client}) : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 8);
  final http.Client _client;

  Future<List<CutietestPlaylist>> getFeaturedLosslessAlbums({int limit = 10}) async {
    return searchLosslessAlbums('netlabels OR etree', limit: limit);
  }

  Future<List<CutietestPlaylist>> searchLosslessAlbums(
    String query, {
    int limit = 12,
  }) async {
    final cleaned = query.trim();
    final lucene = cleaned.isEmpty
        ? 'mediatype:audio AND format:Flac'
        : 'mediatype:audio AND format:Flac AND ($cleaned)';

    final uri = Uri.https('archive.org', '/advancedsearch.php', {
      'q': lucene,
      'fl[]': 'identifier,title,creator,year,downloads',
      'sort[]': 'downloads desc',
      'rows': '$limit',
      'page': '1',
      'output': 'json',
    });

    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Internet Archive returned ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final docs =
        ((decoded['response'] as Map<String, dynamic>?)?['docs'] as List?) ??
            const [];

    final albums = <CutietestPlaylist>[];
    for (final item in docs) {
      if (item is! Map<String, dynamic>) continue;
      final identifier = item['identifier']?.toString();
      if (identifier == null || identifier.isEmpty) continue;

      final creatorRaw = item['creator'];
      final creator = creatorRaw is List
          ? creatorRaw.map((e) => e.toString()).join(', ')
          : (creatorRaw?.toString() ?? 'Internet Archive');

      final yearRaw = item['year']?.toString();
      final year = yearRaw != null && yearRaw.length >= 4
          ? int.tryParse(yearRaw.substring(0, 4))
          : null;

      albums.add(
        CutietestPlaylist(
          id: 'archive_$identifier',
          name: item['title']?.toString().trim().isNotEmpty == true
              ? item['title'].toString().trim()
              : identifier,
          source: TrackSource.internetArchive,
          subtitle: 'Lossless FLAC • $creator',
          artworkUrl: 'https://archive.org/services/img/$identifier',
          creatorName: creator,
          isAlbum: true,
          releaseYear: year,
        ),
      );
    }
    return albums;
  }

  Future<List<Track>> getAlbumLosslessTracks(String archivePlaylistId) async {
    final identifier = archivePlaylistId.replaceFirst('archive_', '');
    final uri = Uri.https('archive.org', '/metadata/$identifier');
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Failed to load Archive.org album metadata');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final metadata = decoded['metadata'] as Map<String, dynamic>? ?? const {};
    final files = decoded['files'] as List<dynamic>? ?? const [];

    final albumTitle = metadata['title']?.toString() ?? identifier;
    final creatorRaw = metadata['creator'];
    final albumArtist = creatorRaw is List
        ? creatorRaw.map((e) => e.toString()).join(', ')
        : (creatorRaw?.toString() ?? 'Internet Archive');
    final yearStr = metadata['year']?.toString() ?? metadata['date']?.toString();
    final releaseYear = yearStr != null && yearStr.length >= 4
        ? int.tryParse(yearStr.substring(0, 4))
        : null;
    final artworkUrl = 'https://archive.org/services/img/$identifier';

    final flacFiles = <Map<String, dynamic>>[];
    final fallbackMp3Files = <Map<String, dynamic>>[];

    for (final raw in files) {
      if (raw is! Map<String, dynamic>) continue;
      final name = raw['name']?.toString() ?? '';
      final fmt = (raw['format']?.toString() ?? '').toLowerCase();
      final lowerName = name.toLowerCase();
      if (lowerName.endsWith('.flac') || fmt.contains('flac')) {
        flacFiles.add(raw);
      } else if (lowerName.endsWith('.mp3') || fmt.contains('mp3')) {
        fallbackMp3Files.add(raw);
      }
    }

    final chosen = flacFiles.isNotEmpty ? flacFiles : fallbackMp3Files;
    chosen.sort((a, b) {
      final aTrack = int.tryParse(a['track']?.toString().split('/').first ?? '') ?? 999;
      final bTrack = int.tryParse(b['track']?.toString().split('/').first ?? '') ?? 999;
      if (aTrack != bTrack) return aTrack.compareTo(bTrack);
      return (a['name']?.toString() ?? '').compareTo(b['name']?.toString() ?? '');
    });

    final tracks = <Track>[];
    for (var i = 0; i < chosen.length; i++) {
      final file = chosen[i];
      final filename = file['name']?.toString() ?? '';
      if (filename.isEmpty) continue;
      final encodedPath = filename.split('/').map(Uri.encodeComponent).join('/');
      final url = 'https://archive.org/download/$identifier/$encodedPath';
      final isFlac = filename.toLowerCase().endsWith('.flac') ||
          (file['format']?.toString().toLowerCase().contains('flac') ?? false);
      final is24Bit = (file['format']?.toString().contains('24') ?? false) ||
          filename.toLowerCase().contains('24bit');

      final rawTitle = file['title']?.toString().trim();
      final cleanTitle = (rawTitle != null && rawTitle.isNotEmpty)
          ? rawTitle
          : filename
              .split('/')
              .last
              .replaceAll(RegExp(r'\.(flac|mp3|wav)$', caseSensitive: false), '')
              .replaceAll('_', ' ');

      final lengthSec = _parseDurationSeconds(file['length']?.toString());
      final sizeBytes = int.tryParse(file['size']?.toString() ?? '');

      tracks.add(
        Track(
          id: 'archive_${identifier}_$i',
          title: cleanTitle,
          artist: file['artist']?.toString() ?? albumArtist,
          album: albumTitle,
          source: TrackSource.internetArchive,
          streamUrl: url,
          losslessDownloadUrl: url,
          artworkUrl: artworkUrl,
          duration: Duration(seconds: lengthSec),
          releaseYear: releaseYear,
          format: isFlac ? 'FLAC' : 'MP3',
          bitrateKbps: isFlac ? (is24Bit ? 2304 : 1024) : 320,
          bitDepth: isFlac ? (is24Bit ? 24 : 16) : null,
          sampleRateHz: isFlac ? (is24Bit ? 96000 : 44100) : null,
          isLossless: isFlac,
          fileSizeBytes: sizeBytes,
        ),
      );
    }

    return tracks;
  }

  int _parseDurationSeconds(String? raw) {
    if (raw == null || raw.isEmpty) return 0;
    if (raw.contains(':')) {
      final parts = raw.split(':').map((p) => int.tryParse(p) ?? 0).toList();
      if (parts.length == 2) return parts[0] * 60 + parts[1];
      if (parts.length == 3) return parts[0] * 3600 + parts[1] * 60 + parts[2];
    }
    return double.tryParse(raw)?.round() ?? 0;
  }
}
