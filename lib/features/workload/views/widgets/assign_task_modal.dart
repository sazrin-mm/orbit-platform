import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../models/workload_data.dart';
import '../../view_models/workload_view_model.dart';

/// Modal dialog for creating and assigning operational tasks to team members.
class AssignTaskModal extends StatefulWidget {
  const AssignTaskModal({
    super.key,
    required this.viewModel,
  });

  final WorkloadViewModel viewModel;

  static Future<void> show(BuildContext context, WorkloadViewModel viewModel) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => AssignTaskModal(viewModel: viewModel),
    );
  }

  @override
  State<AssignTaskModal> createState() => _AssignTaskModalState();
}

class _AssignTaskModalState extends State<AssignTaskModal> {
  final _titleController = TextEditingController();
  final _caseRefController = TextEditingController();
  final _effortController = TextEditingController(text: '2.5');
  final _instructionsController = TextEditingController();

  String _category = 'Proposal Defence';
  String _primaryOwner = 'Prototype Staff D';
  String _backupOwner = 'Prototype Staff B';
  TaskPriority _priority = TaskPriority.high;
  final String _dueDate = '05 Sep 2026';

  static const List<String> categories = [
    'Proposal Defence',
    'Viva Examination',
    'Supervisor Nomination / Change',
    'Governance',
    'Corrections & Finalisation',
    'Enquiries & Operations',
  ];

  static const List<String> candidateCaseOptions = [
    'CGS-2023-8819 · Ahmad Razak (PhD Business Admin · PD Pending)',
    'CGS-2022-4412 · Priya Subramaniam (PhD Education · Viva Voce)',
    'CGS-2024-1109 · Siti Nurhaliza (Demo) (PhD Science · PGR01 Nom.)',
    'CGS-2021-9932 · Jason Lee (Doctor of IT · Thesis Verification)',
    'CGS-2022-7721 · Mei Ling (PhD Management · Final Endorsement)',
    'PGC-2026-M09 · Governance Docket (MJPAU Committee Review)',
    'PGR12-1-2026-004 · Proposal Defence Docket (Assessor Clearance)',
    'PGR12-2-2026-012 · Viva Voce Docket (Examiner Reports)',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _caseRefController.dispose();
    _effortController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final dialogWidth = (size.width * 0.7).clamp(600.0, 780.0);

    final staffList = widget.viewModel.staffWorkloads;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Container(
        width: dialogWidth,
        decoration: BoxDecoration(
          color: OrbitColors.surface,
          borderRadius: OrbitSpacing.borderRadiusLg,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: OrbitColors.border, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Modal Header
            Padding(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(OrbitSpacing.xs),
                          decoration: BoxDecoration(
                            color:
                                OrbitColors.blueHorizon.withValues(alpha: 0.1),
                            borderRadius: OrbitSpacing.borderRadiusMd,
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1_outlined,
                            size: 20,
                            color: OrbitColors.blueHorizon,
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Assign Operational Task',
                                style: OrbitTypography.pageTitle().copyWith(
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '4-Tier Ownership: Team + Primary + Backup + Manager Oversight',
                                style: OrbitTypography.bodySmall(
                                  color: OrbitColors.textMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: OrbitColors.border),

            // Form Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Task Title
                    Text('TASK / CASE TITLE *', style: OrbitTypography.tableHeader()),
                    const SizedBox(height: OrbitSpacing.xs),
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Audit Examiner Report Docket & Issue Notice',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: OrbitSpacing.sm,
                          vertical: OrbitSpacing.sm,
                        ),
                      ),
                    ),

                    const SizedBox(height: OrbitSpacing.md),

                    // Row: Category & Case Reference
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('CATEGORY *', style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _category,
                                items: categories.map((c) {
                                  return DropdownMenuItem(
                                    value: c,
                                    child: Text(
                                      c,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _category = v);
                                },
                                decoration: const InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.sm,
                                    vertical: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('CANDIDATE / CASE REF',
                                  style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              Autocomplete<String>(
                                initialValue: TextEditingValue(
                                  text: _caseRefController.text,
                                ),
                                optionsBuilder:
                                    (TextEditingValue textEditingValue) {
                                  if (textEditingValue.text.isEmpty) {
                                    return candidateCaseOptions;
                                  }
                                  return candidateCaseOptions
                                      .where((String option) {
                                    return option.toLowerCase().contains(
                                          textEditingValue.text.toLowerCase(),
                                        );
                                  });
                                },
                                onSelected: (String selection) {
                                  setState(() {
                                    _caseRefController.text = selection;
                                  });
                                },
                                fieldViewBuilder: (
                                  context,
                                  textEditingController,
                                  focusNode,
                                  onFieldSubmitted,
                                ) {
                                  return TextField(
                                    controller: textEditingController,
                                    focusNode: focusNode,
                                    onChanged: (val) =>
                                        _caseRefController.text = val,
                                    decoration: const InputDecoration(
                                      hintText:
                                          'Lookup candidate name, ID or case ref...',
                                      prefixIcon: Icon(Icons.search_rounded,
                                          size: 16),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: OrbitSpacing.sm,
                                        vertical: OrbitSpacing.sm,
                                      ),
                                    ),
                                  );
                                },
                                optionsViewBuilder:
                                    (context, onSelected, options) {
                                  return Align(
                                    alignment: Alignment.topLeft,
                                    child: Material(
                                      elevation: 8,
                                      borderRadius: OrbitSpacing.borderRadiusMd,
                                      color: OrbitColors.surface,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxHeight: 220,
                                          maxWidth: 380,
                                        ),
                                        child: ListView.builder(
                                          padding: EdgeInsets.zero,
                                          shrinkWrap: true,
                                          itemCount: options.length,
                                          itemBuilder: (context, index) {
                                            final option =
                                                options.elementAt(index);
                                            return InkWell(
                                              onTap: () => onSelected(option),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: OrbitSpacing.md,
                                                  vertical: OrbitSpacing.sm,
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .account_circle_outlined,
                                                      size: 16,
                                                      color: OrbitColors
                                                          .blueHorizon,
                                                    ),
                                                    const SizedBox(
                                                        width: OrbitSpacing.sm),
                                                    Expanded(
                                                      child: Text(
                                                        option,
                                                        style: const TextStyle(
                                                            fontSize: 12),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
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

                    const SizedBox(height: OrbitSpacing.md),

                    // Row: Primary Owner (with capacity) & Backup Owner
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('PRIMARY OWNER *',
                                  style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _primaryOwner,
                                items: <String>{
                                  _primaryOwner,
                                  ...staffList.map((s) => s.name),
                                }.map((name) {
                                  final s = staffList.cast<StaffWorkload?>().firstWhere(
                                    (x) => x?.name == name,
                                    orElse: () => null,
                                  );
                                  final isOverloaded = (s?.capacityPercentage ?? 0) >= 90;
                                  final loadLabel = s != null ? ' (${s.capacityPercentage}% load)' : '';
                                  return DropdownMenuItem(
                                    value: name,
                                    child: Text(
                                      '$name$loadLabel${isOverloaded ? ' ⚠️' : ''}',
                                      style: TextStyle(
                                        color: isOverloaded
                                            ? OrbitColors.critical
                                            : OrbitColors.textPrimary,
                                        fontSize: 12.5,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _primaryOwner = v);
                                },
                                decoration: const InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.sm,
                                    vertical: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('BACKUP OWNER *',
                                  style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _backupOwner,
                                items: <String>{
                                  _backupOwner,
                                  ...staffList.map((s) => s.name),
                                }.map((name) {
                                  return DropdownMenuItem(
                                    value: name,
                                    child: Text(
                                      name,
                                      style: const TextStyle(fontSize: 12.5),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _backupOwner = v);
                                },
                                decoration: const InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.sm,
                                    vertical: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: OrbitSpacing.md),

                    // Row: Priority, Due Date & Estimated Effort
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('PRIORITY', style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              DropdownButtonFormField<TaskPriority>(
                                isExpanded: true,
                                initialValue: _priority,
                                items: TaskPriority.values.map((p) {
                                  return DropdownMenuItem(
                                    value: p,
                                    child: Text(
                                      p.name.toUpperCase(),
                                      style: const TextStyle(fontSize: 12),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _priority = v);
                                },
                                decoration: const InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.sm,
                                    vertical: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('DUE DATE', style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              TextField(
                                readOnly: true,
                                decoration: InputDecoration(
                                  hintText: _dueDate,
                                  suffixIcon: const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 16,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.sm,
                                    vertical: OrbitSpacing.sm,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('EST. HOURS', style: OrbitTypography.tableHeader()),
                              const SizedBox(height: OrbitSpacing.xs),
                              TextField(
                                controller: _effortController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  suffixText: 'hrs',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.sm,
                                    vertical: OrbitSpacing.sm,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: OrbitSpacing.md),

                    // Instructions / Notes
                    Text('INSTRUCTIONS / DOCKET NOTES',
                        style: OrbitTypography.tableHeader()),
                    const SizedBox(height: OrbitSpacing.xs),
                    TextField(
                      controller: _instructionsController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText:
                            'Specific compliance requirements, candidate background or follow-up protocol...',
                        contentPadding: EdgeInsets.all(OrbitSpacing.sm),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 1, color: OrbitColors.border),

            // Modal Footer Actions
            Padding(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OrbitColors.textSecondary,
                      side: const BorderSide(color: OrbitColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: OrbitSpacing.lg,
                        vertical: OrbitSpacing.sm,
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: OrbitSpacing.sm),
                  ElevatedButton.icon(
                    onPressed: () {
                      final title = _titleController.text.trim();
                      if (title.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter a task / case title'),
                          ),
                        );
                        return;
                      }

                      final effort =
                          double.tryParse(_effortController.text.trim()) ?? 2.0;

                      final newTask = TeamTask(
                        id: 'tsk-${DateTime.now().millisecondsSinceEpoch}',
                        title: title,
                        category: _category,
                        caseReference: _caseRefController.text.trim().isEmpty
                            ? null
                            : _caseRefController.text.trim(),
                        primaryOwner: _primaryOwner,
                        backupOwner: _backupOwner,
                        priority: _priority,
                        dueDate: _dueDate,
                        estimatedEffortHours: effort,
                        status: TaskStatus.assigned,
                        instructions: _instructionsController.text.trim().isEmpty
                            ? null
                            : _instructionsController.text.trim(),
                      );

                      widget.viewModel.assignNewTask(newTask);
                      Navigator.of(context).pop();

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Task assigned to $_primaryOwner (Backup: $_backupOwner)',
                          ),
                          backgroundColor: OrbitColors.blueHorizon,
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Assign Task'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: OrbitSpacing.lg,
                        vertical: OrbitSpacing.sm,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
