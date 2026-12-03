import 'package:flutter/material.dart';
import '../../../../canonical/services/supervision_handoff_execution_service.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_floating_window_scaffold.dart';
import '../../../governance/models/governance_models.dart';
import '../../../governance/view_models/governance_view_model.dart';

/// Floating, draggable, resizable Execution Desk for post-MJPAU Operational Handoff packages.
///
/// For PGR01 / PGR02 Supervision packages, displays a 2-Pane Workspace:
/// - Left Pane: Candidate & MJPAU approval summary, Appointed & Outgoing Supervisor recipient
///   details, dispatch remarks, and operational execution controls.
/// - Right Pane: Live Official Letterhead Previews (Appointment Letter & Digital Acceptance Form,
///   Outgoing Supervisor End-of-Service & Credential Archive Statement, and Admin Candidate Folder
///   Filing status).
class GovernanceHandoffExecutionModal extends StatefulWidget {
  const GovernanceHandoffExecutionModal({
    super.key,
    required this.governanceCase,
    required this.viewModel,
    this.actor = 'OUMGC Secretariat / Prototype Manager',
    this.onExecuted,
  });

  final GovernanceCase governanceCase;
  final GovernanceViewModel viewModel;
  final String actor;
  final VoidCallback? onExecuted;

  static Future<void> show(
    BuildContext context, {
    required GovernanceCase governanceCase,
    required GovernanceViewModel viewModel,
    String actor = 'OUMGC Secretariat / Prototype Manager',
    VoidCallback? onExecuted,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => GovernanceHandoffExecutionModal(
        governanceCase: governanceCase,
        viewModel: viewModel,
        actor: actor,
        onExecuted: onExecuted,
      ),
    );
  }

  @override
  State<GovernanceHandoffExecutionModal> createState() =>
      _GovernanceHandoffExecutionModalState();
}

class _GovernanceHandoffExecutionModalState
    extends State<GovernanceHandoffExecutionModal> {
  final TextEditingController _notesController = TextEditingController();
  int _selectedPreviewTab = 0;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _executeStep(GovernanceCase c, HandoffTask task) {
    final executed = widget.viewModel.executeNextOperationalHandoffStep(
      caseId: c.id,
      taskId: task.id,
      actor: widget.actor,
      notes: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null,
    );
    if (executed) {
      widget.onExecuted?.call();
      if (mounted) {
        final isSup =
            SupervisionHandoffExecutionService.isSupervisionGovernanceCase(c);
        final offer = isSup
            ? SupervisionHandoffExecutionService.instance
                .previewOrSyncFromCase(c)
            : null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isSup && task.id.endsWith('-01') && offer != null
                  ? 'Dispatched official appointment letter to ${offer.incomingSupervisorName}${offer.isChangeOfSupervisor ? ' and End-of-Service statement to ${offer.previousSupervisorName}' : ''}.'
                  : 'Executed "${task.title}" and dispatched official notifications for ${c.candidateName}.',
            ),
            backgroundColor: OrbitColors.success,
          ),
        );
      }
    }
  }

  void _executeAllActionable(GovernanceCase c) {
    int count = 0;
    while (count < 10) {
      final latest = widget.viewModel.cases
          .where((item) => item.id == c.id)
          .firstOrNull;
      final handoff = latest?.operationalHandoff;
      if (handoff == null) break;
      final nextTask = handoff.tasks
          .where((t) => !t.isCompleted && t.isActionable(handoff.tasks))
          .firstOrNull;
      if (nextTask == null) break;
      final ok = widget.viewModel.executeNextOperationalHandoffStep(
        caseId: c.id,
        taskId: nextTask.id,
        actor: widget.actor,
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
      );
      if (!ok) break;
      count++;
    }
    if (count > 0) {
      widget.onExecuted?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Completed $count operational handoff step(s) and updated official registry for ${c.candidateName}.',
            ),
            backgroundColor: OrbitColors.success,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.viewModel,
        SupervisionHandoffExecutionService.instance,
      ]),
      builder: (context, _) {
        final c = widget.viewModel.cases
                .where((item) => item.id == widget.governanceCase.id)
                .firstOrNull ??
            widget.governanceCase;
        final handoff = c.operationalHandoff;
        final tasks = handoff?.tasks ?? const <HandoffTask>[];
        final completedCount = tasks.where((t) => t.isCompleted).length;
        final totalCount = tasks.length;
        final allDone = totalCount > 0 && completedCount == totalCount;
        final hasActionable =
            tasks.any((t) => !t.isCompleted && t.isActionable(tasks));
        final isSupervision =
            SupervisionHandoffExecutionService.isSupervisionGovernanceCase(c);
        final supervisionOffer = isSupervision
            ? SupervisionHandoffExecutionService.instance
                .previewOrSyncFromCase(c)
            : null;
        final step1Task = tasks.isNotEmpty ? tasks.first : null;
        final canDispatchStep1 = step1Task != null &&
            !step1Task.isCompleted &&
            step1Task.isActionable(tasks);

        return OrbitFloatingWindowScaffold(
          title: isSupervision
              ? 'Supervision Execution & Official Letter Preview Workspace'
              : 'Governance Handoff & Execution Desk',
          subtitle:
              '${c.candidateName} (${c.candidateId}) • ${c.orbitCaseRef} • ${c.applicationType}',
          icon: Icons.assignment_turned_in_rounded,
          initialWidth: isSupervision ? 1140 : 920,
          initialHeight: isSupervision ? 760 : 680,
          bottomBar: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.lg,
              vertical: OrbitSpacing.md,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    OrbitBadge(
                      label: allDone
                          ? 'ALL COMPLETED ($completedCount/$totalCount)'
                          : '$completedCount/$totalCount COMPLETED',
                      variant: allDone
                          ? OrbitBadgeVariant.success
                          : OrbitBadgeVariant.primary,
                      showDot: true,
                    ),
                    if (supervisionOffer != null &&
                        supervisionOffer.isDispatched &&
                        !supervisionOffer.isAccepted) ...[
                      const SizedBox(width: 10),
                      OrbitBadge(
                        label:
                            'Awaiting Acceptance: ${supervisionOffer.incomingSupervisorName}',
                        variant: OrbitBadgeVariant.warning,
                      ),
                    ] else if (supervisionOffer != null &&
                        supervisionOffer.isAccepted) ...[
                      const SizedBox(width: 10),
                      OrbitBadge(
                        label:
                            'Slip Filed in Admin Candidate Folder (${supervisionOffer.acceptanceSlipRef})',
                        variant: OrbitBadgeVariant.success,
                      ),
                    ],
                  ],
                ),
                Row(
                  children: [
                    if (isSupervision && canDispatchStep1) ...[
                      ElevatedButton.icon(
                        key: ValueKey('dispatch_supervision_letters_${c.id}'),
                        onPressed: () => _executeStep(c, step1Task),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.blueHorizon,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.send_rounded, size: 16),
                        label: Text(
                          supervisionOffer!.isChangeOfSupervisor
                              ? 'Dispatch Appointment Letter & End-of-Service Notice'
                              : 'Dispatch Official Appointment Letter',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ] else if (!isSupervision && hasActionable) ...[
                      ElevatedButton.icon(
                        key: ValueKey('exec_all_${c.id}'),
                        onPressed: () => _executeAllActionable(c),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.success,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.done_all_rounded, size: 16),
                        label: const Text(
                          'Execute All Unblocked Steps & Dispatch',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          body: isSupervision && supervisionOffer != null
              ? _buildSupervisionTwoPaneBody(c, tasks, supervisionOffer)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(OrbitSpacing.lg),
                  child: _buildStandardExecutionColumn(c, tasks),
                ),
        );
      },
    );
  }

  Widget _buildSupervisionTwoPaneBody(
    GovernanceCase c,
    List<HandoffTask> tasks,
    SupervisionExecutionOffer offer,
  ) {
    final maxTabIndex = offer.isChangeOfSupervisor ? 2 : 1;
    final activePreviewTab = _selectedPreviewTab.clamp(0, maxTabIndex);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // LEFT PANE (44%): Recipient Summary, Dispatch Remarks & Operational Steps
        Expanded(
          flex: 44,
          child: Container(
            decoration: const BoxDecoration(
              border: Border(right: BorderSide(color: OrbitColors.border)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCaseSummaryBanner(c),
                  const SizedBox(height: OrbitSpacing.md),
                  _buildRecipientManifestCard(offer),
                  const SizedBox(height: OrbitSpacing.md),
                  if (offer.isDispatched && !offer.isAccepted)
                    Container(
                      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
                      padding: const EdgeInsets.all(OrbitSpacing.md),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 18,
                            color: Color(0xFFB45309),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Letters delivered to ${offer.incomingSupervisorName}${offer.isChangeOfSupervisor ? ' and ${offer.previousSupervisorName}' : ''}. Switch persona to "${offer.incomingSupervisorName}" in the top-right switcher to inspect the letter & digitally sign acceptance — Admin will be notified automatically.',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF92400E),
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  TextField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      labelText: 'Secretariat Dispatch Remarks (Optional)',
                      hintText:
                          'e.g., Dispatched following MJPAU Bil. 09/2026 confirmation.',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.lg),
                  const Text(
                    'Operational Execution Steps',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: OrbitColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.sm),
                  ..._buildTaskCards(c, tasks, isSupervision: true, offer: offer),
                ],
              ),
            ),
          ),
        ),

        // RIGHT PANE (56%): Official Letterhead & Admin Candidate Folder Previews
        Expanded(
          flex: 56,
          child: Container(
            color: OrbitColors.surfaceSubdued,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Preview Tabs Bar
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OrbitSpacing.md,
                    vertical: OrbitSpacing.sm,
                  ),
                  decoration: const BoxDecoration(
                    color: OrbitColors.surface,
                    border: Border(
                      bottom: BorderSide(color: OrbitColors.border),
                    ),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildPreviewTabChip(
                        index: 0,
                        activeIndex: activePreviewTab,
                        icon: Icons.mark_email_read_outlined,
                        label: 'Appointment Letter & Acceptance Slip',
                      ),
                      if (offer.isChangeOfSupervisor)
                        _buildPreviewTabChip(
                          index: 1,
                          activeIndex: activePreviewTab,
                          icon: Icons.history_edu_rounded,
                          label: 'Outgoing End-of-Service Statement',
                        ),
                      _buildPreviewTabChip(
                        index: offer.isChangeOfSupervisor ? 2 : 1,
                        activeIndex: activePreviewTab,
                        icon: Icons.folder_shared_outlined,
                        fallbackIcon: Icons.lock_person_outlined,
                        label: 'Admin Candidate Folder Record',
                      ),
                    ],
                  ),
                ),

                // Preview Document Canvas
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(OrbitSpacing.lg),
                    child: activePreviewTab == 0
                        ? _buildIncomingAppointmentLetterPreview(offer)
                        : (offer.isChangeOfSupervisor && activePreviewTab == 1
                            ? _buildOutgoingEndOfServicePreview(offer)
                            : _buildAdminCandidateFolderPreview(offer)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewTabChip({
    required int index,
    required int activeIndex,
    required IconData icon,
    IconData? fallbackIcon,
    required String label,
  }) {
    final isSelected = index == activeIndex;
    return InkWell(
      onTap: () => setState(() => _selectedPreviewTab = index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? OrbitColors.blueHorizon.withValues(alpha: 0.1)
              : OrbitColors.surfaceSubdued,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              fallbackIcon ?? icon,
              size: 15,
              color: isSelected
                  ? OrbitColors.blueHorizon
                  : OrbitColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected
                    ? OrbitColors.blueHorizon
                    : OrbitColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipientManifestCard(SupervisionExecutionOffer offer) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.people_alt_outlined,
                size: 16,
                color: OrbitColors.blueHorizon,
              ),
              SizedBox(width: 6),
              Text(
                'RECIPIENT & COMMUNICATION MANIFEST',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: OrbitColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Recipient 1: Appointed Incoming Supervisor
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'TO APPOINTED ${offer.incomingSupervisorRole.toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF166534),
                      ),
                    ),
                    OrbitBadge(
                      label: offer.isAccepted
                          ? 'Accepted & Signed ✓'
                          : (offer.isDispatched
                              ? 'Delivered · Awaiting Acceptance'
                              : 'Staged for Dispatch'),
                      variant: offer.isAccepted
                          ? OrbitBadgeVariant.success
                          : (offer.isDispatched
                              ? OrbitBadgeVariant.info
                              : OrbitBadgeVariant.secondary),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  offer.incomingSupervisorName,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: OrbitColors.textPrimary,
                  ),
                ),
                Text(
                  '${offer.incomingSupervisorInstitution} • ${offer.incomingSupervisorEmail}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: OrbitColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Payload: Official Appointment Letter (${offer.letterReference}) + Digital Acceptance Slip + Prior Progress Dossier',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF15803D),
                  ),
                ),
              ],
            ),
          ),

          // Recipient 2: Outgoing / Previous Supervisor (for PGR02)
          if (offer.isChangeOfSupervisor &&
              offer.previousSupervisorName != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: OrbitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'TO OUTGOING / PREVIOUS SUPERVISOR',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: OrbitColors.textSecondary,
                        ),
                      ),
                      OrbitBadge(
                        label: offer.isDispatched
                            ? 'End-of-Service Sent & Archived'
                            : 'Staged for Dispatch',
                        variant: offer.isDispatched
                            ? OrbitBadgeVariant.info
                            : OrbitBadgeVariant.secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    offer.previousSupervisorName!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: OrbitColors.textPrimary,
                    ),
                  ),
                  if (offer.previousSupervisorEmail != null)
                    Text(
                      'Open University Malaysia • ${offer.previousSupervisorEmail}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: OrbitColors.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    'Payload: Official End-of-Service Statement (${offer.endOfServiceNoticeRef}) + Retained Archived Record (${offer.previousTenurePeriod}) for Credentials & Claims',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: OrbitColors.blueHorizon,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIncomingAppointmentLetterPreview(
    SupervisionExecutionOffer offer,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: OrbitColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OPEN UNIVERSITY MALAYSIA',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F2942),
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      'Centre for Graduate Studies / OUM Graduate Centre (OUMGC)',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: OrbitColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OrbitBadge(
                label: offer.isDispatched ? 'DISPATCHED' : 'LIVE PREVIEW',
                variant: offer.isDispatched
                    ? OrbitBadgeVariant.success
                    : OrbitBadgeVariant.info,
              ),
            ],
          ),
          const Divider(height: 24),
          Text(
            'Our Ref: ${offer.letterReference}\nMJPAU Approval Citation: ${offer.mjpauReference} (${offer.mjpauDate})',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: OrbitColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'To:\n${offer.incomingSupervisorName}\n${offer.incomingSupervisorInstitution}\nEmail: ${offer.incomingSupervisorEmail}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: OrbitColors.textPrimary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            offer.isChangeOfSupervisor
                ? 'APPOINTMENT AS ${offer.incomingSupervisorRole.toUpperCase()} (POST-MJPAU PGR02 CHANGE OF SUPERVISOR)'
                : 'APPOINTMENT AS ${offer.incomingSupervisorRole.toUpperCase()} (POST-MJPAU PGR01 APPROVAL)',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F2942),
              decoration: TextDecoration.underline,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Dear ${offer.incomingSupervisorName},\n\n'
            'We are pleased to inform you that the University Academic Management Committee (MJPAU) under reference ${offer.mjpauReference} has approved your appointment as ${offer.incomingSupervisorRole} for the following doctoral candidate:',
            style: const TextStyle(
              fontSize: 12,
              color: OrbitColors.textPrimary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• Candidate Name: ${offer.candidateName} (${offer.candidateId})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '• Programme & Faculty: ${offer.programme} · ${offer.faculty}',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '• Approved Research Title: "${offer.researchTitle}"',
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                if (offer.isChangeOfSupervisor &&
                    offer.previousSupervisorName != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '• Handover From Outgoing Supervisor: ${offer.previousSupervisorName} (All prior PGR03 progress reports & consultation logs transferred upon acceptance)',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: OrbitColors.blueHorizon,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Kindly confirm your acceptance via your ORBIT Supervisor Workspace (Appointments & Letters). Upon digital acceptance, the candidate will be assigned to your Active Supervisees Docket with full historical progress visibility, and your signed Acceptance Slip will be archived confidentially in the OUMGC Admin Candidate Folder.',
            style: TextStyle(
              fontSize: 12,
              color: OrbitColors.textPrimary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: offer.isAccepted
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: offer.isAccepted
                    ? const Color(0xFF86EFAC)
                    : OrbitColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  offer.isAccepted
                      ? Icons.verified_rounded
                      : Icons.draw_outlined,
                  size: 18,
                  color: offer.isAccepted
                      ? OrbitColors.success
                      : OrbitColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    offer.isAccepted
                        ? 'APPENDIX A — DIGITAL ACCEPTANCE SLIP SIGNED: ${offer.signedAuditText}'
                        : 'APPENDIX A — DIGITAL ACCEPTANCE SLIP: Pending signature by ${offer.incomingSupervisorName} in ORBIT Supervisor Workspace.',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: offer.isAccepted
                          ? const Color(0xFF166534)
                          : OrbitColors.textSecondary,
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

  Widget _buildOutgoingEndOfServicePreview(SupervisionExecutionOffer offer) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OPEN UNIVERSITY MALAYSIA',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F2942),
                      ),
                    ),
                    Text(
                      'Official Statement of Supervisory Service & Handover Release',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: OrbitColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OrbitBadge(
                label: offer.isDispatched ? 'DISPATCHED' : 'LIVE PREVIEW',
                variant: offer.isDispatched
                    ? OrbitBadgeVariant.success
                    : OrbitBadgeVariant.info,
              ),
            ],
          ),
          const Divider(height: 24),
          Text(
            'Statement Ref: ${offer.endOfServiceNoticeRef}\nMJPAU Citation: ${offer.mjpauReference} (${offer.mjpauDate})',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: OrbitColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'To:\n${offer.previousSupervisorName ?? 'Outgoing Supervisor'}\nFaculty of Business and Management, Open University Malaysia\nEmail: ${offer.previousSupervisorEmail ?? 'ismail.zakaria@oum.edu.my'}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'OFFICIAL STATEMENT OF END OF SUPERVISORY SERVICE & CREDENTIAL ARCHIVE RETENTION',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F2942),
              decoration: TextDecoration.underline,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Dear ${offer.previousSupervisorName},\n\n'
            'On behalf of Open University Malaysia Graduate Centre (OUMGC), we record our sincere appreciation for your academic supervision and guidance rendered to doctoral candidate ${offer.candidateName} (${offer.candidateId}) during your tenure (${offer.previousTenurePeriod}).\n\n'
            'Following MJPAU approval (${offer.mjpauReference}) of the PGR02 Change of Supervisor application, active supervision is formally handed over to ${offer.incomingSupervisorName}.',
            style: const TextStyle(
              fontSize: 12,
              color: OrbitColors.textPrimary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Text(
              'CREDENTIAL & CLAIM RETENTION GUARANTEE:\n'
              '• Your supervision record for this candidate is permanently retained in your ORBIT Supervisor Workspace under status "Archived — Former Supervisee (Credential & Claim Record)".\n'
              '• You may export this official Statement of Supervisory Service at any time for academic promotion credentials, CV verification, or pro-rated supervision honorarium claims.',
              style: TextStyle(
                fontSize: 11.5,
                color: Color(0xFF1E3A8A),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminCandidateFolderPreview(SupervisionExecutionOffer offer) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lock_person_rounded,
                color: OrbitColors.blueHorizon,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Admin Candidate Folder (${offer.candidateId}) — Confidential Governance Filing',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: OrbitColors.textPrimary,
                  ),
                ),
              ),
              const OrbitBadge(
                label: 'Admin-Only · Hidden from Candidate',
                variant: OrbitBadgeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Per OUMGC governance privacy rules, the supervisor’s Signed Acceptance Slip and internal appointment letters are filed exclusively inside the Admin Candidate 360 Folder and are never exposed in the Candidate Portal.',
            style: TextStyle(
              fontSize: 12,
              color: OrbitColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          _buildFilingRow(
            title:
                'Signed Supervision Acceptance Slip (${offer.acceptanceSlipRef ?? 'Pending Supervisor Signature'})',
            subtitle: offer.isAccepted
                ? '${offer.signedAuditText}'
                : 'Will be auto-filed here immediately once ${offer.incomingSupervisorName} accepts in Supervisor Workspace.',
            isRecorded: offer.isAccepted,
          ),
          const SizedBox(height: 8),
          _buildFilingRow(
            title:
                'Official Appointment Letter (${offer.letterReference}.pdf)',
            subtitle: offer.isDispatched
                ? 'Dispatched on ${offer.dispatchedAt} by ${offer.dispatchedBy}'
                : 'Staged for Step 1 dispatch',
            isRecorded: offer.isDispatched,
          ),
          if (offer.isChangeOfSupervisor) ...[
            const SizedBox(height: 8),
            _buildFilingRow(
              title:
                  'Outgoing Supervisor End-of-Service Statement (${offer.endOfServiceNoticeRef}.pdf)',
              subtitle: offer.isDispatched
                  ? 'Sent to ${offer.previousSupervisorName} & archived for credential/claim record'
                  : 'Staged for Step 1 dispatch',
              isRecorded: offer.isDispatched,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilingRow({
    required String title,
    required String subtitle,
    required bool isRecorded,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isRecorded
            ? const Color(0xFFF0FDF4)
            : OrbitColors.surfaceSubdued,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isRecorded ? const Color(0xFFBBF7D0) : OrbitColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isRecorded
                ? Icons.check_circle_rounded
                : Icons.pending_actions_rounded,
            size: 18,
            color:
                isRecorded ? OrbitColors.success : OrbitColors.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: OrbitColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: OrbitColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          OrbitBadge(
            label: isRecorded ? 'Filed in Admin Folder' : 'Pending',
            variant: isRecorded
                ? OrbitBadgeVariant.success
                : OrbitBadgeVariant.secondary,
          ),
        ],
      ),
    );
  }

  Widget _buildCaseSummaryBanner(GovernanceCase c) {
    return Container(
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
                  '${c.candidateName} · ${c.orbitCaseRef}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: OrbitColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${c.faculty} • ${c.applicationType} • MJPAU Minutes: ${c.mjpauMinutesRecord?.minutesReference ?? c.mjpauDecisionSnapshot?.mjpauCycle ?? 'Verified'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: OrbitColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          OrbitBadge(
            label: c.mjpauSubmissionStatus.isNotEmpty
                ? c.mjpauSubmissionStatus
                : 'MJPAU Approved',
            variant: OrbitBadgeVariant.success,
          ),
        ],
      ),
    );
  }

  Widget _buildStandardExecutionColumn(
    GovernanceCase c,
    List<HandoffTask> tasks,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCaseSummaryBanner(c),
        const SizedBox(height: OrbitSpacing.md),
        Container(
          padding: const EdgeInsets.all(OrbitSpacing.md),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: OrbitSpacing.borderRadiusMd,
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: OrbitColors.blueHorizon,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Official appointment letters and academic registry updates are staged after MJPAU minutes are recorded. Review and execute each step below to issue letters and close the package.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF1E3A8A),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        TextField(
          controller: _notesController,
          decoration: const InputDecoration(
            labelText: 'Execution & Dispatch Remarks (Optional)',
            hintText:
                'e.g., Signed appointment letter PDF uploaded and dispatched via ORBIT.',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: OrbitSpacing.lg),
        const Text(
          'Operational Execution Steps',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: OrbitColors.textPrimary,
          ),
        ),
        const SizedBox(height: OrbitSpacing.sm),
        if (tasks.isEmpty)
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: const Text(
              'No operational handoff steps are attached to this governance record yet.',
              style: TextStyle(color: OrbitColors.textSecondary),
            ),
          )
        else
          ..._buildTaskCards(c, tasks),
      ],
    );
  }

  List<Widget> _buildTaskCards(
    GovernanceCase c,
    List<HandoffTask> tasks, {
    bool isSupervision = false,
    SupervisionExecutionOffer? offer,
  }) {
    return tasks.asMap().entries.map((entry) {
      final idx = entry.key;
      final task = entry.value;
      final actionable = !task.isCompleted && task.isActionable(tasks);
      final isBlocked =
          !task.isCompleted && task.isBlockedByDependencies(tasks);
      final isStep2AwaitingSupervisor =
          isSupervision && idx == 1 && !task.isCompleted && actionable;

      return Container(
        margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
        padding: const EdgeInsets.all(OrbitSpacing.md),
        decoration: BoxDecoration(
          color: task.isCompleted
              ? const Color(0xFFF0FDF4)
              : OrbitColors.surface,
          borderRadius: OrbitSpacing.borderRadiusMd,
          border: Border.all(
            color: task.isCompleted
                ? const Color(0xFFBBF7D0)
                : (actionable ? OrbitColors.blueHorizon : OrbitColors.border),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: task.isCompleted
                    ? OrbitColors.success
                    : (actionable
                        ? OrbitColors.blueHorizon
                        : OrbitColors.surfaceSubdued),
                shape: BoxShape.circle,
              ),
              child: task.isCompleted
                  ? const Icon(Icons.check, size: 15, color: Colors.white)
                  : Text(
                      '${idx + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: actionable
                            ? Colors.white
                            : OrbitColors.textSecondary,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: OrbitColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Assignee: ${task.assignee}${task.evidenceReference != null ? ' • Evidence: ${task.evidenceReference}' : ''}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: OrbitColors.textSecondary,
                    ),
                  ),
                  if (isStep2AwaitingSupervisor && offer != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Auto-completes when ${offer.incomingSupervisorName} clicks "Accept Appointment" in Supervisor Workspace (or Admin may record signed slip manually).',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFB45309),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (task.notes != null && task.notes!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      task.notes!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: OrbitColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (task.isCompleted)
              const OrbitBadge(
                label: 'Completed ✓',
                variant: OrbitBadgeVariant.success,
              )
            else if (isBlocked)
              const OrbitBadge(
                label: 'Awaiting Prior Step',
                variant: OrbitBadgeVariant.secondary,
              )
            else if (isStep2AwaitingSupervisor)
              OutlinedButton.icon(
                key: ValueKey('exec_step_${task.id}'),
                onPressed: () => _executeStep(c, task),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.fact_check_outlined, size: 14),
                label: const Text(
                  'Record Offline Acceptance',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              )
            else if (actionable)
              ElevatedButton.icon(
                key: ValueKey('exec_step_${task.id}'),
                onPressed: () => _executeStep(c, task),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.send_rounded, size: 14),
                label: Text(
                  isSupervision && idx == 0
                      ? 'Send Letters & Notify'
                      : 'Execute & Complete Step',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      );
    }).toList();
  }
}
