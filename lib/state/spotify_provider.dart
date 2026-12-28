import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/artist.dart';
import '../models/playlist.dart';
import '../models/spotify_session.dart';
import '../models/track.dart';
import '../services/spotify_service.dart';
import '../services/storage_service.dart';

class SpotifyProvider extends ChangeNotifier {
  SpotifyProvider({
    required SpotifyService spotify,
    required StorageService storage,
  })  : _spotify = spotify,
        _storage = storage {
    final loaded = _storage.loadSpotifySession();
    _session = loaded.clientId.isEmpty && SpotifyService.defaultClientId.isNotEmpty
        ? loaded.copyWith(clientId: SpotifyService.defaultClientId)
        : loaded;
    _initDeepLinkListener();
    if (_session.isConnected) {
      syncAllData();
    }
  }

  final SpotifyService _spotify;
  final StorageService _storage;
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;

  late SpotifySession _session;
  bool _authenticating = false;
  bool _syncing = false;
  String? _statusMessage;
  String? _errorMessage;

  List<CutietestPlaylist> _playlists = [];
  List<Track> _likedTracks = [];
  List<Track> _recentlyPlayed = [];
  List<Track> _topTracks = [];
  List<ArtistProfile> _topArtists = [];

  SpotifySession get session => _session;
  bool get isConnected => _session.isConnected;
  SpotifyUserProfile? get profile => _session.profile;
  bool get authenticating => _authenticating;
  bool get syncing => _syncing;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;

  List<CutietestPlaylist> get playlists => List.unmodifiable(_playlists);
  List<Track> get likedTracks => List.unmodifiable(_likedTracks);
  List<Track> get recentlyPlayed => List.unmodifiable(_recentlyPlayed);
  List<Track> get topTracks => List.unmodifiable(_topTracks);
  List<ArtistProfile> get topArtists => List.unmodifiable(_topArtists);

  String get redirectUri => SpotifyService.redirectUri;

  void _initDeepLinkListener() {
    if (kIsWeb) {
      // Handle OAuth callback directly when Spotify redirects back to localhost / web origin
      final uri = Uri.base;
      if (uri.queryParameters.containsKey('code') ||
          uri.queryParameters.containsKey('error')) {
        unawaited(handleAuthCallbackUri(uri));
      }
      return;
    }

    try {
      _appLinks.getInitialLink().then((uri) {
        if (uri != null && uri.scheme == 'cutietest') {
          handleAuthCallbackUri(uri);
        }
      });
      _linkSub = _appLinks.uriLinkStream.listen((uri) {
        if (uri.scheme == 'cutietest') {
          handleAuthCallbackUri(uri);
        }
      });
    } catch (_) {}
  }

  Future<void> setTwoWaySyncEnabled(bool enabled) async {
    _session = _session.copyWith(twoWaySyncEnabled: enabled);
    notifyListeners();
    await _storage.saveSpotifySession(_session);
  }

  Future<void> startSpotifySignIn(String clientId) async {
    final trimmed = clientId.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Enter your Spotify Developer Client ID first.';
      notifyListeners();
      return;
    }

    _errorMessage = null;
    _statusMessage = 'Opening Spotify Sign-In...';
    _authenticating = true;
    _session = _session.copyWith(clientId: trimmed);
    await _storage.saveSpotifySession(_session);

    final verifier = _spotify.generateCodeVerifier();
    final state = _spotify.generateState();
    await _storage.savePendingSpotifyPkce(verifier: verifier, state: state);
    notifyListeners();

    final authUri = _spotify.buildAuthorizeUri(
      clientId: trimmed,
      codeVerifier: verifier,
      state: state,
    );

    final launched = await launchUrl(
      authUri,
      mode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      webOnlyWindowName: '_self',
    );
    if (!launched) {
      _authenticating = false;
      _errorMessage = 'Could not open browser for Spotify sign-in.';
      notifyListeners();
    }
  }

  Future<bool> handleAuthCallbackUri(Uri uri) async {
    final err = uri.queryParameters['error'];
    if (err != null && err.isNotEmpty) {
      _authenticating = false;
      _errorMessage = 'Spotify sign-in cancelled ($err).';
      notifyListeners();
      return false;
    }

    final code = uri.queryParameters['code'];
    if (code == null || code.isEmpty) return false;

    final pending = _storage.loadPendingSpotifyPkce();
    if (pending.verifier == null || pending.verifier!.isEmpty) {
      _authenticating = false;
      _errorMessage = 'PKCE session expired — please tap Sign in with Spotify again.';
      notifyListeners();
      return false;
    }

    _authenticating = true;
    _errorMessage = null;
    _statusMessage = 'Completing Spotify sign-in...';
    notifyListeners();

    try {
      final session = await _spotify.exchangeCodeForToken(
        clientId: _session.clientId,
        code: code,
        codeVerifier: pending.verifier!,
      );
      _session = session;
      await _storage.saveSpotifySession(_session);
      await _storage.clearPendingSpotifyPkce();
      _authenticating = false;
      _statusMessage = 'Signed in as ${session.profile?.displayName}';
      notifyListeners();
      await syncAllData();
      return true;
    } catch (e) {
      _authenticating = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Fallback sign-in via pasting either a callback URL (`cutietest://callback?code=...`)
  /// or an OAuth access token directly.
  Future<bool> completeManualCallbackOrToken(String rawInput) async {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return false;

    final parsedUri = Uri.tryParse(trimmed);
    if (parsedUri != null && parsedUri.queryParameters.containsKey('code')) {
      return handleAuthCallbackUri(parsedUri);
    }

    // Direct access token fallback
    _authenticating = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final profile = await _spotify.getCurrentUser(trimmed);
      _session = _session.copyWith(
        accessToken: trimmed,
        expiresAtEpochMs:
            DateTime.now().millisecondsSinceEpoch + 3600 * 1000,
        profile: profile,
      );
      await _storage.saveSpotifySession(_session);
      _authenticating = false;
      _statusMessage = 'Connected as ${profile.displayName}';
      notifyListeners();
      await syncAllData();
      return true;
    } catch (e) {
      _authenticating = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<String?> _validAccessToken() async {
    if (!_session.isConnected) return null;
    if (_session.isExpired && _session.refreshToken != null) {
      try {
        _session = await _spotify.refreshAccessToken(_session);
        await _storage.saveSpotifySession(_session);
      } catch (_) {}
    }
    return _session.accessToken;
  }

  Future<void> syncAllData() async {
    final token = await _validAccessToken();
    if (token == null) return;

    _syncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _spotify.getUserPlaylists(token, limit: 50),
        _spotify.getLikedTracks(token, limit: 50).catchError((_) => <Track>[]),
        _spotify
            .getRecentlyPlayed(token, limit: 30)
            .catchError((_) => <Track>[]),
        _spotify.getTopTracks(token, limit: 25).catchError((_) => <Track>[]),
        _spotify
            .getTopArtists(token, limit: 15)
            .catchError((_) => <ArtistProfile>[]),
      ]);

      _playlists = results[0] as List<CutietestPlaylist>;
      _likedTracks = results[1] as List<Track>;
      _recentlyPlayed = results[2] as List<Track>;
      _topTracks = results[3] as List<Track>;
      _topArtists = results[4] as List<ArtistProfile>;
      _statusMessage =
          'Synced ${_playlists.length} Spotify playlists & ${_likedTracks.length} Liked Songs';
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    }

    _syncing = false;
    notifyListeners();
  }

  Future<List<Track>> getPlaylistTracks(CutietestPlaylist playlist) async {
    final token = await _validAccessToken();
    if (token == null) return const [];
    if (playlist.isAlbum) {
      return _spotify.getAlbumTracks(
        token,
        playlist.spotifyId ?? playlist.id,
        albumArtworkUrl: playlist.artworkUrl,
        albumName: playlist.name,
      );
    }
    return _spotify.getPlaylistTracks(token, playlist.spotifyId ?? playlist.id);
  }

  Future<({
    List<Track> tracks,
    List<CutietestPlaylist> playlists,
    List<ArtistProfile> artists,
  })> searchSpotify(String query) async {
    final token = await _validAccessToken();
    if (token == null || query.trim().isEmpty) {
      return (
        tracks: const <Track>[],
        playlists: const <CutietestPlaylist>[],
        artists: const <ArtistProfile>[],
      );
    }
    return _spotify.search(token, query);
  }

  Future<ArtistDiscography?> getArtistDiscography(String artistId) async {
    final token = await _validAccessToken();
    if (token == null) return null;
    return _spotify.getArtistDiscography(token, artistId);
  }

  // ---- TWO-WAY WRITE SYNC METHODS ----

  Future<CutietestPlaylist?> createSyncedPlaylist(
    String name, {
    String? description,
    List<Track> initialTracks = const [],
  }) async {
    if (!isConnected || !_session.twoWaySyncEnabled) return null;
    final token = await _validAccessToken();
    final userId = _session.profile?.id;
    if (token == null || userId == null || userId.isEmpty) return null;

    final created = await _spotify.createPlaylist(
      token: token,
      userId: userId,
      name: name,
      description: description,
    );

    final uris = initialTracks
        .map((t) => t.spotifyUri)
        .whereType<String>()
        .toList();
    if (uris.isNotEmpty && created.spotifyId != null) {
      await _spotify.addTracksToPlaylist(
        token: token,
        spotifyPlaylistId: created.spotifyId!,
        spotifyUris: uris,
      );
    }

    final enriched = created.copyWith(
      tracks: initialTracks,
      trackCount: initialTracks.length,
    );
    _playlists = [enriched, ..._playlists];
    notifyListeners();
    return enriched;
  }

  Future<bool> addTrackToSyncedPlaylist(
    CutietestPlaylist playlist,
    Track track,
  ) async {
    if (!isConnected ||
        !_session.twoWaySyncEnabled ||
        playlist.spotifyId == null ||
        track.spotifyUri == null) {
      return false;
    }
    final token = await _validAccessToken();
    if (token == null) return false;
    await _spotify.addTracksToPlaylist(
      token: token,
      spotifyPlaylistId: playlist.spotifyId!,
      spotifyUris: [track.spotifyUri!],
    );
    await syncAllData();
    return true;
  }

  Future<bool> removeTrackFromSyncedPlaylist(
    CutietestPlaylist playlist,
    Track track,
  ) async {
    if (!isConnected ||
        !_session.twoWaySyncEnabled ||
        playlist.spotifyId == null ||
        track.spotifyUri == null) {
      return false;
    }
    final token = await _validAccessToken();
    if (token == null) return false;
    await _spotify.removeTrackFromPlaylist(
      token: token,
      spotifyPlaylistId: playlist.spotifyId!,
      spotifyUri: track.spotifyUri!,
    );
    await syncAllData();
    return true;
  }

  Future<void> syncLikeState(Track track, {required bool liked}) async {
    if (!isConnected ||
        !_session.twoWaySyncEnabled ||
        track.spotifyId == null ||
        track.spotifyId!.isEmpty) {
      return;
    }
    final token = await _validAccessToken();
    if (token == null) return;
    try {
      if (liked) {
        await _spotify.saveTrackToLibrary(token, track.spotifyId!);
        if (!_likedTracks.any((t) => t.id == track.id)) {
          _likedTracks = [track, ..._likedTracks];
        }
      } else {
        await _spotify.removeTrackFromLibrary(token, track.spotifyId!);
        _likedTracks = _likedTracks.where((t) => t.id != track.id).toList();
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<CutietestPlaylist?> importPlaylistByUrl(String url) async {
    final id = SpotifyService.extractPlaylistIdFromUrl(url);
    if (id == null) {
      throw Exception('Invalid Spotify playlist link or ID.');
    }
    final token = await _validAccessToken();
    if (token == null) {
      throw Exception('Sign in to Spotify first to load playlists.');
    }
    final pl = await _spotify.getPlaylistById(token, id);
    _playlists = [pl, ..._playlists.where((p) => p.id != pl.id)];
    notifyListeners();
    return pl;
  }

  Future<void> signOut() async {
    _session = _session.copyWith(clearAuth: true);
    _playlists = [];
    _likedTracks = [];
    _recentlyPlayed = [];
    _topTracks = [];
    _topArtists = [];
    _statusMessage = null;
    _errorMessage = null;
    await _storage.saveSpotifySession(_session);
    notifyListeners();
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }
}
