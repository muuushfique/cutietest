class LyricLine {
  const LyricLine({
    required this.timestamp,
    required this.text,
  });

  final Duration timestamp;
  final String text;
}

class LyricsResult {
  const LyricsResult({
    required this.trackId,
    this.syncedLines = const [],
    this.plainLyrics,
    this.isInstrumental = false,
    this.source = 'LRCLIB',
  });

  final String trackId;
  final List<LyricLine> syncedLines;
  final String? plainLyrics;
  final bool isInstrumental;
  final String source;

  bool get hasSynced => syncedLines.isNotEmpty;
  bool get hasPlain => plainLyrics != null && plainLyrics!.trim().isNotEmpty;
  bool get isEmpty => !hasSynced && !hasPlain && !isInstrumental;
}
