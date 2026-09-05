import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import 'orbit_badge.dart';

/// Section Header component for dashboard areas.
class OrbitSectionHeader extends StatelessWidget {
  const OrbitSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.badgeLabel,
    this.badgeVariant = OrbitBadgeVariant.neutral,
    this.action,
  });

  final String title;
  final String? subtitle;
  final String? badgeLabel;
  final OrbitBadgeVariant badgeVariant;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: OrbitSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: OrbitTypography.sectionTitle(),
                    ),
                    if (badgeLabel != null) ...[
                      const SizedBox(width: OrbitSpacing.xs),
                      OrbitBadge(
                        label: badgeLabel!,
                        variant: badgeVariant,
                      ),
                    ],
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: OrbitTypography.bodySmall(
                      color: OrbitColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
