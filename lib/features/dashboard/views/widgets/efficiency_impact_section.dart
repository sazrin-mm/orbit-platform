import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/dashboard_data.dart';

/// Efficiency & ORBIT Impact preview section.
class EfficiencyImpactSection extends StatelessWidget {
  const EfficiencyImpactSection({
    super.key,
    required this.impactData,
  });

  final EfficiencyImpactData impactData;

  @override
  Widget build(BuildContext context) {
    return OrbitCard(
      title: 'Efficiency & ORBIT Impact',
      subtitle:
          'Quantified administrative productivity and governance transformation',
      titleIcon: Icons.bolt_rounded,
      headerAction: const OrbitBadge(
        label: 'Illustrative Prototype Data',
        variant: OrbitBadgeVariant.secondary,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Prototype Disclaimer Banner
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.md,
              vertical: OrbitSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(
                color: const Color(0xFFBFDBFE),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: OrbitColors.blueHorizon,
                ),
                const SizedBox(width: OrbitSpacing.xs),
                Expanded(
                  child: Text(
                    impactData.disclaimer,
                    style: OrbitTypography.bodySmall(
                      color: OrbitColors.blueHorizon,
                      fontWeight: FontWeight.w500,
                    ).copyWith(fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Three Impact Metric Tiles
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 650;
              final isMedium = constraints.maxWidth > 380;
              final crossAxisCount = isWide ? 3 : (isMedium ? 2 : 1);

              return GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: OrbitSpacing.md,
                  mainAxisSpacing: OrbitSpacing.sm,
                  mainAxisExtent: 96,
                ),
                children: [
                  _buildImpactTile(
                    title: 'Admin Hours Released',
                    value: impactData.adminHoursReleased,
                    subtitle: 'Manual workflow automation',
                    accentColor: OrbitColors.tealIlluminate,
                    icon: Icons.hourglass_bottom_rounded,
                  ),
                  _buildImpactTile(
                    title: 'Labour Value Released',
                    value: impactData.estimatedLabourValue,
                    subtitle: 'Reallocated academic effort',
                    accentColor: OrbitColors.blueHorizon,
                    icon: Icons.savings_outlined,
                  ),
                  _buildImpactTile(
                    title: 'ORBIT Governance ROI',
                    value: impactData.orbitRoi,
                    subtitle: 'Turnaround acceleration',
                    accentColor: OrbitColors.muniraViolet,
                    icon: Icons.trending_up_rounded,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildImpactTile({
    required String title,
    required String value,
    required String subtitle,
    required Color accentColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.md,
        vertical: OrbitSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.xs + 2),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: OrbitSpacing.borderRadiusMd,
            ),
            child: Icon(icon, size: 20, color: accentColor),
          ),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: OrbitTypography.bodySmall(
                    color: OrbitColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ).copyWith(fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: OrbitTypography.kpiValue(
                    fontSize: 20,
                    color: OrbitColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: OrbitTypography.bodySmall(
                    color: OrbitColors.textDisabled,
                  ).copyWith(fontSize: 10.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
