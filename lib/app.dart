import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/shell_screen.dart';
import 'services/archive_service.dart';
import 'services/audius_service.dart';
import 'services/cutiepy_audio_handler.dart';
import 'services/download_service.dart';
import 'services/lyrics_service.dart';
import 'services/storage_service.dart';
import 'services/subsonic_service.dart';
import 'state/discovery_provider.dart';
import 'state/library_provider.dart';
import 'state/player_provider.dart';
import 'state/settings_provider.dart';
import 'theme/cutiepy_theme.dart';

class CutiepyApp extends StatelessWidget {
  const CutiepyApp({
    super.key,
    required this.storageService,
    required this.audioHandler,
    this.audiusService,
    this.archiveService,
    this.subsonicService,
    this.lyricsService,
    this.downloadService,
  });

  final StorageService storageService;
  final CutiepyAudioHandler audioHandler;
  final AudiusService? audiusService;
  final ArchiveService? archiveService;
  final SubsonicService? subsonicService;
  final LyricsService? lyricsService;
  final DownloadService? downloadService;

  @override
  Widget build(BuildContext context) {
    final audius = audiusService ?? AudiusService();
    final archive = archiveService ?? ArchiveService();
    final subsonic = subsonicService ?? SubsonicService();
    final lyrics = lyricsService ?? LyricsService();
    final downloads = downloadService ?? DownloadService();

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
        ChangeNotifierProvider<LibraryProvider>(
          create: (ctx) => LibraryProvider(
            storage: storageService,
            downloads: downloads,
            onStorageChanged: () =>
                ctx.read<SettingsProvider>().refreshStorageStats(),
          ),
        ),
        ChangeNotifierProvider<PlayerProvider>(
          create: (ctx) => PlayerProvider(
            audioHandler: audioHandler,
            lyricsService: lyrics,
            library: ctx.read<LibraryProvider>(),
            settings: ctx.read<SettingsProvider>(),
          ),
        ),
        ChangeNotifierProvider<DiscoveryProvider>(
          create: (ctx) => DiscoveryProvider(
            audius: audius,
            archive: archive,
            subsonic: subsonic,
            storage: storageService,
            library: ctx.read<LibraryProvider>(),
            settings: ctx.read<SettingsProvider>(),
          ),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'Cutiepy',
            debugShowCheckedModeBanner: false,
            theme: CutiepyTheme.buildTheme(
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
