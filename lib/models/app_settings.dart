import '../theme/cutietest_theme.dart';

enum StreamingQualityPref {
  maxHiRes('Max Hi-Res (Lossless when available)'),
  high320('High (320 kbps)'),
  balanced('Balanced (Data Saver)');

  const StreamingQualityPref(this.label);
  final String label;

  static StreamingQualityPref fromName(String? name) {
    return StreamingQualityPref.values.firstWhere(
      (e) => e.name == name,
      orElse: () => StreamingQualityPref.maxHiRes,
    );
  }
}

enum EqPreset {
  flat('Flat (Studio Reference)', [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
  audiophile('Audiophile Clarity', [1.5, 1.0, 0.5, 0, 0.5, 1.5, 2.5, 3.0, 2.5, 2.0]),
  bassBoost('Deep Sub Bass', [5.5, 4.5, 3.0, 1.5, 0, 0, 0.5, 1.0, 1.5, 1.0]),
  vocalGlow('Vocal Glow', [-1.5, -1.0, 0, 2.0, 3.5, 3.5, 2.0, 0.5, 0, -0.5]),
  electronic('Electronic Club', [4.5, 3.5, 1.0, -1.0, 0, 1.5, 2.5, 3.5, 4.0, 3.0]),
  lateNight('Late Night Warm', [2.5, 2.0, 1.0, 0.5, 0, -0.5, -1.0, -1.5, -2.0, -2.5]),
  acoustic('Acoustic Intimate', [1.0, 1.5, 2.0, 1.0, 1.5, 2.0, 2.5, 2.0, 1.5, 1.0]),
  custom('Custom', [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]);

  const EqPreset(this.label, this.bandsDb);
  final String label;
  final List<double> bandsDb;

  static EqPreset fromName(String? name) {
    return EqPreset.values.firstWhere(
      (e) => e.name == name,
      orElse: () => EqPreset.audiophile,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.accentPreset = AccentPreset.emerald,
    this.dynamicAlbumAccent = true,
    this.glassIntensity = GlassIntensity.liquid,
    this.streamingQuality = StreamingQualityPref.maxHiRes,
    this.preferLosslessDownloads = true,
    this.crossfadeSeconds = 0,
    this.playbackSpeed = 1.0,
    this.eqEnabled = false,
    this.eqPreset = EqPreset.audiophile,
    this.eqBandsDb = const [1.5, 1.0, 0.5, 0, 0.5, 1.5, 2.5, 3.0, 2.5, 2.0],
    this.cacheLimitMb = 512,
    this.enableInternetArchive = true,
    this.offlineModeOnly = false,
  });

  final AccentPreset accentPreset;
  final bool dynamicAlbumAccent;
  final GlassIntensity glassIntensity;
  final StreamingQualityPref streamingQuality;
  final bool preferLosslessDownloads;
  final int crossfadeSeconds;
  final double playbackSpeed;
  final bool eqEnabled;
  final EqPreset eqPreset;
  final List<double> eqBandsDb;
  final int cacheLimitMb;
  final bool enableInternetArchive;
  final bool offlineModeOnly;

  static const List<String> eqBandLabels = [
    '32',
    '64',
    '125',
    '250',
    '500',
    '1k',
    '2k',
    '4k',
    '8k',
    '16k',
  ];

  AppSettings copyWith({
    AccentPreset? accentPreset,
    bool? dynamicAlbumAccent,
    GlassIntensity? glassIntensity,
    StreamingQualityPref? streamingQuality,
    bool? preferLosslessDownloads,
    int? crossfadeSeconds,
    double? playbackSpeed,
    bool? eqEnabled,
    EqPreset? eqPreset,
    List<double>? eqBandsDb,
    int? cacheLimitMb,
    bool? enableInternetArchive,
    bool? offlineModeOnly,
  }) {
    return AppSettings(
      accentPreset: accentPreset ?? this.accentPreset,
      dynamicAlbumAccent: dynamicAlbumAccent ?? this.dynamicAlbumAccent,
      glassIntensity: glassIntensity ?? this.glassIntensity,
      streamingQuality: streamingQuality ?? this.streamingQuality,
      preferLosslessDownloads:
          preferLosslessDownloads ?? this.preferLosslessDownloads,
      crossfadeSeconds: crossfadeSeconds ?? this.crossfadeSeconds,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      eqEnabled: eqEnabled ?? this.eqEnabled,
      eqPreset: eqPreset ?? this.eqPreset,
      eqBandsDb: eqBandsDb ?? this.eqBandsDb,
      cacheLimitMb: cacheLimitMb ?? this.cacheLimitMb,
      enableInternetArchive:
          enableInternetArchive ?? this.enableInternetArchive,
      offlineModeOnly: offlineModeOnly ?? this.offlineModeOnly,
    );
  }

  Map<String, dynamic> toJson() => {
        'accentPreset': accentPreset.name,
        'dynamicAlbumAccent': dynamicAlbumAccent,
        'glassIntensity': glassIntensity.name,
        'streamingQuality': streamingQuality.name,
        'preferLosslessDownloads': preferLosslessDownloads,
        'crossfadeSeconds': crossfadeSeconds,
        'playbackSpeed': playbackSpeed,
        'eqEnabled': eqEnabled,
        'eqPreset': eqPreset.name,
        'eqBandsDb': eqBandsDb,
        'cacheLimitMb': cacheLimitMb,
        'enableInternetArchive': enableInternetArchive,
        'offlineModeOnly': offlineModeOnly,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawBands = (json['eqBandsDb'] as List<dynamic>?)
        ?.map((e) => (e as num).toDouble())
        .toList();
    return AppSettings(
      accentPreset: AccentPreset.fromName(json['accentPreset']?.toString()),
      dynamicAlbumAccent: json['dynamicAlbumAccent'] != false,
      glassIntensity: GlassIntensity.fromName(json['glassIntensity']?.toString()),
      streamingQuality:
          StreamingQualityPref.fromName(json['streamingQuality']?.toString()),
      preferLosslessDownloads: json['preferLosslessDownloads'] != false,
      crossfadeSeconds: (json['crossfadeSeconds'] as num?)?.toInt() ?? 0,
      playbackSpeed: (json['playbackSpeed'] as num?)?.toDouble() ?? 1.0,
      eqEnabled: json['eqEnabled'] == true,
      eqPreset: EqPreset.fromName(json['eqPreset']?.toString()),
      eqBandsDb: rawBands != null && rawBands.length == 10
          ? rawBands
          : EqPreset.audiophile.bandsDb,
      cacheLimitMb: (json['cacheLimitMb'] as num?)?.toInt() ?? 512,
      enableInternetArchive: json['enableInternetArchive'] != false,
      offlineModeOnly: json['offlineModeOnly'] == true,
    );
  }
}
