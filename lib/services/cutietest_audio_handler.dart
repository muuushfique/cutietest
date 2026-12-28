import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/track.dart';

class CutietestAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  CutietestAudioHandler() {
    _init();
  }

  AndroidEqualizer? _androidEqualizer;
  late final AudioPlayer player;

  VoidCallback? onTrackCompleted;
  VoidCallback? onSkipNextRequested;
  VoidCallback? onSkipPreviousRequested;

  bool get supportsHardwareEqualizer => !kIsWeb && Platform.isAndroid;

  Future<void> _init() async {
    if (!kIsWeb && Platform.isAndroid) {
      _androidEqualizer = AndroidEqualizer();
      player = AudioPlayer(
        audioPipeline: AudioPipeline(
          androidAudioEffects: [_androidEqualizer!],
        ),
      );
    } else {
      player = AudioPlayer();
    }

    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      session.becomingNoisyEventStream.listen((_) {
        pause();
      });
    } catch (_) {}

    player.playbackEventStream.listen(_broadcastState);
    player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        onTrackCompleted?.call();
      }
    });
  }

  Future<void> playTrack(
    Track track, {
    String? offlineLocalPath,
    double playbackSpeed = 1.0,
    bool preferLosslessStream = true,
  }) async {
    final item = MediaItem(
      id: track.id,
      title: track.title,
      artist: track.artist,
      album: track.album ?? track.source.displayName,
      duration: track.duration > Duration.zero ? track.duration : null,
      artUri: track.artworkUrl != null && track.artworkUrl!.isNotEmpty
          ? Uri.tryParse(track.artworkUrl!)
          : null,
      extras: {
        'quality': track.qualitySummary,
        'source': track.source.name,
      },
    );
    mediaItem.add(item);

    final effectiveLocal = offlineLocalPath ?? track.localFilePath;
    AudioSource source;

    if (!kIsWeb &&
        effectiveLocal != null &&
        effectiveLocal.isNotEmpty &&
        await File(effectiveLocal).exists()) {
      source = AudioSource.file(effectiveLocal, tag: item);
    } else {
      final url = preferLosslessStream && track.losslessDownloadUrl != null
          ? track.losslessDownloadUrl!
          : track.streamUrl;
      source = AudioSource.uri(Uri.parse(url), tag: item);
    }

    await player.setAudioSource(source);
    if (playbackSpeed != 1.0) {
      await player.setSpeed(playbackSpeed);
    }
    await player.play();
  }

  Future<void> applyEqualizer({
    required bool enabled,
    required List<double> tenBandDb,
  }) async {
    final eq = _androidEqualizer;
    if (eq == null) return;
    try {
      await eq.setEnabled(enabled);
      if (!enabled) return;
      final params = await eq.parameters;
      final bands = params.bands;
      if (bands.isEmpty) return;

      for (var i = 0; i < bands.length; i++) {
        final mappedIdx =
            ((i / bands.length) * tenBandDb.length).floor().clamp(0, tenBandDb.length - 1);
        final gain = tenBandDb[mappedIdx]
            .clamp(params.minDecibels, params.maxDecibels);
        await bands[i].setGain(gain);
      }
    } catch (_) {}
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }

  @override
  Future<void> skipToNext() async {
    onSkipNextRequested?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    onSkipPreviousRequested?.call();
  }

  @override
  Future<void> setSpeed(double speed) => player.setSpeed(speed);

  Future<void> setVolume(double volume) =>
      player.setVolume(volume.clamp(0.0, 1.0));

  void _broadcastState(PlaybackEvent event) {
    final playing = player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: switch (player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
      ),
    );
  }
}
