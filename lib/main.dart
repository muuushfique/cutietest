import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'services/cutiepy_audio_handler.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);

  CutiepyAudioHandler audioHandler;
  if (kIsWeb) {
    audioHandler = CutiepyAudioHandler();
  } else {
    try {
      audioHandler = await AudioService.init(
        builder: () => CutiepyAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.cutiepy.cutiepy.audio',
          androidNotificationChannelName: 'Cutiepy Hi-Res Audio',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
    } catch (_) {
      audioHandler = CutiepyAudioHandler();
    }
  }

  runApp(
    CutiepyApp(
      storageService: storage,
      audioHandler: audioHandler,
    ),
  );
}
