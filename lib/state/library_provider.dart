import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../models/playlist.dart';
import '../models/subsonic_config.dart';
import '../models/track.dart';
import '../services/download_service.dart';
import '../services/storage_service.dart';
import '../services/track_matcher_service.dart';
import 'settings_provider.dart';
import 'spotify_provider.dart';

enum LibrarySortMode {
  dateAdded('Recently Added'),
  releaseYearNewest('Release Year (Newest)'),
  releaseYearOldest('Release Year (Oldest)'),
  titleAsc('Title (A–Z)'),
  artistAsc('Artist (A–Z)'),
  qualityHighest('Hi-Res / Quality First'),
  durationDesc('Longest First');

  const LibrarySortMode(this.label);
  final String label;
}

class LibraryProvider extends ChangeNotifier {
  LibraryProvider({
    required StorageService storage,
    required DownloadService downloads,
    required VoidCallback onStorageChanged,
    SpotifyProvider? spotify,
    TrackMatcherService? matcher,
    SettingsProvider? settings,
  })  : _storage = storage,
        _downloads = downloads,
        _onStorageChanged = onStorageChanged,
        _spotify = spotify,
        _matcher = matcher,
        _settings = settings {
    _likedTracks = _storage.loadLikedTracks();
    _userPlaylists = _storage.loadUserPlaylists();
    _pinnedIds = _storage.loadPinnedIds();
    _blockedTracks = _storage.loadBlockedTracks();
    _downloadedTracks = _storage.loadDownloadedTracks();
    _localTracks = _storage.loadLocalTracks();
    _recentlyPlayed = _storage.loadRecentlyPlayed();
  }

  final StorageService _storage;
  final DownloadService _downloads;
  final VoidCallback _onStorageChanged;
  final SpotifyProvider? _spotify;
  final TrackMatcherService? _matcher;
  final SettingsProvider? _settings;

  List<Track> _likedTracks = [];
  List<CutietestPlaylist> _userPlaylists = [];
  List<String> _pinnedIds = [];
  List<Track> _blockedTracks = [];
  List<Track> _downloadedTracks = [];
  List<Track> _localTracks = [];
  List<Track> _recentlyPlayed = [];

  final Map<String, double> _downloadProgress = {};
  final Map<String, String> _downloadErrors = {};

  List<Track> get likedTracks {
    final map = <String, Track>{};
    for (final t in _likedTracks) {
      map[t.id] = t;
    }
    if (_spotify != null && _spotify.isConnected) {
      for (final t in _spotify.likedTracks) {
        map.putIfAbsent(t.id, () => t);
      }
    }
    return List.unmodifiable(map.values);
  }

  List<CutietestPlaylist> get userPlaylists => List.unmodifiable(_userPlaylists);

  List<CutietestPlaylist> get allPlaylists {
    final map = <String, CutietestPlaylist>{};
    if (_spotify != null && _spotify.isConnected) {
      for (final p in _spotify.playlists) {
        map[p.id] = p;
      }
    }
    for (final p in _userPlaylists) {
      map.putIfAbsent(p.id, () => p);
    }
    return List.unmodifiable(map.values);
  }
  List<String> get pinnedIds => List.unmodifiable(_pinnedIds);
  List<Track> get blockedTracks => List.unmodifiable(_blockedTracks);
  List<Track> get downloadedTracks => List.unmodifiable(_downloadedTracks);
  List<Track> get localTracks => List.unmodifiable(_localTracks);
  List<Track> get recentlyPlayed => List.unmodifiable(_recentlyPlayed);

  Set<String> get blockedTrackIds => _blockedTracks.map((t) => t.id).toSet();

  bool isLiked(String trackId) =>
      _likedTracks.any((t) => t.id == trackId) ||
      (_spotify?.likedTracks.any((t) => t.id == trackId) ?? false);
  bool isBlocked(String trackId) => _blockedTracks.any((t) => t.id == trackId);
  bool isPinned(String id) => _pinnedIds.contains(id);
  bool isDownloaded(String trackId) =>
      _downloadedTracks.any((t) => t.id == trackId);
  bool isDownloading(String trackId) => _downloadProgress.containsKey(trackId);
  double? downloadProgressFor(String trackId) => _downloadProgress[trackId];
  String? downloadErrorFor(String trackId) => _downloadErrors[trackId];

  String? offlinePathFor(String trackId) {
    for (final t in _downloadedTracks) {
      if (t.id == trackId) return t.localFilePath;
    }
    for (final t in _localTracks) {
      if (t.id == trackId) return t.localFilePath;
    }
    return null;
  }

  List<Track> get allOfflineTracks {
    final map = <String, Track>{};
    for (final t in _downloadedTracks) {
      map[t.id] = t;
    }
    for (final t in _localTracks) {
      map[t.id] = t;
    }
    return map.values.toList();
  }

  List<Track> filterUnblocked(List<Track> tracks) {
    final blocked = blockedTrackIds;
    if (blocked.isEmpty) return tracks;
    return tracks.where((t) => !blocked.contains(t.id)).toList();
  }

  Future<bool> toggleLike(Track track) async {
    final currentlyLiked = isLiked(track.id);
    bool liked;
    if (currentlyLiked) {
      _likedTracks.removeWhere((t) => t.id == track.id);
      liked = false;
    } else {
      _likedTracks.insert(
        0,
        track.copyWith(addedAtEpochMs: DateTime.now().millisecondsSinceEpoch),
      );
      liked = true;
    }
    notifyListeners();
    await _storage.saveLikedTracks(_likedTracks);
    if (_spotify != null && _spotify.isConnected) {
      await _spotify.syncLikeState(track, liked: liked);
    }
    return liked;
  }

  Future<bool> togglePin(String itemId) async {
    bool pinned;
    if (_pinnedIds.contains(itemId)) {
      _pinnedIds.remove(itemId);
      pinned = false;
    } else {
      _pinnedIds.insert(0, itemId);
      pinned = true;
    }
    notifyListeners();
    await _storage.savePinnedIds(_pinnedIds);
    return pinned;
  }

  Future<void> blockTrack(Track track) async {
    if (_blockedTracks.any((t) => t.id == track.id)) return;
    _blockedTracks.insert(0, track);
    notifyListeners();
    await _storage.saveBlockedTracks(_blockedTracks);
  }

  Future<void> unblockTrack(String trackId) async {
    _blockedTracks.removeWhere((t) => t.id == trackId);
    notifyListeners();
    await _storage.saveBlockedTracks(_blockedTracks);
  }

  Future<void> recordRecentlyPlayed(Track track) async {
    _recentlyPlayed.removeWhere((t) => t.id == track.id);
    _recentlyPlayed.insert(
      0,
      track.copyWith(addedAtEpochMs: DateTime.now().millisecondsSinceEpoch),
    );
    if (_recentlyPlayed.length > 60) {
      _recentlyPlayed = _recentlyPlayed.sublist(0, 60);
    }
    notifyListeners();
    await _storage.saveRecentlyPlayed(_recentlyPlayed);
  }

  Future<CutietestPlaylist> createPlaylist(
    String name, {
    String? description,
    List<Track> initialTracks = const [],
    bool syncToSpotify = true,
  }) async {
    // Two-way Spotify sync: create playlist directly on the user's Spotify account when connected!
    if (syncToSpotify &&
        _spotify != null &&
        _spotify.isConnected &&
        _spotify.session.twoWaySyncEnabled) {
      try {
        final synced = await _spotify.createSyncedPlaylist(
          name,
          description: description,
          initialTracks: initialTracks,
        );
        if (synced != null) {
          notifyListeners();
          return synced;
        }
      } catch (_) {
        // Fall back to local Cutietest playlist if Spotify write fails
      }
    }

    final playlist = CutietestPlaylist(
      id: 'user_pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'Untitled Mix' : name.trim(),
      source: TrackSource.local,
      subtitle: 'Playlist • You',
      description: description,
      creatorName: 'You',
      isUserCreated: true,
      tracks: List<Track>.from(initialTracks),
      trackCount: initialTracks.length,
      createdAtEpochMs: DateTime.now().millisecondsSinceEpoch,
    );
    _userPlaylists.insert(0, playlist);
    notifyListeners();
    await _storage.saveUserPlaylists(_userPlaylists);
    return playlist;
  }

  Future<void> renamePlaylist(String playlistId, String newName) async {
    final idx = _userPlaylists.indexWhere((p) => p.id == playlistId);
    if (idx < 0 || newName.trim().isEmpty) return;
    _userPlaylists[idx] = _userPlaylists[idx].copyWith(name: newName.trim());
    notifyListeners();
    await _storage.saveUserPlaylists(_userPlaylists);
  }

  Future<void> deletePlaylist(String playlistId) async {
    _userPlaylists.removeWhere((p) => p.id == playlistId);
    _pinnedIds.remove(playlistId);
    notifyListeners();
    await _storage.saveUserPlaylists(_userPlaylists);
    await _storage.savePinnedIds(_pinnedIds);
  }

  Future<bool> addTrackToPlaylist(String playlistId, Track track) async {
    // Check if this is a synced Spotify playlist first
    if (_spotify != null && _spotify.isConnected) {
      final sp = _spotify.playlists.where((p) => p.id == playlistId).firstOrNull;
      if (sp != null && sp.spotifyId != null) {
        if (track.spotifyUri != null) {
          final ok = await _spotify.addTrackToSyncedPlaylist(sp, track);
          if (ok) {
            notifyListeners();
            return true;
          }
        }
      }
    }

    final idx = _userPlaylists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return false;
    final pl = _userPlaylists[idx];
    if (pl.tracks.any((t) => t.id == track.id)) return false;
    final updated = [
      ...pl.tracks,
      track.copyWith(addedAtEpochMs: DateTime.now().millisecondsSinceEpoch),
    ];
    _userPlaylists[idx] = pl.copyWith(
      tracks: updated,
      trackCount: updated.length,
    );
    notifyListeners();
    await _storage.saveUserPlaylists(_userPlaylists);
    return true;
  }

  Future<void> removeTrackFromPlaylist(String playlistId, String trackId) async {
    final idx = _userPlaylists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return;
    final pl = _userPlaylists[idx];
    final updated = pl.tracks.where((t) => t.id != trackId).toList();
    _userPlaylists[idx] = pl.copyWith(
      tracks: updated,
      trackCount: updated.length,
    );
    notifyListeners();
    await _storage.saveUserPlaylists(_userPlaylists);
  }

  Future<void> downloadTrack(
    Track track, {
    required bool preferLossless,
  }) async {
    if (isDownloaded(track.id) || isDownloading(track.id)) return;
    _downloadErrors.remove(track.id);
    _downloadProgress[track.id] = 0.02;
    notifyListeners();

    try {
      var target = track;
      if (target.source == TrackSource.spotify && _matcher != null) {
        target = await _matcher.resolvePlayableTrack(
          track,
          offlineTracks: allOfflineTracks,
          subsonicConfig: _settings?.subsonicConfig ?? const SubsonicConfig(),
        );
      }
      final saved = await _downloads.downloadTrack(
        target,
        preferLossless: preferLossless,
        onProgress: (p) {
          _downloadProgress[track.id] = p;
          notifyListeners();
        },
      );
      _downloadProgress.remove(track.id);
      _downloadedTracks.removeWhere((t) => t.id == track.id);
      _downloadedTracks.insert(0, saved);
      notifyListeners();
      await _storage.saveDownloadedTracks(_downloadedTracks);
      _onStorageChanged();
    } catch (e) {
      _downloadProgress.remove(track.id);
      _downloadErrors[track.id] = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<int> downloadTracksBatch(
    List<Track> tracks, {
    required bool preferLossless,
  }) async {
    int downloaded = 0;
    for (final track in tracks) {
      if (isDownloaded(track.id) || track.isLocalOnly) continue;
      try {
        await downloadTrack(track, preferLossless: preferLossless);
        downloaded++;
      } catch (_) {}
    }
    return downloaded;
  }

  void cancelDownload(String trackId) {
    _downloads.cancelDownload(trackId);
    _downloadProgress.remove(trackId);
    notifyListeners();
  }

  Future<void> removeDownload(String trackId) async {
    final idx = _downloadedTracks.indexWhere((t) => t.id == trackId);
    if (idx < 0) return;
    final removed = _downloadedTracks.removeAt(idx);
    await _downloads.deleteDownloadedFile(removed.localFilePath);
    notifyListeners();
    await _storage.saveDownloadedTracks(_downloadedTracks);
    _onStorageChanged();
  }

  Future<int> importLocalAudioFiles() async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Local device hi-res file import is available on the Android APK & iOS IPA builds.',
      );
    }

    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'flac',
        'wav',
        'alac',
        'm4a',
        'mp3',
        'ogg',
        'opus',
        'aac',
        'aiff',
      ],
    );

    if (files.isEmpty) return 0;

    int imported = 0;
    for (final file in files) {
      final path = file.path;
      if (path == null || path.isEmpty) continue;
      final id = 'local_${path.hashCode.abs()}';
      if (_localTracks.any((t) => t.id == id)) continue;

      final ext = (file.extension ?? 'flac').toUpperCase();
      final isLossless =
          ['FLAC', 'WAV', 'ALAC', 'AIFF'].contains(ext);
      final baseName = file.name.replaceAll(
        RegExp(r'\.[^.]+$'),
        '',
      );

      String artist = 'Local Library';
      String title = baseName;
      if (baseName.contains(' - ')) {
        final parts = baseName.split(' - ');
        artist = parts.first.trim();
        title = parts.sublist(1).join(' - ').trim();
      }

      int sizeBytes = 0;
      try {
        sizeBytes = await File(path).length();
      } catch (_) {}

      _localTracks.insert(
        0,
        Track(
          id: id,
          title: title.isEmpty ? baseName : title,
          artist: artist.isEmpty ? 'Local Library' : artist,
          album: 'On This Device',
          source: TrackSource.local,
          streamUrl: path,
          localFilePath: path,
          format: ext,
          bitrateKbps: isLossless ? 1411 : 320,
          bitDepth: isLossless ? 24 : null,
          sampleRateHz: isLossless ? 48000 : null,
          isLossless: isLossless,
          fileSizeBytes: sizeBytes,
          addedAtEpochMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      imported++;
    }

    if (imported > 0) {
      notifyListeners();
      await _storage.saveLocalTracks(_localTracks);
    }
    return imported;
  }

  Future<void> removeLocalTrack(String trackId) async {
    _localTracks.removeWhere((t) => t.id == trackId);
    notifyListeners();
    await _storage.saveLocalTracks(_localTracks);
  }

  static List<Track> sortTracks(List<Track> input, LibrarySortMode mode) {
    final list = List<Track>.from(input);
    switch (mode) {
      case LibrarySortMode.dateAdded:
        list.sort(
          (a, b) => (b.addedAtEpochMs ?? 0).compareTo(a.addedAtEpochMs ?? 0),
        );
      case LibrarySortMode.releaseYearNewest:
        list.sort((a, b) {
          final cmp = (b.releaseYear ?? 0).compareTo(a.releaseYear ?? 0);
          return cmp != 0 ? cmp : a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
      case LibrarySortMode.releaseYearOldest:
        list.sort((a, b) {
          final aYear = a.releaseYear ?? 9999;
          final bYear = b.releaseYear ?? 9999;
          final cmp = aYear.compareTo(bYear);
          return cmp != 0 ? cmp : a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
      case LibrarySortMode.titleAsc:
        list.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case LibrarySortMode.artistAsc:
        list.sort(
          (a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()),
        );
      case LibrarySortMode.qualityHighest:
        list.sort((a, b) {
          final losslessCmp = (b.isLossless ? 1 : 0).compareTo(a.isLossless ? 1 : 0);
          if (losslessCmp != 0) return losslessCmp;
          return b.bitrateKbps.compareTo(a.bitrateKbps);
        });
      case LibrarySortMode.durationDesc:
        list.sort((a, b) => b.duration.compareTo(a.duration));
    }
    return list;
  }
}
