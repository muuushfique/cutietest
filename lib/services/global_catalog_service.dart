import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/playlist.dart';
import '../models/track.dart';

/// Official public catalog search (Apple iTunes Search API — zero auth, global +
/// rich Bangla/South Asian catalog) and open-source live music radio streams
/// (Radio Browser API — ad-free live Bangla & global stations).
class GlobalCatalogService {
  GlobalCatalogService({http.Client? client})
      : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 10);
  final http.Client _client;

  Future<List<Track>> searchSongs(
    String query, {
    int limit = 25,
    String country = 'US',
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': q,
      'media': 'music',
      'entity': 'song',
      'limit': '$limit',
      'country': country,
    });

    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) return const [];

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final results = decoded['results'] as List<dynamic>? ?? const [];

    final tracks = <Track>[];
    for (final raw in results) {
      if (raw is! Map<String, dynamic>) continue;
      final trackId = raw['trackId']?.toString();
      final title = raw['trackName']?.toString();
      if (trackId == null || title == null || title.isEmpty) continue;

      final art100 = raw['artworkUrl100']?.toString();
      final hiResArt = art100?.replaceAll('100x100bb', '600x600bb');
      final previewUrl = raw['previewUrl']?.toString();
      final releaseDate = raw['releaseDate']?.toString();
      final year = releaseDate != null && releaseDate.length >= 4
          ? int.tryParse(releaseDate.substring(0, 4))
          : null;

      tracks.add(
        Track(
          id: 'catalog_$trackId',
          title: title,
          artist: raw['artistName']?.toString() ?? 'Unknown Artist',
          album: raw['collectionName']?.toString(),
          source: TrackSource.globalCatalog,
          streamUrl: previewUrl ?? '',
          previewUrl: previewUrl,
          artworkUrl: hiResArt ?? art100,
          duration: Duration(
            milliseconds: (raw['trackTimeMillis'] as num?)?.toInt() ?? 0,
          ),
          releaseYear: year,
          genre: raw['primaryGenreName']?.toString(),
          format: 'M4A',
          bitrateKbps: 256,
        ),
      );
    }
    return tracks;
  }

  Future<List<CutietestPlaylist>> searchAlbums(
    String query, {
    int limit = 10,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': q,
      'media': 'music',
      'entity': 'album',
      'limit': '$limit',
    });

    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) return const [];

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final results = decoded['results'] as List<dynamic>? ?? const [];

    final albums = <CutietestPlaylist>[];
    for (final raw in results) {
      if (raw is! Map<String, dynamic>) continue;
      final colId = raw['collectionId']?.toString();
      final name = raw['collectionName']?.toString();
      if (colId == null || name == null) continue;

      final art100 = raw['artworkUrl100']?.toString();
      final hiResArt = art100?.replaceAll('100x100bb', '600x600bb');
      final artist = raw['artistName']?.toString() ?? 'Artist';
      final releaseDate = raw['releaseDate']?.toString();
      final year = releaseDate != null && releaseDate.length >= 4
          ? int.tryParse(releaseDate.substring(0, 4))
          : null;

      albums.add(
        CutietestPlaylist(
          id: 'catalog_alb_$colId',
          name: name,
          source: TrackSource.globalCatalog,
          subtitle: 'Album • $artist',
          artworkUrl: hiResArt ?? art100,
          creatorName: artist,
          isAlbum: true,
          releaseYear: year,
          trackCount: (raw['trackCount'] as num?)?.toInt(),
        ),
      );
    }
    return albums;
  }

  Future<List<Track>> getAlbumTracks(String catalogAlbumId) async {
    final colId = catalogAlbumId.replaceFirst('catalog_alb_', '');
    final uri = Uri.https('itunes.apple.com', '/lookup', {
      'id': colId,
      'entity': 'song',
    });

    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) return const [];

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final results = decoded['results'] as List<dynamic>? ?? const [];
    final tracks = <Track>[];

    for (final raw in results) {
      if (raw is! Map<String, dynamic>) continue;
      if (raw['wrapperType'] != 'track') continue;
      final trackId = raw['trackId']?.toString();
      final title = raw['trackName']?.toString();
      if (trackId == null || title == null) continue;
      final art100 = raw['artworkUrl100']?.toString();
      final hiResArt = art100?.replaceAll('100x100bb', '600x600bb');
      final previewUrl = raw['previewUrl']?.toString();
      final releaseDate = raw['releaseDate']?.toString();
      final year = releaseDate != null && releaseDate.length >= 4
          ? int.tryParse(releaseDate.substring(0, 4))
          : null;

      tracks.add(
        Track(
          id: 'catalog_$trackId',
          title: title,
          artist: raw['artistName']?.toString() ?? 'Unknown Artist',
          album: raw['collectionName']?.toString(),
          source: TrackSource.globalCatalog,
          streamUrl: previewUrl ?? '',
          previewUrl: previewUrl,
          artworkUrl: hiResArt ?? art100,
          duration: Duration(
            milliseconds: (raw['trackTimeMillis'] as num?)?.toInt() ?? 0,
          ),
          releaseYear: year,
          genre: raw['primaryGenreName']?.toString(),
          format: 'M4A',
          bitrateKbps: 256,
        ),
      );
    }
    return tracks;
  }

  /// Open-source live Bangla & South Asian music radio stations via Radio Browser.
  Future<List<Track>> getBanglaLiveRadio({int limit = 10}) async {
    final uri = Uri.https(
      'de1.api.radio-browser.info',
      '/json/stations/bycountry/Bangladesh',
      {
        'limit': '$limit',
        'hidebroken': 'true',
        'order': 'votes',
        'reverse': 'true',
      },
    );

    final res = await _client
        .get(uri, headers: const {'User-Agent': 'Cutietest/2.1.0'})
        .timeout(_timeout);
    if (res.statusCode != 200) return const [];

    final list = jsonDecode(res.body) as List<dynamic>;
    final stations = <Track>[];
    for (final raw in list) {
      if (raw is! Map<String, dynamic>) continue;
      final url = raw['url_resolved']?.toString() ?? raw['url']?.toString() ?? '';
      if (url.isEmpty || !url.startsWith('https://')) continue;
      final name = raw['name']?.toString().trim() ?? '';
      if (name.isEmpty) continue;
      final uuid = raw['stationuuid']?.toString() ?? name.hashCode.toString();
      final favicon = raw['favicon']?.toString();
      final bitrate = (raw['bitrate'] as num?)?.toInt() ?? 128;
      final codec = (raw['codec']?.toString() ?? 'MP3').toUpperCase();

      stations.add(
        Track(
          id: 'radio_$uuid',
          title: name,
          artist: 'Live Bangla Radio',
          album: 'Bangladesh Live FM',
          source: TrackSource.liveRadio,
          streamUrl: url,
          artworkUrl:
              (favicon != null && favicon.startsWith('https://')) ? favicon : null,
          format: 'LIVE $codec',
          bitrateKbps: bitrate > 0 ? bitrate : 128,
        ),
      );
    }
    return stations;
  }
}
