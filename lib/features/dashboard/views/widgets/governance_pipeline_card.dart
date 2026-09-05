import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/dashboard_data.dart';

/// Compact horizontal presentation for the 7-stage Governance & Execution Pipeline (Revision 06A).
class GovernancePipelineCard extends StatelessWidget {
  const GovernancePipelineCard({
    super.key,
    required this.stages,
    required this.onNavigateToRoute,
    required this.onShowM03Handoff,
  });

  final List<GovernancePipelineStage> stages;
  final ValueChanged<String> onNavigateToRoute;
  final VoidCallback onShowM03Handoff;

  @override
  Widget build(BuildContext context) {
    final totalCases = stages.fold(0, (sum, s) => sum + s.count);

    return OrbitCard(
      title: 'Governance & Execution Pipeline',
      subtitle: 'PGC & MJPAU committee governance milestones, decision checkpoints & operational handoff',
      titleIcon: Icons.account_tree_rounded,
      headerAction: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OrbitBadge(
            label: '$totalCases Governance Cases',
            variant: OrbitBadgeVariant.primary,
          ),
          const SizedBox(width: OrbitSpacing.xs),
          TextButton.icon(
            onPressed: () => onNavigateToRoute('pgc'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sm, vertical: 0),
              visualDensity: VisualDensity.compact,
              foregroundColor: OrbitColors.blueHorizon,
            ),
            icon: const Icon(Icons.open_in_new_rounded, size: 14),
            label: const Text('Open Governance Centre (M03)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          // Responsive columns: 7 columns on very wide desktop, 4 on medium, 2 or 1 on narrow
          final crossAxisCount = width >= 1100
              ? 7
              : width >= 750
                  ? 4
                  : width >= 450
                      ? 2
                      : 1;

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: stages.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: OrbitSpacing.xs + 2,
              mainAxisSpacing: OrbitSpacing.xs + 2,
              mainAxisExtent: 82,
            ),
            itemBuilder: (context, index) {
              final stage = stages[index];
              return _CompactGovernanceStageTile(
                stage: stage,
                stepNumber: index + 1,
                onTap: () => onNavigateToRoute(stage.targetRoute),
              );
            },
          );
        },
      ),
    );
  }
}

class _CompactGovernanceStageTile extends StatelessWidget {
  const _CompactGovernanceStageTile({
    required this.stage,
    required this.stepNumber,
    required this.onTap,
  });

  final GovernancePipelineStage stage;
  final int stepNumber;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: OrbitSpacing.borderRadiusMd,
        hoverColor: OrbitColors.surfaceSubdued.withValues(alpha: 0.8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: OrbitColors.surfaceSubdued,
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(
              color: stage.isM03Handoff
                  ? OrbitColors.muniraViolet.withValues(alpha: 0.25)
                  : (stage.count > 0 ? OrbitColors.blueHorizon.withValues(alpha: 0.3) : OrbitColors.border),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top Row: Step # + Badge / Count
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '0$stepNumber',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: stage.isM03Handoff ? OrbitColors.muniraViolet : OrbitColors.textMuted,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (stage.isM03Handoff)
                        Padding(
                          padding: const EdgeInsets.only(right: 3),
                          child: Icon(Icons.open_in_new_rounded, size: 10, color: OrbitColors.muniraViolet),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: stage.badgeVariant == OrbitBadgeVariant.success
                              ? OrbitColors.success.withValues(alpha: 0.15)
                              : (stage.badgeVariant == OrbitBadgeVariant.warning
                                  ? OrbitColors.warning.withValues(alpha: 0.15)
                                  : (stage.badgeVariant == OrbitBadgeVariant.violet
                                      ? OrbitColors.muniraViolet.withValues(alpha: 0.15)
                                      : OrbitColors.blueHorizon.withValues(alpha: 0.12))),
                          borderRadius: OrbitSpacing.borderRadiusFull,
                        ),
                        child: Text(
                          '${stage.count}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: stage.badgeVariant == OrbitBadgeVariant.success
                                ? OrbitColors.success
                                : (stage.badgeVariant == OrbitBadgeVariant.warning
                                    ? OrbitColors.warning
                                    : (stage.badgeVariant == OrbitBadgeVariant.violet
                                        ? OrbitColors.muniraViolet
                                        : OrbitColors.blueHorizon)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // Stage Label
              Text(
                stage.label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: OrbitColors.textPrimary,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
