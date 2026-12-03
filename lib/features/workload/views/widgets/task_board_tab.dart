import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/workload_data.dart';
import '../../view_models/workload_view_model.dart';
import '../../../governance/view_models/governance_view_model.dart';
import '../../../governance/views/widgets/pgr12/pgr12_operational_workspace_modal.dart';
import 'assign_task_modal.dart';
import 'governance_handoff_execution_modal.dart';

import '../../../../config/institution_config.dart';

/// Tab 2: Task Board & Operational Docket with Simple-First Consolidated Case Work Packages
/// and Role-Based Officer ("My Work") vs Manager View.
class TaskBoardTab extends StatefulWidget {
  const TaskBoardTab({
    super.key,
    required this.viewModel,
  });

  final WorkloadViewModel viewModel;

  static const List<String> statusFilters = [
    'All',
    'Unassigned',
    'Assigned',
    'Due Soon',
    'Overdue',
    'Awaiting External Party',
    'Completed',
  ];

  @override
  State<TaskBoardTab> createState() => _TaskBoardTabState();
}

class _TaskBoardTabState extends State<TaskBoardTab> {
  bool _forceManagerView = false;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<OrbitUserProfile>(
      valueListenable: InstitutionConfig.activeProfileNotifier,
      builder: (context, activeProfile, _) {
        final tasks = widget.viewModel.filteredTasks;
        final staffList = widget.viewModel.staffWorkloads;

        if (activeProfile.isOfficer && !_forceManagerView) {
          return _buildOfficerMyWorkView(context, activeProfile);
        }

        return _buildManagerView(context, activeProfile, tasks, staffList);
      },
    );
  }

  // ===========================================================================
  // OFFICER VIEW ("MY WORK" - SIMPLE-FIRST ACTION-CENTRIC EXPERIENCE)
  // ===========================================================================

  Widget _buildOfficerMyWorkView(BuildContext context, OrbitUserProfile activeProfile) {
    final myTasks = widget.viewModel.myTasks;

    // Group execution tasks by governanceCaseId for this officer
    final Map<String, List<TeamTask>> myCaseGroups = {};
    final List<TeamTask> myStandaloneTasks = [];

    for (final task in myTasks) {
      if (task.governanceCaseId != null && task.governanceCaseId!.isNotEmpty) {
        myCaseGroups.putIfAbsent(task.governanceCaseId!, () => []).add(task);
      } else {
        myStandaloneTasks.add(task);
      }
    }

    final int totalCases = myCaseGroups.length;
    final int actionRequiredCount = myTasks.where((t) => t.status == TaskStatus.assigned || t.status == TaskStatus.dueSoon || t.status == TaskStatus.overdue).length;
    final int awaitingCount = myTasks.where((t) => t.status == TaskStatus.awaitingExternal || t.status == TaskStatus.inProgress).length;
    final int completedCount = myTasks.where((t) => t.status == TaskStatus.completed).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Officer Header Banner with View Switcher
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            decoration: BoxDecoration(
              color: OrbitColors.surface,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: OrbitColors.blueHorizon.withValues(alpha: 0.12),
                  child: const Icon(Icons.person_pin_rounded, color: OrbitColors.blueHorizon, size: 24),
                ),
                const SizedBox(width: OrbitSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'My Work Queue — ${activeProfile.name}',
                            style: OrbitTypography.sectionTitle(),
                          ),
                          const SizedBox(width: 8),
                          OrbitBadge(
                            label: activeProfile.title,
                            variant: OrbitBadgeVariant.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Operational tasks and case packages directly assigned to you. Complete actions to progress candidature.',
                        style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _forceManagerView = true),
                  icon: const Icon(Icons.table_chart_outlined, size: 16),
                  label: const Text('View Full Team Docket'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // 2. Quick Stat Metrics Bar
          Row(
            children: [
              Expanded(
                child: _buildOfficerStatCard(
                  title: 'Assigned Cases',
                  value: '$totalCases',
                  subtitle: 'Active candidate work packages',
                  icon: Icons.folder_shared_outlined,
                  color: OrbitColors.blueHorizon,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildOfficerStatCard(
                  title: 'Action Required',
                  value: '$actionRequiredCount',
                  subtitle: 'Pending your direct execution',
                  icon: Icons.notification_important_outlined,
                  color: actionRequiredCount > 0 ? OrbitColors.critical : OrbitColors.success,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildOfficerStatCard(
                  title: 'Reading / External',
                  value: '$awaitingCount',
                  subtitle: 'Active reading clock / reports',
                  icon: Icons.hourglass_top_rounded,
                  color: OrbitColors.muniraViolet,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildOfficerStatCard(
                  title: 'Completed Milestones',
                  value: '$completedCount',
                  subtitle: 'Executed governance tasks',
                  icon: Icons.task_alt_rounded,
                  color: OrbitColors.success,
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // 3. Section Title
          Text(
            'ASSIGNED CANDIDATE WORK PACKAGES',
            style: OrbitTypography.tableHeader(color: OrbitColors.textMuted),
          ),
          const SizedBox(height: OrbitSpacing.sm),

          // 4. Action Cards List
          if (myCaseGroups.isEmpty && myStandaloneTasks.isEmpty)
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.xxl),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: OrbitColors.surface,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Column(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, size: 48, color: OrbitColors.success),
                  const SizedBox(height: 12),
                  Text(
                    'No active tasks assigned to ${activeProfile.name}',
                    style: OrbitTypography.subsectionTitle(),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Your work queue is all clear. Use the profile switcher or toggle "Full Team Docket" to inspect all tasks.',
                    style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                  ),
                ],
              ),
            )
          else ...[
            ...myCaseGroups.entries.map((entry) {
              return _buildOfficerCaseCard(context, entry.key, entry.value);
            }),
            if (myStandaloneTasks.isNotEmpty) ...[
              const SizedBox(height: OrbitSpacing.lg),
              Text('STANDALONE TASKS', style: OrbitTypography.tableHeader(color: OrbitColors.textMuted)),
              const SizedBox(height: OrbitSpacing.sm),
              ...myStandaloneTasks.map((t) => _TaskRow(task: t, viewModel: widget.viewModel)),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildOfficerStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color),
                ),
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10, color: OrbitColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfficerCaseCard(BuildContext context, String caseId, List<TeamTask> tasks) {
    final first = tasks.first;
    final String candidateName = first.caseReference?.split('·').last.trim() ?? first.candidateId ?? caseId;
    final String caseRef = first.caseReference?.split('·').first.trim() ?? caseId;
    final String appType = first.applicationType ?? 'PGR12';
    final int doneCount = tasks.where((t) => t.isCompleted).length;
    final int totalCount = tasks.length;
    final bool allDone = doneCount == totalCount;

    // Find the current active task that needs action
    final nextTask = tasks.where((t) => !t.isCompleted).firstOrNull ?? tasks.first;

    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: allDone ? OrbitColors.success.withValues(alpha: 0.5) : OrbitColors.border,
          width: allDone ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Case Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued.withValues(alpha: 0.5),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: Row(
              children: [
                const Icon(Icons.school_rounded, size: 18, color: OrbitColors.blueHorizon),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            candidateName,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
                          ),
                          const SizedBox(width: 8),
                          OrbitBadge(
                            label: appType,
                            variant: OrbitBadgeVariant.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '• $caseRef',
                            style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                OrbitBadge(
                  label: allDone ? 'ALL COMPLETED ($doneCount/$totalCount)' : '$doneCount/$totalCount COMPLETED',
                  variant: allDone ? OrbitBadgeVariant.success : OrbitBadgeVariant.secondary,
                ),
              ],
            ),
          ),

          // Next Required Action Box
          Padding(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                  decoration: BoxDecoration(
                    color: allDone
                        ? OrbitColors.success.withValues(alpha: 0.08)
                        : OrbitColors.blueHorizon.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: allDone
                          ? OrbitColors.success.withValues(alpha: 0.3)
                          : OrbitColors.blueHorizon.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        allDone ? Icons.check_circle_rounded : Icons.play_circle_fill_rounded,
                        size: 18,
                        color: allDone ? OrbitColors.success : OrbitColors.blueHorizon,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              allDone ? 'All Operational Milestones Completed' : 'CURRENT REQUIRED ACTION',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: allDone ? OrbitColors.success : OrbitColors.blueHorizon,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              allDone ? 'Candidature is fully ready for session execution.' : nextTask.title,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                            ),
                          ],
                        ),
                      ),
                      if (!allDone) ...[
                        const SizedBox(width: 8),
                        OrbitBadge(
                          label: 'Due: ${nextTask.dueDate}',
                          variant: OrbitBadgeVariant.warning,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.md),

                // Task Sub-list with Expandable Details
                _CaseWorkPackageRow(
                  caseId: caseId,
                  tasks: tasks,
                  viewModel: widget.viewModel,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MANAGER VIEW (CONSOLIDATED TEAM DOCKET & WORKLOAD ALLOCATION)
  // ===========================================================================

  Widget _buildManagerView(
    BuildContext context,
    OrbitUserProfile activeProfile,
    List<TeamTask> tasks,
    List<StaffWorkload> staffList,
  ) {
    // Simple-First Grouping: Group execution tasks by governanceCaseId to prevent manager clutter
    final Map<String, List<TeamTask>> caseGroups = {};
    final List<TeamTask> standaloneTasks = [];

    for (final task in tasks) {
      if (task.governanceCaseId != null && task.governanceCaseId!.isNotEmpty) {
        caseGroups.putIfAbsent(task.governanceCaseId!, () => []).add(task);
      } else {
        standaloneTasks.add(task);
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Toolbar Card
          OrbitCard(
            title: 'Task Assignment Board & Operational Docket',
            subtitle:
                'Consolidated case work packages and operational tasks across team members',
            titleIcon: Icons.view_kanban_outlined,
            headerAction: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (activeProfile.isOfficer)
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _forceManagerView = false),
                    icon: const Icon(Icons.person_pin_rounded, size: 16),
                    label: const Text('Back to My Work View'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: OrbitSpacing.md,
                        vertical: OrbitSpacing.xs + 2,
                      ),
                    ),
                  ),
                if (activeProfile.isOfficer) const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => AssignTaskModal.show(context, widget.viewModel),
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
              ],
            ),
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Toolbar Filters Row
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    OrbitSpacing.lg,
                    OrbitSpacing.sm,
                    OrbitSpacing.lg,
                    OrbitSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      // Status Chips
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: TaskBoardTab.statusFilters.map((filter) {
                              final isSelected =
                                  widget.viewModel.taskStatusFilter == filter;

                              return Padding(
                                padding: const EdgeInsets.only(
                                    right: OrbitSpacing.xs),
                                child: ChoiceChip(
                                  label: Text(
                                    filter,
                                    style: OrbitTypography.badge(
                                      color: isSelected
                                          ? Colors.white
                                          : OrbitColors.textSecondary,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                  ),
                                  selected: isSelected,
                                  selectedColor: OrbitColors.blueHorizon,
                                  backgroundColor: OrbitColors.surfaceSubdued,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        OrbitSpacing.borderRadiusFull,
                                    side: BorderSide(
                                      color: isSelected
                                          ? OrbitColors.blueHorizon
                                          : OrbitColors.border,
                                      width: 1,
                                    ),
                                  ),
                                  onSelected: (_) =>
                                      widget.viewModel.setTaskStatusFilter(filter),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 0,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),

                      const SizedBox(width: OrbitSpacing.md),

                      // Staff Filter Dropdown
                      Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(
                            horizontal: OrbitSpacing.sm),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border:
                              Border.all(color: OrbitColors.border, width: 1),
                        ),
                        child: DropdownButton<String>(
                          value: widget.viewModel.staffFilter ?? 'All',
                          underline: const SizedBox(),
                          icon: const Icon(Icons.arrow_drop_down_rounded,
                              size: 18),
                          style: OrbitTypography.bodySmall(
                            color: OrbitColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: 'All',
                              child: Text('All Staff'),
                            ),
                            ...staffList.map((s) {
                              return DropdownMenuItem(
                                value: s.name,
                                child: Text(s.name),
                              );
                            }),
                          ],
                          onChanged: (v) {
                            widget.viewModel
                                .setStaffFilter(v == 'All' ? null : v);
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1, color: OrbitColors.border),

                // Custom Responsive Enterprise Table
                LayoutBuilder(
                  builder: (context, constraints) {
                    const minTableWidth = 1000.0;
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
                                    flex: 26,
                                    child: Text('CASE WORK PACKAGE / TASK',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 16,
                                    child: Text('CATEGORY',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 18,
                                    child: Text('OWNERSHIP (PRIMARY / BACKUP)',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 9,
                                    child: Text('PRIORITY',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 10,
                                    child: Text('DUE DATE',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 10,
                                    child: Text('HOURS (EST/ACT)',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  Expanded(
                                    flex: 18,
                                    child: Text('STATUS / READINESS',
                                        style: OrbitTypography.tableHeader()),
                                  ),
                                  const SizedBox(width: 40),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: OrbitColors.border),

                            // Table Data Rows
                            if (tasks.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(OrbitSpacing.xxl),
                                child: Center(
                                  child: Text(
                                    'No tasks found for current filters',
                                    style: OrbitTypography.body(
                                      color: OrbitColors.textMuted,
                                    ),
                                  ),
                                ),
                              )
                            else ...[
                              // 1. Consolidated Case Work Packages
                              ...caseGroups.entries.map((entry) => _CaseWorkPackageRow(
                                    caseId: entry.key,
                                    tasks: entry.value,
                                    viewModel: widget.viewModel,
                                  )),
                              // 2. Standalone Tasks
                              ...standaloneTasks.map((task) => _TaskRow(
                                    task: task,
                                    viewModel: widget.viewModel,
                                  )),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Consolidated Single-Row Work Package for Governance Cases with 1-click drill-down.
class _CaseWorkPackageRow extends StatefulWidget {
  const _CaseWorkPackageRow({
    required this.caseId,
    required this.tasks,
    required this.viewModel,
  });

  final String caseId;
  final List<TeamTask> tasks;
  final WorkloadViewModel viewModel;

  @override
  State<_CaseWorkPackageRow> createState() => _CaseWorkPackageRowState();
}

class _CaseWorkPackageRowState extends State<_CaseWorkPackageRow> {
  bool _isExpanded = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final firstTask = widget.tasks.first;
    final int completedCount = widget.tasks.where((t) => t.isCompleted).length;
    final int totalCount = widget.tasks.length;
    final bool allDone = completedCount == totalCount && totalCount > 0;

    // Aggregate estimated and actual hours
    final double totalEst = widget.tasks.fold(0.0, (acc, t) => acc + t.estimatedEffortHours);
    final double totalAct = widget.tasks.fold(0.0, (acc, t) => acc + t.actualEffortHours);

    // Extract clean candidate name and case reference
    final String caseRef = firstTask.caseReference ?? widget.caseId;
    final String category = firstTask.category;
    final String primaryOwner = firstTask.primaryOwner;
    final String backupOwner = firstTask.backupOwner;

    return Column(
      children: [
        MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: Container(
            decoration: BoxDecoration(
              color: _isHovered
                  ? OrbitColors.surfaceHover
                  : (_isExpanded
                      ? OrbitColors.surfaceSubdued.withValues(alpha: 0.5)
                      : Colors.transparent),
              border: const Border(
                bottom: BorderSide(color: OrbitColors.border, width: 1),
              ),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.lg,
              vertical: OrbitSpacing.md - 2,
            ),
            child: Row(
              children: [
                // Title & Case Reference with Package Badge
                Expanded(
                  flex: 26,
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          _isExpanded
                              ? Icons.keyboard_arrow_down_rounded
                              : Icons.keyboard_arrow_right_rounded,
                          size: 20,
                          color: OrbitColors.blueHorizon,
                        ),
                        splashRadius: 16,
                        onPressed: () => setState(() => _isExpanded = !_isExpanded),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '$caseRef — $category Operations',
                                    style: OrbitTypography.tableCell(isBold: true),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Case Work Package • $totalCount Operational Steps',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: OrbitColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: OrbitSpacing.sm),

                // Category
                Expanded(
                  flex: 16,
                  child: Text(
                    category,
                    style: OrbitTypography.tableCell(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: OrbitSpacing.sm),

                // Ownership (Primary / Backup)
                Expanded(
                  flex: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'P: ',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: OrbitColors.blueHorizon,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              primaryOwner,
                              style: OrbitTypography.tableCell(isBold: true),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Text(
                            'B: ',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: OrbitColors.textMuted,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              backupOwner,
                              style: OrbitTypography.bodySmall(
                                color: OrbitColors.textMuted,
                              ).copyWith(fontSize: 11),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: OrbitSpacing.sm),

                // Priority
                Expanded(
                  flex: 9,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: OrbitBadge(
                      label: firstTask.priorityLabel,
                      variant: firstTask.priorityVariant,
                    ),
                  ),
                ),
                const SizedBox(width: OrbitSpacing.sm),

                // Due Date
                Expanded(
                  flex: 10,
                  child: Text(
                    firstTask.dueDate,
                    style: OrbitTypography.tableCell(),
                  ),
                ),
                const SizedBox(width: OrbitSpacing.sm),

                // Hours (Est / Act Total)
                Expanded(
                  flex: 10,
                  child: Text(
                    '${totalEst.toStringAsFixed(1)}h / ${totalAct.toStringAsFixed(1)}h',
                    style: OrbitTypography.tableCell(isBold: true),
                  ),
                ),
                const SizedBox(width: OrbitSpacing.sm),

                // Status / Readiness Badge & Execution Desk Button
                Expanded(
                  flex: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OrbitBadge(
                        label: allDone
                            ? 'ALL READY ($completedCount/$totalCount)'
                            : '$completedCount/$totalCount COMPLETED',
                        variant: allDone ? OrbitBadgeVariant.success : OrbitBadgeVariant.primary,
                        showDot: true,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        key: ValueKey('open_exec_desk_${widget.caseId}'),
                        onTap: () => _openExecutionDesk(context, firstTask),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: allDone ? OrbitColors.surfaceSubdued : OrbitColors.blueHorizon,
                            borderRadius: BorderRadius.circular(6),
                            border: allDone ? Border.all(color: OrbitColors.border) : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                allDone ? Icons.visibility_outlined : Icons.play_arrow_rounded,
                                size: 13,
                                color: allDone ? OrbitColors.textPrimary : Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                allDone ? 'View Executed' : 'Open Execution Desk',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: allDone ? OrbitColors.textPrimary : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Quick Reassign Action for Whole Case
                SizedBox(
                  width: 40,
                  child: IconButton(
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    tooltip: 'Reassign case work package',
                    splashRadius: 16,
                    onPressed: () => _showCaseReassignDialog(context, firstTask),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Child Task Rows when expanded
        if (_isExpanded)
          Container(
            color: OrbitColors.surfaceSubdued.withValues(alpha: 0.3),
            padding: const EdgeInsets.only(left: OrbitSpacing.lg),
            child: Column(
              children: widget.tasks.map((t) => _TaskRow(task: t, viewModel: widget.viewModel, isNested: true)).toList(),
            ),
          ),
      ],
    );
  }

  void _openExecutionDesk(BuildContext context, TeamTask sampleTask) {
    final govVm = GovernanceViewModel.currentInstance ?? GovernanceViewModel();
    final targetCase = govVm.cases.where((c) => c.id == widget.caseId).firstOrNull;
    if (targetCase == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Operational package ${sampleTask.caseReference ?? widget.caseId} is not yet linked to a governance record.'),
        ),
      );
      return;
    }

    final isPgr12 = targetCase.applicationType.contains('PGR12') ||
        targetCase.applicationType.toLowerCase().contains('proposal') ||
        targetCase.applicationType.toLowerCase().contains('viva');
    if (isPgr12) {
      Pgr12OperationalWorkspaceModal.show(
        context,
        governanceCase: targetCase,
        viewModel: govVm,
      );
    } else {
      GovernanceHandoffExecutionModal.show(
        context,
        governanceCase: targetCase,
        viewModel: govVm,
        actor: InstitutionConfig.activeProfile.name,
        onExecuted: () => widget.viewModel.reloadTasks(),
      );
    }
  }

  void _showCaseReassignDialog(BuildContext context, TeamTask sampleTask) {
    String newPrimary = sampleTask.primaryOwner;
    String newBackup = sampleTask.backupOwner;
    final reasonController = TextEditingController(
      text: 'Case work package reallocation across team capacity',
    );

    final staffList = widget.viewModel.staffWorkloads;

    final primaryOptions = <String>{
      newPrimary,
      ...staffList.map((s) => s.name),
    }.toList();

    final backupOptions = <String>{
      newBackup,
      ...staffList.map((s) => s.name),
    }.toList();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Reassign Case Work Package'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Case: ${sampleTask.caseReference ?? widget.caseId}',
                    style: OrbitTypography.bodySmall(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Text('NEW PRIMARY OWNER', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: OrbitSpacing.xs),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: newPrimary,
                    items: primaryOptions.map((name) {
                      final s = staffList.cast<StaffWorkload?>().firstWhere(
                            (x) => x?.name == name,
                            orElse: () => null,
                          );
                      final loadText = s != null ? ' (${s.capacityPercentage}% load)' : '';
                      return DropdownMenuItem(
                        value: name,
                        child: Text(
                          '$name$loadText',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => newPrimary = v);
                    },
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Text('NEW BACKUP OWNER', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: OrbitSpacing.xs),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: newBackup,
                    items: backupOptions.map((name) {
                      return DropdownMenuItem(
                        value: name,
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => newBackup = v);
                    },
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Text('REASSIGNMENT REASON', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: OrbitSpacing.xs),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(
                      hintText: 'Reason for audit trail...',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    for (final task in widget.tasks) {
                      widget.viewModel.reassignTask(
                        taskId: task.id,
                        newPrimaryOwner: newPrimary,
                        newBackupOwner: newBackup,
                        reason: reasonController.text.trim(),
                      );
                    }
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Case reassigned to $newPrimary (Backup: $newBackup)',
                        ),
                      ),
                    );
                  },
                  child: const Text('Confirm Reassignment'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _TaskRow extends StatefulWidget {
  const _TaskRow({
    required this.task,
    required this.viewModel,
    this.isNested = false,
  });

  final TeamTask task;
  final WorkloadViewModel viewModel;
  final bool isNested;

  @override
  State<_TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends State<_TaskRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final task = widget.task;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Container(
        decoration: BoxDecoration(
          color: _isHovered ? OrbitColors.surfaceHover : Colors.transparent,
          border: const Border(
            bottom: BorderSide(color: OrbitColors.border, width: 1),
          ),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: widget.isNested ? OrbitSpacing.md : OrbitSpacing.lg,
          vertical: OrbitSpacing.md - 2,
        ),
        child: Row(
          children: [
            // Title & Case Reference
            Expanded(
              flex: 26,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (widget.isNested) ...[
                        const Icon(Icons.subdirectory_arrow_right_rounded, size: 14, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          task.title,
                          style: OrbitTypography.tableCell(isBold: !widget.isNested),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.folder_open_outlined,
                        size: 13,
                        color: OrbitColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          task.caseReference ?? 'N/A',
                          style: OrbitTypography.identifierTag(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),

            // Category
            Expanded(
              flex: 16,
              child: Text(
                task.category,
                style: OrbitTypography.tableCell(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),

            // Ownership (Primary / Backup)
            Expanded(
              flex: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'P: ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: OrbitColors.blueHorizon,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          task.primaryOwner,
                          style: OrbitTypography.tableCell(isBold: true),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Text(
                        'B: ',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: OrbitColors.textMuted,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          task.backupOwner,
                          style: OrbitTypography.bodySmall(
                            color: OrbitColors.textMuted,
                          ).copyWith(fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),

            // Priority
            Expanded(
              flex: 9,
              child: Align(
                alignment: Alignment.centerLeft,
                child: OrbitBadge(
                  label: task.priorityLabel,
                  variant: task.priorityVariant,
                ),
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),

            // Due Date
            Expanded(
              flex: 10,
              child: Text(
                task.dueDate,
                style: OrbitTypography.tableCell(),
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),

            // Hours
            Expanded(
              flex: 10,
              child: Text(
                '${task.estimatedEffortHours}h / ${task.actualEffortHours}h',
                style: OrbitTypography.tableCell(isBold: true),
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),

            // Status (Fully readable) + Direct Step Execution
            Expanded(
              flex: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  OrbitBadge(
                    label: task.statusLabel,
                    variant: task.statusVariant,
                    showDot: true,
                    maxLines: 1,
                    softWrap: true,
                  ),
                  if (widget.isNested &&
                      !task.isCompleted &&
                      !widget.viewModel.isTaskBlocked(task)) ...[
                    const SizedBox(height: 4),
                    InkWell(
                      key: ValueKey('exec_step_inline_${task.id}'),
                      onTap: () => _executeInlineStep(context, task),
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: OrbitColors.success,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          'Execute Step',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Quick Reassign Action
            SizedBox(
              width: 40,
              child: IconButton(
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                tooltip: 'Reassign task ownership',
                splashRadius: 16,
                onPressed: () => _showReassignDialog(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _executeInlineStep(BuildContext context, TeamTask task) {
    final actor = InstitutionConfig.activeProfile.name;
    final govVm = GovernanceViewModel.currentInstance;
    bool executed = false;
    if (govVm != null && task.governanceCaseId != null && task.governanceCaseId!.isNotEmpty) {
      executed = govVm.executeNextOperationalHandoffStep(
        caseId: task.governanceCaseId!,
        taskId: task.id,
        actor: actor,
      );
    }
    if (!executed) {
      executed = widget.viewModel.completeTaskWithEvidence(
        taskId: task.id,
        actor: actor,
        evidenceReference: 'EXEC-${task.id}',
      );
    } else {
      widget.viewModel.reloadTasks();
    }
    if (executed && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Executed "${task.title}" and updated Task Board readiness.'),
          backgroundColor: OrbitColors.success,
        ),
      );
    }
  }

  void _showReassignDialog(BuildContext context) {
    String newPrimary = widget.task.primaryOwner;
    String newBackup = widget.task.backupOwner;
    final reasonController = TextEditingController(
      text: 'Workload re-balancing across staff capacity',
    );

    final staffList = widget.viewModel.staffWorkloads;

    // Build deduplicated dropdown options guaranteed to contain newPrimary and newBackup
    final primaryOptions = <String>{
      newPrimary,
      ...staffList.map((s) => s.name),
    }.toList();

    final backupOptions = <String>{
      newBackup,
      ...staffList.map((s) => s.name),
    }.toList();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Reassign Task Ownership'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Task: ${widget.task.title}',
                    style: OrbitTypography.bodySmall(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Text('NEW PRIMARY OWNER', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: OrbitSpacing.xs),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: newPrimary,
                    items: primaryOptions.map((name) {
                      final s = staffList.cast<StaffWorkload?>().firstWhere(
                            (x) => x?.name == name,
                            orElse: () => null,
                          );
                      final loadText = s != null ? ' (${s.capacityPercentage}% load)' : '';
                      return DropdownMenuItem(
                        value: name,
                        child: Text(
                          '$name$loadText',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => newPrimary = v);
                    },
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Text('NEW BACKUP OWNER', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: OrbitSpacing.xs),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: newBackup,
                    items: backupOptions.map((name) {
                      return DropdownMenuItem(
                        value: name,
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => newBackup = v);
                    },
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Text('REASSIGNMENT REASON', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: OrbitSpacing.xs),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(
                      hintText: 'Reason for audit trail...',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    widget.viewModel.reassignTask(
                      taskId: widget.task.id,
                      newPrimaryOwner: newPrimary,
                      newBackupOwner: newBackup,
                      reason: reasonController.text.trim(),
                    );
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Task reassigned to $newPrimary (Backup: $newBackup)',
                        ),
                      ),
                    );
                  },
                  child: const Text('Confirm Reassignment'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
