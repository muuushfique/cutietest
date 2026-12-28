import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/cutietest_theme.dart';

class ArtworkImage extends StatelessWidget {
  const ArtworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.fallbackSeed,
    this.fit = BoxFit.cover,
  });

  final String? url;
  final double? width;
  final double? height;
  final double borderRadius;
  final String? fallbackSeed;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final seedHash = (fallbackSeed ?? url ?? 'cutietest').hashCode.abs();
    final hue1 = (seedHash % 360).toDouble();
    final hue2 = (hue1 + 55) % 360;

    final placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromAHSL(1, hue1, 0.48, 0.22).toColor(),
            HSLColor.fromAHSL(1, hue2, 0.42, 0.14).toColor(),
            CutietestColors.obsidianCard,
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 0.7,
        ),
      ),
      child: Center(
        child: Icon(
          LucideIcons.music2,
          size: ((width ?? 48) * 0.36).clamp(16, 48),
          color: Colors.white.withValues(alpha: 0.48),
        ),
      ),
    );

    if (url == null || url!.trim().isEmpty) {
      return placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CachedNetworkImage(
        imageUrl: url!,
        width: width,
        height: height,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 180),
        fadeOutDuration: const Duration(milliseconds: 100),
        imageBuilder: (context, provider) => DecoratedBox(
          decoration: BoxDecoration(
            color: CutietestColors.obsidianCard,
            image: DecorationImage(image: provider, fit: fit),
          ),
        ),
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => placeholder,
      ),
    );
  }
}
