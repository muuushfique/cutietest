import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/playlist.dart';
import '../models/spotify_session.dart';
import '../models/subsonic_config.dart';
import '../models/track.dart';

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const _kLikedTracks = 'cutietest_liked_tracks_v1';
  static const _kUserPlaylists = 'cutietest_user_playlists_v1';
  static const _kPinnedIds = 'cutietest_pinned_ids_v1';
  static const _kBlockedTracks = 'cutietest_blocked_tracks_v1';
  static const _kDownloads = 'cutietest_downloads_v1';
  static const _kLocalTracks = 'cutietest_local_tracks_v1';
  static const _kRecentlyPlayed = 'cutietest_recently_played_v1';
  static const _kRecentSearches = 'cutietest_recent_searches_v1';
  static const _kSettings = 'cutietest_settings_v1';
  static const _kSubsonic = 'cutietest_subsonic_v1';
  static const _kSpotifySession = 'cutietest_spotify_session_v1';
  static const _kSpotifyPkceVerifier = 'cutietest_spotify_pkce_verifier_v1';
  static const _kSpotifyPkceState = 'cutietest_spotify_pkce_state_v1';

  List<Track> loadTracks(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((e) => Track.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveTracks(String key, List<Track> tracks) async {
    final encoded = jsonEncode(tracks.map((t) => t.toJson()).toList());
    await _prefs.setString(key, encoded);
  }

  List<Track> loadLikedTracks() => loadTracks(_kLikedTracks);
  Future<void> saveLikedTracks(List<Track> tracks) =>
      saveTracks(_kLikedTracks, tracks);

  List<Track> loadBlockedTracks() => loadTracks(_kBlockedTracks);
  Future<void> saveBlockedTracks(List<Track> tracks) =>
      saveTracks(_kBlockedTracks, tracks);

  List<Track> loadDownloadedTracks() => loadTracks(_kDownloads);
  Future<void> saveDownloadedTracks(List<Track> tracks) =>
      saveTracks(_kDownloads, tracks);

  List<Track> loadLocalTracks() => loadTracks(_kLocalTracks);
  Future<void> saveLocalTracks(List<Track> tracks) =>
      saveTracks(_kLocalTracks, tracks);

  List<Track> loadRecentlyPlayed() => loadTracks(_kRecentlyPlayed);
  Future<void> saveRecentlyPlayed(List<Track> tracks) =>
      saveTracks(_kRecentlyPlayed, tracks.take(60).toList());

  List<CutietestPlaylist> loadUserPlaylists() {
    final raw = _prefs.getString(_kUserPlaylists);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((e) => CutietestPlaylist.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveUserPlaylists(List<CutietestPlaylist> playlists) async {
    await _prefs.setString(
      _kUserPlaylists,
      jsonEncode(playlists.map((p) => p.toJson()).toList()),
    );
  }

  List<String> loadPinnedIds() => _prefs.getStringList(_kPinnedIds) ?? [];
  Future<void> savePinnedIds(List<String> ids) =>
      _prefs.setStringList(_kPinnedIds, ids);

  List<String> loadRecentSearches() =>
      _prefs.getStringList(_kRecentSearches) ?? [];
  Future<void> saveRecentSearches(List<String> queries) =>
      _prefs.setStringList(_kRecentSearches, queries.take(15).toList());

  AppSettings loadSettings() {
    final raw = _prefs.getString(_kSettings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  SubsonicConfig loadSubsonicConfig() {
    final raw = _prefs.getString(_kSubsonic);
    if (raw == null || raw.isEmpty) return const SubsonicConfig();
    try {
      return SubsonicConfig.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return const SubsonicConfig();
    }
  }

  Future<void> saveSubsonicConfig(SubsonicConfig config) async {
    await _prefs.setString(_kSubsonic, jsonEncode(config.toJson()));
  }

  SpotifySession loadSpotifySession() {
    final raw = _prefs.getString(_kSpotifySession);
    if (raw == null || raw.isEmpty) return const SpotifySession();
    try {
      return SpotifySession.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return const SpotifySession();
    }
  }

  Future<void> saveSpotifySession(SpotifySession session) async {
    await _prefs.setString(_kSpotifySession, jsonEncode(session.toJson()));
  }

  Future<void> savePendingSpotifyPkce({
    required String verifier,
    required String state,
  }) async {
    await _prefs.setString(_kSpotifyPkceVerifier, verifier);
    await _prefs.setString(_kSpotifyPkceState, state);
  }

  ({String? verifier, String? state}) loadPendingSpotifyPkce() {
    return (
      verifier: _prefs.getString(_kSpotifyPkceVerifier),
      state: _prefs.getString(_kSpotifyPkceState),
    );
  }

  Future<void> clearPendingSpotifyPkce() async {
    await _prefs.remove(_kSpotifyPkceVerifier);
    await _prefs.remove(_kSpotifyPkceState);
  }
}
