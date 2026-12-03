import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/workload_data.dart';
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
            headerAction: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _AddTemporaryOfficerModal.show(context, viewModel),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 15),
                  label: const Text('+ Add Temporary Officer', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    side: const BorderSide(color: OrbitColors.blueHorizon),
                    padding: const EdgeInsets.symmetric(
                      horizontal: OrbitSpacing.sm + 4,
                      vertical: OrbitSpacing.xs + 2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => AssignTaskModal.show(context, viewModel),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('+ Assign Task', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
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
              ],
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
                              final staffTasks =
                                  viewModel.getTasksForStaff(staff.name);
                              final displayOpen = staffTasks.isNotEmpty ? staffTasks.length : staff.openTasks;
                              final displayDueSoon = staffTasks.isNotEmpty ? staffTasks.where((t) => t.status == TaskStatus.dueSoon).length : staff.dueSoon;
                              final displayOverdue = staffTasks.isNotEmpty ? staffTasks.where((t) => t.status == TaskStatus.overdue).length : staff.overdue;
                              final displayEstHours = staffTasks.isNotEmpty ? staffTasks.fold<double>(0.0, (sum, t) => sum + t.estimatedEffortHours) : staff.estimatedHours;
                              final displayActHours = staffTasks.isNotEmpty ? staffTasks.fold<double>(0.0, (sum, t) => sum + t.actualEffortHours) : staff.actualHours;

                              return Column(
                                children: [
                                  InkWell(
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
                                                  if (staff.isTemporaryStaff && staff.startingDate != null) ...[
                                                    const SizedBox(height: 3),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                                                        borderRadius: BorderRadius.circular(4),
                                                      ),
                                                      child: Text(
                                                        'Started: ${staff.startingDate}',
                                                        style: const TextStyle(
                                                          fontSize: 10.5,
                                                          fontWeight: FontWeight.w700,
                                                          color: OrbitColors.blueHorizon,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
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
                                          '$displayOpen',
                                          style: OrbitTypography.tableCell(
                                              isBold: true),
                                        ),
                                      ),

                                      // Due Soon
                                      Expanded(
                                        flex: 9,
                                        child: Text(
                                          '$displayDueSoon',
                                          style: TextStyle(
                                            color: displayDueSoon > 0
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
                                          '$displayOverdue',
                                          style: TextStyle(
                                            color: displayOverdue > 0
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
                                          '${displayEstHours.toStringAsFixed(1)}h',
                                          style:
                                              OrbitTypography.tableCell(),
                                        ),
                                      ),

                                      // Actual Hours
                                      Expanded(
                                        flex: 10,
                                        child: Text(
                                          '${displayActHours.toStringAsFixed(1)}h',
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

                                      // Drill-down chevron & End Tenure action
                                      if (staff.isTemporaryStaff)
                                        Tooltip(
                                          message: 'End Tenure & Archive Task History',
                                          child: IconButton(
                                            icon: const Icon(Icons.person_remove_outlined, size: 17, color: OrbitColors.critical),
                                            onPressed: () => _EndTenureModal.show(context, viewModel, staff),
                                            visualDensity: VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                          ),
                                        ),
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
                              ),
                              if (isSelected)
                                _buildExpandedStaffTasksPanel(context, staff, staffTasks),
                              ],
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

          // Offboarded Temporary Staff Archive & Task History
          _buildOffboardedStaffArchive(context),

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

  Widget _buildExpandedStaffTasksPanel(
    BuildContext context,
    StaffWorkload staff,
    List<TeamTask> tasks,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        border: const Border(
          bottom: BorderSide(color: OrbitColors.border, width: 2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.assignment_outlined, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'OPERATIONAL TASKS ASSIGNED TO ${staff.name.toUpperCase()} (${tasks.length} Total)',
                  style: OrbitTypography.bodySmall(
                    color: const Color(0xFF0F172A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                'Staff Capacity: ${staff.capacityPercentage}% · ${staff.capacityStatusLabel}',
                style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (tasks.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: OrbitColors.border),
              ),
              child: Text(
                'No active tasks currently assigned to ${staff.name}.',
                style: const TextStyle(color: OrbitColors.textMuted, fontSize: 12),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  // Sub-table header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(7)),
                    ),
                    child: const Row(
                      children: [
                        Expanded(flex: 28, child: Text('TASK TITLE & CATEGORY', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)))),
                        Expanded(flex: 22, child: Text('PROGRESS (%)', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)))),
                        Expanded(flex: 16, child: Text('STATUS', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)))),
                        Expanded(flex: 16, child: Text('DEADLINE', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)))),
                        Expanded(flex: 18, child: Text('HOURS & PRIORITY', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)))),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ...tasks.map((task) {
                    final progressVal = task.progress;
                    final isOverdue = task.status == TaskStatus.overdue;

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
                      ),
                      child: Row(
                        children: [
                          // Task Title & Category
                          Expanded(
                            flex: 28,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Color(0xFF0F172A)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEEF2FF),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        task.category,
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF4338CA)),
                                      ),
                                    ),
                                    if (task.caseReference != null) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        task.caseReference!,
                                        style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Progress (%)
                          Expanded(
                            flex: 22,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '$progressVal%',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: progressVal >= 100
                                              ? const Color(0xFF16A34A)
                                              : (isOverdue ? OrbitColors.critical : OrbitColors.blueHorizon),
                                        ),
                                      ),
                                      Text(
                                        progressVal >= 100 ? 'Completed' : (progressVal > 50 ? 'On Track' : 'Started'),
                                        style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: progressVal / 100.0,
                                      minHeight: 6,
                                      backgroundColor: const Color(0xFFE2E8F0),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        progressVal >= 100
                                            ? const Color(0xFF16A34A)
                                            : (isOverdue ? OrbitColors.critical : OrbitColors.blueHorizon),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Status
                          Expanded(
                            flex: 16,
                            child: _buildTaskStatusBadge(task.status),
                          ),

                          // Deadline
                          Expanded(
                            flex: 16,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 13,
                                  color: isOverdue ? OrbitColors.critical : OrbitColors.textSecondary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  task.dueDate,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isOverdue ? FontWeight.w800 : FontWeight.w600,
                                    color: isOverdue ? OrbitColors.critical : const Color(0xFF334155),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Hours & Priority
                          Expanded(
                            flex: 18,
                            child: Row(
                              children: [
                                Text(
                                  '${task.actualEffortHours}h / ${task.estimatedEffortHours}h',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                                ),
                                const SizedBox(width: 8),
                                _buildPriorityBadge(task.priority),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTaskStatusBadge(TaskStatus status) {
    switch (status) {
      case TaskStatus.completed:
        return const OrbitBadge(label: 'Completed', variant: OrbitBadgeVariant.success, showDot: true);
      case TaskStatus.inProgress:
        return const OrbitBadge(label: 'In Progress', variant: OrbitBadgeVariant.primary, showDot: true);
      case TaskStatus.dueSoon:
        return const OrbitBadge(label: 'Due Soon', variant: OrbitBadgeVariant.warning, showDot: true);
      case TaskStatus.overdue:
        return const OrbitBadge(label: 'Overdue', variant: OrbitBadgeVariant.critical, showDot: true);
      case TaskStatus.assigned:
        return const OrbitBadge(label: 'Assigned', variant: OrbitBadgeVariant.secondary, showDot: true);
      case TaskStatus.awaitingExternal:
        return const OrbitBadge(label: 'Awaiting Ext', variant: OrbitBadgeVariant.violet, showDot: true);
      case TaskStatus.unassigned:
        return const OrbitBadge(label: 'Unassigned', variant: OrbitBadgeVariant.secondary, showDot: true);
    }
  }

  Widget _buildPriorityBadge(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.critical:
        return const OrbitBadge(label: 'P1', variant: OrbitBadgeVariant.critical);
      case TaskPriority.high:
        return const OrbitBadge(label: 'P2', variant: OrbitBadgeVariant.warning);
      case TaskPriority.medium:
        return const OrbitBadge(label: 'P3', variant: OrbitBadgeVariant.secondary);
      case TaskPriority.low:
        return const OrbitBadge(label: 'P4', variant: OrbitBadgeVariant.secondary);
    }
  }

  Widget _buildOffboardedStaffArchive(BuildContext context) {
    final offboarded = viewModel.offboardedStaffWorkloads;
    if (offboarded.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: OrbitSpacing.xl),
        OrbitCard(
          title: 'Offboarded Temporary Staff & Task History Archive (${offboarded.length})',
          subtitle: 'Audit trail of concluded tenures and permanent operational task history',
          titleIcon: Icons.archive_outlined,
          padding: const EdgeInsets.all(OrbitSpacing.md),
          child: Column(
            children: offboarded.map((staff) {
              final tasks = viewModel.getTasksForStaff(staff.name);
              final completed = tasks.where((t) => t.status == TaskStatus.completed).toList();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.grey.shade400,
                          child: Text(
                            staff.name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join(),
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(staff.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              Text('${staff.role} • Started: ${staff.startingDate ?? "01 Aug 2026"} • Tenure ended: ${staff.tenureEndDate ?? "Recent"}', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        OrbitBadge(label: 'Tenure Concluded', variant: OrbitBadgeVariant.secondary),
                      ],
                    ),
                    if ((staff.offboardRemarks ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text('Remarks: ${staff.offboardRemarks}', style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)),
                    ],
                    const Divider(height: 16),
                    Text('ARCHIVED TASKS PERFORMED (${completed.length} Completed in History):', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                    const SizedBox(height: 6),
                    if (completed.isEmpty)
                      Text('No completed tasks recorded during tenure.', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted))
                    else
                      ...completed.map((t) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_outline, size: 14, color: OrbitColors.success),
                                const SizedBox(width: 6),
                                Expanded(child: Text(t.title, style: const TextStyle(fontSize: 12))),
                                Text('${t.actualEffortHours.toStringAsFixed(1)}h', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          )),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

/// Modal for adding a temporary officer to assist on workloads.
class _AddTemporaryOfficerModal extends StatefulWidget {
  const _AddTemporaryOfficerModal({required this.viewModel});

  final WorkloadViewModel viewModel;

  static Future<void> show(BuildContext context, WorkloadViewModel viewModel) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => _AddTemporaryOfficerModal(viewModel: viewModel),
    );
  }

  @override
  State<_AddTemporaryOfficerModal> createState() => _AddTemporaryOfficerModalState();
}

class _AddTemporaryOfficerModalState extends State<_AddTemporaryOfficerModal> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _roleController = TextEditingController(text: 'Temporary Research Operations Officer');
  final _startDateController = TextEditingController(text: '10 Nov 2026');
  double _weeklyHours = 20.0;
  String _contractDuration = '3 Months';

  static const List<String> _durationOptions = [
    '1 Month',
    '3 Months',
    '6 Months',
    'Session-based / Ad-hoc',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _startDateController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final name = _nameController.text.trim();
      final role = _roleController.text.trim();
      final startDate = _startDateController.text.trim();
      widget.viewModel.addTemporaryOfficer(
        name: name,
        role: role,
        estimatedHours: _weeklyHours,
        capacityPercentage: ((_weeklyHours / 40.0) * 100).round().clamp(10, 100),
        contractDuration: _contractDuration,
        startingDate: startDate,
      );
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Temporary officer "$name" onboarded (Starts: $startDate) and added to workload roster.'),
          backgroundColor: OrbitColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
      title: 'Add Temporary Officer',
      subtitle: 'Onboard ad-hoc or contract staff to support seasonal task spikes',
      titleIcon: Icons.person_add_alt_1_rounded,
      statusBadge: 'Operations Support',
      normalMaxWidth: 560,
      normalMaxHeight: 580,
      body: SelectionArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('OFFICER FULL NAME *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'e.g. Nurul Huda binti Ahmad',
                    prefixIcon: const Icon(Icons.badge_outlined, size: 18),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Please enter the officer name';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                const Text('ROLE / DESIGNATION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _roleController,
                  decoration: InputDecoration(
                    hintText: 'e.g. Temporary VIVA Logistics Officer',
                    prefixIcon: const Icon(Icons.work_outline_rounded, size: 18),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                ),
                const SizedBox(height: 16),

                const Text('STARTING DATE *', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _startDateController,
                  decoration: InputDecoration(
                    hintText: 'e.g. 10 Nov 2026',
                    prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Please specify the starting date';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('CONTRACT DURATION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: _contractDuration,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            items: _durationOptions.map((opt) => DropdownMenuItem(value: opt, child: Text(opt, style: const TextStyle(fontSize: 12.5)))).toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _contractDuration = v);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ALLOCATED HOURS: ${_weeklyHours.round()}h/week', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                          Slider(
                            value: _weeklyHours,
                            min: 5,
                            max: 40,
                            divisions: 7,
                            label: '${_weeklyHours.round()}h',
                            activeColor: OrbitColors.blueHorizon,
                            onChanged: (val) => setState(() => _weeklyHours = val),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Actions Footer
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const Text('Onboard Temporary Officer', style: TextStyle(fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Modal for concluding tenure of a temporary officer while permanently preserving task history.
class _EndTenureModal extends StatefulWidget {
  const _EndTenureModal({required this.viewModel, required this.staff});

  final WorkloadViewModel viewModel;
  final StaffWorkload staff;

  static Future<void> show(BuildContext context, WorkloadViewModel viewModel, StaffWorkload staff) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => _EndTenureModal(viewModel: viewModel, staff: staff),
    );
  }

  @override
  State<_EndTenureModal> createState() => _EndTenureModalState();
}

class _EndTenureModalState extends State<_EndTenureModal> {
  final _reasonController = TextEditingController(text: 'Contract completed / Examination session logistics successfully concluded.');
  String _reassignTo = 'Nor Munira Binti Mahmood';

  final List<String> _staffOptions = const [
    'Nor Munira Binti Mahmood',
    'Muhammad Azrul Bin Mosri',
    'Prototype Manager (OUMGC)',
  ];

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _confirm() {
    widget.viewModel.endTemporaryOfficerTenure(
      staffId: widget.staff.id,
      reason: _reasonController.text.trim(),
      reassignOpenTasksTo: _reassignTo,
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tenure concluded for ${widget.staff.name}. Task history preserved.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final staffTasks = widget.viewModel.getTasksForStaff(widget.staff.name);
    final openCount = staffTasks.where((t) => t.status != TaskStatus.completed).length;
    final completedCount = staffTasks.where((t) => t.status == TaskStatus.completed).length;

    return OrbitWindowModal(
      title: 'Conclude Temporary Tenure',
      subtitle: 'Archive ${widget.staff.name} and preserve all operational task history',
      titleIcon: Icons.person_remove_outlined,
      statusBadge: 'Tenure Conclusion',
      statusBadgeVariant: OrbitBadgeVariant.warning,
      normalMaxWidth: 560,
      normalMaxHeight: 520,
      body: SelectionArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: OrbitColors.blueHorizon, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Officer: ${widget.staff.name}\nRole: ${widget.staff.role}\nStarted: ${widget.staff.startingDate ?? "01 Aug 2026"}\nCompleted Tasks (Preserved in history): $completedCount\nActive Tasks to Reallocate: $openCount',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text('REASON / REMARKS FOR ENDING TENURE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
              const SizedBox(height: 6),
              TextFormField(
                controller: _reasonController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'e.g. Contract period ended...',
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                ),
              ),
              const SizedBox(height: 16),
              if (openCount > 0) ...[
                const Text('REASSIGN REMAINING ACTIVE TASKS TO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: _reassignTo,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  items: _staffOptions.map((opt) => DropdownMenuItem(value: opt, child: Text(opt, style: const TextStyle(fontSize: 12.5)))).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _reassignTo = v);
                  },
                ),
                const SizedBox(height: 24),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _confirm,
                    icon: const Icon(Icons.archive_outlined, size: 16),
                    label: const Text('Confirm & Archive History', style: TextStyle(fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.critical,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
