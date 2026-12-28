import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

enum AccentPreset {
  emerald('Emerald Pulse', Color(0xFF1ED760), Color(0xFF10B981)),
  cutieRose('Cutietest Rose', Color(0xFFFF5C93), Color(0xFFD946EF)),
  auroraViolet('Aurora Violet', Color(0xFFA78BFA), Color(0xFF6366F1)),
  glacierCyan('Glacier Cyan', Color(0xFF38BDF8), Color(0xFF06B6D4)),
  amberGold('Amber Gold', Color(0xFFFBBF24), Color(0xFFF97316));

  const AccentPreset(this.label, this.primary, this.secondary);

  final String label;
  final Color primary;
  final Color secondary;

  static AccentPreset fromName(String? name) {
    return AccentPreset.values.firstWhere(
      (e) => e.name == name,
      orElse: () => AccentPreset.emerald,
    );
  }
}

enum GlassIntensity {
  subtle('Subtle', 14.0, 0.06, 0.16),
  liquid('Liquid Glass', 24.0, 0.09, 0.24),
  ultraFrost('Ultra Frost', 34.0, 0.13, 0.30);

  const GlassIntensity(
    this.label,
    this.blurSigma,
    this.fillOpacity,
    this.borderOpacity,
  );

  final String label;
  final double blurSigma;
  final double fillOpacity;
  final double borderOpacity;

  static GlassIntensity fromName(String? name) {
    return GlassIntensity.values.firstWhere(
      (e) => e.name == name,
      orElse: () => GlassIntensity.liquid,
    );
  }
}

class CutietestColors {
  static const Color obsidian = Color(0xFF08080C);
  static const Color obsidianElevated = Color(0xFF111118);
  static const Color obsidianCard = Color(0xFF171721);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFA1A1B5);
  static const Color textMuted = Color(0xFF6E6E82);
  static const Color losslessGold = Color(0xFFFCD34D);
  static const Color hiResMint = Color(0xFF34D399);
  static const Color danger = Color(0xFFFF5A79);
}

class CutietestTheme {
  static ThemeData buildTheme({
    required Color accentColor,
    required Color secondaryColor,
  }) {
    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.dark().textTheme,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: CutietestColors.obsidian,
      canvasColor: CutietestColors.obsidian,
      colorScheme: ColorScheme.dark(
        primary: accentColor,
        secondary: secondaryColor,
        surface: CutietestColors.obsidianElevated,
        onPrimary: Colors.black,
        onSecondary: Colors.white,
        onSurface: CutietestColors.textPrimary,
        error: CutietestColors.danger,
      ),
      textTheme: baseText.copyWith(
        displayLarge: baseText.displayLarge?.copyWith(
          color: CutietestColors.textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.1,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          color: CutietestColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          color: CutietestColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          color: CutietestColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          color: CutietestColors.textPrimary,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: CutietestColors.textSecondary,
        ),
        labelMedium: baseText.labelMedium?.copyWith(
          color: CutietestColors.textSecondary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: CutietestColors.textPrimary,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: CutietestColors.textPrimary,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.16),
        thumbColor: CutietestColors.textPrimary,
        overlayColor: accentColor.withValues(alpha: 0.22),
        trackHeight: 3.5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1C1C28),
        contentTextStyle: baseText.bodyMedium?.copyWith(
          color: CutietestColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }
}
