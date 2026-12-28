import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/settings_provider.dart';
import '../theme/cutiepy_theme.dart';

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
                  baseTint.withValues(alpha: (fill * 1.45).clamp(0.0, 0.45)),
                  Colors.white.withValues(alpha: (fill * 0.55).clamp(0.0, 0.25)),
                  Colors.black.withValues(alpha: 0.28),
                ],
                stops: const [0.0, 0.45, 1.0],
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
        (widget.active ? accent : CutiepyColors.textPrimary);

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
                  ? CutiepyColors.textMuted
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
                  vertical: widget.compact ? 9 : 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent,
                      Color.lerp(accent, Colors.white, 0.18) ?? accent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        size: widget.compact ? 16 : 18,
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
                  vertical: widget.compact ? 8.5 : 11.5,
                ),
                showShadow: false,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        size: widget.compact ? 15 : 17,
                        color: CutiepyColors.textPrimary,
                      ),
                      const SizedBox(width: 7),
                    ],
                    Text(
                      widget.label,
                      style: TextStyle(
                        color: CutiepyColors.textPrimary,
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
    this.intensity = 0.28,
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
          child: ColoredBox(color: CutiepyColors.obsidian),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.55, -0.85),
                  radius: 1.25,
                  colors: [
                    primary.withValues(alpha: intensity),
                    secondary.withValues(alpha: intensity * 0.40),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.42, 0.82],
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.75, -0.58),
                  radius: 0.95,
                  colors: [
                    secondary.withValues(alpha: intensity * 0.55),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.72],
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

class GlassBottomNavItem {
  const GlassBottomNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class GlassBottomNavPill extends StatelessWidget {
  const GlassBottomNavPill({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<GlassBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.select<SettingsProvider, Color>((s) => s.accentColor);

    return GlassContainer(
      height: 66,
      borderRadius: 34,
      padding: const EdgeInsets.all(6),
      fillOpacity: 0.11,
      borderOpacity: 0.22,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / items.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                left: currentIndex * slotWidth,
                top: 0,
                bottom: 0,
                width: slotWidth,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        accent.withValues(alpha: 0.28),
                        Colors.white.withValues(alpha: 0.12),
                      ],
                    ),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.42),
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.18),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: List.generate(items.length, (i) {
                  final item = items[i];
                  final selected = i == currentIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onTap(i);
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedScale(
                            scale: selected ? 1.08 : 1.0,
                            duration: const Duration(milliseconds: 220),
                            child: Icon(
                              selected ? item.activeIcon : item.icon,
                              size: 21,
                              color: selected
                                  ? Colors.white
                                  : CutiepyColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected
                                  ? Colors.white
                                  : CutiepyColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}
