import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';

import '../models/app_settings.dart';
import '../models/lyric_line.dart';
import '../models/track.dart';
import '../services/cutietest_audio_handler.dart';
import '../services/lyrics_service.dart';
import '../services/track_matcher_service.dart';
import 'library_provider.dart';
import 'settings_provider.dart';

enum CutietestRepeatMode { off, all, one }

class PlayerProvider extends ChangeNotifier {
  PlayerProvider({
    required CutietestAudioHandler audioHandler,
    required LyricsService lyricsService,
    required LibraryProvider library,
    required SettingsProvider settings,
    required TrackMatcherService matcher,
  })  : _audioHandler = audioHandler,
        _lyricsService = lyricsService,
        _library = library,
        _settings = settings,
        _matcher = matcher {
    _bindAudioStreams();
  }

  final CutietestAudioHandler _audioHandler;
  final LyricsService _lyricsService;
  final LibraryProvider _library;
  final SettingsProvider _settings;
  final TrackMatcherService _matcher;
  final Random _random = Random();

  Track? _currentTrack;
  String _contextLabel = 'Cutietest Mix';
  final List<Track> _history = [];
  final List<Track> _priorityQueue = [];
  List<Track> _upNextQueue = [];
  List<Track> _unshuffledUpNext = [];

  bool _isPlaying = false;
  bool _isLoading = false;
  bool _shuffleEnabled = false;
  CutietestRepeatMode _repeatMode = CutietestRepeatMode.off;

  Duration _position = Duration.zero;
  Duration _bufferedPosition = Duration.zero;
  Duration _duration = Duration.zero;
  String? _errorMessage;

  LyricsResult? _lyrics;
  bool _loadingLyrics = false;

  Timer? _sleepTimer;
  Duration? _sleepRemaining;
  bool _sleepAfterCurrentTrack = false;
  bool _crossfadingOut = false;

  final Map<String, (Color, Color)> _colorCache = {};
  final List<StreamSubscription<dynamic>> _subs = [];

  Track? get currentTrack => _currentTrack;
  String get contextLabel => _contextLabel;
  List<Track> get priorityQueue => List.unmodifiable(_priorityQueue);
  List<Track> get upNextQueue => List.unmodifiable(_upNextQueue);
  List<Track> get history => List.unmodifiable(_history);

  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get shuffleEnabled => _shuffleEnabled;
  CutietestRepeatMode get repeatMode => _repeatMode;
  Duration get position => _position;
  Duration get bufferedPosition => _bufferedPosition;
  Duration get duration =>
      _duration > Duration.zero ? _duration : (_currentTrack?.duration ?? Duration.zero);
  String? get errorMessage => _errorMessage;

  LyricsResult? get lyrics => _lyrics;
  bool get loadingLyrics => _loadingLyrics;
  Duration? get sleepRemaining => _sleepRemaining;
  bool get sleepAfterCurrentTrack => _sleepAfterCurrentTrack;
  bool get hasSleepTimer => _sleepRemaining != null || _sleepAfterCurrentTrack;

  int get activeLyricIndex {
    final lines = _lyrics?.syncedLines;
    if (lines == null || lines.isEmpty) return -1;
    int active = -1;
    for (var i = 0; i < lines.length; i++) {
      if (_position >= lines[i].timestamp - const Duration(milliseconds: 220)) {
        active = i;
      } else {
        break;
      }
    }
    return active;
  }

  void _bindAudioStreams() {
    _audioHandler.onTrackCompleted = _handleTrackCompleted;
    _audioHandler.onSkipNextRequested = skipNext;
    _audioHandler.onSkipPreviousRequested = skipPrevious;

    final p = _audioHandler.player;

    _subs.add(
      p.playerStateStream.listen((state) {
        _isPlaying = state.playing;
        _isLoading = state.processingState == ProcessingState.loading ||
            state.processingState == ProcessingState.buffering;
        notifyListeners();
      }),
    );

    _subs.add(
      p.positionStream.listen((pos) {
        _position = pos;
        _handleCrossfadeCheck();
        notifyListeners();
      }),
    );

    _subs.add(
      p.bufferedPositionStream.listen((buf) {
        _bufferedPosition = buf;
      }),
    );

    _subs.add(
      p.durationStream.listen((dur) {
        if (dur != null && dur > Duration.zero) {
          _duration = dur;
          notifyListeners();
        }
      }),
    );
  }

  void _handleCrossfadeCheck() {
    final crossfade = _settings.settings.crossfadeSeconds;
    if (crossfade <= 0 || _crossfadingOut || !_isPlaying) return;
    final total = duration;
    if (total.inSeconds <= crossfade + 3) return;
    final remaining = total - _position;
    if (remaining.inMilliseconds > 0 &&
        remaining.inMilliseconds <= crossfade * 1000) {
      final ratio = (remaining.inMilliseconds / (crossfade * 1000))
          .clamp(0.05, 1.0);
      _audioHandler.setVolume(ratio);
      if (remaining.inMilliseconds <= 450 &&
          (_priorityQueue.isNotEmpty || _upNextQueue.isNotEmpty)) {
        _crossfadingOut = true;
        skipNext(fadeIn: true);
      }
    }
  }

  Future<void> playTracks(
    List<Track> tracks, {
    int startIndex = 0,
    String context = 'Cutietest Mix',
    bool shuffle = false,
  }) async {
    final allowed = _library.filterUnblocked(tracks);
    if (allowed.isEmpty) return;

    _contextLabel = context;
    _errorMessage = null;

    if (shuffle) {
      _shuffleEnabled = true;
      final shuffled = _fisherYatesShuffle(allowed);
      final first = shuffled.removeAt(0);
      _unshuffledUpNext = List<Track>.from(allowed)..remove(first);
      _upNextQueue = shuffled;
      await _loadAndPlay(first);
    } else {
      final safeIndex = startIndex.clamp(0, allowed.length - 1);
      final target = allowed[safeIndex];
      final rest = [
        ...allowed.sublist(safeIndex + 1),
        ...allowed.sublist(0, safeIndex),
      ];
      _unshuffledUpNext = List<Track>.from(rest);
      _upNextQueue =
          _shuffleEnabled ? _fisherYatesShuffle(rest) : List<Track>.from(rest);
      await _loadAndPlay(target);
    }
  }

  Future<void> playSingleTrack(
    Track track, {
    String context = 'Now Playing',
  }) async {
    await playTracks([track], startIndex: 0, context: context);
  }

  /// True "Play Next" (Spotify's #1 Reddit request) — inserts at front of priority queue.
  void playNext(Track track) {
    if (_currentTrack == null) {
      playSingleTrack(track);
      return;
    }
    _priorityQueue.removeWhere((t) => t.id == track.id);
    _priorityQueue.insert(0, track);
    notifyListeners();
  }

  /// Standard "Add to Queue" — appends to priority queue ahead of context tracks.
  void addToQueue(Track track) {
    if (_currentTrack == null) {
      playSingleTrack(track);
      return;
    }
    _priorityQueue.add(track);
    notifyListeners();
  }

  void addTracksToQueue(List<Track> tracks) {
    final allowed = _library.filterUnblocked(tracks);
    if (allowed.isEmpty) return;
    if (_currentTrack == null) {
      playTracks(allowed);
      return;
    }
    _priorityQueue.addAll(allowed);
    notifyListeners();
  }

  void reorderPriorityQueue(int oldIndex, int newIndex) {
    final item = _priorityQueue.removeAt(oldIndex);
    _priorityQueue.insert(newIndex, item);
    notifyListeners();
  }

  void reorderUpNextQueue(int oldIndex, int newIndex) {
    final item = _upNextQueue.removeAt(oldIndex);
    _upNextQueue.insert(newIndex, item);
    notifyListeners();
  }

  void removePriorityAt(int index) {
    if (index < 0 || index >= _priorityQueue.length) return;
    _priorityQueue.removeAt(index);
    notifyListeners();
  }

  void removeUpNextAt(int index) {
    if (index < 0 || index >= _upNextQueue.length) return;
    final removed = _upNextQueue.removeAt(index);
    _unshuffledUpNext.removeWhere((t) => t.id == removed.id);
    notifyListeners();
  }

  /// Multi-select bulk remove from queue (Reddit top complaint).
  void removeMultipleByIds(Set<String> trackIds) {
    _priorityQueue.removeWhere((t) => trackIds.contains(t.id));
    _upNextQueue.removeWhere((t) => trackIds.contains(t.id));
    _unshuffledUpNext.removeWhere((t) => trackIds.contains(t.id));
    notifyListeners();
  }

  /// One-tap permanent Clear Queue button.
  void clearQueue() {
    _priorityQueue.clear();
    _upNextQueue.clear();
    _unshuffledUpNext.clear();
    notifyListeners();
  }

  List<Track> snapshotFullQueue() {
    return [
      ?_currentTrack,
      ..._priorityQueue,
      ..._upNextQueue,
    ];
  }

  /// True unbiased Fisher–Yates shuffle — never injects unsolicited tracks.
  void toggleShuffle() {
    _shuffleEnabled = !_shuffleEnabled;
    if (_shuffleEnabled) {
      _unshuffledUpNext = List<Track>.from(_upNextQueue);
      _upNextQueue = _fisherYatesShuffle(_upNextQueue);
    } else {
      final remainingIds = _upNextQueue.map((e) => e.id).toSet();
      _upNextQueue = _unshuffledUpNext
          .where((e) => remainingIds.contains(e.id))
          .toList();
    }
    notifyListeners();
  }

  void cycleRepeatMode() {
    _repeatMode = switch (_repeatMode) {
      CutietestRepeatMode.off => CutietestRepeatMode.all,
      CutietestRepeatMode.all => CutietestRepeatMode.one,
      CutietestRepeatMode.one => CutietestRepeatMode.off,
    };
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (_currentTrack == null) return;
    if (_isPlaying) {
      await _audioHandler.pause();
    } else {
      await _audioHandler.play();
    }
  }

  Future<void> seek(Duration position) async {
    await _audioHandler.seek(position);
    _position = position;
    notifyListeners();
  }

  Future<void> skipNext({bool fadeIn = false}) async {
    if (_currentTrack != null) {
      _history.add(_currentTrack!);
      if (_history.length > 80) _history.removeAt(0);
    }

    Track? next;
    if (_priorityQueue.isNotEmpty) {
      next = _priorityQueue.removeAt(0);
    } else if (_upNextQueue.isNotEmpty) {
      next = _upNextQueue.removeAt(0);
      if (_repeatMode == CutietestRepeatMode.all && _currentTrack != null) {
        _upNextQueue.add(_currentTrack!);
      }
    } else if (_repeatMode == CutietestRepeatMode.all && _history.isNotEmpty) {
      final replay = List<Track>.from(_history);
      _history.clear();
      next = replay.removeAt(0);
      _upNextQueue = _shuffleEnabled ? _fisherYatesShuffle(replay) : replay;
    }

    if (next == null) {
      _crossfadingOut = false;
      await _audioHandler.setVolume(1.0);
      await _audioHandler.pause();
      await _audioHandler.seek(Duration.zero);
      return;
    }

    await _loadAndPlay(next, fadeIn: fadeIn);
  }

  Future<void> skipPrevious() async {
    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    if (_history.isEmpty) {
      await seek(Duration.zero);
      return;
    }
    if (_currentTrack != null) {
      _upNextQueue.insert(0, _currentTrack!);
    }
    final prev = _history.removeLast();
    await _loadAndPlay(prev);
  }

  Future<void> playFromPriorityIndex(int index) async {
    if (index < 0 || index >= _priorityQueue.length) return;
    if (_currentTrack != null) _history.add(_currentTrack!);
    final target = _priorityQueue.removeAt(index);
    await _loadAndPlay(target);
  }

  Future<void> playFromUpNextIndex(int index) async {
    if (index < 0 || index >= _upNextQueue.length) return;
    if (_currentTrack != null) _history.add(_currentTrack!);
    final skipped = _upNextQueue.sublist(0, index);
    _history.addAll(skipped);
    final target = _upNextQueue[index];
    _upNextQueue = _upNextQueue.sublist(index + 1);
    await _loadAndPlay(target);
  }

  Future<void> _handleTrackCompleted() async {
    if (_sleepAfterCurrentTrack) {
      _sleepAfterCurrentTrack = false;
      await _audioHandler.pause();
      notifyListeners();
      return;
    }
    if (_repeatMode == CutietestRepeatMode.one && _currentTrack != null) {
      await seek(Duration.zero);
      await _audioHandler.play();
      return;
    }
    await skipNext();
  }

  Future<void> _loadAndPlay(Track track, {bool fadeIn = false}) async {
    _currentTrack = track;
    _position = Duration.zero;
    _duration = track.duration;
    _errorMessage = null;
    _isLoading = true;
    _lyrics = null;
    _crossfadingOut = false;
    notifyListeners();

    unawaited(_library.recordRecentlyPlayed(track));
    unawaited(_extractArtworkPalette(track));
    unawaited(_loadLyrics(track));

    try {
      final offlinePath = _library.offlinePathFor(track.id);
      var playable = track;
      if (offlinePath == null &&
          (track.source == TrackSource.spotify ||
              track.source == TrackSource.globalCatalog ||
              track.streamUrl.isEmpty)) {
        playable = await _matcher.resolvePlayableTrack(
          track,
          offlineTracks: _library.allOfflineTracks,
          subsonicConfig: _settings.subsonicConfig,
        );
        if (_currentTrack?.id != track.id) return;
        _currentTrack = playable;
        notifyListeners();
      }
      if (fadeIn) {
        await _audioHandler.setVolume(0.12);
      } else {
        await _audioHandler.setVolume(1.0);
      }
      await _audioHandler.playTrack(
        playable,
        offlineLocalPath: offlinePath ?? playable.localFilePath,
        playbackSpeed: _settings.settings.playbackSpeed,
        preferLosslessStream:
            _settings.settings.streamingQuality == StreamingQualityPref.maxHiRes,
      );
      if (fadeIn) {
        for (var step = 1; step <= 8; step++) {
          await Future<void>.delayed(const Duration(milliseconds: 90));
          await _audioHandler.setVolume((0.12 + 0.88 * (step / 8)).clamp(0.0, 1.0));
        }
      }
    } catch (e) {
      _errorMessage = 'Playback error: ${e.toString().replaceFirst('Exception: ', '')}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadLyrics(Track track) async {
    _loadingLyrics = true;
    notifyListeners();
    final fetched = await _lyricsService.fetchLyrics(track);
    if (_currentTrack?.id == track.id) {
      _lyrics = fetched;
      _loadingLyrics = false;
      notifyListeners();
    }
  }

  Future<void> _extractArtworkPalette(Track track) async {
    final url = track.artworkUrl;
    if (url == null || url.isEmpty) {
      _settings.updateDynamicArtworkColors(null, null);
      return;
    }
    final cached = _colorCache[url];
    if (cached != null) {
      _settings.updateDynamicArtworkColors(cached.$1, cached.$2);
      return;
    }
    try {
      final scheme = await ColorScheme.fromImageProvider(
        provider: CachedNetworkImageProvider(url),
        brightness: Brightness.dark,
      );
      _colorCache[url] = (scheme.primary, scheme.tertiary);
      if (_currentTrack?.id == track.id) {
        _settings.updateDynamicArtworkColors(scheme.primary, scheme.tertiary);
      }
    } catch (_) {
      // Deterministic rich tint fallback
      final hue = (track.title.hashCode.abs() % 360).toDouble();
      final p = HSLColor.fromAHSL(1, hue, 0.65, 0.56).toColor();
      final s = HSLColor.fromAHSL(1, (hue + 48) % 360, 0.62, 0.50).toColor();
      _colorCache[url] = (p, s);
      if (_currentTrack?.id == track.id) {
        _settings.updateDynamicArtworkColors(p, s);
      }
    }
  }

  void setSleepTimer(Duration? duration, {bool endOfTrack = false}) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepRemaining = null;
    _sleepAfterCurrentTrack = endOfTrack;

    if (duration != null && duration > Duration.zero) {
      _sleepRemaining = duration;
      _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
        if (_sleepRemaining == null) {
          timer.cancel();
          return;
        }
        final next = _sleepRemaining! - const Duration(seconds: 1);
        if (next <= Duration.zero) {
          timer.cancel();
          _sleepRemaining = null;
          // Gentle 2-second fade-out before pausing
          for (var i = 5; i >= 0; i--) {
            await _audioHandler.setVolume(i / 5.0);
            await Future<void>.delayed(const Duration(milliseconds: 280));
          }
          await _audioHandler.pause();
          await _audioHandler.setVolume(1.0);
          notifyListeners();
        } else {
          _sleepRemaining = next;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void cancelSleepTimer() => setSleepTimer(null, endOfTrack: false);

  List<Track> _fisherYatesShuffle(List<Track> source) {
    final copy = List<Track>.from(source);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final tmp = copy[i];
      copy[i] = copy[j];
      copy[j] = tmp;
    }
    return copy;
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
