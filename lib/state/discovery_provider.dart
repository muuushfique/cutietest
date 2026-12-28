import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/artist.dart';
import '../models/playlist.dart';
import '../models/track.dart';
import '../services/archive_service.dart';
import '../services/audius_service.dart';
import '../services/global_catalog_service.dart';
import '../services/storage_service.dart';
import '../services/subsonic_service.dart';
import 'library_provider.dart';
import 'settings_provider.dart';
import 'spotify_provider.dart';

enum SearchSourceFilter {
  all('All'),
  spotify('Spotify'),
  global('Global & Bangla'),
  audius('Audius'),
  archive('Archive FLAC'),
  subsonic('Navidrome'),
  offline('Offline');

  const SearchSourceFilter(this.label);
  final String label;
}

class DiscoveryProvider extends ChangeNotifier {
  DiscoveryProvider({
    required AudiusService audius,
    required ArchiveService archive,
    required SubsonicService subsonic,
    required GlobalCatalogService globalCatalog,
    required StorageService storage,
    required LibraryProvider library,
    required SettingsProvider settings,
    required SpotifyProvider spotify,
  })  : _audius = audius,
        _archive = archive,
        _subsonic = subsonic,
        _globalCatalog = globalCatalog,
        _storage = storage,
        _library = library,
        _settings = settings,
        _spotify = spotify {
    _recentSearches = _storage.loadRecentSearches();
    loadHomeFeed();
  }

  final AudiusService _audius;
  final ArchiveService _archive;
  final SubsonicService _subsonic;
  final GlobalCatalogService _globalCatalog;
  final StorageService _storage;
  final LibraryProvider _library;
  final SettingsProvider _settings;
  final SpotifyProvider _spotify;

  static const List<String> homeGenres = [
    'All',
    'Electronic',
    'Hip-Hop/Rap',
    'Pop',
    'R&B/Soul',
    'Rock',
    'Ambient',
    'House',
    'Jazz',
  ];

  String _selectedGenre = 'All';
  bool _loadingHome = false;
  String? _homeError;

  List<Track> _trendingTracks = [];
  List<Track> _undergroundTracks = [];
  List<CutietestPlaylist> _trendingPlaylists = [];

  bool _loadingArchive = false;
  String? _archiveError;
  List<CutietestPlaylist> _archiveAlbums = [];

  bool _loadingSubsonic = false;
  List<CutietestPlaylist> _subsonicAlbums = [];
  List<Track> _banglaRadioStations = [];

  // Search state
  String _searchQuery = '';
  SearchSourceFilter _searchFilter = SearchSourceFilter.all;
  bool _searching = false;
  String? _searchError;
  List<Track> _searchTracks = [];
  List<CutietestPlaylist> _searchPlaylists = [];
  List<ArtistProfile> _searchArtists = [];
  List<String> _recentSearches = [];

  String get selectedGenre => _selectedGenre;
  bool get loadingHome => _loadingHome;
  String? get homeError => _homeError;
  List<Track> get trendingTracks => _library.filterUnblocked(_trendingTracks);
  List<Track> get undergroundTracks =>
      _library.filterUnblocked(_undergroundTracks);
  List<CutietestPlaylist> get trendingPlaylists =>
      List.unmodifiable(_trendingPlaylists);

  bool get loadingArchive => _loadingArchive;
  String? get archiveError => _archiveError;
  List<CutietestPlaylist> get archiveAlbums => List.unmodifiable(_archiveAlbums);

  bool get loadingSubsonic => _loadingSubsonic;
  List<CutietestPlaylist> get subsonicAlbums => List.unmodifiable(_subsonicAlbums);
  List<Track> get banglaRadioStations => List.unmodifiable(_banglaRadioStations);

  String get searchQuery => _searchQuery;
  SearchSourceFilter get searchFilter => _searchFilter;
  bool get searching => _searching;
  String? get searchError => _searchError;
  List<Track> get searchTracks => _library.filterUnblocked(_searchTracks);
  List<CutietestPlaylist> get searchPlaylists =>
      List.unmodifiable(_searchPlaylists);
  List<ArtistProfile> get searchArtists => List.unmodifiable(_searchArtists);
  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  Future<void> loadHomeFeed() async {
    _loadingHome = true;
    _homeError = null;
    notifyListeners();

    final tasks = <Future<void>>[
      _loadAudiusHome(),
      _loadBanglaRadio(),
      if (_settings.settings.enableInternetArchive) loadArchiveFeatured(),
      if (_settings.subsonicConfig.isConfigured) refreshSubsonicAlbums(),
    ];

    await Future.wait(tasks);
    _loadingHome = false;
    notifyListeners();
  }

  Future<void> _loadBanglaRadio() async {
    try {
      _banglaRadioStations = await _globalCatalog.getBanglaLiveRadio(limit: 8);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _loadAudiusHome() async {
    try {
      final results = await Future.wait<dynamic>([
        _audius.getTrendingTracks(
          genre: _selectedGenre == 'All' ? null : _selectedGenre,
          limit: 24,
        ),
        _audius.getUndergroundTrending(limit: 16),
        _audius.getTrendingPlaylists(limit: 12),
      ]);
      _trendingTracks = results[0] as List<Track>;
      _undergroundTracks = results[1] as List<Track>;
      _trendingPlaylists = results[2] as List<CutietestPlaylist>;
      _homeError = null;
    } catch (e) {
      _homeError = 'Could not reach Audius network. Check connection or switch to Offline Library.';
    }
    notifyListeners();
  }

  Future<void> selectGenre(String genre) async {
    if (_selectedGenre == genre) return;
    _selectedGenre = genre;
    _loadingHome = true;
    notifyListeners();
    try {
      _trendingTracks = await _audius.getTrendingTracks(
        genre: genre == 'All' ? null : genre,
        limit: 24,
      );
      _homeError = null;
    } catch (_) {
      _homeError = 'Unable to load $genre tracks right now.';
    }
    _loadingHome = false;
    notifyListeners();
  }

  Future<void> loadArchiveFeatured() async {
    _loadingArchive = true;
    _archiveError = null;
    notifyListeners();
    try {
      _archiveAlbums = await _archive.getFeaturedLosslessAlbums(limit: 10);
      _archiveError = null;
    } catch (_) {
      _archiveError =
          'Internet Archive FLAC vault timed out on this network. Tap retry anytime.';
    }
    _loadingArchive = false;
    notifyListeners();
  }

  Future<void> refreshSubsonicAlbums() async {
    if (!_settings.subsonicConfig.isConfigured) {
      _subsonicAlbums = [];
      notifyListeners();
      return;
    }
    _loadingSubsonic = true;
    notifyListeners();
    try {
      _subsonicAlbums =
          await _subsonic.getAlbums(_settings.subsonicConfig, type: 'newest', size: 16);
    } catch (_) {
      _subsonicAlbums = [];
    }
    _loadingSubsonic = false;
    notifyListeners();
  }

  Future<List<Track>> resolvePlaylistTracks(CutietestPlaylist playlist) async {
    if (playlist.tracks.isNotEmpty) {
      return _library.filterUnblocked(playlist.tracks);
    }
    switch (playlist.source) {
      case TrackSource.spotify:
        return _library.filterUnblocked(
          await _spotify.getPlaylistTracks(playlist),
        );
      case TrackSource.globalCatalog:
        return _library.filterUnblocked(
          await _globalCatalog.getAlbumTracks(playlist.id),
        );
      case TrackSource.liveRadio:
        return _library.filterUnblocked(playlist.tracks);
      case TrackSource.audius:
        return _library.filterUnblocked(
          await _audius.getPlaylistTracks(playlist.id),
        );
      case TrackSource.internetArchive:
        return _library.filterUnblocked(
          await _archive.getAlbumLosslessTracks(playlist.id),
        );
      case TrackSource.subsonic:
        return _library.filterUnblocked(
          await _subsonic.getAlbumTracks(_settings.subsonicConfig, playlist.id),
        );
      case TrackSource.local:
        return _library.filterUnblocked(playlist.tracks);
    }
  }

  Future<ArtistDiscography> loadArtistDiscography(String artistId) async {
    if (artistId.startsWith('spotify_artist_') && _spotify.isConnected) {
      final sp = await _spotify.getArtistDiscography(artistId);
      if (sp != null) {
        return ArtistDiscography(
          profile: sp.profile,
          popularTracks: _library.filterUnblocked(sp.popularTracks),
          albums: sp.albums,
          singlesAndEps: _library.filterUnblocked(sp.singlesAndEps),
          allChronological: _library.filterUnblocked(sp.allChronological),
        );
      }
    }
    final discography = await _audius.getArtistDiscography(artistId);
    return ArtistDiscography(
      profile: discography.profile,
      popularTracks: _library.filterUnblocked(discography.popularTracks),
      albums: discography.albums,
      singlesAndEps: _library.filterUnblocked(discography.singlesAndEps),
      allChronological: _library.filterUnblocked(discography.allChronological),
    );
  }

  void setSearchFilter(SearchSourceFilter filter) {
    if (_searchFilter == filter) return;
    _searchFilter = filter;
    notifyListeners();
    if (_searchQuery.trim().isNotEmpty) {
      performSearch(_searchQuery, recordHistory: false);
    }
  }

  Future<void> performSearch(String query, {bool recordHistory = true}) async {
    final q = query.trim();
    _searchQuery = q;
    if (q.isEmpty) {
      _searchTracks = [];
      _searchPlaylists = [];
      _searchArtists = [];
      _searchError = null;
      _searching = false;
      notifyListeners();
      return;
    }

    if (recordHistory) {
      _recentSearches.removeWhere((e) => e.toLowerCase() == q.toLowerCase());
      _recentSearches.insert(0, q);
      if (_recentSearches.length > 15) {
        _recentSearches = _recentSearches.sublist(0, 15);
      }
      unawaited(_storage.saveRecentSearches(_recentSearches));
    }

    _searching = true;
    _searchError = null;
    notifyListeners();

    final tracks = <Track>[];
    final playlists = <CutietestPlaylist>[];
    final artists = <ArtistProfile>[];
    final lower = q.toLowerCase();

    // Always search offline/local tracks immediately when included
    if (_searchFilter == SearchSourceFilter.all ||
        _searchFilter == SearchSourceFilter.offline) {
      for (final t in _library.allOfflineTracks) {
        if (t.title.toLowerCase().contains(lower) ||
            t.artist.toLowerCase().contains(lower) ||
            (t.album?.toLowerCase().contains(lower) ?? false)) {
          tracks.add(t);
        }
      }
    }

    void publishPartial({bool done = false}) {
      if (_searchQuery != q) return;
      final uniqueTracks = <String, Track>{};
      for (final t in tracks) {
        uniqueTracks.putIfAbsent(t.id, () => t);
      }
      _searchTracks = uniqueTracks.values.toList();
      _searchPlaylists = List<CutietestPlaylist>.from(playlists);
      _searchArtists = List<ArtistProfile>.from(artists);
      if (done || _searchTracks.isNotEmpty || _searchPlaylists.isNotEmpty) {
        _searching = false;
      }
      notifyListeners();
    }

    if (tracks.isNotEmpty) {
      publishPartial();
    }

    final remoteTasks = <Future<void>>[];

    if (!_settings.settings.offlineModeOnly &&
        _spotify.isConnected &&
        (_searchFilter == SearchSourceFilter.all ||
            _searchFilter == SearchSourceFilter.spotify)) {
      remoteTasks.add(() async {
        try {
          final sp = await _spotify.searchSpotify(q);
          tracks.insertAll(0, sp.tracks);
          playlists.insertAll(0, sp.playlists);
          artists.insertAll(0, sp.artists);
          publishPartial();
        } catch (_) {}
      }());
    }

    if (!_settings.settings.offlineModeOnly &&
        (_searchFilter == SearchSourceFilter.all ||
            _searchFilter == SearchSourceFilter.global)) {
      remoteTasks.add(() async {
        try {
          final res = await Future.wait<dynamic>([
            _globalCatalog.searchSongs(q, limit: 25),
            _globalCatalog.searchAlbums(q, limit: 10),
          ]);
          tracks.addAll(res[0] as List<Track>);
          playlists.addAll(res[1] as List<CutietestPlaylist>);
          publishPartial();
        } catch (_) {}
      }());
    }

    if (!_settings.settings.offlineModeOnly &&
        (_searchFilter == SearchSourceFilter.all ||
            _searchFilter == SearchSourceFilter.audius)) {
      remoteTasks.add(() async {
        try {
          final res = await Future.wait<dynamic>([
            _audius.searchTracks(q, limit: 24),
            _audius.searchPlaylists(q, limit: 10),
            _audius.searchArtists(q, limit: 10),
          ]);
          tracks.addAll(res[0] as List<Track>);
          playlists.addAll(res[1] as List<CutietestPlaylist>);
          artists.addAll(res[2] as List<ArtistProfile>);
          publishPartial();
        } catch (_) {}
      }());
    }

    if (!_settings.settings.offlineModeOnly &&
        _settings.settings.enableInternetArchive &&
        (_searchFilter == SearchSourceFilter.all ||
            _searchFilter == SearchSourceFilter.archive)) {
      remoteTasks.add(() async {
        try {
          final archAlbums = await _archive
              .searchLosslessAlbums(q, limit: 8)
              .timeout(const Duration(seconds: 4));
          playlists.addAll(archAlbums);
          publishPartial();
        } catch (_) {}
      }());
    }

    if (!_settings.settings.offlineModeOnly &&
        _settings.subsonicConfig.isConfigured &&
        (_searchFilter == SearchSourceFilter.all ||
            _searchFilter == SearchSourceFilter.subsonic)) {
      remoteTasks.add(() async {
        try {
          final subRes = await _subsonic.search(_settings.subsonicConfig, q);
          tracks.insertAll(0, subRes.tracks);
          playlists.insertAll(0, subRes.albums);
          publishPartial();
        } catch (_) {}
      }());
    }

    await Future.wait(remoteTasks);
    publishPartial(done: true);
  }

  Future<void> clearRecentSearches() async {
    _recentSearches = [];
    notifyListeners();
    await _storage.saveRecentSearches(const []);
  }
}
