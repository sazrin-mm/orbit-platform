import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../governance/models/governance_models.dart';
import '../../governance/view_models/governance_view_model.dart';
import '../../governance/views/widgets/pgr12/pgr12_operational_workspace_modal.dart';
import '../models/workload_data.dart';
import '../view_models/workload_view_model.dart';
import 'widgets/assign_task_modal.dart';
import 'widgets/governance_handoff_execution_modal.dart';

/// Flagship Personal Action Centre for ORBIT.
///
/// Designed with Simple-First UX principles:
/// - Officer Experience: Shows only candidate work packages assigned to the active officer.
///   Each package displays the candidate, stage, current next action, due date, and a direct "Open Case" link.
/// - Manager Experience: Shows personal managerial actions (unassigned triage, condition clearance,
///   escalated blockers, and direct assignments) rather than the entire team docket.
class MyTasksView extends StatefulWidget {
  const MyTasksView({
    super.key,
    required this.viewModel,
    this.governanceViewModel,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final WorkloadViewModel viewModel;
  final GovernanceViewModel? governanceViewModel;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<MyTasksView> createState() => _MyTasksViewState();
}

class _MyTasksViewState extends State<MyTasksView> {
  GovernanceViewModel? _fallbackGovViewModel;
  GovernanceViewModel get _govViewModel =>
      widget.governanceViewModel ?? (_fallbackGovViewModel ??= GovernanceViewModel());

  @override
  void initState() {
    super.initState();
    widget.viewModel.reloadTasks();
  }

  @override
  void dispose() {
    _fallbackGovViewModel?.dispose();
    super.dispose();
  }

  void _openCaseWorkspace(BuildContext context, {String? caseId, String? candidateName}) {
    final GovernanceCase c = _govViewModel.cases.firstWhere(
      (x) =>
          x.id == caseId ||
          (candidateName != null &&
              x.candidateName.toLowerCase().contains(candidateName.toLowerCase())),
      orElse: () => _govViewModel.cases.first,
    );
    final isPgr12 = c.applicationType.contains('PGR12') ||
        c.applicationType.toLowerCase().contains('proposal') ||
        c.applicationType.toLowerCase().contains('viva');
    if (isPgr12) {
      Pgr12OperationalWorkspaceModal.show(
        context,
        governanceCase: c,
        viewModel: _govViewModel,
      );
    } else {
      GovernanceHandoffExecutionModal.show(
        context,
        governanceCase: c,
        viewModel: _govViewModel,
        actor: InstitutionConfig.activeProfile.name,
        onExecuted: () => widget.viewModel.reloadTasks(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _govViewModel,
      builder: (context, _) {
        return ValueListenableBuilder<OrbitUserProfile>(
          valueListenable: InstitutionConfig.activeProfileNotifier,
          builder: (context, activeProfile, _) {
            return Scaffold(
              backgroundColor: OrbitColors.background,
              body: Column(
                children: [
                  // Dedicated Header Banner
                  _buildHeader(context, activeProfile),
                  const Divider(height: 1, color: OrbitColors.border),

                  // Main Body Content (Role-Aware)
                  Expanded(
                    child: activeProfile.isOfficer
                        ? _buildOfficerPersonalWorkView(context, activeProfile)
                        : _buildManagerPersonalActionView(context, activeProfile),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ===========================================================================
  // SCREEN HEADER
  // ===========================================================================

  Widget _buildHeader(BuildContext context, OrbitUserProfile activeProfile) {
    return Container(
      color: OrbitColors.surface,
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.xl,
        OrbitSpacing.lg,
        OrbitSpacing.xl,
        OrbitSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Breadcrumbs
          Row(
            children: [
              if (widget.onNavigateBack != null) ...[
                InkWell(
                  onTap: widget.onNavigateBack,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  child: Row(
                    children: const [
                      Icon(
                        Icons.arrow_back_rounded,
                        size: 16,
                        color: OrbitColors.blueHorizon,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Command Centre',
                        style: TextStyle(
                          color: OrbitColors.blueHorizon,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: OrbitSpacing.xs),
                const Text(' / ', style: TextStyle(color: OrbitColors.textMuted)),
                const SizedBox(width: OrbitSpacing.xs),
              ],
              const Text(
                'MY WORK',
                style: TextStyle(
                  color: OrbitColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.xs),

          // Title & Subtitle
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Text(
                          'My Tasks — Personal Action Centre',
                          style: OrbitTypography.pageTitle(),
                        ),
                        OrbitBadge(
                          label: activeProfile.isManager ? 'MANAGER ACTIONS' : activeProfile.roleTitle.toUpperCase(),
                          variant: activeProfile.isManager ? OrbitBadgeVariant.secondary : OrbitBadgeVariant.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeProfile.isManager
                          ? 'Personal sign-offs, unassigned triage queue, and critical candidate escalations requiring managerial action.'
                          : 'Action-oriented candidate work packages and tasks directly assigned to ${activeProfile.name}.',
                      style: OrbitTypography.body(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              if (activeProfile.isManager && widget.onNavigateToRoute != null) ...[
                OutlinedButton.icon(
                  onPressed: () => widget.onNavigateToRoute!('team_workload'),
                  icon: const Icon(Icons.groups_outlined, size: 16),
                  label: const Text('Go to Team Workload Centre'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // OFFICER PERSONAL WORK VIEW (SIMPLE-FIRST CASE WORK PACKAGES)
  // ===========================================================================

  Widget _buildOfficerPersonalWorkView(BuildContext context, OrbitUserProfile activeProfile) {
    // 1. Authoritative candidate work packages assigned to this officer
    final List<GovernanceCase> assignedCases = _govViewModel.cases.where((c) {
      final isDirectOwner = WorkloadViewModel.isMatchingStaff(c.currentOwner, activeProfile.name) ||
          WorkloadViewModel.isMatchingStaff(c.backupOwner, activeProfile.name) ||
          (c.operationalHandoff != null && (
              WorkloadViewModel.isMatchingStaff(c.operationalHandoff!.primaryOwner, activeProfile.name) ||
              WorkloadViewModel.isMatchingStaff(c.operationalHandoff!.backupOwner, activeProfile.name)
          ));
      final hasActivePackage = c.operationalHandoff != null ||
          c.stage == GovernanceStage.mjpauApprovedAwaitingExecution ||
          c.stage == GovernanceStage.mjpauDeferredRemediation;
      return isDirectOwner && hasActivePackage;
    }).toList();

    // 2. Standalone administrative tasks from WorkloadViewModel
    final myTasks = widget.viewModel.myTasks;
    final List<TeamTask> myStandaloneTasks = myTasks.where((t) {
      if (t.governanceCaseId == null || t.governanceCaseId!.isEmpty) return true;
      return !assignedCases.any((c) => c.id == t.governanceCaseId);
    }).toList();

    final int totalCases = assignedCases.length;
    int actionRequiredCount = 0;
    int readingCount = 0;
    int completedMilestonesCount = 0;

    for (final c in assignedCases) {
      if (c.hasMissingPanelNominees || c.stage == GovernanceStage.mjpauDeferredRemediation) {
        actionRequiredCount++;
      } else if (c.operationalHandoff != null) {
        final h = c.operationalHandoff!;
        completedMilestonesCount += h.completedTasksCount;
        if (h.isExecutionCompleted) {
          // Completed
        } else if (h.panelTracking?.members.any((m) => m.isDispatched && !m.isReportReceived) == true) {
          readingCount++;
        } else {
          actionRequiredCount++;
        }
      }
    }

    // Include standalone tasks in metrics so all active officer work is reflected
    for (final t in myStandaloneTasks) {
      if (t.status == TaskStatus.assigned || t.status == TaskStatus.dueSoon || t.status == TaskStatus.overdue) {
        actionRequiredCount++;
      } else if (t.status == TaskStatus.awaitingExternal || t.status == TaskStatus.inProgress) {
        readingCount++;
      } else if (t.status == TaskStatus.completed) {
        completedMilestonesCount++;
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Metrics Bar
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  title: 'Assigned Cases',
                  value: '$totalCases',
                  subtitle: 'Active candidate work packages',
                  icon: Icons.folder_shared_outlined,
                  color: OrbitColors.blueHorizon,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'Action Required',
                  value: '$actionRequiredCount',
                  subtitle: 'Pending your direct execution',
                  icon: Icons.notification_important_outlined,
                  color: actionRequiredCount > 0 ? OrbitColors.critical : OrbitColors.success,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'Reading / External',
                  value: '$readingCount',
                  subtitle: 'Active reading clock / reports',
                  icon: Icons.hourglass_top_rounded,
                  color: OrbitColors.muniraViolet,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'Completed Milestones',
                  value: '$completedMilestonesCount',
                  subtitle: 'Executed governance tasks',
                  icon: Icons.task_alt_rounded,
                  color: OrbitColors.success,
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.xl),

          Text(
            'ASSIGNED CANDIDATE WORK PACKAGES',
            style: OrbitTypography.tableHeader(color: OrbitColors.textMuted),
          ),
          const SizedBox(height: OrbitSpacing.sm),

          if (assignedCases.isEmpty && myStandaloneTasks.isEmpty)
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
                    'Your work queue is all clear. When new governance handoffs are assigned to you, they will appear here.',
                    style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                  ),
                ],
              ),
            )
          else ...[
            ...assignedCases.map((c) => _buildAuthoritativeOfficerCaseCard(context, c)),
            if (myStandaloneTasks.isNotEmpty) ...[
              const SizedBox(height: OrbitSpacing.lg),
              Text('STANDALONE TASKS', style: OrbitTypography.tableHeader(color: OrbitColors.textMuted)),
              const SizedBox(height: OrbitSpacing.sm),
              ...myStandaloneTasks.map((t) => _buildStandaloneTaskRow(context, t)),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildAuthoritativeOfficerCaseCard(BuildContext context, GovernanceCase c) {
    final handoff = c.operationalHandoff;
    final int doneCount = handoff?.completedTasksCount ?? 0;
    final int totalCount = handoff?.totalTasksCount ?? 6;
    final bool allDone = handoff?.isExecutionCompleted ?? false;
    final bool isDeferred = c.stage == GovernanceStage.mjpauDeferredRemediation;
    final bool isBlockedMissingNominees = c.hasMissingPanelNominees;

    String statusLabel = 'Awaiting Execution';
    OrbitBadgeVariant statusVariant = OrbitBadgeVariant.warning;
    String nextActionTitle = '';
    String nextActionSubtitle = '';
    IconData nextActionIcon = Icons.play_circle_fill_rounded;
    Color nextActionColor = OrbitColors.blueHorizon;

    if (isBlockedMissingNominees) {
      statusLabel = 'Blocked / Action Required';
      statusVariant = OrbitBadgeVariant.critical;
      nextActionTitle = 'Assessor Nomination Records Missing';
      nextActionSubtitle = 'Appointment workflow cannot proceed until approved assessor details are available.';
      nextActionIcon = Icons.warning_amber_rounded;
      nextActionColor = OrbitColors.critical;
    } else if (isDeferred) {
      statusLabel = 'Remediation Required';
      statusVariant = OrbitBadgeVariant.warning;
      nextActionTitle = 'Case Remediation & Document Resubmission';
      nextActionSubtitle = c.mjpauDecisionSnapshot?.decisionNotes ??
          'Address MJPAU committee deferral comments and prepare revised paper via formal resubmission.';
      nextActionIcon = Icons.assignment_late_rounded;
      nextActionColor = OrbitColors.warning;
    } else if (allDone) {
      statusLabel = 'Completed';
      statusVariant = OrbitBadgeVariant.success;
      nextActionTitle = 'All Operational Milestones Completed';
      nextActionSubtitle = 'Candidature is fully ready for session execution.';
      nextActionIcon = Icons.check_circle_rounded;
      nextActionColor = OrbitColors.success;
    } else {
      statusLabel = handoff?.executionStatus ?? 'Awaiting Execution';
      statusVariant = statusLabel == 'In Progress' ? OrbitBadgeVariant.primary : OrbitBadgeVariant.warning;
      final tasks = handoff?.tasks ?? [];
      final nextTask = tasks.where((t) => !t.isCompleted).firstOrNull ?? tasks.firstOrNull;
      nextActionTitle = nextTask?.title ?? 'Proceed with next operational milestone';
      nextActionSubtitle = 'Target SLA: ${nextTask?.targetSla ?? "Immediate"}';
      nextActionIcon = Icons.play_circle_fill_rounded;
      nextActionColor = OrbitColors.blueHorizon;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: allDone
              ? OrbitColors.success.withValues(alpha: 0.5)
              : isBlockedMissingNominees
                  ? OrbitColors.critical.withValues(alpha: 0.5)
                  : OrbitColors.border,
          width: (allDone || isBlockedMissingNominees) ? 1.5 : 1,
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
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          SelectableText(
                            c.candidateName,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
                          ),
                          OrbitBadge(
                            label: c.candidateId,
                            variant: OrbitBadgeVariant.secondary,
                          ),
                          OrbitBadge(
                            label: c.applicationType,
                            variant: OrbitBadgeVariant.primary,
                          ),
                          OrbitBadge(
                            label: c.facultyShort,
                            variant: OrbitBadgeVariant.info,
                          ),
                          SelectableText(
                            c.programmeShortForm,
                            style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted, fontWeight: FontWeight.w700),
                          ),
                          SelectableText(
                            '• ${c.orbitCaseRef}',
                            style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                OrbitBadge(
                  label: isDeferred
                      ? 'REMEDIATION'
                      : allDone
                          ? 'ALL COMPLETED ($doneCount/$totalCount)'
                          : '$doneCount/$totalCount',
                  variant: isDeferred
                      ? OrbitBadgeVariant.warning
                      : allDone
                          ? OrbitBadgeVariant.success
                          : OrbitBadgeVariant.secondary,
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
                if (isBlockedMissingNominees) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                    decoration: BoxDecoration(
                      color: OrbitColors.critical.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.warning_amber_rounded, size: 16, color: OrbitColors.critical),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Assessor Nomination Records Missing — Appointment workflow cannot proceed until approved assessor details are available.',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.critical),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                  decoration: BoxDecoration(
                    color: nextActionColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: nextActionColor.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(nextActionIcon, size: 18, color: nextActionColor),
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
                                color: nextActionColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            SelectableText(
                              nextActionTitle,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                            ),
                            if (nextActionSubtitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                nextActionSubtitle,
                                style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('STATUS', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
                          OrbitBadge(label: statusLabel, variant: statusVariant),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.md),

                // Bottom Action Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.linear_scale_rounded, size: 14, color: OrbitColors.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          isDeferred
                              ? 'Remediation Workflow'
                              : '$totalCount sub-tasks in operational package',
                          style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openCaseWorkspace(
                        context,
                        caseId: c.id,
                        candidateName: c.candidateName,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.launch_rounded, size: 14),
                      label: const Text('Open Workspace', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStandaloneTaskRow(BuildContext context, TeamTask task) {
    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.xs),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          Icon(
            task.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: task.isCompleted ? OrbitColors.success : OrbitColors.textMuted,
            size: 18,
          ),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  task.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (task.caseReference != null)
                  SelectableText(
                    task.caseReference!,
                    style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                  ),
              ],
            ),
          ),
          OrbitBadge(
            label: task.statusLabel,
            variant: task.isCompleted ? OrbitBadgeVariant.success : OrbitBadgeVariant.secondary,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MANAGER PERSONAL ACTION VIEW (TRIAGE, SIGN-OFFS & ESCALATIONS)
  // ===========================================================================

  Widget _buildManagerPersonalActionView(BuildContext context, OrbitUserProfile activeProfile) {
    final allTasks = widget.viewModel.tasks;

    // 1. Unassigned Triage
    final unassignedHandoffs = allTasks.where((t) => t.status == TaskStatus.unassigned || t.primaryOwner == 'Unassigned').toList();

    // 2. Blocked pending conditions (Turnitin < 20%, etc.)
    final blockedConditions = allTasks.where((t) =>
        (t.isExecutionTask || t.operationalHandoffId != null) &&
        (t.executionStatusLabel?.contains('Pending Condition') ?? false)).toList();

    // 3. Overdue Escalations
    final overdueEscalations = allTasks.where((t) => t.status == TaskStatus.overdue).toList();

    // 4. Directly Assigned to Manager
    final managerDirectTasks = allTasks.where((t) =>
        WorkloadViewModel.isMatchingStaff(t.primaryOwner, 'Prototype Manager') ||
        WorkloadViewModel.isMatchingStaff(t.backupOwner, 'Prototype Manager')).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Manager Triage Metrics Bar
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  title: 'Unassigned Triage',
                  value: '${unassignedHandoffs.length}',
                  subtitle: 'Awaiting officer allocation',
                  icon: Icons.person_add_alt_1_outlined,
                  color: unassignedHandoffs.isNotEmpty ? OrbitColors.critical : OrbitColors.success,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'Blocked Conditions',
                  value: '${blockedConditions.length}',
                  subtitle: 'Pending clearance sign-off',
                  icon: Icons.lock_outline_rounded,
                  color: OrbitColors.muniraViolet,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'Overdue Escalations',
                  value: '${overdueEscalations.length}',
                  subtitle: 'Critical SLA exceptions',
                  icon: Icons.warning_amber_rounded,
                  color: overdueEscalations.isNotEmpty ? OrbitColors.critical : OrbitColors.textMuted,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'Direct Manager Tasks',
                  value: '${managerDirectTasks.length}',
                  subtitle: 'Personally assigned actions',
                  icon: Icons.assignment_ind_outlined,
                  color: OrbitColors.blueHorizon,
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.xl),

          _buildManagerExecutionPackagesCard(context, activeProfile),

          const SizedBox(height: OrbitSpacing.lg),

          // Section 1: Unassigned Operational Handoffs Requiring Triage
          OrbitCard(
            title: 'Unassigned Handoffs Requiring Officer Allocation',
            subtitle: 'Governance decisions approved by MJPAU requiring primary officer assignment',
            titleIcon: Icons.assignment_late_outlined,
            headerAction: unassignedHandoffs.isNotEmpty
                ? OrbitBadge(label: '${unassignedHandoffs.length} UNASSIGNED', variant: OrbitBadgeVariant.critical)
                : const OrbitBadge(label: 'ALL ASSIGNED', variant: OrbitBadgeVariant.success),
            child: unassignedHandoffs.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(OrbitSpacing.lg),
                    alignment: Alignment.center,
                    child: const Text('No unassigned handoffs waiting for allocation.', style: TextStyle(color: OrbitColors.textSecondary)),
                  )
                : Column(
                    children: unassignedHandoffs.map((task) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                        padding: const EdgeInsets.all(OrbitSpacing.md),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person_off_outlined, color: OrbitColors.critical, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SelectableText(task.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  if (task.caseReference != null)
                                    SelectableText(task.caseReference!, style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => AssignTaskModal.show(context, widget.viewModel),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: OrbitColors.blueHorizon,
                                foregroundColor: Colors.white,
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.person_add_rounded, size: 14),
                              label: const Text('Assign Officer', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Section 2: Blocked Conditions & Supervisory Clearances
          OrbitCard(
            title: 'Blocked Conditions & Supervisory Clearances',
            subtitle: 'Candidates with conditional approval requiring Turnitin or amendment sign-offs',
            titleIcon: Icons.verified_user_outlined,
            child: blockedConditions.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(OrbitSpacing.lg),
                    alignment: Alignment.center,
                    child: const Text('No candidates blocked on pending conditions.', style: TextStyle(color: OrbitColors.textSecondary)),
                  )
                : Column(
                    children: blockedConditions.map((task) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                        padding: const EdgeInsets.all(OrbitSpacing.md),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.lock_clock_outlined, color: OrbitColors.muniraViolet, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SelectableText(task.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  SelectableText(
                                    task.conditionsText ?? 'Pending Condition Clearance',
                                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.muniraViolet, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            if (task.governanceCaseId != null) ...[
                              ElevatedButton.icon(
                                onPressed: () => _openCaseWorkspace(
                                  context,
                                  caseId: task.governanceCaseId,
                                  candidateName: task.candidateId ?? task.caseReference,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: OrbitColors.muniraViolet,
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(Icons.open_in_new_rounded, size: 14),
                                label: const Text('Review Clearance', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildManagerExecutionPackagesCard(
    BuildContext context,
    OrbitUserProfile activeProfile,
  ) {
    final packages = _govViewModel.cases.where((c) {
      final h = c.operationalHandoff;
      if (h == null) return false;
      final isAssigned = WorkloadViewModel.isMatchingStaff(c.currentOwner, activeProfile.name) ||
          WorkloadViewModel.isMatchingStaff(c.currentOwner, 'Prototype Manager') ||
          WorkloadViewModel.isMatchingStaff(h.primaryOwner, activeProfile.name) ||
          WorkloadViewModel.isMatchingStaff(h.primaryOwner, 'Prototype Manager') ||
          WorkloadViewModel.isMatchingStaff(c.managerOversight, 'Prototype Manager');
      return isAssigned;
    }).toList();

    return OrbitCard(
      title: 'Case Work Packages Requiring Governance Execution',
      subtitle: 'Post-MJPAU approved packages awaiting official letter issuance, appointment dispatch, and registry sign-off',
      titleIcon: Icons.assignment_turned_in_rounded,
      headerAction: OrbitBadge(
        label: '${packages.where((c) => !(c.operationalHandoff?.isExecutionCompleted ?? false)).length} PENDING',
        variant: OrbitBadgeVariant.primary,
      ),
      child: packages.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(OrbitSpacing.md),
              child: Text(
                'No post-MJPAU governance execution packages are currently staged.',
                style: TextStyle(color: OrbitColors.textSecondary),
              ),
            )
          : Column(
              children: packages.map((c) {
                final h = c.operationalHandoff!;
                final completed = h.completedTasksCount;
                final total = h.totalTasksCount;
                final done = h.isExecutionCompleted;
                return Container(
                  margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${c.orbitCaseRef} · ${c.candidateName} (${c.applicationType})',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${c.faculty} • Owner: ${h.primaryOwner} • Minutes: ${c.mjpauMinutesRecord?.minutesReference ?? 'MJPAU Verified'}',
                              style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      OrbitBadge(
                        label: done ? 'ALL READY ($completed/$total)' : '$completed/$total COMPLETED',
                        variant: done ? OrbitBadgeVariant.success : OrbitBadgeVariant.primary,
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        key: ValueKey('my_tasks_open_exec_${c.id}'),
                        onPressed: () => _openCaseWorkspace(
                          context,
                          caseId: c.id,
                          candidateName: c.candidateName,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: done ? OrbitColors.surface : OrbitColors.blueHorizon,
                          foregroundColor: done ? OrbitColors.textPrimary : Colors.white,
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: Icon(done ? Icons.visibility_outlined : Icons.play_arrow_rounded, size: 14),
                        label: Text(
                          done ? 'View Executed' : 'Open Execution Desk',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildMetricCard({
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
}
