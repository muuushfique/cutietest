import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/track.dart';
import '../theme/cutietest_theme.dart';

class QualityBadge extends StatelessWidget {
  const QualityBadge({
    super.key,
    required this.track,
    this.isOffline = false,
    this.expanded = false,
  });

  final Track track;
  final bool isOffline;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final tier = track.qualityTier;
    final Color badgeColor;
    final String label;

    switch (tier) {
      case AudioQualityTier.hiResLossless:
        badgeColor = CutietestColors.losslessGold;
        label = expanded ? track.qualitySummary : 'HI-RES';
      case AudioQualityTier.lossless:
        badgeColor = CutietestColors.hiResMint;
        label = expanded ? track.qualitySummary : track.format.toUpperCase();
      case AudioQualityTier.high:
        badgeColor = CutietestColors.textSecondary;
        label = expanded ? track.qualitySummary : '320K';
      case AudioQualityTier.standard:
        badgeColor = CutietestColors.textMuted;
        label = expanded ? track.qualitySummary : track.format.toUpperCase();
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? 10 : 6,
        vertical: expanded ? 4.5 : 2,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: badgeColor.withValues(alpha: 0.14),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.42),
          width: 0.75,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tier == AudioQualityTier.hiResLossless ||
              tier == AudioQualityTier.lossless) ...[
            Icon(
              LucideIcons.audioWaveform,
              size: expanded ? 12 : 10,
              color: badgeColor,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            isOffline && expanded ? 'OFFLINE • $label' : label,
            style: TextStyle(
              color: badgeColor,
              fontSize: expanded ? 11 : 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.45,
            ),
          ),
        ],
      ),
    );
  }
}
