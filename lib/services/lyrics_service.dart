import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/lyric_line.dart';
import '../models/track.dart';

class LyricsService {
  LyricsService({http.Client? client}) : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 8);
  final http.Client _client;
  final Map<String, LyricsResult> _cache = {};

  Future<LyricsResult> fetchLyrics(Track track) async {
    final cached = _cache[track.id];
    if (cached != null) return cached;

    final cleanTitle = _cleanTitle(track.title);
    final cleanArtist = _cleanTitle(track.artist);

    try {
      final exactUri = Uri.https('lrclib.net', '/api/get', {
        'track_name': cleanTitle,
        'artist_name': cleanArtist,
        if (track.album != null && track.album!.isNotEmpty)
          'album_name': track.album!,
        if (track.duration.inSeconds > 0)
          'duration': '${track.duration.inSeconds}',
      });

      final exactRes = await _client.get(
        exactUri,
        headers: const {'User-Agent': 'Cutietest/1.0.0 (Hi-Res Music Player)'},
      ).timeout(_timeout);

      if (exactRes.statusCode == 200) {
        final decoded = jsonDecode(exactRes.body) as Map<String, dynamic>;
        final result = _parsePayload(track.id, decoded);
        _cache[track.id] = result;
        return result;
      }

      // Fallback fuzzy search on LRCLIB
      final searchUri = Uri.https('lrclib.net', '/api/search', {
        'q': '$cleanArtist $cleanTitle',
      });
      final searchRes = await _client.get(
        searchUri,
        headers: const {'User-Agent': 'Cutietest/1.0.0 (Hi-Res Music Player)'},
      ).timeout(_timeout);

      if (searchRes.statusCode == 200) {
        final list = jsonDecode(searchRes.body) as List<dynamic>;
        if (list.isNotEmpty) {
          final withSynced = list.whereType<Map<String, dynamic>>().firstWhere(
                (m) => (m['syncedLyrics']?.toString().trim().isNotEmpty ?? false),
                orElse: () => list.first as Map<String, dynamic>,
              );
          final result = _parsePayload(track.id, withSynced);
          _cache[track.id] = result;
          return result;
        }
      }
    } catch (_) {
      // Fall through cleanly to empty lyrics result
    }

    final empty = LyricsResult(trackId: track.id);
    _cache[track.id] = empty;
    return empty;
  }

  LyricsResult _parsePayload(String trackId, Map<String, dynamic> data) {
    final instrumental = data['instrumental'] == true;
    final syncedRaw = data['syncedLyrics']?.toString() ?? '';
    final plainRaw = data['plainLyrics']?.toString();
    final lines = parseLrc(syncedRaw);

    return LyricsResult(
      trackId: trackId,
      syncedLines: lines,
      plainLyrics: plainRaw,
      isInstrumental: instrumental && lines.isEmpty,
    );
  }

  static List<LyricLine> parseLrc(String lrc) {
    if (lrc.trim().isEmpty) return const [];
    final lines = <LyricLine>[];
    final tagRegex = RegExp(r'\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]');

    for (final rawLine in lrc.split('\n')) {
      final matches = tagRegex.allMatches(rawLine).toList();
      if (matches.isEmpty) continue;
      final text = rawLine.replaceAll(tagRegex, '').trim();
      for (final m in matches) {
        final min = int.tryParse(m.group(1) ?? '0') ?? 0;
        final sec = int.tryParse(m.group(2) ?? '0') ?? 0;
        final fracStr = (m.group(3) ?? '0').padRight(3, '0').substring(0, 3);
        final ms = int.tryParse(fracStr) ?? 0;
        final duration = Duration(minutes: min, seconds: sec, milliseconds: ms);
        if (text.isNotEmpty) {
          lines.add(LyricLine(timestamp: duration, text: text));
        }
      }
    }

    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return lines;
  }

  static String _cleanTitle(String raw) {
    return raw
        .replaceAll(RegExp(r'\(.*?(remix|edit|feat\.?|ft\.?|official|audio|video|vip).*?\)', caseSensitive: false), '')
        .replaceAll(RegExp(r'\[.*?\]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
