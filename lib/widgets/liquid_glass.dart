import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/settings_provider.dart';
import '../theme/cutietest_theme.dart';

class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.tintColor,
    this.blurSigma,
    this.fillOpacity,
    this.borderOpacity,
    this.showShadow = true,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final Color? tintColor;
  final double? blurSigma;
  final double? fillOpacity;
  final double? borderOpacity;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final glass = context.select<SettingsProvider, GlassIntensity>(
      (s) => s.settings.glassIntensity,
    );
    final sigma = blurSigma ?? glass.blurSigma;
    final fill = fillOpacity ?? glass.fillOpacity;
    final border = borderOpacity ?? glass.borderOpacity;
    final baseTint = tintColor ?? Colors.white;

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.36),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  baseTint.withValues(alpha: (fill * 1.35).clamp(0.0, 0.42)),
                  Colors.white.withValues(alpha: (fill * 0.48).clamp(0.0, 0.22)),
                  const Color(0xFF121216).withValues(alpha: 0.62),
                ],
                stops: const [0.0, 0.42, 1.0],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: border),
                width: 0.85,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class GlassIconButton extends StatefulWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.iconSize = 20,
    this.iconColor,
    this.tintColor,
    this.active = false,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color? iconColor;
  final Color? tintColor;
  final bool active;
  final String? tooltip;

  @override
  State<GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<GlassIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = context.select<SettingsProvider, Color>((s) => s.accentColor);
    final effectiveTint =
        widget.tintColor ?? (widget.active ? accent : Colors.white);
    final effectiveIconColor = widget.iconColor ??
        (widget.active ? accent : CutietestColors.textPrimary);

    final btn = GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: GlassContainer(
          width: widget.size,
          height: widget.size,
          borderRadius: widget.size / 2,
          tintColor: effectiveTint,
          fillOpacity: widget.active ? 0.22 : null,
          borderOpacity: widget.active ? 0.38 : null,
          showShadow: false,
          child: Center(
            child: Icon(
              widget.icon,
              size: widget.iconSize,
              color: widget.onTap == null
                  ? CutietestColors.textMuted
                  : effectiveIconColor,
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: btn);
    }
    return btn;
  }
}

class GlassPillButton extends StatefulWidget {
  const GlassPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.primary = false,
    this.compact = false,
    this.accentOverride,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool primary;
  final bool compact;
  final Color? accentOverride;

  @override
  State<GlassPillButton> createState() => _GlassPillButtonState();
}

class _GlassPillButtonState extends State<GlassPillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentOverride ??
        context.select<SettingsProvider, Color>((s) => s.accentColor);

    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.primary
            ? Container(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compact ? 14 : 20,
                  vertical: widget.compact ? 8 : 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: accent,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        size: widget.compact ? 15 : 18,
                        color: Colors.black,
                      ),
                      const SizedBox(width: 7),
                    ],
                    Text(
                      widget.label,
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w700,
                        fontSize: widget.compact ? 12.5 : 14,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ],
                ),
              )
            : GlassContainer(
                borderRadius: 999,
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compact ? 14 : 18,
                  vertical: widget.compact ? 7.5 : 11,
                ),
                showShadow: false,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        size: widget.compact ? 15 : 17,
                        color: CutietestColors.textPrimary,
                      ),
                      const SizedBox(width: 7),
                    ],
                    Text(
                      widget.label,
                      style: TextStyle(
                        color: CutietestColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: widget.compact ? 12.5 : 13.5,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class AmbientAuroraBackground extends StatelessWidget {
  const AmbientAuroraBackground({
    super.key,
    required this.child,
    this.intensity = 0.26,
    this.primaryOverride,
    this.secondaryOverride,
  });

  final Widget child;
  final double intensity;
  final Color? primaryOverride;
  final Color? secondaryOverride;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final primary = primaryOverride ?? settings.ambientPrimary;
    final secondary = secondaryOverride ?? settings.ambientSecondary;

    return Stack(
      children: [
        const Positioned.fill(
          child: ColoredBox(color: Color(0xFF121212)),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: const Alignment(0, 0.35),
                  colors: [
                    primary.withValues(alpha: intensity),
                    secondary.withValues(alpha: intensity * 0.32),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Spotify's iconic `||\` slanted library books icon.
class SpotifyLibraryIcon extends StatelessWidget {
  const SpotifyLibraryIcon({
    super.key,
    required this.color,
    this.filled = false,
    this.size = 24,
  });

  final Color color;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SpotifyLibraryPainter(color: color, filled: filled),
    );
  }
}

class _SpotifyLibraryPainter extends CustomPainter {
  _SpotifyLibraryPainter({required this.color, required this.filled});
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = filled ? 2.6 : 2.1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    canvas.drawLine(Offset(w * 0.18, h * 0.16), Offset(w * 0.18, h * 0.84), paint);
    canvas.drawLine(Offset(w * 0.44, h * 0.16), Offset(w * 0.44, h * 0.84), paint);
    canvas.drawLine(Offset(w * 0.64, h * 0.18), Offset(w * 0.86, h * 0.82), paint);
  }

  @override
  bool shouldRepaint(covariant _SpotifyLibraryPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.filled != filled;
}

/// iOS 26 Liquid Glass Split Bottom Navigation Bar matching Spotify / Spotishit:
/// [ Home  |  Your Library ]   ( Search )
class SplitLiquidGlassNavBar extends StatelessWidget {
  const SplitLiquidGlassNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  /// 0 = Home, 1 = Library, 2 = Search
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.select<SettingsProvider, Color>((s) => s.accentColor);
    final isSearchActive = currentIndex == 2;

    return Row(
      children: [
        // Left Liquid Glass Pill: Home + Your Library
        Expanded(
          child: GlassContainer(
            height: 60,
            borderRadius: 30,
            fillOpacity: 0.11,
            borderOpacity: 0.20,
            padding: const EdgeInsets.all(5),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final half = constraints.maxWidth / 2;
                final showPill = currentIndex == 0 || currentIndex == 1;
                return Stack(
                  children: [
                    if (showPill)
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        left: currentIndex == 0 ? 0 : half,
                        top: 0,
                        bottom: 0,
                        width: half,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(25),
                            color: Colors.white.withValues(alpha: 0.13),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                              width: 0.7,
                            ),
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: _navHit(
                            onTap: () => onTap(0),
                            child: Icon(
                              currentIndex == 0
                                  ? Icons.home_filled
                                  : Icons.home_outlined,
                              size: 26,
                              color: currentIndex == 0
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _navHit(
                            onTap: () => onTap(1),
                            child: SpotifyLibraryIcon(
                              size: 23,
                              filled: currentIndex == 1,
                              color: currentIndex == 1
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Detached Floating Liquid Glass Search Orb (iOS 26 style!)
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap(2);
          },
          child: AnimatedScale(
            scale: isSearchActive ? 1.04 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: GlassContainer(
              width: 60,
              height: 60,
              borderRadius: 30,
              tintColor: isSearchActive ? accent : Colors.white,
              fillOpacity: isSearchActive ? 0.20 : 0.11,
              borderOpacity: isSearchActive ? 0.42 : 0.22,
              child: Center(
                child: Icon(
                  LucideIcons.search,
                  size: 24,
                  color: isSearchActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.80),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _navHit({required VoidCallback onTap, required Widget child}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Center(child: child),
    );
  }
}
