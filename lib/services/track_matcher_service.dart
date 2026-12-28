import '../models/subsonic_config.dart';
import '../models/track.dart';
import 'audius_service.dart';
import 'subsonic_service.dart';

/// Resolves playable audio streams for catalog metadata tracks (such as synced
/// Spotify tracks) across legal user-owned and open audio sources, verifying
/// title/artist similarity and duration proximity.
class TrackMatcherService {
  TrackMatcherService({
    required AudiusService audius,
    required SubsonicService subsonic,
  })  : _audius = audius,
        _subsonic = subsonic;

  final AudiusService _audius;
  final SubsonicService _subsonic;

  final Map<String, Track> _resolvedCache = {};

  Future<Track> resolvePlayableTrack(
    Track track, {
    required List<Track> offlineTracks,
    required SubsonicConfig subsonicConfig,
  }) async {
    // Direct playable streams (Audius, Archive FLAC, Navidrome, Local, Live Radio)
    if (track.source != TrackSource.spotify &&
        track.source != TrackSource.globalCatalog &&
        track.streamUrl.isNotEmpty) {
      return track;
    }

    final cached = _resolvedCache[track.id];
    if (cached != null) return cached;

    final normTitle = _normalize(track.title);
    final normArtist = _normalize(track.artist.split(',').first);

    // 1. Check user's local / offline downloaded hi-res library first
    for (final local in offlineTracks) {
      if (local.id == track.id ||
          (_normalize(local.title) == normTitle &&
              _normalize(local.artist).contains(normArtist))) {
        final matched = track.copyWith(
          localFilePath: local.localFilePath,
          streamUrl: local.streamUrl,
          format: local.format,
          bitrateKbps: local.bitrateKbps,
          bitDepth: local.bitDepth,
          sampleRateHz: local.sampleRateHz,
          isLossless: local.isLossless,
          resolvedFromSource: 'Local Hi-Res',
        );
        _resolvedCache[track.id] = matched;
        return matched;
      }
    }

    // 2. Check user's self-hosted Navidrome / OpenSubsonic lossless server
    if (subsonicConfig.isConfigured) {
      try {
        final res = await _subsonic.search(
          subsonicConfig,
          '${track.title} ${track.artist.split(',').first}',
        );
        final bestSub = _pickBestMatch(track, res.tracks);
        if (bestSub != null) {
          final matched = track.copyWith(
            streamUrl: bestSub.streamUrl,
            losslessDownloadUrl: bestSub.losslessDownloadUrl,
            format: bestSub.format,
            bitrateKbps: bestSub.bitrateKbps,
            bitDepth: bestSub.bitDepth,
            sampleRateHz: bestSub.sampleRateHz,
            isLossless: bestSub.isLossless,
            resolvedFromSource: 'Navidrome Lossless',
          );
          _resolvedCache[track.id] = matched;
          return matched;
        }
      } catch (_) {}
    }

    // 3. Resolve best legal open-catalog match on Audius (full-length stream / WAV)
    try {
      final primaryArtist = track.artist.split(',').first.trim();
      final candidates =
          await _audius.searchTracks('${track.title} $primaryArtist', limit: 10);
      final bestAudius = _pickBestMatch(track, candidates);
      if (bestAudius != null) {
        final matched = track.copyWith(
          streamUrl: bestAudius.streamUrl,
          losslessDownloadUrl: bestAudius.losslessDownloadUrl,
          format: bestAudius.format,
          bitrateKbps: bestAudius.bitrateKbps,
          bitDepth: bestAudius.bitDepth,
          sampleRateHz: bestAudius.sampleRateHz,
          isLossless: bestAudius.isLossless,
          resolvedFromSource:
              bestAudius.isLossless ? 'Audius Lossless' : 'Audius 320k',
        );
        _resolvedCache[track.id] = matched;
        return matched;
      }
    } catch (_) {}

    // 4. Graceful fallback to official preview URL when available
    if (track.previewUrl != null && track.previewUrl!.isNotEmpty) {
      final preview = track.copyWith(
        streamUrl: track.previewUrl!,
        format: 'PREVIEW',
        bitrateKbps: 256,
        resolvedFromSource: track.source == TrackSource.spotify
            ? 'Spotify Preview'
            : '30s Official Preview',
      );
      _resolvedCache[track.id] = preview;
      return preview;
    }

    throw Exception(
      'No open/local audio source matched "${track.title}". Connect Navidrome or import local FLAC files to play full studio masters.',
    );
  }

  Track? _pickBestMatch(Track target, List<Track> candidates) {
    if (candidates.isEmpty) return null;
    final targetTitle = _normalize(target.title);
    final targetArtist = _normalize(target.artist.split(',').first);
    final targetSec = target.duration.inSeconds;

    Track? best;
    double bestScore = 0;

    for (final c in candidates) {
      final cTitle = _normalize(c.title);
      final cArtist = _normalize(c.artist);
      double score = 0;

      if (cTitle == targetTitle) {
        score += 50;
      } else if (cTitle.contains(targetTitle) || targetTitle.contains(cTitle)) {
        score += 32;
      }

      if (cArtist.contains(targetArtist) || targetArtist.contains(cArtist)) {
        score += 30;
      } else if (cTitle.contains(targetArtist)) {
        score += 18;
      }

      // Duration proximity check (like Spotishit's track check!)
      if (targetSec > 0 && c.duration.inSeconds > 0) {
        final diff = (targetSec - c.duration.inSeconds).abs();
        if (diff <= 8) {
          score += 20;
        } else if (diff <= 25) {
          score += 10;
        } else if (diff > 90) {
          score -= 25;
        }
      }

      if (c.isLossless) score += 8;

      if (score > bestScore) {
        bestScore = score;
        best = c;
      }
    }

    return bestScore >= 38 ? best : null;
  }

  static String _normalize(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), '')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
