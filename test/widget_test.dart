import 'package:cutietest/models/app_settings.dart';
import 'package:cutietest/models/spotify_session.dart';
import 'package:cutietest/models/subsonic_config.dart';
import 'package:cutietest/models/track.dart';
import 'package:cutietest/services/download_service.dart';
import 'package:cutietest/services/lyrics_service.dart';
import 'package:cutietest/services/spotify_service.dart';
import 'package:cutietest/services/storage_service.dart';
import 'package:cutietest/state/library_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Track quality tier & metadata', () {
    test('identifies 24-bit/96kHz FLAC as hi-res lossless', () {
      const track = Track(
        id: 't1',
        title: 'Midnight Echo',
        artist: 'Audiophile Collective',
        source: TrackSource.internetArchive,
        streamUrl: 'https://example.com/t1.flac',
        format: 'FLAC',
        bitrateKbps: 2304,
        bitDepth: 24,
        sampleRateHz: 96000,
        isLossless: true,
      );

      expect(track.qualityTier, AudioQualityTier.hiResLossless);
      expect(track.qualitySummary, 'FLAC 24-BIT / 96kHz');
    });

    test('identifies 16-bit WAV as lossless and 320kbps MP3 as high', () {
      const wav = Track(
        id: 't2',
        title: 'Club Master',
        artist: 'DJ Glass',
        source: TrackSource.audius,
        streamUrl: 'https://example.com/t2.mp3',
        losslessDownloadUrl: 'https://example.com/t2.wav',
        format: 'WAV',
        bitrateKbps: 1411,
        bitDepth: 16,
        sampleRateHz: 44100,
        isLossless: true,
      );
      const mp3 = Track(
        id: 't3',
        title: 'Neon Drift',
        artist: 'Synth Wave',
        source: TrackSource.audius,
        streamUrl: 'https://example.com/t3.mp3',
        format: 'MP3',
        bitrateKbps: 320,
      );

      expect(wav.qualityTier, AudioQualityTier.lossless);
      expect(wav.preferredDownloadUrl, 'https://example.com/t2.wav');
      expect(mp3.qualityTier, AudioQualityTier.high);
      expect(mp3.qualitySummary, 'MP3 • 320 KBPS');
    });
  });

  group('LyricsService LRC parser', () {
    test('parses multi-timestamp synced lyrics in chronological order', () {
      const rawLrc = '''
[00:15.50]Second line
[00:05.125][00:45.00]Chorus hook
[00:01.00]Opening line
''';

      final lines = LyricsService.parseLrc(rawLrc);
      expect(lines.length, 4);
      expect(lines[0].text, 'Opening line');
      expect(lines[0].timestamp, const Duration(seconds: 1));
      expect(lines[1].text, 'Chorus hook');
      expect(lines[1].timestamp, const Duration(seconds: 5, milliseconds: 125));
      expect(lines[2].text, 'Second line');
      expect(lines[3].text, 'Chorus hook');
      expect(lines[3].timestamp, const Duration(seconds: 45));
    });
  });

  group('LibraryProvider sorting, blocking, and unlimited pins', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('sorts by release year newest/oldest and hi-res quality first', () {
      const olderFlac = Track(
        id: '1',
        title: 'Zeta',
        artist: 'Beta',
        source: TrackSource.internetArchive,
        streamUrl: 'https://example.com/1',
        releaseYear: 1998,
        format: 'FLAC',
        bitrateKbps: 1411,
        isLossless: true,
      );
      const newerMp3 = Track(
        id: '2',
        title: 'Alpha',
        artist: 'Alpha',
        source: TrackSource.audius,
        streamUrl: 'https://example.com/2',
        releaseYear: 2025,
        format: 'MP3',
        bitrateKbps: 320,
      );

      final newest = LibraryProvider.sortTracks(
        [olderFlac, newerMp3],
        LibrarySortMode.releaseYearNewest,
      );
      expect(newest.first.id, '2');

      final oldest = LibraryProvider.sortTracks(
        [olderFlac, newerMp3],
        LibrarySortMode.releaseYearOldest,
      );
      expect(oldest.first.id, '1');

      final hiRes = LibraryProvider.sortTracks(
        [newerMp3, olderFlac],
        LibrarySortMode.qualityHighest,
      );
      expect(hiRes.first.id, '1');
    });

    test('supports unlimited pins and individual track blocking', () async {
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);
      final library = LibraryProvider(
        storage: storage,
        downloads: DownloadService(),
        onStorageChanged: () {},
      );

      // Pin 10 items (Spotify restricts to 4!)
      for (var i = 0; i < 10; i++) {
        await library.togglePin('pl_$i');
      }
      expect(library.pinnedIds.length, 10);

      const t1 = Track(
        id: 'keep_me',
        title: 'Keep Me',
        artist: 'Artist A',
        source: TrackSource.audius,
        streamUrl: 'https://example.com/a',
      );
      const t2 = Track(
        id: 'block_me',
        title: 'Skip Forever',
        artist: 'Artist B',
        source: TrackSource.audius,
        streamUrl: 'https://example.com/b',
      );

      await library.blockTrack(t2);
      final filtered = library.filterUnblocked([t1, t2]);
      expect(filtered.length, 1);
      expect(filtered.first.id, 'keep_me');

      await library.unblockTrack(t2.id);
      expect(library.filterUnblocked([t1, t2]).length, 2);
    });
  });

  group('SubsonicConfig, AppSettings & formatting helpers', () {
    test('normalizes server URLs and serializes settings round-trip', () {
      const cfg = SubsonicConfig(
        serverUrl: 'music.myhome.local:4533///',
        username: 'alex',
        password: 'secret',
        enabled: true,
      );
      expect(cfg.normalizedUrl, 'https://music.myhome.local:4533');
      expect(cfg.isConfigured, isTrue);

      const original = AppSettings(
        crossfadeSeconds: 6,
        playbackSpeed: 1.25,
        eqEnabled: true,
        cacheLimitMb: 1024,
      );
      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.crossfadeSeconds, 6);
      expect(restored.playbackSpeed, 1.25);
      expect(restored.eqEnabled, isTrue);
      expect(restored.cacheLimitMb, 1024);

      expect(DownloadService.formatBytes(1536), '1.5 KB');
      expect(DownloadService.formatBytes(1024 * 1024 * 12), '12.0 MB');
    });

    test('generates valid Spotify PKCE challenge and extracts playlist IDs', () {
      final sp = SpotifyService();
      final verifier = sp.generateCodeVerifier();
      final challenge = sp.buildCodeChallenge(verifier);
      expect(verifier.length, 64);
      expect(challenge.isNotEmpty, isTrue);
      expect(challenge.contains('='), isFalse);

      expect(
        SpotifyService.extractPlaylistIdFromUrl(
          'https://open.spotify.com/playlist/37i9dQZF1DXcBWIGoYBM5M?si=abc123',
        ),
        '37i9dQZF1DXcBWIGoYBM5M',
      );
      expect(
        SpotifyService.extractPlaylistIdFromUrl(
          'spotify:playlist:37i9dQZF1DXcBWIGoYBM5M',
        ),
        '37i9dQZF1DXcBWIGoYBM5M',
      );

      const session = SpotifySession(
        clientId: 'abc123',
        accessToken: 'tok',
        refreshToken: 'ref',
        profile: SpotifyUserProfile(id: 'u1', displayName: 'Mushfique'),
        twoWaySyncEnabled: true,
      );
      final restored = SpotifySession.fromJson(session.toJson());
      expect(restored.isConnected, isTrue);
      expect(restored.profile?.displayName, 'Mushfique');
      expect(restored.twoWaySyncEnabled, isTrue);
    });
  });
}
