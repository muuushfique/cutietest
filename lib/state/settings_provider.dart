import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/subsonic_config.dart';
import '../services/cutietest_audio_handler.dart';
import '../services/download_service.dart';
import '../services/storage_service.dart';
import '../services/subsonic_service.dart';
import '../theme/cutietest_theme.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider({
    required StorageService storage,
    required DownloadService downloads,
    required SubsonicService subsonic,
    required CutietestAudioHandler audioHandler,
  })  : _storage = storage,
        _downloads = downloads,
        _subsonic = subsonic,
        _audioHandler = audioHandler {
    _settings = _storage.loadSettings();
    _subsonicConfig = _storage.loadSubsonicConfig();
    _applyAudioSettings();
    refreshStorageStats();
  }

  final StorageService _storage;
  final DownloadService _downloads;
  final SubsonicService _subsonic;
  final CutietestAudioHandler _audioHandler;

  late AppSettings _settings;
  late SubsonicConfig _subsonicConfig;
  StorageBreakdown _storageBreakdown = const StorageBreakdown(
    downloadsBytes: 0,
    cacheBytes: 0,
    downloadCount: 0,
  );

  Color? _dynamicPrimary;
  Color? _dynamicSecondary;
  bool _testingSubsonic = false;
  String? _subsonicStatusMessage;

  AppSettings get settings => _settings;
  SubsonicConfig get subsonicConfig => _subsonicConfig;
  StorageBreakdown get storageBreakdown => _storageBreakdown;
  bool get testingSubsonic => _testingSubsonic;
  String? get subsonicStatusMessage => _subsonicStatusMessage;
  bool get supportsHardwareEqualizer => _audioHandler.supportsHardwareEqualizer;

  Color get accentColor {
    if (_settings.dynamicAlbumAccent && _dynamicPrimary != null) {
      return _ensureVibrant(_dynamicPrimary!);
    }
    return _settings.accentPreset.primary;
  }

  Color get secondaryAccentColor {
    if (_settings.dynamicAlbumAccent && _dynamicSecondary != null) {
      return _ensureVibrant(_dynamicSecondary!);
    }
    return _settings.accentPreset.secondary;
  }

  Color get ambientPrimary => _dynamicPrimary ?? _settings.accentPreset.primary;
  Color get ambientSecondary =>
      _dynamicSecondary ?? _settings.accentPreset.secondary;

  Color _ensureVibrant(Color color) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withSaturation(hsl.saturation.clamp(0.45, 0.88))
        .withLightness(hsl.lightness.clamp(0.55, 0.72))
        .toColor();
  }

  void updateDynamicArtworkColors(Color? primary, Color? secondary) {
    if (_dynamicPrimary == primary && _dynamicSecondary == secondary) return;
    _dynamicPrimary = primary;
    _dynamicSecondary = secondary;
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    notifyListeners();
    await _storage.saveSettings(next);
    await _applyAudioSettings();
  }

  Future<void> setAccentPreset(AccentPreset preset) =>
      updateSettings(_settings.copyWith(accentPreset: preset));

  Future<void> setDynamicAlbumAccent(bool value) =>
      updateSettings(_settings.copyWith(dynamicAlbumAccent: value));

  Future<void> setGlassIntensity(GlassIntensity intensity) =>
      updateSettings(_settings.copyWith(glassIntensity: intensity));

  Future<void> setStreamingQuality(StreamingQualityPref pref) =>
      updateSettings(_settings.copyWith(streamingQuality: pref));

  Future<void> setPreferLosslessDownloads(bool value) =>
      updateSettings(_settings.copyWith(preferLosslessDownloads: value));

  Future<void> setCrossfadeSeconds(int seconds) =>
      updateSettings(_settings.copyWith(crossfadeSeconds: seconds.clamp(0, 12)));

  Future<void> setPlaybackSpeed(double speed) async {
    final clamped = (speed * 20).round() / 20.0;
    await updateSettings(
      _settings.copyWith(playbackSpeed: clamped.clamp(0.5, 2.0)),
    );
  }

  Future<void> setEqEnabled(bool enabled) =>
      updateSettings(_settings.copyWith(eqEnabled: enabled));

  Future<void> selectEqPreset(EqPreset preset) {
    return updateSettings(
      _settings.copyWith(
        eqEnabled: true,
        eqPreset: preset,
        eqBandsDb: List<double>.from(preset.bandsDb),
      ),
    );
  }

  Future<void> setEqBand(int index, double gainDb) {
    final bands = List<double>.from(_settings.eqBandsDb);
    if (index < 0 || index >= bands.length) return Future.value();
    bands[index] = gainDb.clamp(-12.0, 12.0);
    return updateSettings(
      _settings.copyWith(
        eqEnabled: true,
        eqPreset: EqPreset.custom,
        eqBandsDb: bands,
      ),
    );
  }

  Future<void> setCacheLimitMb(int mb) =>
      updateSettings(_settings.copyWith(cacheLimitMb: mb));

  Future<void> setEnableInternetArchive(bool enabled) =>
      updateSettings(_settings.copyWith(enableInternetArchive: enabled));

  Future<void> setOfflineModeOnly(bool enabled) =>
      updateSettings(_settings.copyWith(offlineModeOnly: enabled));

  Future<void> _applyAudioSettings() async {
    await _audioHandler.applyEqualizer(
      enabled: _settings.eqEnabled,
      tenBandDb: _settings.eqBandsDb,
    );
    try {
      await _audioHandler.setSpeed(_settings.playbackSpeed);
    } catch (_) {}
  }

  Future<bool> saveAndTestSubsonic({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    _testingSubsonic = true;
    _subsonicStatusMessage = null;
    notifyListeners();

    final candidate = SubsonicConfig(
      serverUrl: serverUrl.trim(),
      username: username.trim(),
      password: password,
      enabled: true,
    );

    try {
      final serverName = await _subsonic.ping(candidate);
      _subsonicConfig = candidate.copyWith(serverName: serverName);
      await _storage.saveSubsonicConfig(_subsonicConfig);
      _subsonicStatusMessage = 'Connected to $serverName';
      _testingSubsonic = false;
      notifyListeners();
      return true;
    } catch (e) {
      _subsonicStatusMessage = e.toString().replaceFirst('Exception: ', '');
      _testingSubsonic = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnectSubsonic() async {
    _subsonicConfig = const SubsonicConfig();
    _subsonicStatusMessage = null;
    await _storage.saveSubsonicConfig(_subsonicConfig);
    notifyListeners();
  }

  Future<void> refreshStorageStats() async {
    _storageBreakdown = await _downloads.computeStorageUsage();
    notifyListeners();
  }

  Future<void> clearCachePreservingDownloads() async {
    await _downloads.clearCachePreservingDownloads();
    await refreshStorageStats();
  }
}
