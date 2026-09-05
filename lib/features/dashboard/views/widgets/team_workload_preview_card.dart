import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../workload/view_models/workload_view_model.dart';
import '../../../workload/views/widgets/assign_task_modal.dart';

/// Compact Team Workload & Capacity management preview card on the Manager Command Centre.
class TeamWorkloadPreviewCard extends StatelessWidget {
  const TeamWorkloadPreviewCard({
    super.key,
    required this.viewModel,
    required this.onViewWorkloadCentre,
  });

  final WorkloadViewModel viewModel;
  final VoidCallback onViewWorkloadCentre;

  @override
  Widget build(BuildContext context) {
    final summary = viewModel.summaryMetrics;

    return OrbitCard(
      title: 'Team Workload & Capacity',
      subtitle:
          'Departmental task distribution and throughput',
      titleIcon: Icons.groups_outlined,
      headerAction: const OrbitBadge(
        label: 'Manager Role',
        variant: OrbitBadgeVariant.secondary,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 4-Stat 2x2 Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: OrbitSpacing.sm,
            mainAxisSpacing: OrbitSpacing.sm,
            childAspectRatio: 2.3,
            children: [
              _buildMetricTile(
                label: 'Near/Over Capacity',
                value: '${summary.staffNearOverCapacity}',
                badge: '2 Staff',
                variant: OrbitBadgeVariant.critical,
              ),
              _buildMetricTile(
                label: 'Overdue Tasks',
                value: '${summary.overdueTeamTasks}',
                badge: 'Triage',
                variant: OrbitBadgeVariant.warning,
              ),
              _buildMetricTile(
                label: 'Unassigned',
                value: '${summary.unassignedTasks}',
                badge: 'Queue',
                variant: OrbitBadgeVariant.primary,
              ),
              _buildMetricTile(
                label: 'Due This Wk',
                value: '${summary.tasksDueThisWeek}',
                badge: 'Active',
                variant: OrbitBadgeVariant.secondary,
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Capacity Highlights Row
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.sm),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border, width: 1),
            ),
            child: Row(
              children: [
                // Highest Workload
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: OrbitColors.critical,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Highest: ${summary.highestWorkloadStaff} · ${summary.highestWorkloadPercentage}%',
                          style: OrbitTypography.bodySmall(
                            color: OrbitColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ).copyWith(fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: OrbitSpacing.xs),

                // Available Capacity
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: OrbitColors.lime,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Available: ${summary.availableCapacityStaff} · ${summary.availableCapacityPercentage}%',
                          style: OrbitTypography.bodySmall(
                            color: OrbitColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ).copyWith(fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Action Buttons Footer Row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => AssignTaskModal.show(context, viewModel),
                  icon: const Icon(Icons.add_rounded, size: 14),
                  label: const Text('+ Assign Task'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    side: const BorderSide(color: OrbitColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    textStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onViewWorkloadCentre,
                  icon: const Icon(Icons.open_in_new_rounded, size: 14),
                  label: const Text('View Team Workload'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    textStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required String badge,
    required OrbitBadgeVariant variant,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.sm,
        vertical: OrbitSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: OrbitTypography.bodySmall(
                    color: OrbitColors.textMuted,
                  ).copyWith(fontSize: 11, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              OrbitBadge(label: badge, variant: variant),
            ],
          ),
          Text(
            value,
            style: OrbitTypography.kpiValue(
              fontSize: 18,
              color: OrbitColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
