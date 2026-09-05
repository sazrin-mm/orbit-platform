import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../view_models/workload_view_model.dart';

/// Tab 3: Man-Hour Analytics & Effort Distribution
class ManHoursTab extends StatefulWidget {
  const ManHoursTab({
    super.key,
    required this.viewModel,
  });

  final WorkloadViewModel viewModel;

  @override
  State<ManHoursTab> createState() => _ManHoursTabState();
}

class _ManHoursTabState extends State<ManHoursTab> {
  String _timeRange = 'Monthly';

  @override
  Widget build(BuildContext context) {
    final breakdown = widget.viewModel.manHourBreakdown;
    final staffMetrics = widget.viewModel.staffManHours;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Effort vs Elapsed Time Principle Banner
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: OrbitColors.blueHorizon,
                ),
                const SizedBox(width: OrbitSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ORBIT Man-Hour Principle: Effort ≠ Elapsed Duration',
                        style: OrbitTypography.bodySmall(
                          color: OrbitColors.blueHorizon,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Process turnaround time of 14 days typically comprises only 2.8 hours of active staff handling, alongside 11 days waiting for external supervisor/committee milestones and 0.4 hours of automated system processing.',
                        style: OrbitTypography.bodySmall(
                          color: OrbitColors.blueHorizon,
                        ).copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Effort Category Breakdown Card
          OrbitCard(
            title: 'Aggregated Process Effort & Duration Architecture',
            subtitle:
                'Disaggregated analysis of human labour, institutional meetings, rework, and automated processing',
            titleIcon: Icons.access_time_outlined,
            headerAction: Container(
              height: 32,
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.border, width: 1),
              ),
              child: Row(
                children: ['Weekly', 'Monthly'].map((r) {
                  final isSel = _timeRange == r;
                  return InkWell(
                    onTap: () => setState(() => _timeRange = r),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: OrbitSpacing.sm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isSel
                            ? OrbitColors.blueHorizon
                            : Colors.transparent,
                        borderRadius: OrbitSpacing.borderRadiusMd,
                      ),
                      child: Text(
                        r,
                        style: TextStyle(
                          color: isSel ? Colors.white : OrbitColors.textSecondary,
                          fontSize: 11.5,
                          fontWeight:
                              isSel ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category Metrics Grid
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 800;
                    final crossAxisCount = isWide ? 4 : 2;

                    return GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: OrbitSpacing.md,
                      mainAxisSpacing: OrbitSpacing.md,
                      childAspectRatio: 2.1,
                      children: [
                        _buildCategoryCard(
                          label: 'Active Processing Time',
                          value: '${breakdown.activeProcessingHours} hrs',
                          subtitle: 'Core operational execution',
                          variant: OrbitBadgeVariant.secondary,
                          icon: Icons.edit_note_outlined,
                          accentColor: OrbitColors.tealIlluminate,
                        ),
                        _buildCategoryCard(
                          label: 'Meeting / Session Time',
                          value: '${breakdown.meetingSessionHours} hrs',
                          subtitle: 'PD/Viva panels & governance',
                          variant: OrbitBadgeVariant.primary,
                          icon: Icons.groups_outlined,
                          accentColor: OrbitColors.blueHorizon,
                        ),
                        _buildCategoryCard(
                          label: 'Rework Time',
                          value: '${breakdown.reworkHours} hrs',
                          subtitle: 'Corrections & re-submissions',
                          variant: OrbitBadgeVariant.warning,
                          icon: Icons.replay_outlined,
                          accentColor: OrbitColors.sunset,
                        ),
                        _buildCategoryCard(
                          label: 'Admin Handling Time',
                          value: '${breakdown.adminHandlingHours} hrs',
                          subtitle: 'Filing, emails & notices',
                          variant: OrbitBadgeVariant.neutral,
                          icon: Icons.folder_open_outlined,
                          accentColor: OrbitColors.textMuted,
                        ),
                        _buildCategoryCard(
                          label: 'Waiting Time (Elapsed)',
                          value: '${breakdown.waitingTimeDaysElapsed} days',
                          subtitle: 'Supervisor & committee queue',
                          variant: OrbitBadgeVariant.warning,
                          icon: Icons.hourglass_top_outlined,
                          accentColor: OrbitColors.sunset,
                        ),
                        _buildCategoryCard(
                          label: 'Automated / AI Effort',
                          value: '${breakdown.automatedHoursEquivalent} hrs eq.',
                          subtitle: 'System & MUNIRA assistance',
                          variant: OrbitBadgeVariant.violet,
                          icon: Icons.auto_awesome_outlined,
                          accentColor: OrbitColors.muniraViolet,
                        ),
                        _buildCategoryCard(
                          label: 'Total Actual Staff Effort',
                          value:
                              '${breakdown.totalActualStaffHours.toStringAsFixed(1)} hrs',
                          subtitle: 'Total human man-hours consumed',
                          variant: OrbitBadgeVariant.primary,
                          icon: Icons.person_outline,
                          accentColor: OrbitColors.blueHorizon,
                        ),
                        _buildCategoryCard(
                          label: 'Total Elapsed Duration',
                          value: '${breakdown.totalElapsedProcessDays} days',
                          subtitle: 'Start-to-finish turnaround',
                          variant: OrbitBadgeVariant.info,
                          icon: Icons.calendar_month_outlined,
                          accentColor: OrbitColors.sky,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Staff Man-Hour Performance Table Card
          OrbitCard(
            title: 'Staff Man-Hour Allocation & Effort Breakdown',
            subtitle:
                'Manager resource planning, workload balancing and process improvement metrics',
            titleIcon: Icons.pie_chart_outline_rounded,
            padding: EdgeInsets.zero,
            child: LayoutBuilder(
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
                        // Header
                        Container(
                          color: OrbitColors.surfaceSubdued,
                          padding: const EdgeInsets.symmetric(
                            horizontal: OrbitSpacing.lg,
                            vertical: OrbitSpacing.sm,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 20,
                                child: Text('STAFF MEMBER',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 12,
                                child: Text('ACTUAL HOURS',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 12,
                                child: Text('EST. HOURS',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 11,
                                child: Text('COMPLETED',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 11,
                                child: Text('REWORK',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 11,
                                child: Text('MEETINGS',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 11,
                                child: Text('ADMIN',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 13,
                                child: Text('WAITING QUEUE',
                                    style: OrbitTypography.tableHeader()),
                              ),
                              Expanded(
                                flex: 16,
                                child: Text('SYSTEM-ASSISTED',
                                    style: OrbitTypography.tableHeader()),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: OrbitColors.border),

                        // Data Rows
                        ...staffMetrics.map((staff) {
                          return Container(
                            decoration: const BoxDecoration(
                              border: Border(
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
                                Expanded(
                                  flex: 20,
                                  child: Text(
                                    staff.staffName,
                                    style: OrbitTypography.tableCell(
                                        isBold: true),
                                  ),
                                ),
                                Expanded(
                                  flex: 12,
                                  child: Text('${staff.actualWorkingHours}h',
                                      style: OrbitTypography.tableCell(
                                          isBold: true)),
                                ),
                                Expanded(
                                  flex: 12,
                                  child: Text('${staff.estimatedHours}h',
                                      style: OrbitTypography.tableCell()),
                                ),
                                Expanded(
                                  flex: 11,
                                  child: Text('${staff.completedTasks}',
                                      style: OrbitTypography.tableCell()),
                                ),
                                Expanded(
                                  flex: 11,
                                  child: Text('${staff.reworkHours}h',
                                      style: TextStyle(
                                        color: staff.reworkHours > 2.0
                                            ? OrbitColors.sunset
                                            : OrbitColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.5,
                                      )),
                                ),
                                Expanded(
                                  flex: 11,
                                  child: Text('${staff.meetingHours}h',
                                      style: OrbitTypography.tableCell()),
                                ),
                                Expanded(
                                  flex: 11,
                                  child: Text('${staff.adminHours}h',
                                      style: OrbitTypography.tableCell()),
                                ),
                                Expanded(
                                  flex: 13,
                                  child: Text(
                                      '${staff.waitingRelatedElapsedDays} days',
                                      style: OrbitTypography.tableCell()),
                                ),
                                Expanded(
                                  flex: 16,
                                  child: OrbitBadge(
                                    label:
                                        '${staff.automationSupportedHours}h assisted',
                                    variant: OrbitBadgeVariant.secondary,
                                    maxLines: 1,
                                    softWrap: true,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Purpose & Governance Guidance Banner
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border, width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.policy_outlined,
                  size: 18,
                  color: OrbitColors.textMuted,
                ),
                const SizedBox(width: OrbitSpacing.sm),
                Expanded(
                  child: Text(
                    'Managerial Governance Note: ORBIT workload analytics are designed for departmental resource planning, process improvement and workload balancing — not employee surveillance or simplistic ranking by hours worked. Waiting duration represents external calendar turnaround and is never counted as human effort.',
                    style: OrbitTypography.bodySmall(
                      color: OrbitColors.textSecondary,
                    ).copyWith(fontSize: 11.5, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard({
    required String label,
    required String value,
    required String subtitle,
    required OrbitBadgeVariant variant,
    required IconData icon,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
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
          Text(
            value,
            style: OrbitTypography.kpiValue(
              fontSize: 20,
              color: OrbitColors.textPrimary,
            ),
          ),
          Text(
            subtitle,
            style: OrbitTypography.bodySmall(
              color: OrbitColors.textMuted,
            ).copyWith(fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
