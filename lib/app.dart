import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/shell_screen.dart';
import 'services/archive_service.dart';
import 'services/audius_service.dart';
import 'services/cutietest_audio_handler.dart';
import 'services/download_service.dart';
import 'services/global_catalog_service.dart';
import 'services/lyrics_service.dart';
import 'services/spotify_service.dart';
import 'services/storage_service.dart';
import 'services/subsonic_service.dart';
import 'services/track_matcher_service.dart';
import 'state/discovery_provider.dart';
import 'state/library_provider.dart';
import 'state/player_provider.dart';
import 'state/settings_provider.dart';
import 'state/spotify_provider.dart';
import 'theme/cutietest_theme.dart';

class CutietestApp extends StatelessWidget {
  const CutietestApp({
    super.key,
    required this.storageService,
    required this.audioHandler,
    this.audiusService,
    this.archiveService,
    this.subsonicService,
    this.lyricsService,
    this.downloadService,
    this.spotifyService,
  });

  final StorageService storageService;
  final CutietestAudioHandler audioHandler;
  final AudiusService? audiusService;
  final ArchiveService? archiveService;
  final SubsonicService? subsonicService;
  final LyricsService? lyricsService;
  final DownloadService? downloadService;
  final SpotifyService? spotifyService;

  @override
  Widget build(BuildContext context) {
    final audius = audiusService ?? AudiusService();
    final archive = archiveService ?? ArchiveService();
    final subsonic = subsonicService ?? SubsonicService();
    final lyrics = lyricsService ?? LyricsService();
    final downloads = downloadService ?? DownloadService();
    final spotify = spotifyService ?? SpotifyService();
    final globalCatalog = GlobalCatalogService();
    final matcher = TrackMatcherService(audius: audius, subsonic: subsonic);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(
            storage: storageService,
            downloads: downloads,
            subsonic: subsonic,
            audioHandler: audioHandler,
          ),
        ),
        ChangeNotifierProvider<SpotifyProvider>(
          create: (_) => SpotifyProvider(
            spotify: spotify,
            storage: storageService,
          ),
        ),
        ChangeNotifierProvider<LibraryProvider>(
          create: (ctx) => LibraryProvider(
            storage: storageService,
            downloads: downloads,
            onStorageChanged: () =>
                ctx.read<SettingsProvider>().refreshStorageStats(),
            spotify: ctx.read<SpotifyProvider>(),
            matcher: matcher,
            settings: ctx.read<SettingsProvider>(),
          ),
        ),
        ChangeNotifierProvider<PlayerProvider>(
          create: (ctx) => PlayerProvider(
            audioHandler: audioHandler,
            lyricsService: lyrics,
            library: ctx.read<LibraryProvider>(),
            settings: ctx.read<SettingsProvider>(),
            matcher: matcher,
          ),
        ),
        ChangeNotifierProvider<DiscoveryProvider>(
          create: (ctx) => DiscoveryProvider(
            audius: audius,
            archive: archive,
            subsonic: subsonic,
            globalCatalog: globalCatalog,
            storage: storageService,
            library: ctx.read<LibraryProvider>(),
            settings: ctx.read<SettingsProvider>(),
            spotify: ctx.read<SpotifyProvider>(),
          ),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'Cutietest',
            debugShowCheckedModeBanner: false,
            theme: CutietestTheme.buildTheme(
              accentColor: settings.accentColor,
              secondaryColor: settings.secondaryAccentColor,
            ),
            home: const ShellScreen(),
          );
        },
      ),
    );
  }
}
