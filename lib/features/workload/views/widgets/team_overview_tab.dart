import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../view_models/workload_view_model.dart';
import 'assign_task_modal.dart';

/// Tab 1: Team Capacity & Workload Overview
class TeamOverviewTab extends StatelessWidget {
  const TeamOverviewTab({
    super.key,
    required this.viewModel,
  });

  final WorkloadViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final staffList = viewModel.staffWorkloads;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Metrics Cards Row
          _buildMetricsDeck(context),

          const SizedBox(height: OrbitSpacing.xl),

          // Main Team Capacity Table Card
          OrbitCard(
            title: 'Staff Workload Distribution & Operational Capacity',
            subtitle:
                'Real-time capacity tracking, task load balancing, and active man-hours recorded',
            titleIcon: Icons.groups_outlined,
            headerAction: ElevatedButton.icon(
              onPressed: () => AssignTaskModal.show(context, viewModel),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('+ Assign Task'),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.md,
                  vertical: OrbitSpacing.xs + 2,
                ),
                elevation: 0,
              ),
            ),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                // Table
                LayoutBuilder(
                  builder: (context, constraints) {
                    const minTableWidth = 980.0;
                    final tableWidth = constraints.maxWidth > minTableWidth
                        ? constraints.maxWidth
                        : minTableWidth;

                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: tableWidth,
                        child: Column(
                          children: [
                            // Table Header
                            Container(
                              color: OrbitColors.surfaceSubdued,
                              padding: const EdgeInsets.symmetric(
                                horizontal: OrbitSpacing.lg,
                                vertical: OrbitSpacing.sm,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 22,
                                    child: Text('STAFF MEMBER & ROLE',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 9,
                                    child: Text('OPEN TASKS',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 9,
                                    child: Text('DUE SOON',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 9,
                                    child: Text('OVERDUE',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 10,
                                    child: Text('EST. HOURS',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 10,
                                    child: Text('ACT. HOURS',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 25,
                                    child: Text('CAPACITY STATUS',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  const SizedBox(width: 36),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: OrbitColors.border),

                            // Table Rows
                            ...staffList.map((staff) {
                              final isSelected =
                                  viewModel.selectedStaffId == staff.id;

                              return InkWell(
                                onTap: () {
                                  viewModel.selectStaff(
                                      isSelected ? null : staff.id);
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? OrbitColors.blueHorizon
                                        .withValues(alpha: 0.05)
                                        : Colors.transparent,
                                    border: const Border(
                                      bottom: BorderSide(
                                        color: OrbitColors.border,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.lg,
                                    vertical: OrbitSpacing.md - 2,
                                  ),
                                  child: Row(
                                    children: [
                                      // Staff Name & Role
                                      Expanded(
                                        flex: 22,
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 14,
                                              backgroundColor:
                                                  _getStaffAvatarColor(
                                                      staff.capacityPercentage),
                                              child: Text(
                                                staff.name
                                                    .split(' ')
                                                    .map((e) => e[0])
                                                    .take(2)
                                                    .join(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(
                                                width: OrbitSpacing.sm),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    staff.name,
                                                    style: OrbitTypography
                                                        .tableCell(
                                                            isBold: true),
                                                    maxLines: 1,
                                                    overflow: TextOverflow
                                                        .ellipsis,
                                                  ),
                                                  Text(
                                                    staff.role,
                                                    style: OrbitTypography
                                                        .bodySmall(
                                                      color: OrbitColors
                                                          .textMuted,
                                                    ).copyWith(fontSize: 11),
                                                    maxLines: 1,
                                                    overflow: TextOverflow
                                                        .ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Open Tasks
                                      Expanded(
                                        flex: 9,
                                        child: Text(
                                          '${staff.openTasks}',
                                          style: OrbitTypography.tableCell(
                                              isBold: true),
                                        ),
                                      ),

                                      // Due Soon
                                      Expanded(
                                        flex: 9,
                                        child: Text(
                                          '${staff.dueSoon}',
                                          style: TextStyle(
                                            color: staff.dueSoon > 0
                                                ? OrbitColors.sunset
                                                : OrbitColors.textSecondary,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),

                                      // Overdue
                                      Expanded(
                                        flex: 9,
                                        child: Text(
                                          '${staff.overdue}',
                                          style: TextStyle(
                                            color: staff.overdue > 0
                                                ? OrbitColors.critical
                                                : OrbitColors.textMuted,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),

                                      // Estimated Hours
                                      Expanded(
                                        flex: 10,
                                        child: Text(
                                          '${staff.estimatedHours}h',
                                          style:
                                              OrbitTypography.tableCell(),
                                        ),
                                      ),

                                      // Actual Hours
                                      Expanded(
                                        flex: 10,
                                        child: Text(
                                          '${staff.actualHours}h',
                                          style: OrbitTypography.tableCell(
                                              isBold: true),
                                        ),
                                      ),

                                      // Capacity Status Badge & Semantic Label
                                      Expanded(
                                        flex: 25,
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: OrbitBadge(
                                            label:
                                                '${staff.capacityPercentage}% · ${staff.capacityStatusLabel}',
                                            variant: staff.capacityVariant,
                                            showDot: true,
                                            maxLines: 1,
                                            softWrap: true,
                                          ),
                                        ),
                                      ),

                                      // Drill-down chevron
                                      SizedBox(
                                        width: 36,
                                        child: Icon(
                                          isSelected
                                              ? Icons.expand_less_rounded
                                              : Icons.expand_more_rounded,
                                          size: 18,
                                          color: OrbitColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Ownership Model Callout Banner
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border, width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 20,
                  color: OrbitColors.blueHorizon,
                ),
                const SizedBox(width: OrbitSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ORBIT Task Ownership Protocol',
                        style: OrbitTypography.bodySmall(
                          color: OrbitColors.blueHorizon,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Team Ownership + Primary Owner + Backup Owner + Manager Oversight ensuring operational continuity and zero single-point failure.',
                        style: OrbitTypography.bodySmall(
                          color: OrbitColors.textSecondary,
                        ).copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsDeck(BuildContext context) {
    final summary = viewModel.summaryMetrics;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 800;
        final crossAxisCount = isWide ? 4 : 2;

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: OrbitSpacing.md,
          mainAxisSpacing: OrbitSpacing.md,
          childAspectRatio: 2.3,
          children: [
            _buildSummaryCard(
              title: 'Staff Near / Over Capacity',
              value: '${summary.staffNearOverCapacity}',
              subtitle: 'Workload > 85%',
              badgeLabel: 'Action Required',
              badgeVariant: OrbitBadgeVariant.critical,
              icon: Icons.trending_up_rounded,
              accentColor: OrbitColors.critical,
            ),
            _buildSummaryCard(
              title: 'Overdue Team Tasks',
              value: '${summary.overdueTeamTasks}',
              subtitle: 'Triage Pending',
              badgeLabel: 'Overdue',
              badgeVariant: OrbitBadgeVariant.warning,
              icon: Icons.warning_amber_rounded,
              accentColor: OrbitColors.sunset,
            ),
            _buildSummaryCard(
              title: 'Unassigned Tasks',
              value: '${summary.unassignedTasks}',
              subtitle: 'Awaiting Allocation',
              badgeLabel: 'Queue',
              badgeVariant: OrbitBadgeVariant.primary,
              icon: Icons.assignment_late_outlined,
              accentColor: OrbitColors.blueHorizon,
            ),
            _buildSummaryCard(
              title: 'Tasks Due This Week',
              value: '${summary.tasksDueThisWeek}',
              subtitle: 'Active Cohort Tasks',
              badgeLabel: 'Schedule',
              badgeVariant: OrbitBadgeVariant.secondary,
              icon: Icons.calendar_today_rounded,
              accentColor: OrbitColors.tealIlluminate,
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required String subtitle,
    required String badgeLabel,
    required OrbitBadgeVariant badgeVariant,
    required IconData icon,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border, width: 1),
        boxShadow: OrbitSpacing.cardShadow,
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
                  title,
                  style: OrbitTypography.bodySmall(
                    color: OrbitColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, size: 16, color: accentColor),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: OrbitTypography.kpiValue(
                  fontSize: 22,
                  color: OrbitColors.textPrimary,
                ),
              ),
              OrbitBadge(label: badgeLabel, variant: badgeVariant),
            ],
          ),
        ],
      ),
    );
  }

  Color _getStaffAvatarColor(int capacity) {
    if (capacity >= 90) return OrbitColors.critical;
    if (capacity >= 80) return OrbitColors.sunset;
    if (capacity <= 50) return OrbitColors.lime;
    return OrbitColors.blueHorizon;
  }
}
