import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/dashboard_data.dart';

/// Concise Performance Snapshot section.
class PerformanceSnapshotSection extends StatelessWidget {
  const PerformanceSnapshotSection({
    super.key,
    required this.metrics,
  });

  final List<PerformanceMetric> metrics;

  @override
  Widget build(BuildContext context) {
    return OrbitCard(
      title: 'Performance Snapshot',
      subtitle: 'Key SLA benchmarks and compliance tracking',
      titleIcon: Icons.insights_rounded,
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 550;

          if (isWide) {
            return Wrap(
              spacing: OrbitSpacing.md,
              runSpacing: OrbitSpacing.md,
              children: metrics.map((metric) {
                final cardWidth =
                    (constraints.maxWidth - OrbitSpacing.md) / 2 - 1;
                return SizedBox(
                  width: cardWidth,
                  child: _buildMetricTile(metric),
                );
              }).toList(),
            );
          }

          return Column(
            children: metrics.map((metric) {
              return Padding(
                padding: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                child: _buildMetricTile(metric),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _buildMetricTile(PerformanceMetric metric) {
    Color progressColor;
    switch (metric.variant) {
      case OrbitBadgeVariant.critical:
        progressColor = OrbitColors.critical;
        break;
      case OrbitBadgeVariant.warning:
        progressColor = OrbitColors.sunset;
        break;
      case OrbitBadgeVariant.secondary:
        progressColor = OrbitColors.tealIlluminate;
        break;
      case OrbitBadgeVariant.success:
        progressColor = OrbitColors.lime;
        break;
      case OrbitBadgeVariant.primary:
      case OrbitBadgeVariant.info:
      default:
        progressColor = OrbitColors.blueHorizon;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  metric.title,
                  style: OrbitTypography.bodySmall(
                    color: OrbitColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              OrbitBadge(
                label: metric.statusLabel,
                variant: metric.variant,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  metric.value,
                  style: OrbitTypography.kpiValue(
                    fontSize: 22,
                    color: OrbitColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: OrbitSpacing.xs),
              Expanded(
                child: Text(
                  metric.benchmark,
                  style: OrbitTypography.bodySmall(
                    color: OrbitColors.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          ClipRRect(
            borderRadius: OrbitSpacing.borderRadiusFull,
            child: LinearProgressIndicator(
              value: metric.progress.clamp(0.0, 1.0),
              backgroundColor: OrbitColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}
