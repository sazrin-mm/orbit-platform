import 'package:flutter/material.dart';
import 'package:orbit_platform/design_system/orbit_colors.dart';
import 'package:orbit_platform/design_system/orbit_spacing.dart';
import 'package:orbit_platform/shared/widgets/orbit_badge.dart';
import 'package:orbit_platform/shared/widgets/orbit_card.dart';
import 'package:orbit_platform/shared/widgets/orbit_window_modal.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/workload/models/workload_data.dart';
import 'session_availability_calendar_dialog.dart';

/// Full-featured, responsive PGR12 Operational Case Workspace Modal (Step 1 Shell & Read-Only State).
/// Supports both PGR12-1 (Proposal Defence) and PGR12-2 (Viva Voce) with application-type-driven terminology.
class Pgr12OperationalWorkspaceModal extends StatefulWidget {
  const Pgr12OperationalWorkspaceModal({
    super.key,
    required this.governanceCase,
    required this.viewModel,
  });

  final GovernanceCase governanceCase;
  final GovernanceViewModel viewModel;

  static void show(
    BuildContext context, {
    required GovernanceCase governanceCase,
    required GovernanceViewModel viewModel,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Pgr12OperationalWorkspaceModal(
        governanceCase: governanceCase,
        viewModel: viewModel,
      ),
    );
  }

  @override
  State<Pgr12OperationalWorkspaceModal> createState() => _Pgr12OperationalWorkspaceModalState();
}

class _Pgr12OperationalWorkspaceModalState extends State<Pgr12OperationalWorkspaceModal> {
  bool _isProvenanceExpanded = false;
  bool _isAuditHistoryExpanded = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        // Look up latest reactive case from view model
        final c = widget.viewModel.cases.firstWhere(
          (x) => x.id == widget.governanceCase.id,
          orElse: () => widget.governanceCase,
        );

        final handoff = c.operationalHandoff;
        final schedState = c.sessionScheduling ?? handoff?.sessionScheduling;
        final panelTracking = c.effectivePanelTracking;
        final logistics = handoff?.sessionLogistics ?? schedState?.sessionLogistics;

        final bool isPgr12_1 = c.applicationType.contains('PGR12-1') ||
            c.applicationType.toLowerCase().contains('proposal');
        final String sessionTitle = isPgr12_1 ? 'Proposal Defence' : 'Viva Voce';
        final String roleLabel = isPgr12_1 ? 'Assessor' : 'Examiner';
        final String docTerminology = isPgr12_1 ? 'PROPOSAL DOCUMENTS' : 'THESIS DOCUMENTS';
        final String readinessTitle = isPgr12_1
            ? 'PROPOSAL DEFENCE READINESS SUMMARY'
            : 'VIVA VOCE READINESS SUMMARY';

        return OrbitWindowModal(
          title: '${c.applicationType} Operational Case Workspace',
          subtitle: '${c.candidateName} (${c.candidateId}) • ${c.programme}',
          titleIcon: Icons.assignment_turned_in_rounded,
          statusBadge: handoff?.executionStatus ?? c.stage.label,
          statusBadgeVariant: (handoff?.executionStatus == 'Final Session Ready')
              ? OrbitBadgeVariant.success
              : OrbitBadgeVariant.primary,
          versionBadge: handoff?.minutesReference ?? 'MJPAU Approved',
          normalMaxWidth: 1480,
          normalMaxHeight: 920,
          widthRatio: 0.88,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Compact Case Header with Progressive Disclosure
                _buildCaseHeader(context, c, handoff, schedState),

                const SizedBox(height: OrbitSpacing.md),

                // 2. Next Best Action / Operational Attention Banner (Derived)
                _buildNextBestActionBanner(context, c, schedState, panelTracking, logistics, roleLabel, docTerminology),

                const SizedBox(height: OrbitSpacing.md),

                // 3. Operational Progress Rail (Dual-Lane Parallel Workflow)
                _buildDualLaneProgressRail(context, schedState, panelTracking, logistics),

                const SizedBox(height: OrbitSpacing.lg),

                // 4. Two-Column Operational Layout on Desktop / Single Column Stack on Mobile
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 860;

                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left Column (Panel Member Operations)
                          Expanded(
                            flex: 6,
                            child: _buildPanelMemberWorkspaceCard(context, c, schedState, panelTracking, roleLabel, docTerminology),
                          ),
                          const SizedBox(width: OrbitSpacing.md),
                          // Right Column (Scheduling, Chairperson, Logistics, Readiness)
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildSessionSchedulingCard(context, c, schedState),
                                const SizedBox(height: OrbitSpacing.md),
                                _buildChairpersonCard(context, c, schedState, panelTracking),
                                const SizedBox(height: OrbitSpacing.md),
                                _buildSessionLogisticsCard(context, c, logistics),
                                const SizedBox(height: OrbitSpacing.md),
                                _buildReadinessSummaryCard(context, c, schedState, panelTracking, logistics, readinessTitle, sessionTitle),
                              ],
                            ),
                          ),
                        ],
                      );
                    } else {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSessionSchedulingCard(context, c, schedState),
                          const SizedBox(height: OrbitSpacing.md),
                          _buildPanelMemberWorkspaceCard(context, c, schedState, panelTracking, roleLabel, docTerminology),
                          const SizedBox(height: OrbitSpacing.md),
                          _buildChairpersonCard(context, c, schedState, panelTracking),
                          const SizedBox(height: OrbitSpacing.md),
                          _buildSessionLogisticsCard(context, c, logistics),
                          const SizedBox(height: OrbitSpacing.md),
                          _buildReadinessSummaryCard(context, c, schedState, panelTracking, logistics, readinessTitle, sessionTitle),
                        ],
                      );
                    }
                  },
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // 5. Audit & History Section (GovernanceTimelineEvents)
                _buildAuditHistorySection(context, c),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // SECTION 1: CASE HEADER & PROGRESSIVE DISCLOSURE
  // ===========================================================================

  Widget _buildCaseHeader(
    BuildContext context,
    GovernanceCase c,
    OperationalHandoff? handoff,
    SessionSchedulingState? schedState,
  ) {
    final bool hasDate = schedState != null && schedState.isSessionDateEstablished;
    final int completedCount = handoff?.completedTasksCount ?? 0;
    final int totalCount = handoff?.totalTasksCount ?? 6;

    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Candidate Identity, Application Type, Lifecycle Stage
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OrbitBadge(
                label: c.applicationType,
                variant: OrbitBadgeVariant.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${c.candidateName} (${c.candidateId})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: OrbitColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${c.programme} • ${c.faculty}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: OrbitColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              OrbitBadge(
                label: handoff?.executionStatus ?? c.stage.label,
                variant: (handoff?.executionStatus == 'Final Session Ready')
                    ? OrbitBadgeVariant.success
                    : OrbitBadgeVariant.info,
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.xs),

          // Row 2: Research Title
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued.withValues(alpha: 0.5),
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.menu_book_rounded, size: 14, color: OrbitColors.blueHorizon),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Research Title: "${c.paper.activeTitle}"',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      color: OrbitColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xs),

          // Row 3: Session Date & Overall Readiness Micro-bar
          Wrap(
            spacing: OrbitSpacing.md,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.event_available_rounded,
                    size: 14,
                    color: hasDate ? OrbitColors.success : OrbitColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    hasDate
                        ? 'Confirmed Session: ${schedState.scheduledDate} · ${schedState.scheduledTime}'
                        : 'Session Date: Not Established',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: hasDate ? OrbitColors.textPrimary : OrbitColors.textMuted,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_outline_rounded, size: 14, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 4),
                  Text(
                    'Readiness: $completedCount/$totalCount Requirements Complete',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: OrbitColors.blueHorizon,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () => setState(() => _isProvenanceExpanded = !_isProvenanceExpanded),
                borderRadius: OrbitSpacing.borderRadiusSm,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isProvenanceExpanded ? 'Hide Provenance' : 'Show Provenance & Committee Details',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: OrbitColors.blueHorizon,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      Icon(
                        _isProvenanceExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                        size: 14,
                        color: OrbitColors.blueHorizon,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Progressive Disclosure Content
          if (_isProvenanceExpanded) ...[
            const SizedBox(height: OrbitSpacing.sm),
            const Divider(height: 1),
            const SizedBox(height: OrbitSpacing.sm),
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.sm),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued.withValues(alpha: 0.3),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Governance Provenance & Academic Record',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: OrbitSpacing.lg,
                    runSpacing: 6,
                    children: [
                      _buildProvenanceItem('PGC Endorsement', c.pgcDecisionSnapshot?.decisionDate ?? c.submissionDate),
                      _buildProvenanceItem('MJPAU Approval Date', handoff?.approvalDate ?? 'Completed'),
                      _buildProvenanceItem('MJPAU Minute Citation', handoff?.minutesReference ?? 'N/A'),
                      _buildProvenanceItem('Operational Team', handoff?.operationalTeam ?? 'OUMGC Operations'),
                      _buildProvenanceItem('Primary Case Owner', handoff?.primaryOwner ?? 'Unassigned'),
                    ],
                  ),
                  if (c.paper.supervisors.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Supervisory Committee:',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: OrbitSpacing.sm,
                      runSpacing: 4,
                      children: c.paper.supervisors.map((s) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: OrbitColors.surface,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Text(
                            '${s.name} (${s.role})',
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  if (c.paper.examinerNominees.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Approved Panel Nominees:',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: OrbitSpacing.sm,
                      runSpacing: 4,
                      children: c.paper.examinerNominees.map((nom) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: OrbitColors.surface,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Text(
                            '${nom.name} (${nom.role} • ${nom.isExternal ? "External" : "Internal"})',
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProvenanceItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
        Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary)),
      ],
    );
  }

  // ===========================================================================
  // SECTION 2: NEXT BEST ACTION (DERIVED PRESENTATION)
  // ===========================================================================

  Widget _buildNextBestActionBanner(
    BuildContext context,
    GovernanceCase c,
    SessionSchedulingState? schedState,
    PanelExecutionTracking? panelTracking,
    SessionLogisticsRecord? logistics,
    String roleLabel,
    String docTerminology,
  ) {
    // Determine deterministic conditions (Blocking > Actionable > Informational)
    String title = 'All Operational Requirements Complete';
    String description = 'All tasks have been verified. Session is ready for conduct.';
    IconData icon = Icons.check_circle_rounded;
    Color color = OrbitColors.success;
    OrbitBadgeVariant badgeVariant = OrbitBadgeVariant.success;
    String badgeLabel = 'SESSION READY';

    // 1. Check Blocking Conditions
    if (c.hasMissingPanelNominees || panelTracking == null || panelTracking.members.isEmpty) {
      title = 'Assessor Nomination Records Missing';
      description = 'Appointment workflow cannot proceed until approved assessor details are available. Attach/verify nominee records before releasing appointments.';
      icon = Icons.warning_amber_rounded;
      color = OrbitColors.critical;
      badgeVariant = OrbitBadgeVariant.critical;
      badgeLabel = 'BLOCKING';
    } else if (schedState != null && schedState.hasHardConflicts) {
      title = 'Hard Scheduling Conflict Detected';
      description = (schedState.clashRecords.isNotEmpty ? schedState.clashRecords.first.reason : schedState.notes) ?? 'A scheduling clash exists for the agreed date/time.';
      icon = Icons.cancel_rounded;
      color = OrbitColors.critical;
      badgeVariant = OrbitBadgeVariant.critical;
      badgeLabel = 'BLOCKING';
    } else if (panelTracking.members.any((m) => m.coiStatus == NomineeCoiStatus.conflictIdentified)) {
      final m = panelTracking.members.firstWhere((m) => m.coiStatus == NomineeCoiStatus.conflictIdentified);
      title = 'Conflict of Interest Identified: ${m.displayName}';
      description = 'COI conflict recorded. Member cannot be dispatched documents. REPLACEMENT / GOVERNANCE ACTION REQUIRED.';
      icon = Icons.warning_rounded;
      color = OrbitColors.critical;
      badgeVariant = OrbitBadgeVariant.critical;
      badgeLabel = 'BLOCKING';
    } else if (panelTracking.members.any((m) => m.appointmentStatus == NomineeAppointmentStatus.declined)) {
      final m = panelTracking.members.firstWhere((m) => m.appointmentStatus == NomineeAppointmentStatus.declined);
      title = 'Appointment Declined: ${m.displayName}';
      description = 'Nominee declined appointment (${m.appointmentDeclineReason ?? "No reason"}). REPLACEMENT REQUIRED.';
      icon = Icons.error_outline_rounded;
      color = OrbitColors.critical;
      badgeVariant = OrbitBadgeVariant.critical;
      badgeLabel = 'BLOCKING';
    } else if (panelTracking.members.any((m) =>
            m.actualDispatchDate != null &&
            m.readingDueDate != null &&
            DateTime.tryParse(m.readingDueDate!) != null &&
            DateTime.now().isAfter(DateTime.parse(m.readingDueDate!)) &&
            !m.isReportReceived)) {
      final overdueList = panelTracking.members
          .where((m) =>
              m.actualDispatchDate != null &&
              m.readingDueDate != null &&
              DateTime.tryParse(m.readingDueDate!) != null &&
              DateTime.now().isAfter(DateTime.parse(m.readingDueDate!)) &&
              !m.isReportReceived)
          .toList();
      title = '${overdueList.length} $roleLabel Report(s) Overdue';
      description = 'Reading period expired for ${overdueList.map((m) => m.displayName).join(", ")}. Operational follow-up required.';
      icon = Icons.alarm_off_rounded;
      color = OrbitColors.critical;
      badgeVariant = OrbitBadgeVariant.critical;
      badgeLabel = 'OVERDUE';
    }
    // 2. Check Actionable Conditions
    else if (panelTracking.members.any((m) => m.appointmentStatus == NomineeAppointmentStatus.readyToRelease)) {
      title = 'Panel Appointments Ready for Release';
      description = 'Approved nominees are available. Release formal appointment packages to commence acceptance and COI declarations.';
      icon = Icons.mark_email_unread_rounded;
      color = OrbitColors.blueHorizon;
      badgeVariant = OrbitBadgeVariant.primary;
      badgeLabel = 'ACTIONABLE';
    } else if (panelTracking.members.any((m) => m.isClearedForDispatch && !m.isDispatched)) {
      final readyList = panelTracking.members.where((m) => m.isClearedForDispatch && !m.isDispatched).toList();
      title = '${readyList.first.displayName} is Ready for $docTerminology Dispatch';
      description = 'Appointment accepted and COI declared clear. 1-calendar-month reading clock will start upon dispatch.';
      icon = Icons.send_rounded;
      color = OrbitColors.blueHorizon;
      badgeVariant = OrbitBadgeVariant.primary;
      badgeLabel = 'ACTIONABLE';
    } else if (schedState == null || !schedState.isSessionDateEstablished) {
      title = 'Session Date Needs Establishment';
      description = 'Agree tentative date and time with candidate and $roleLabel panel.';
      icon = Icons.event_note_rounded;
      color = OrbitColors.blueHorizon;
      badgeVariant = OrbitBadgeVariant.primary;
      badgeLabel = 'ACTIONABLE';
    } else if (panelTracking.chairperson == null || !panelTracking.isChairpersonReady) {
      title = 'Chairperson Confirmation Required';
      description = 'Confirm Chairperson availability and verify no role clash with Supervisors or $roleLabel panel.';
      icon = Icons.how_to_reg_rounded;
      color = OrbitColors.blueHorizon;
      badgeVariant = OrbitBadgeVariant.primary;
      badgeLabel = 'ACTIONABLE';
    } else if (logistics == null || !logistics.isReady) {
      title = 'Session Logistics Incomplete';
      description = 'Ensure Google Meet link is configured, session notice is issued, and calendar invite is recorded.';
      icon = Icons.video_camera_front_rounded;
      color = OrbitColors.blueHorizon;
      badgeVariant = OrbitBadgeVariant.primary;
      badgeLabel = 'ACTIONABLE';
    }
    // 3. Informational State
    else if (panelTracking.members.any((m) => m.isDispatched && !m.isReportReceived)) {
      final activeList = panelTracking.members.where((m) => m.isDispatched && !m.isReportReceived).toList();
      title = 'Reading Clock Active (${activeList.length} $roleLabel${activeList.length > 1 ? "s" : ""})';
      description = 'Documents dispatched. Awaiting assessment report submission within the 1-calendar-month reading period.';
      icon = Icons.hourglass_top_rounded;
      color = OrbitColors.muniraViolet;
      badgeVariant = OrbitBadgeVariant.info;
      badgeLabel = 'INFORMATIONAL';
    }

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: color == OrbitColors.critical ? OrbitColors.critical : OrbitColors.textPrimary,
                      ),
                    ),
                    OrbitBadge(label: badgeLabel, variant: badgeVariant),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SECTION 3: OPERATIONAL PROGRESS (DUAL-LANE PARALLEL WORKFLOW)
  // ===========================================================================

  Widget _buildDualLaneProgressRail(
    BuildContext context,
    SessionSchedulingState? schedState,
    PanelExecutionTracking? panelTracking,
    SessionLogisticsRecord? logistics,
  ) {
    final bool isDateEstablished = schedState != null && schedState.isSessionDateEstablished;
    final bool isT02Done = panelTracking != null && panelTracking.areAllAcceptancesComplete && panelTracking.areAllCoiClear;
    final bool isT03Done = panelTracking != null && panelTracking.areAllDispatchesComplete;
    final bool isT04Done = panelTracking != null && panelTracking.areAllReportsReceived;
    final bool isT05Done = panelTracking != null && panelTracking.isChairpersonReady && (schedState?.chairpersonConfirmed == true);
    final bool isT06Done = logistics != null && logistics.isReady;
    final bool isFinalReady = isDateEstablished && isT02Done && isT03Done && isT04Done && isT05Done && isT06Done;

    final int apptAcceptedCount = panelTracking?.acceptedMembersCount ?? 0;
    final int coiClearCount = panelTracking?.coiClearMembersCount ?? 0;
    final int dispatchCount = panelTracking?.dispatchedMembersCount ?? 0;
    final int reportCount = panelTracking?.reportsReceivedCount ?? 0;
    final int totalMembers = panelTracking?.totalMembersCount ?? 0;

    return OrbitCard(
      title: 'Operational Progress Overview',
      subtitle: 'Assessor Acceptance unlocks parallel Reading Tracking and Session Governance streams',
      titleIcon: Icons.account_tree_rounded,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step 1: Appointment & COI
              _buildProgressNode(
                nodeCode: '1',
                title: 'Assessor Appointment & COI Clearance',
                subtitle: '$apptAcceptedCount/$totalMembers Accepted • $coiClearCount/$totalMembers COI Clear',
                isComplete: isT02Done,
                isActive: !isT02Done,
                isFullWidth: true,
              ),

              // Downward connector
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.arrow_downward_rounded,
                        size: 16,
                        color: isT02Done ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Assessor Acceptance Unlocks Parallel Action Streams',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isT02Done ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Branching Container
              Container(
                padding: const EdgeInsets.all(OrbitSpacing.sm),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued.withValues(alpha: 0.3),
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Lane A: Reading Stream
                    Row(
                      children: [
                        const Icon(Icons.menu_book_rounded, size: 14, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'READING STREAM (1-MONTH READING CLOCK)',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (isWide)
                      Row(
                        children: [
                          Expanded(
                            child: _buildProgressNode(
                              nodeCode: '2',
                              title: 'Proposal Dispatch',
                              subtitle: '$dispatchCount/$totalMembers Dispatched',
                              isComplete: isT03Done,
                              isActive: isT02Done && !isT03Done,
                              isFullWidth: true,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Icon(Icons.arrow_forward_rounded, size: 16, color: OrbitColors.textMuted),
                          ),
                          Expanded(
                            child: _buildProgressNode(
                              nodeCode: '3',
                              title: 'Assessor Reports (1-Month Clock)',
                              subtitle: '$reportCount/$totalMembers Reports Received',
                              isComplete: isT04Done,
                              isActive: isT03Done && !isT04Done,
                              isFullWidth: true,
                            ),
                          ),
                        ],
                      )
                    else
                      Wrap(
                        spacing: OrbitSpacing.sm,
                        runSpacing: 6,
                        children: [
                          _buildProgressNode(
                            nodeCode: 'TASK-03',
                            title: 'Proposal Dispatch',
                            subtitle: '$dispatchCount/$totalMembers Dispatched',
                            isComplete: isT03Done,
                            isActive: isT02Done && !isT03Done,
                          ),
                          const Icon(Icons.arrow_forward_rounded, size: 14, color: OrbitColors.textMuted),
                          _buildProgressNode(
                            nodeCode: 'TASK-04',
                            title: 'Assessor Reports',
                            subtitle: '$reportCount/$totalMembers Reports (1-Mo Clock)',
                            isComplete: isT04Done,
                            isActive: isT03Done && !isT04Done,
                          ),
                        ],
                      ),

                    const SizedBox(height: OrbitSpacing.sm),
                    const Divider(height: 1),
                    const SizedBox(height: OrbitSpacing.sm),

                    // Lane B: Session Governance & Logistics
                    Row(
                      children: [
                        const Icon(Icons.gavel_rounded, size: 14, color: OrbitColors.muniraViolet),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'SCHEDULING STREAM (PARALLEL GOVERNANCE & LOGISTICS)',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: OrbitColors.muniraViolet),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (isWide)
                      Row(
                        children: [
                          Expanded(
                            child: _buildProgressNode(
                              nodeCode: '4',
                              title: 'Tentative Date & Chairperson',
                              subtitle: isT05Done ? 'Confirmed & Clash Checked' : (isDateEstablished ? 'Chairperson Selection Pending' : 'Date Coordination Required'),
                              isComplete: isT05Done,
                              isActive: isT02Done && !isT05Done,
                              isFullWidth: true,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Icon(Icons.arrow_forward_rounded, size: 16, color: OrbitColors.textMuted),
                          ),
                          Expanded(
                            child: _buildProgressNode(
                              nodeCode: '5',
                              title: 'Session Arrangement & Notice',
                              subtitle: isT06Done ? 'Google Meet & Notice Ready' : 'Meet URL & Notice Pending',
                              isComplete: isT06Done,
                              isActive: isT05Done && !isT06Done,
                              isFullWidth: true,
                            ),
                          ),
                        ],
                      )
                    else
                      Wrap(
                        spacing: OrbitSpacing.sm,
                        runSpacing: 6,
                        children: [
                          _buildProgressNode(
                            nodeCode: 'TASK-05',
                            title: 'Tentative Date & Chairperson',
                            subtitle: isT05Done ? 'Confirmed & Clash Checked' : 'Pending Selection/Confirmation',
                            isComplete: isT05Done,
                            isActive: isT02Done && !isT05Done,
                          ),
                          const Icon(Icons.arrow_forward_rounded, size: 14, color: OrbitColors.textMuted),
                          _buildProgressNode(
                            nodeCode: 'TASK-06',
                            title: 'Session Logistics',
                            subtitle: isT06Done ? 'Google Meet & Notice Ready' : 'Meet URL & Notice Pending',
                            isComplete: isT06Done,
                            isActive: isT05Done && !isT06Done,
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              // Downward connector: Branch convergence to Final Readiness
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.arrow_downward_rounded,
                        size: 16,
                        color: isFinalReady ? OrbitColors.success : OrbitColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Branch Convergence (Reports Received + Governance & Logistics Complete)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isFinalReady ? OrbitColors.success : OrbitColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Convergence: Final Session Readiness
              _buildProgressNode(
                nodeCode: 'READINESS',
                title: 'Final Session Readiness',
                subtitle: isFinalReady ? 'All Requirements Complete — Ready for Session' : 'Awaiting Remaining Parallel Stream Milestones',
                isComplete: isFinalReady,
                isActive: isT02Done && !isFinalReady,
                isFullWidth: true,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProgressNode({
    required String nodeCode,
    required String title,
    required String subtitle,
    required bool isComplete,
    required bool isActive,
    bool isFullWidth = false,
  }) {
    Color bg = OrbitColors.surface;
    Color border = OrbitColors.border;
    Color iconColor = OrbitColors.textMuted;
    IconData icon = Icons.radio_button_unchecked_rounded;

    if (isComplete) {
      bg = OrbitColors.success.withValues(alpha: 0.08);
      border = OrbitColors.success.withValues(alpha: 0.4);
      iconColor = OrbitColors.success;
      icon = Icons.check_circle_rounded;
    } else if (isActive) {
      bg = OrbitColors.blueHorizon.withValues(alpha: 0.08);
      border = OrbitColors.blueHorizon.withValues(alpha: 0.4);
      iconColor = OrbitColors.blueHorizon;
      icon = Icons.sync_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: border, width: isComplete || isActive ? 1.5 : 1.0),
      ),
      child: Row(
        mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$nodeCode: $title',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isComplete ? OrbitColors.success : (isActive ? OrbitColors.blueHorizon : OrbitColors.textPrimary),
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SECTION 4: PANEL MEMBER WORKSPACE (TASK-02, TASK-03, TASK-04)
  // ===========================================================================

  Widget _buildPanelMemberWorkspaceCard(
    BuildContext context,
    GovernanceCase c,
    SessionSchedulingState? schedState,
    PanelExecutionTracking? panelTracking,
    String roleLabel,
    String docTerminology,
  ) {
    final members = panelTracking?.members ?? [];
    final bool isDateEstablished = schedState != null && schedState.isSessionDateEstablished;
    final bool isBlockedMissingNominees = c.hasMissingPanelNominees || members.isEmpty;

    return OrbitCard(
      title: 'Panel Member Operations ($roleLabel Panel)',
      subtitle: 'Structured per-member tracking for Appointment, COI, Individual Dispatch, Reading Clock & Reports',
      titleIcon: Icons.groups_rounded,
      headerAction: OrbitBadge(
        label: isBlockedMissingNominees
            ? 'Missing Assessor Records'
            : '${members.length} Required $roleLabel${members.length > 1 ? "s" : ""}',
        variant: isBlockedMissingNominees ? OrbitBadgeVariant.warning : OrbitBadgeVariant.secondary,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isBlockedMissingNominees)
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.warning.withValues(alpha: 0.08),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.warning.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.warning_amber_rounded, size: 20, color: OrbitColors.warning),
                      SizedBox(width: 8),
                      Text(
                        'Assessor Nomination Records Missing',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Appointment workflow cannot proceed until approved assessor details are available. Attach/verify nominee records to unlock appointment release.',
                    style: TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () => _showAttachNomineesDialog(context, c),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    icon: const Icon(Icons.person_add_rounded, size: 14),
                    label: const Text('Attach Approved Assessor Records', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: members.length,
              separatorBuilder: (_, _) => const SizedBox(height: OrbitSpacing.sm),
              itemBuilder: (context, index) {
                final m = members[index];
                return _buildIndividualMemberCard(context, c, m, index + 1, roleLabel, docTerminology, isDateEstablished);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildIndividualMemberCard(
    BuildContext context,
    GovernanceCase c,
    MemberExecutionRecord m,
    int index,
    String roleLabel,
    String docTerminology,
    bool isDateEstablished,
  ) {
    // 1. Appointment status presentation
    final isApptAccepted = m.isAppointmentAccepted;
    final isApptDeclined = m.appointmentStatus == NomineeAppointmentStatus.declined;
    final isApptReleased = m.appointmentStatus == NomineeAppointmentStatus.released;

    // 2. COI status presentation
    final isCoiClear = m.isCoiClear;
    final isCoiConflict = m.coiStatus == NomineeCoiStatus.conflictIdentified;

    // 3. Dispatch status presentation
    final isDispatched = m.isDispatched;
    final isReadyForDispatch = m.isClearedForDispatch && !isDispatched;

    // 4. Reading Clock presentation (Authoritative: 1 or 2 calendar months from actual dispatch)
    final int readingMonths = Pgr12ReadingPeriodRule.getReadingPeriodMonths(c.applicationType);
    String readingClockText = 'Not Started';
    OrbitBadgeVariant readingBadgeVariant = OrbitBadgeVariant.secondary;
    if (isDispatched && m.readingDueDate != null) {
      final dueDate = DateTime.tryParse(m.readingDueDate!);
      if (dueDate != null) {
        final now = DateTime.now();
        final dueEndOfDay = DateTime(dueDate.year, dueDate.month, dueDate.day, 23, 59, 59);
        final isOverdue = now.isAfter(dueEndOfDay) && !m.isReportReceived;

        if (m.isReportReceived) {
          readingClockText = (m.reportStatus == ReportReceiptStatus.submittedLate) ? 'Submitted Late' : 'Submitted On Time';
          readingBadgeVariant = (m.reportStatus == ReportReceiptStatus.submittedLate) ? OrbitBadgeVariant.warning : OrbitBadgeVariant.success;
        } else if (isOverdue) {
          readingClockText = 'Overdue (Due: ${m.readingDueDate})';
          readingBadgeVariant = OrbitBadgeVariant.critical;
        } else {
          readingClockText = 'Reading Active (Due: ${m.readingDueDate})';
          readingBadgeVariant = OrbitBadgeVariant.info;
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: (isApptDeclined || isCoiConflict)
              ? OrbitColors.critical.withValues(alpha: 0.4)
              : OrbitColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Member Header: Name, Role, Type Tag
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: OrbitColors.blueHorizon.withValues(alpha: 0.12),
                child: Text(
                  '$index',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.displayName,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
                    ),
                    Text(
                      '${m.role} • ${m.isExternal ? "External" : "Internal"}',
                      style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              if (isApptDeclined || isCoiConflict)
                const OrbitBadge(label: 'REPLACEMENT REQUIRED', variant: OrbitBadgeVariant.critical)
              else if (isReadyForDispatch)
                const OrbitBadge(label: 'READY FOR DISPATCH', variant: OrbitBadgeVariant.success)
              else
                OrbitBadge(
                  label: m.isReportReceived ? 'REPORT COMPLETED' : 'IN PROGRESS',
                  variant: m.isReportReceived ? OrbitBadgeVariant.success : OrbitBadgeVariant.secondary,
                ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.xs),
          const Divider(height: 1),
          const SizedBox(height: OrbitSpacing.xs),

          // Status Grid / Stream
          Wrap(
            spacing: OrbitSpacing.md,
            runSpacing: 6,
            children: [
              // 1. Appointment Status
              _buildMemberStatusBlock(
                label: '1. APPOINTMENT',
                value: isApptAccepted
                    ? 'Accepted (${m.appointmentAcceptedAt?.split("T").first ?? "Recorded"})'
                    : isApptDeclined
                        ? 'Declined: ${m.appointmentDeclineReason ?? "No reason"}'
                        : isApptReleased
                            ? 'Released (Awaiting Response)'
                            : m.appointmentStatus.label,
                variant: isApptAccepted
                    ? OrbitBadgeVariant.success
                    : isApptDeclined
                        ? OrbitBadgeVariant.critical
                        : OrbitBadgeVariant.warning,
                icon: isApptAccepted
                    ? Icons.check_circle_rounded
                    : isApptDeclined
                        ? Icons.cancel_rounded
                        : Icons.mark_email_unread_rounded,
              ),

              // 2. Conflict of Interest (COI)
              _buildMemberStatusBlock(
                label: '2. COI DECLARATION',
                value: isCoiClear
                    ? 'Declared Clear'
                    : isCoiConflict
                        ? 'Conflict Identified: ACTION REQUIRED'
                        : 'Pending Declaration',
                variant: isCoiClear
                    ? OrbitBadgeVariant.success
                    : isCoiConflict
                        ? OrbitBadgeVariant.critical
                        : OrbitBadgeVariant.warning,
                icon: isCoiClear
                    ? Icons.verified_user_rounded
                    : isCoiConflict
                        ? Icons.warning_rounded
                        : Icons.pending_actions_rounded,
              ),

              // 3. Document Dispatch
              _buildMemberStatusBlock(
                label: '3. $docTerminology DISPATCH',
                value: isDispatched
                    ? 'Dispatched on ${m.actualDispatchDate} (Ref: ${m.dispatchEvidenceRef ?? "N/A"})'
                    : isReadyForDispatch
                        ? 'Ready for Individual Dispatch'
                        : 'Awaiting Appt & COI Clearance',
                variant: isDispatched
                    ? OrbitBadgeVariant.success
                    : isReadyForDispatch
                        ? OrbitBadgeVariant.primary
                        : OrbitBadgeVariant.secondary,
                icon: isDispatched
                    ? Icons.outbox_rounded
                    : isReadyForDispatch
                        ? Icons.send_rounded
                        : Icons.lock_outline_rounded,
              ),

              // 4. Reading Clock (1 or 2 Calendar Months)
              _buildMemberStatusBlock(
                label: '4. READING CLOCK ($readingMonths MONTH${readingMonths > 1 ? "S" : ""})',
                value: readingClockText,
                variant: readingBadgeVariant,
                icon: Icons.timer_outlined,
              ),

              // 5. Assessment Report Receipt
              _buildMemberStatusBlock(
                label: '5. ASSESSMENT REPORT',
                value: m.isReportReceived
                    ? 'Received: ${m.reportReceivedAt ?? ""} (Ref: ${m.reportDocumentRef ?? ""})'
                    : 'Report Pending',
                variant: m.isReportReceived ? OrbitBadgeVariant.success : OrbitBadgeVariant.secondary,
                icon: m.isReportReceived ? Icons.assignment_turned_in_rounded : Icons.pending_outlined,
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.sm),

          // Member Action Toolbar (Per-Member Controlled Mutations)
          _buildMemberActionToolbar(context, c, m, isDateEstablished, docTerminology),
        ],
      ),
    );
  }

  Widget _buildMemberActionToolbar(
    BuildContext context,
    GovernanceCase c,
    MemberExecutionRecord m,
    bool isDateEstablished,
    String docTerminology,
  ) {
    if (m.nomineeId.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: OrbitColors.surfaceSubdued.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: OrbitColors.border.withValues(alpha: 0.5)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline_rounded, size: 12, color: OrbitColors.textMuted),
            SizedBox(width: 4),
            Flexible(
              child: Text(
                'Locked: Assessor nominee record required before releasing appointment.',
                style: TextStyle(fontSize: 10, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
              ),
            ),
          ],
        ),
      );
    }

    if (m.appointmentStatus == NomineeAppointmentStatus.readyToRelease) {
      return Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ElevatedButton.icon(
            onPressed: () => widget.viewModel.releaseNomineeAppointment(
              caseId: c.id,
              nomineeId: m.nomineeId,
              actor: 'Secretariat Lead (OUMGC)',
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.send_rounded, size: 12),
            label: const Text('Release Appointment Package', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
          ),
          const Text('Approved nominee • Ready for release', style: TextStyle(fontSize: 10, color: OrbitColors.textMuted)),
        ],
      );
    }

    if (m.appointmentStatus == NomineeAppointmentStatus.released && !m.isAppointmentAccepted) {
      return Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          ElevatedButton.icon(
            onPressed: () => widget.viewModel.recordNomineeAppointmentResponse(
              caseId: c.id,
              nomineeId: m.nomineeId,
              isAccepted: true,
              actor: 'Secretariat Lead (OUMGC)',
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
              backgroundColor: OrbitColors.success,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.check_circle_outline_rounded, size: 12),
            label: const Text('Record Acceptance', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
          ),
          OutlinedButton.icon(
            onPressed: () => _showDeclineDialog(context, c, m),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
              foregroundColor: OrbitColors.critical,
            ),
            icon: const Icon(Icons.cancel_outlined, size: 12),
            label: const Text('Record Decline', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
          ),
        ],
      );
    }

    if (m.isAppointmentAccepted && m.coiStatus == NomineeCoiStatus.pendingDeclaration) {
      return Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          ElevatedButton.icon(
            onPressed: () => widget.viewModel.recordNomineeCoiDeclaration(
              caseId: c.id,
              nomineeId: m.nomineeId,
              isClear: true,
              actor: 'Secretariat Lead (OUMGC)',
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
              backgroundColor: OrbitColors.success,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.verified_user_outlined, size: 12),
            label: const Text('Record COI: Declared Clear', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
          ),
          OutlinedButton.icon(
            onPressed: () => _showCoiConflictDialog(context, c, m),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
              foregroundColor: OrbitColors.critical,
            ),
            icon: const Icon(Icons.warning_amber_rounded, size: 12),
            label: const Text('Record COI: Conflict', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
          ),
        ],
      );
    }

    if (m.isClearedForDispatch && !m.isDispatched) {
      final int readingMonths = Pgr12ReadingPeriodRule.getReadingPeriodMonths(c.applicationType);
      return Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          ElevatedButton.icon(
            onPressed: () => _showDispatchDialog(context, c, m, docTerminology),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.outbox_rounded, size: 12),
            label: Text('Record Dispatch ($docTerminology)', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
          ),
          Text('$readingMonths-month reading clock begins upon dispatch', style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted)),
        ],
      );
    }

    if (m.isDispatched && !m.isReportReceived) {
      return Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          ElevatedButton.icon(
            onPressed: () => _showReportReceiptDialog(context, c, m),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
              backgroundColor: OrbitColors.success,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.assignment_turned_in_outlined, size: 12),
            label: const Text('Record Assessment Report Receipt', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
          ),
        ],
      );
    }

    if (m.isReportReceived) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: OrbitColors.success.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: OrbitColors.success.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, size: 13, color: OrbitColors.success),
            const SizedBox(width: 4),
            Text(
              'Report received on ${m.reportReceivedAt ?? "Confirmed"} (${m.reportDocumentRef ?? ""})',
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.success),
            ),
          ],
        ),
      );
    }

    if (m.appointmentStatus == NomineeAppointmentStatus.declined || m.coiStatus == NomineeCoiStatus.conflictIdentified) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: OrbitColors.critical.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: const [
            Icon(Icons.error_outline_rounded, size: 13, color: OrbitColors.critical),
            SizedBox(width: 4),
            Expanded(
              child: Text(
                'REPLACEMENT REQUIRED: Initiate nominee replacement via Faculty / Secretariat.',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.critical),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildMemberStatusBlock({
    required String label,
    required String value,
    required OrbitBadgeVariant variant,
    required IconData icon,
  }) {
    Color color;
    switch (variant) {
      case OrbitBadgeVariant.success:
        color = OrbitColors.success;
        break;
      case OrbitBadgeVariant.critical:
        color = OrbitColors.critical;
        break;
      case OrbitBadgeVariant.warning:
        color = OrbitColors.warning;
        break;
      case OrbitBadgeVariant.primary:
        color = OrbitColors.blueHorizon;
        break;
      case OrbitBadgeVariant.info:
        color = OrbitColors.muniraViolet;
        break;
      case OrbitBadgeVariant.secondary:
      default:
        color = OrbitColors.textSecondary;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: OrbitColors.border.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: OrbitColors.textMuted.withValues(alpha: 0.9)),
              ),
              Text(
                value,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSessionSchedulingCard(
    BuildContext context,
    GovernanceCase c,
    SessionSchedulingState? schedState,
  ) {
    final bool hasDate = schedState != null && schedState.isSessionDateEstablished;

    return OrbitCard(
      title: 'Session Scheduling',
      subtitle: hasDate ? 'Date agreed with candidate & panel' : 'Tentative date required to unlock appointment releases',
      titleIcon: Icons.calendar_month_rounded,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDate ? '${schedState.scheduledDate} · ${schedState.scheduledTime}' : 'Tentative Date Not Established',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: hasDate ? OrbitColors.textPrimary : OrbitColors.critical,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasDate
                          ? (schedState.candidateAvailable ? 'Candidate confirmed • Mode: Virtual' : 'Awaiting candidate confirmation')
                          : 'Tentative date agreement required to unlock appointment releases.',
                      style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              OrbitBadge(
                label: hasDate ? 'DATE ESTABLISHED' : 'DATE REQUIRED',
                variant: hasDate ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (!hasDate)
                ElevatedButton.icon(
                  onPressed: () => _showEstablishSessionDateDialog(context, c),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.event_available_rounded, size: 12),
                  label: const Text('Establish Session Date', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                )
              else
                OutlinedButton.icon(
                  onPressed: () => _showRescheduleSessionDateDialog(context, c),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.edit_calendar_rounded, size: 12),
                  label: const Text('Reschedule Session', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChairpersonCard(
    BuildContext context,
    GovernanceCase c,
    SessionSchedulingState? schedState,
    PanelExecutionTracking? panelTracking,
  ) {
    final chairName = panelTracking?.chairperson?.displayName ?? schedState?.chairpersonName;
    final isConfirmed = panelTracking?.isChairpersonReady == true || schedState?.chairpersonConfirmed == true;
    final bool hasDate = schedState != null && schedState.isSessionDateEstablished;

    return OrbitCard(
      title: 'Chairperson Governance',
      subtitle: 'Dean / Deputy Dean selection with automated role-clash guard',
      titleIcon: Icons.how_to_reg_rounded,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chairName ?? 'Chairperson Not Assigned',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: chairName != null ? OrbitColors.textPrimary : OrbitColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isConfirmed
                          ? 'Availability confirmed • No role clash detected'
                          : 'Independent academic leader must be confirmed for session conduct.',
                      style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              OrbitBadge(
                label: isConfirmed ? 'CONFIRMED' : 'PENDING',
                variant: isConfirmed ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (!hasDate)
                const Text(
                  'Locked: Establish session date first.',
                  style: TextStyle(fontSize: 10, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
                )
              else
                ElevatedButton.icon(
                  onPressed: () => _showConfirmChairpersonDialog(context, c),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: isConfirmed ? OrbitColors.surfaceSubdued : OrbitColors.muniraViolet,
                    foregroundColor: isConfirmed ? OrbitColors.textPrimary : Colors.white,
                  ),
                  icon: const Icon(Icons.gavel_rounded, size: 12),
                  label: Text(
                    isConfirmed ? 'Change Chairperson' : 'Select & Confirm Chairperson',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSessionLogisticsCard(
    BuildContext context,
    GovernanceCase c,
    SessionLogisticsRecord? logistics,
  ) {
    final isReady = logistics != null && logistics.isReady;
    final bool hasNotice = logistics?.isNoticeIssued ?? false;
    final bool hasCalendar = logistics?.isCalendarInviteSent ?? false;
    final String meetUrl = logistics?.meetingUrl ?? '';

    return OrbitCard(
      title: 'Session Arrangement & Notification',
      subtitle: 'Google Meet virtual link, formal session notice & calendar invites',
      titleIcon: Icons.videocam_rounded,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meetUrl.isNotEmpty ? meetUrl : 'Meet URL Pending',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: meetUrl.isNotEmpty ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Notice: ${hasNotice ? "Issued" : "Pending"} • Calendar Invite: ${hasCalendar ? "Dispatched" : "Pending"}',
                      style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              OrbitBadge(
                label: isReady ? 'ARRANGEMENT READY' : 'INCOMPLETE',
                variant: isReady ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ElevatedButton.icon(
                onPressed: () => _showLogisticsDialog(context, c, logistics),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: isReady ? OrbitColors.surfaceSubdued : OrbitColors.blueHorizon,
                  foregroundColor: isReady ? OrbitColors.textPrimary : Colors.white,
                ),
                icon: const Icon(Icons.edit_note_rounded, size: 12),
                label: Text(
                  isReady ? 'Edit Session Arrangement' : 'Configure Arrangement & Notice',
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReadinessSummaryCard(
    BuildContext context,
    GovernanceCase c,
    SessionSchedulingState? schedState,
    PanelExecutionTracking? panelTracking,
    SessionLogisticsRecord? logistics,
    String readinessTitle,
    String sessionTitle,
  ) {
    final bool isDateEstablished = schedState != null && schedState.isSessionDateEstablished;
    final bool isApptDone = panelTracking != null && panelTracking.areAllAcceptancesComplete && panelTracking.areAllCoiClear;
    final bool isDispatchDone = panelTracking != null && panelTracking.areAllDispatchesComplete;
    final bool isReportsDone = panelTracking != null && panelTracking.areAllReportsReceived;
    final bool isChairDone = (panelTracking != null && panelTracking.isChairpersonReady) || (schedState?.chairpersonConfirmed == true);
    final bool isLogisticsDone = logistics != null && logistics.isReady;
    final bool isAllReady = isDateEstablished && isApptDone && isDispatchDone && isReportsDone && isChairDone && isLogisticsDone;

    final completedCount = (isDateEstablished ? 1 : 0) +
        (isApptDone ? 1 : 0) +
        (isDispatchDone ? 1 : 0) +
        (isReportsDone ? 1 : 0) +
        (isChairDone ? 1 : 0) +
        (isLogisticsDone ? 1 : 0);

    return OrbitCard(
      title: readinessTitle,
      subtitle: '$completedCount of 6 Operational Requirements Complete',
      titleIcon: Icons.verified_rounded,
      headerAction: OrbitBadge(
        label: isAllReady ? 'FINAL SESSION READY' : 'ACTION ITEMS PENDING',
        variant: isAllReady ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildChecklistRow('Session Date Established', isDateEstablished),
          const SizedBox(height: 4),
          _buildChecklistRow('Panel Appointments & COI Clear', isApptDone),
          const SizedBox(height: 4),
          _buildChecklistRow('Documents Dispatched (Reading Clock Active)', isDispatchDone),
          const SizedBox(height: 4),
          _buildChecklistRow('Assessment & Examination Reports Received', isReportsDone),
          const SizedBox(height: 4),
          _buildChecklistRow('Independent Chairperson Confirmed', isChairDone),
          const SizedBox(height: 4),
          _buildChecklistRow('Session Arrangement & Notification Ready', isLogisticsDone),
        ],
      ),
    );
  }

  Widget _buildChecklistRow(String title, bool isComplete) {
    return Row(
      children: [
        Icon(
          isComplete ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 14,
          color: isComplete ? OrbitColors.success : OrbitColors.textMuted,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: isComplete ? FontWeight.w700 : FontWeight.w500,
              color: isComplete ? OrbitColors.textPrimary : OrbitColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAuditHistorySection(BuildContext context, GovernanceCase c) {
    final List<Map<String, String>> auditRecords = [];

    if (c.submissionDate.isNotEmpty) {
      auditRecords.add({
        'title': 'Case Submission & Lifecycle Initialized',
        'timestamp': c.submissionDate,
        'description': 'Submitted to Faculty PGC for candidate ${c.candidateName} (${c.candidateId})',
        'actor': 'Faculty Administration',
      });
    }

    if (c.pgcDecisionSnapshot != null) {
      auditRecords.add({
        'title': 'Faculty PGC Endorsement (${c.pgcDecisionSnapshot!.decision})',
        'timestamp': c.pgcDecisionSnapshot!.decisionDate,
        'description': 'Endorsed in cycle ${c.pgcDecisionSnapshot!.cycleCode}. Method: ${c.pgcDecisionSnapshot!.decisionMethod}',
        'actor': c.pgcDecisionSnapshot!.recordedBy,
      });
    }

    if (c.mjpauDecisionSnapshot != null) {
      auditRecords.add({
        'title': 'MJPAU Committee Approval (${c.mjpauDecisionSnapshot!.decision})',
        'timestamp': c.mjpauDecisionSnapshot!.decisionDate,
        'description': 'Formally approved in cycle ${c.mjpauDecisionSnapshot!.mjpauCycle}. Paper Version: ${c.mjpauDecisionSnapshot!.sourcePaperVersion}',
        'actor': c.mjpauDecisionSnapshot!.recordedBy,
      });
    }

    if (c.operationalHandoff != null) {
      final h = c.operationalHandoff!;
      auditRecords.add({
        'title': 'Operational Handoff Activated (${h.executionStatus})',
        'timestamp': h.handoffDate,
        'description': 'Assigned to ${h.operationalTeam} (Primary Owner: ${h.primaryOwner})',
        'actor': 'OUMGC Governance Automation',
      });
    }

    final sched = c.sessionScheduling ?? c.operationalHandoff?.sessionScheduling;
    if (sched != null && sched.isSessionDateEstablished) {
      auditRecords.add({
        'title': 'Session Date Established (TASK-01)',
        'timestamp': sched.dateEstablishedAt ?? sched.scheduledDate ?? '',
        'description': 'Scheduled for ${sched.scheduledDate} at ${sched.scheduledTime}',
        'actor': sched.dateEstablishedBy ?? 'Secretariat Lead (OUMGC)',
      });
    }

    final panel = c.panelTracking ?? c.operationalHandoff?.panelTracking;
    if (panel != null) {
      for (final m in panel.members) {
        if (m.appointmentReleasedAt != null) {
          auditRecords.add({
            'title': 'Appointment Package Released: ${m.displayName}',
            'timestamp': m.appointmentReleasedAt!,
            'description': 'Formal appointment package issued to ${m.role}',
            'actor': 'Secretariat Lead (OUMGC)',
          });
        }
        if (m.isAppointmentAccepted && m.appointmentAcceptedAt != null) {
          auditRecords.add({
            'title': 'Appointment Accepted: ${m.displayName}',
            'timestamp': m.appointmentAcceptedAt!,
            'description': 'Nominee accepted panel appointment',
            'actor': m.displayName,
          });
        }
        if (m.isCoiClear && m.coiDeclaredAt != null) {
          auditRecords.add({
            'title': 'Conflict of Interest Declared Clear: ${m.displayName}',
            'timestamp': m.coiDeclaredAt!,
            'description': 'COI form verified and cleared',
            'actor': m.displayName,
          });
        }
        if (m.isDispatched && m.actualDispatchDate != null) {
          final int readingMonths = Pgr12ReadingPeriodRule.getReadingPeriodMonths(c.applicationType);
          auditRecords.add({
            'title': 'Examination Documents Dispatched: ${m.displayName}',
            'timestamp': m.actualDispatchDate!,
            'description': '$readingMonths-Month reading clock active (Due: ${m.readingDueDate ?? "N/A"}). Ref: ${m.dispatchEvidenceRef ?? "N/A"}',
            'actor': 'Secretariat Lead (OUMGC)',
          });
        }
        if (m.isReportReceived && m.reportReceivedAt != null) {
          auditRecords.add({
            'title': 'Assessment Report Received: ${m.displayName}',
            'timestamp': m.reportReceivedAt!,
            'description': 'Report filed. Document Reference: ${m.reportDocumentRef ?? "N/A"}',
            'actor': m.displayName,
          });
        }
      }

      if (panel.chairperson != null && panel.chairperson!.isConfirmed) {
        auditRecords.add({
          'title': 'Chairperson Confirmed: ${panel.chairperson!.displayName}',
          'timestamp': panel.chairperson!.confirmedAt ?? 'Confirmed',
          'description': 'Independent Dean confirmed with role-clash check verified',
          'actor': 'Secretariat Lead (OUMGC)',
        });
      }
    }

    return OrbitCard(
      title: 'Governance Timeline & Operational Audit Trail',
      subtitle: '${auditRecords.length} Recorded Governance & Operational Events',
      titleIcon: Icons.history_edu_rounded,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      headerAction: IconButton(
        icon: Icon(_isAuditHistoryExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded),
        tooltip: _isAuditHistoryExpanded ? 'Collapse' : 'Expand',
        onPressed: () => setState(() => _isAuditHistoryExpanded = !_isAuditHistoryExpanded),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_isAuditHistoryExpanded)
            Text(
              'Click expand to view all ${auditRecords.length} timeline and operational audit records.',
              style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
            )
          else if (auditRecords.isEmpty)
            const Text('No timeline events recorded.', style: TextStyle(fontSize: 11, color: OrbitColors.textMuted))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: auditRecords.length,
              separatorBuilder: (_, _) => const Divider(height: 12),
              itemBuilder: (context, index) {
                final e = auditRecords[index];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: const BoxDecoration(
                        color: OrbitColors.blueHorizon,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                e['title'] ?? '',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                              ),
                              const Spacer(),
                              Text(
                                e['timestamp']?.split('T').first ?? '',
                                style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted),
                              ),
                            ],
                          ),
                          if ((e['description'] ?? '').isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              e['description']!,
                              style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary),
                            ),
                          ],
                          if ((e['actor'] ?? '').isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              'Actor: ${e['actor']}',
                              style: const TextStyle(fontSize: 9.5, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // INTERACTIVE OPERATIONAL MUTATION DIALOGS & CALENDAR INTEGRATION
  // ===========================================================================

  Widget _buildSessionAvailabilityPicker({
    required TextEditingController dateController,
    required TextEditingController timeController,
    required void Function(void Function()) setDlgState,
    required BuildContext dialogContext,
  }) {
    final String selectedDate = dateController.text.trim();
    final String selectedTime = timeController.text.trim();

    // Check for mock clashes
    final bool hasDateConflict = selectedDate == '2026-09-15' ||
        selectedDate == '2026-09-17' ||
        selectedDate == '2026-09-18';
    final String conflictDetails = selectedDate == '2026-09-15'
        ? '⚠️ Overlaps with PGC Meeting 09/2026 & Ahmad Razak PD'
        : (selectedDate == '2026-09-17'
            ? '⚠️ Overlaps with MJPAU Committee Meeting'
            : (selectedDate == '2026-09-18'
                ? '⚠️ Overlaps with Priya Subramaniam PhD Viva'
                : ''));

    final List<Map<String, dynamic>> quickDates = [
      {'date': '2026-10-20', 'label': '20 Oct (Tue)', 'status': 'available', 'note': 'Free Slot'},
      {'date': '2026-10-22', 'label': '22 Oct (Thu)', 'status': 'available', 'note': 'Free Slot'},
      {'date': '2026-10-27', 'label': '27 Oct (Tue)', 'status': 'available', 'note': 'Free Slot'},
      {'date': '2026-11-05', 'label': '05 Nov (Thu)', 'status': 'available', 'note': 'Free Slot'},
      {'date': '2026-09-15', 'label': '15 Sep (Tue)', 'status': 'busy', 'note': 'PGC Meeting'},
      {'date': '2026-09-18', 'label': '18 Sep (Fri)', 'status': 'busy', 'note': 'Viva Session'},
    ];

    final List<String> quickTimes = ['10:00 AM', '02:30 PM', '03:30 PM', '04:00 PM'];

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued.withValues(alpha: 0.5),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_month_rounded, size: 14, color: OrbitColors.blueHorizon),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Session Availability Calendar',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  backgroundColor: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                ),
                icon: const Icon(Icons.calendar_month_rounded, size: 14, color: OrbitColors.blueHorizon),
                label: const Text('Open Interactive Calendar', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon)),
                onPressed: () async {
                  final initial = DateTime.tryParse(selectedDate) ?? DateTime(2026, 10, 20);
                  final picked = await SessionAvailabilityCalendarDialog.show(
                    dialogContext,
                    initialDate: initial,
                    initialTime: selectedTime,
                  );
                  if (picked != null) {
                    setDlgState(() {
                      dateController.text = picked.dateString;
                      timeController.text = picked.timeString;
                    });
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Quick Date Chips
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: quickDates.map((item) {
              final d = item['date'] as String;
              final isSelected = selectedDate == d;
              final isBusy = item['status'] == 'busy';

              return ChoiceChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isBusy ? OrbitColors.critical : OrbitColors.success,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${item['label']} • ${item['note']}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? Colors.white : (isBusy ? OrbitColors.critical : OrbitColors.textPrimary),
                      ),
                    ),
                  ],
                ),
                selected: isSelected,
                selectedColor: isBusy ? OrbitColors.critical : OrbitColors.blueHorizon,
                backgroundColor: OrbitColors.surface,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  setDlgState(() {
                    dateController.text = d;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          // Quick Time Slot Chips
          Row(
            children: [
              const Text('Quick Time: ', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary)),
              const SizedBox(width: 4),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: quickTimes.map((t) {
                    final isSelected = selectedTime == t;
                    return ChoiceChip(
                      label: Text(
                        t,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? Colors.white : OrbitColors.textPrimary,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: OrbitColors.muniraViolet,
                      backgroundColor: OrbitColors.surface,
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        setDlgState(() {
                          timeController.text = t;
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Availability / Conflict banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: hasDateConflict
                  ? OrbitColors.critical.withValues(alpha: 0.1)
                  : OrbitColors.success.withValues(alpha: 0.1),
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(
                color: hasDateConflict
                    ? OrbitColors.critical.withValues(alpha: 0.3)
                    : OrbitColors.success.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  hasDateConflict ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                  size: 13,
                  color: hasDateConflict ? OrbitColors.critical : OrbitColors.success,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    hasDateConflict
                        ? conflictDetails
                        : '🟢 Slot Available: No conflicting sessions or institutional meetings detected.',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: hasDateConflict ? OrbitColors.critical : OrbitColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showEstablishSessionDateDialog(BuildContext context, GovernanceCase c) {
    final dateController = TextEditingController(text: '2026-10-20');
    final timeController = TextEditingController(text: '10:00 AM');
    bool candidateConfirmed = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.calendar_month_rounded, color: OrbitColors.blueHorizon, size: 18),
              SizedBox(width: 8),
              Text('Establish Session Date (TASK-01)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Establishing the session date unlocks appointment package releases and session coordination.',
                  style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                ),
                const SizedBox(height: 10),
                _buildSessionAvailabilityPicker(
                  dateController: dateController,
                  timeController: timeController,
                  setDlgState: setDlgState,
                  dialogContext: ctx,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: dateController,
                        readOnly: true,
                        onTap: () async {
                          final initial = DateTime.tryParse(dateController.text.trim()) ?? DateTime(2026, 10, 20);
                          final picked = await SessionAvailabilityCalendarDialog.show(
                            ctx,
                            initialDate: initial,
                            initialTime: timeController.text.trim(),
                            candidateName: c.candidateName,
                            sessionType: c.applicationType.contains('PGR12-2') ? 'Viva Voce' : 'Proposal Defence',
                          );
                          if (picked != null) {
                            setDlgState(() {
                              dateController.text = picked.dateString;
                              timeController.text = picked.timeString;
                            });
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Scheduled Date (YYYY-MM-DD)',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          prefixIcon: const Icon(Icons.event_outlined, size: 16),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_month_rounded, size: 16, color: OrbitColors.blueHorizon),
                            tooltip: 'Open Availability Calendar',
                            onPressed: () async {
                              final initial = DateTime.tryParse(dateController.text.trim()) ?? DateTime(2026, 10, 20);
                              final picked = await SessionAvailabilityCalendarDialog.show(
                                ctx,
                                initialDate: initial,
                                initialTime: timeController.text.trim(),
                                candidateName: c.candidateName,
                                sessionType: c.applicationType.contains('PGR12-2') ? 'Viva Voce' : 'Proposal Defence',
                              );
                              if (picked != null) {
                                setDlgState(() {
                                  dateController.text = picked.dateString;
                                  timeController.text = picked.timeString;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: timeController,
                        onChanged: (_) => setDlgState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Scheduled Time (e.g. 10:00 AM)',
                          border: OutlineInputBorder(),
                          isDense: true,
                          prefixIcon: Icon(Icons.access_time_rounded, size: 16),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Candidate Availability Confirmed', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  value: candidateConfirmed,
                  onChanged: (val) => setDlgState(() => candidateConfirmed = val),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final date = dateController.text.trim();
                final time = timeController.text.trim();
                if (date.isNotEmpty && time.isNotEmpty) {
                  widget.viewModel.establishSessionDate(
                    caseId: c.id,
                    scheduledDate: date,
                    scheduledTime: time,
                    actor: 'Secretariat Lead (OUMGC)',
                  );
                  Navigator.of(ctx).pop();
                }
              },
              child: const Text('Establish Date'),
            ),
          ],
        ),
      ),
    );
  }

  void _showRescheduleSessionDateDialog(BuildContext context, GovernanceCase c) {
    final sched = c.sessionScheduling ?? c.operationalHandoff?.sessionScheduling;
    final dateController = TextEditingController(text: sched?.scheduledDate ?? '2026-11-05');
    final timeController = TextEditingController(text: sched?.scheduledTime ?? '02:30 PM');
    final reasonController = TextEditingController(text: 'Panel member availability adjustment');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.edit_calendar_rounded, color: OrbitColors.warning, size: 18),
              SizedBox(width: 8),
              Text('Reschedule Session Date', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSessionAvailabilityPicker(
                  dateController: dateController,
                  timeController: timeController,
                  setDlgState: setDlgState,
                  dialogContext: ctx,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: dateController,
                        readOnly: true,
                        onTap: () async {
                          final initial = DateTime.tryParse(dateController.text.trim()) ?? DateTime(2026, 10, 20);
                          final picked = await SessionAvailabilityCalendarDialog.show(
                            ctx,
                            initialDate: initial,
                            initialTime: timeController.text.trim(),
                            candidateName: c.candidateName,
                            sessionType: c.applicationType.contains('PGR12-2') ? 'Viva Voce' : 'Proposal Defence',
                          );
                          if (picked != null) {
                            setDlgState(() {
                              dateController.text = picked.dateString;
                              timeController.text = picked.timeString;
                            });
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'New Scheduled Date (YYYY-MM-DD)',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          prefixIcon: const Icon(Icons.event_outlined, size: 16),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_month_rounded, size: 16, color: OrbitColors.blueHorizon),
                            tooltip: 'Open Availability Calendar',
                            onPressed: () async {
                              final initial = DateTime.tryParse(dateController.text.trim()) ?? DateTime(2026, 10, 20);
                              final picked = await SessionAvailabilityCalendarDialog.show(
                                ctx,
                                initialDate: initial,
                                initialTime: timeController.text.trim(),
                                candidateName: c.candidateName,
                                sessionType: c.applicationType.contains('PGR12-2') ? 'Viva Voce' : 'Proposal Defence',
                              );
                              if (picked != null) {
                                setDlgState(() {
                                  dateController.text = picked.dateString;
                                  timeController.text = picked.timeString;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: timeController,
                        onChanged: (_) => setDlgState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'New Scheduled Time (e.g. 02:30 PM)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Reason for Rescheduling',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final date = dateController.text.trim();
                final time = timeController.text.trim();
                final reason = reasonController.text.trim();
                if (date.isNotEmpty && time.isNotEmpty) {
                  widget.viewModel.rescheduleSessionDate(
                    caseId: c.id,
                    newDate: date,
                    newTime: time,
                    reason: reason.isNotEmpty ? reason : 'Administrative reschedule',
                    actor: 'Secretariat Lead (OUMGC)',
                  );
                  Navigator.of(ctx).pop();
                }
              },
              child: const Text('Confirm Reschedule'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeclineDialog(BuildContext context, GovernanceCase c, MemberExecutionRecord m) {
    final reasonController = TextEditingController(text: 'Sabbatical leave / Unavailable during examination window');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.cancel_outlined, color: OrbitColors.critical, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('Record Decline: ${m.displayName}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Recording a decline will mark this nominee as requiring replacement and trigger a replacement follow-up task.',
                style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Decline Reason',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.critical, foregroundColor: Colors.white),
            onPressed: () {
              final reason = reasonController.text.trim();
              widget.viewModel.recordNomineeAppointmentResponse(
                caseId: c.id,
                nomineeId: m.nomineeId,
                isAccepted: false,
                remarks: reason.isNotEmpty ? reason : 'Declined by nominee',
                actor: 'Secretariat Lead (OUMGC)',
              );
              Navigator.of(ctx).pop();
            },
            child: const Text('Record Decline'),
          ),
        ],
      ),
    );
  }

  void _showCoiConflictDialog(BuildContext context, GovernanceCase c, MemberExecutionRecord m) {
    final conflictController = TextEditingController(text: 'Co-authored publication with candidate within past 3 years');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: OrbitColors.critical, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('Record COI Conflict: ${m.displayName}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'A declared conflict prevents document dispatch and blocks session readiness until an unconflicted replacement is appointed.',
                style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: conflictController,
                decoration: const InputDecoration(
                  labelText: 'Conflict of Interest Details',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.critical, foregroundColor: Colors.white),
            onPressed: () {
              final details = conflictController.text.trim();
              widget.viewModel.recordNomineeCoiDeclaration(
                caseId: c.id,
                nomineeId: m.nomineeId,
                isClear: false,
                conflictDetails: details.isNotEmpty ? details : 'Conflict identified',
                actor: 'Secretariat Lead (OUMGC)',
              );
              Navigator.of(ctx).pop();
            },
            child: const Text('Record Conflict'),
          ),
        ],
      ),
    );
  }

  void _showDispatchDialog(BuildContext context, GovernanceCase c, MemberExecutionRecord m, String docTerminology) {
    final dateController = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
    final refController = TextEditingController(text: 'DPS/${DateTime.now().year}/${m.nomineeId}');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.outbox_rounded, color: OrbitColors.blueHorizon, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('Dispatch $docTerminology: ${m.displayName}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: OrbitColors.muniraViolet.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: OrbitColors.muniraViolet.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 16, color: OrbitColors.muniraViolet),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Authoritative Rule: 1-calendar-month reading clock will automatically start on this actual dispatch date.',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.muniraViolet),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: dateController,
                decoration: const InputDecoration(
                  labelText: 'Actual Dispatch Date (YYYY-MM-DD)',
                  border: OutlineInputBorder(),
                  isDense: true,
                  prefixIcon: Icon(Icons.event_available_outlined, size: 16),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: refController,
                decoration: const InputDecoration(
                  labelText: 'Dispatch Evidence Reference',
                  border: OutlineInputBorder(),
                  isDense: true,
                  prefixIcon: Icon(Icons.tag_rounded, size: 16),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final date = dateController.text.trim();
              final ref = refController.text.trim();
              if (date.isNotEmpty && ref.isNotEmpty) {
                widget.viewModel.recordDocumentDispatch(
                  caseId: c.id,
                  nomineeId: m.nomineeId,
                  dispatchDate: DateTime.tryParse(date),
                  dispatchReference: ref,
                  actor: 'Secretariat Lead (OUMGC)',
                );
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Record Dispatch & Start Clock'),
          ),
        ],
      ),
    );
  }

  void _showReportReceiptDialog(BuildContext context, GovernanceCase c, MemberExecutionRecord m) {
    final dateController = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
    final refController = TextEditingController(text: 'RPT/${DateTime.now().year}/${m.nomineeId}');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.assignment_turned_in_outlined, color: OrbitColors.success, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text('Record Report: ${m.displayName}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (m.readingDueDate != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('Reading Due Date: ${m.readingDueDate}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary)),
                  ),
                TextField(
                  controller: dateController,
                  decoration: const InputDecoration(
                    labelText: 'Report Receipt Date (YYYY-MM-DD)',
                    border: OutlineInputBorder(),
                    isDense: true,
                    prefixIcon: Icon(Icons.event_outlined, size: 16),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: refController,
                  decoration: const InputDecoration(
                    labelText: 'Report Document Reference',
                    border: OutlineInputBorder(),
                    isDense: true,
                    prefixIcon: Icon(Icons.description_outlined, size: 16),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.success,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final date = dateController.text.trim();
                final ref = refController.text.trim();
                if (date.isNotEmpty && ref.isNotEmpty) {
                  widget.viewModel.recordReportReceipt(
                    caseId: c.id,
                    nomineeId: m.nomineeId,
                    documentReference: ref,
                    receivedDate: DateTime.tryParse(date),
                    actor: 'Secretariat Lead (OUMGC)',
                  );
                  Navigator.of(ctx).pop();
                }
              },
              child: const Text('Record Report'),
            ),
          ],
        ),
      ),
    );
  }

  void _showConfirmChairpersonDialog(BuildContext context, GovernanceCase c) {
    final candidateDeans = [
      'Prof. Dr. Ahmad Zahid (Dean, Faculty of Education)',
      'Assoc. Prof. Dr. Siti Aminah (Deputy Dean, FBM)',
      'Prof. Dr. Tan Sri Academician (Dean, Faculty of Technology)',
      'Prof. Dr. Thesis Supervisor', // Available to test clash guard
    ];

    String selectedName = candidateDeans.first;
    final customNameController = TextEditingController();
    bool isCustom = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final effectiveName = isCustom ? customNameController.text.trim() : selectedName;
          final bool hasClash = ChairpersonRoleClashDetector.hasRoleClash(
            chairpersonPersonIdOrName: effectiveName,
            supervisors: c.paper.supervisors,
            examinerNominees: c.paper.examinerNominees,
          );

          return AlertDialog(
            title: Row(
              children: const [
                Icon(Icons.gavel_rounded, color: OrbitColors.muniraViolet, size: 18),
                SizedBox(width: 8),
                Text('Select & Confirm Chairperson (TASK-05)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              ],
            ),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The Chairperson must be an independent academic leader (e.g. Dean/Deputy Dean) and must not have a role clash with the Supervisory committee or Examination panel.',
                    style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  if (!isCustom)
                    DropdownButtonFormField<String>(
                      initialValue: selectedName,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Faculty Dean / Governance Roster',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: candidateDeans.map((d) {
                        return DropdownMenuItem(value: d, child: Text(d, style: const TextStyle(fontSize: 11.5)));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setDlgState(() => selectedName = val);
                      },
                    )
                  else
                    TextField(
                      controller: customNameController,
                      decoration: const InputDecoration(
                        labelText: 'Chairperson Full Name',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (_) => setDlgState(() {}),
                    ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setDlgState(() => isCustom = !isCustom),
                    icon: Icon(isCustom ? Icons.list_rounded : Icons.edit_rounded, size: 14),
                    label: Text(isCustom ? 'Select from Roster' : 'Enter Custom Name', style: const TextStyle(fontSize: 11)),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (hasClash ? OrbitColors.critical : OrbitColors.success).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: (hasClash ? OrbitColors.critical : OrbitColors.success).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(hasClash ? Icons.cancel_outlined : Icons.check_circle_outline_rounded,
                            size: 15, color: hasClash ? OrbitColors.critical : OrbitColors.success),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            hasClash
                                ? 'Role Clash Detected: Selected Chairperson is a Supervisor or Examiner on this case.'
                                : 'Role Clash Check Passed: No conflict with Supervisory committee or Panel.',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: hasClash ? OrbitColors.critical : OrbitColors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.muniraViolet,
                  foregroundColor: Colors.white,
                ),
                onPressed: hasClash || effectiveName.isEmpty
                    ? null
                    : () {
                        widget.viewModel.confirmChairperson(
                          caseId: c.id,
                          chairpersonPersonId: 'CHAIR-${DateTime.now().millisecondsSinceEpoch}',
                          chairpersonName: effectiveName,
                          isAvailableForSession: true,
                          actor: 'Secretariat Lead (OUMGC)',
                        );
                        Navigator.of(ctx).pop();
                      },
                child: const Text('Confirm Chairperson'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showLogisticsDialog(BuildContext context, GovernanceCase c, SessionLogisticsRecord? logistics) {
    final urlController = TextEditingController(text: (logistics?.meetingUrl.isNotEmpty == true) ? logistics!.meetingUrl : 'https://meet.google.com/oum-viva-${c.id.toLowerCase()}');
    final notesController = TextEditingController(text: logistics?.briefingPackNotes ?? 'Briefing pack and evaluation forms prepared.');
    bool isNotice = logistics?.isNoticeIssued ?? true;
    bool isCalendar = logistics?.isCalendarInviteSent ?? true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Row(
            children: const [
              Icon(Icons.videocam_rounded, color: OrbitColors.blueHorizon, size: 18),
              SizedBox(width: 8),
              Text('Session Arrangement & Notification (TASK-06)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            ],
          ),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: urlController,
                  decoration: const InputDecoration(
                    labelText: 'Google Meet Virtual URL',
                    border: OutlineInputBorder(),
                    isDense: true,
                    prefixIcon: Icon(Icons.link_rounded, size: 16),
                  ),
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Formal Session Notice Issued to Panel & Candidate', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  value: isNotice,
                  onChanged: (val) => setDlgState(() => isNotice = val ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Google Calendar Invitation Dispatched', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  value: isCalendar,
                  onChanged: (val) => setDlgState(() => isCalendar = val ?? false),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Briefing Pack / Notes (Optional)',
                    helperText: 'Optional secretariat notes or evaluation guidelines',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final url = urlController.text.trim();
                final notes = notesController.text.trim();
                final updatedLogistics = SessionLogisticsRecord(
                  deliveryMode: SessionDeliveryMode.online,
                  meetingPlatform: 'Google Meet',
                  meetingUrl: url.isNotEmpty ? url : 'https://meet.google.com/oum-session',
                  isNoticeIssued: isNotice,
                  noticeIssuedAt: isNotice ? DateTime.now().toIso8601String().split('T').first : null,
                  isCalendarInviteSent: isCalendar,
                  calendarInviteSentAt: isCalendar ? DateTime.now().toIso8601String().split('T').first : null,
                  briefingPackNotes: notes,
                );
                widget.viewModel.updateSessionLogistics(
                  caseId: c.id,
                  logistics: updatedLogistics,
                  actor: 'Secretariat Lead (OUMGC)',
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save Arrangement'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAttachNomineesDialog(BuildContext context, GovernanceCase c) {
    final isPgr1 = c.applicationType.contains('PGR12-1') || c.applicationType.toLowerCase().contains('proposal');
    final roleLabel = isPgr1 ? 'Assessor' : 'Examiner';

    final name1Controller = TextEditingController(text: 'Assoc. Prof. Dr. Siti Aminah binti Yusof');
    final inst1Controller = TextEditingController(text: 'Faculty of Technology & Applied Sciences, OUM');
    bool isExt1 = false;

    final name2Controller = TextEditingController(text: 'Prof. Dr. Hashim bin Abdullah');
    final inst2Controller = TextEditingController(text: 'Universiti Malaya (UM)');
    bool isExt2 = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.person_add_alt_1_rounded, color: OrbitColors.blueHorizon, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Attach Approved $roleLabel Records', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: OrbitColors.warning.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: OrbitColors.warning.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 16, color: OrbitColors.warning),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Enter the $roleLabel details approved by MJPAU. Attaching nominees unlocks individual appointment release and tracking.',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Nominee 1
                  Text('1. Primary $roleLabel', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: name1Controller,
                    decoration: InputDecoration(
                      labelText: '$roleLabel 1 Full Name',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: inst1Controller,
                    decoration: const InputDecoration(
                      labelText: 'Institution / Faculty',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('External Appointee', style: TextStyle(fontSize: 11)),
                    value: isExt1,
                    onChanged: (v) => setDlgState(() => isExt1 = v ?? false),
                  ),
                  const Divider(height: 20),

                  // Nominee 2
                  Text('2. Secondary $roleLabel', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: name2Controller,
                    decoration: InputDecoration(
                      labelText: '$roleLabel 2 Full Name',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: inst2Controller,
                    decoration: const InputDecoration(
                      labelText: 'Institution / Faculty',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('External Appointee', style: TextStyle(fontSize: 11)),
                    value: isExt2,
                    onChanged: (v) => setDlgState(() => isExt2 = v ?? false),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
              label: const Text('Attach & Unlock Workflow'),
              onPressed: () {
                final n1 = name1Controller.text.trim();
                final i1 = inst1Controller.text.trim();
                final n2 = name2Controller.text.trim();
                final i2 = inst2Controller.text.trim();

                final nominees = <ExaminerNominee>[];
                if (n1.isNotEmpty) {
                  nominees.add(ExaminerNominee(
                    id: 'NOM-${c.id}-01',
                    name: n1,
                    institution: i1.isNotEmpty ? i1 : 'OUM',
                    role: '$roleLabel 1 (${isExt1 ? "External" : "Internal"})',
                    isExternal: isExt1,
                  ));
                }
                if (n2.isNotEmpty) {
                  nominees.add(ExaminerNominee(
                    id: 'NOM-${c.id}-02',
                    name: n2,
                    institution: i2.isNotEmpty ? i2 : 'External Institution',
                    role: '$roleLabel 2 (${isExt2 ? "External" : "Internal"})',
                    isExternal: isExt2,
                  ));
                }

                if (nominees.isNotEmpty) {
                  widget.viewModel.attachAssessorNominees(
                    caseId: c.id,
                    nominees: nominees,
                    actor: 'Secretariat Lead (OUMGC)',
                  );
                  Navigator.of(ctx).pop();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
