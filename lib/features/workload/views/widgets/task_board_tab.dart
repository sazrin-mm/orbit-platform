import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/workload_data.dart';
import '../../view_models/workload_view_model.dart';
import 'assign_task_modal.dart';

/// Tab 2: Task Board & Operational Docket
class TaskBoardTab extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final tasks = viewModel.filteredTasks;
    final staffList = viewModel.staffWorkloads;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Toolbar Card
          OrbitCard(
            title: 'Task Assignment Board & Operational Docket',
            subtitle:
                'Monitor case progression, 4-tier task ownership, and pending operational actions',
            titleIcon: Icons.view_kanban_outlined,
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
                            children: statusFilters.map((filter) {
                              final isSelected =
                                  viewModel.taskStatusFilter == filter;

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
                                      viewModel.setTaskStatusFilter(filter),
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
                          value: viewModel.staffFilter ?? 'All',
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
                            viewModel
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
                                    child: Text('TASK / CASE DOCKET',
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
                                    child: Text('STATUS',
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
                            else
                              ...tasks.map((task) => _TaskRow(
                                    task: task,
                                    viewModel: viewModel,
                                  )),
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

class _TaskRow extends StatefulWidget {
  const _TaskRow({
    required this.task,
    required this.viewModel,
  });

  final TeamTask task;
  final WorkloadViewModel viewModel;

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
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.lg,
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
                  Text(
                    task.title,
                    style: OrbitTypography.tableCell(isBold: true),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

            // Status (Fully readable)
            Expanded(
              flex: 18,
              child: Align(
                alignment: Alignment.centerLeft,
                child: OrbitBadge(
                  label: task.statusLabel,
                  variant: task.statusVariant,
                  showDot: true,
                  maxLines: 1,
                  softWrap: true,
                ),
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

  void _showReassignDialog(BuildContext context) {
    String newPrimary = widget.task.primaryOwner;
    String newBackup = widget.task.backupOwner;
    final reasonController = TextEditingController(
      text: 'Workload re-balancing across staff capacity',
    );

    final staffList = widget.viewModel.staffWorkloads;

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
                    initialValue: newPrimary,
                    items: staffList.map((s) {
                      return DropdownMenuItem(
                        value: s.name,
                        child: Text('${s.name} (${s.capacityPercentage}% load)'),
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
                    initialValue: newBackup,
                    items: staffList.map((s) {
                      return DropdownMenuItem(
                        value: s.name,
                        child: Text(s.name),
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
