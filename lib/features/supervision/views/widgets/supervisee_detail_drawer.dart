import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_chat_composer.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/canonical/services/proposal_defence_report_repository.dart';
import 'package:orbit_platform/canonical/services/supervision_handoff_execution_service.dart';
import '../../../candidate/models/candidate_models.dart';
import '../../../candidate/views/admin_candidate_360_view.dart';
import '../../models/academic_profile_models.dart';
import '../../models/academic_report_forms.dart';
import '../../models/supervisee_models.dart';
import 'correction_matrix_modal.dart';
import 'pgr09_1_chairperson_report_modal.dart';
import 'pgr09_examiner_report_modal.dart';
import 'pgr11_1_assessor_report_modal.dart';
import 'pgr11_2_chairperson_report_modal.dart';
import 'pgr12_1_supervisor_report_modal.dart';
import 'pgr12_2_supervisor_report_modal.dart';
import 'supervision_meeting_modal.dart';
import 'supervision_video_call_modal.dart';
import 'supervisor_progress_verification_modal.dart';

/// Interactive Candidate Supervisory Workbench (Supervisee Detail Drawer).
/// Provides 360 candidate progress monitoring, 3-party candidate discussion,
/// 2-party private Main ↔ Co-supervisor discussion, deadline extensions,
/// and canonical PGR12-1 / PGR12-2 readiness endorsement gates.
class SuperviseeDetailDrawer extends StatefulWidget {
  const SuperviseeDetailDrawer({
    super.key,
    required this.viewModel,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.intake,
    required this.researchTitle,
    required this.currentStage,
    required this.supervisors,
    required this.supervisorName,
    required this.onClose,
    this.correctionProgress,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final String candidateName;
  final String candidateId;
  final String programme;
  final String faculty;
  final String intake;
  final String researchTitle;
  final String currentStage;
  final List<AcademicSupervisor> supervisors;
  final String supervisorName;
  final VoidCallback onClose;
  final CorrectionProgressRecord? correctionProgress;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<SuperviseeDetailDrawer> createState() => _SuperviseeDetailDrawerState();
}

class _SuperviseeDetailDrawerState extends State<SuperviseeDetailDrawer> {
  int _workbenchTab = 0; // 0: Overview & 360, 1: Private Supervision Channel, 2: Deadline Extensions
  final bool _isPrivateChat = false;

  String get _resolvedMainSupervisorName {
    final mainSup = widget.supervisors
        .where((s) => s.role.toLowerCase().contains('main'))
        .firstOrNull;
    if (mainSup != null && mainSup.name.trim().isNotEmpty) {
      return mainSup.name;
    }
    if (widget.supervisors.isNotEmpty) {
      return widget.supervisors.first.name;
    }
    return widget.supervisorName;
  }

  String get _resolvedCoSupervisorName {
    final coSup = widget.supervisors
        .where((s) => s.role.toLowerCase().contains('co'))
        .firstOrNull;
    if (coSup != null && coSup.name.trim().isNotEmpty) {
      return coSup.name;
    }
    final mainName = _resolvedMainSupervisorName.toLowerCase();
    if (mainName.contains('zaidi') || mainName.contains('mutalib')) {
      return 'Assoc. Prof. Dr. Zabeda Abdul Hamid';
    }
    if (mainName.contains('david') || mainName.contains('chiam')) {
      return 'Assoc. Prof. Dr. Harun bin Ahmad';
    }
    if (mainName.contains('hamidah')) {
      return 'Dr. Kamaruddin Yusof';
    }
    if (mainName.contains('vighnarajah')) {
      return 'Assoc. Prof. Dr. Mahani binti Abdul Malik';
    }
    return 'Assoc. Prof. Dr. Noraini Ahmad';
  }

  void _handleSendMessage(String text, [OrbitPlatformFile? attachment]) {
    final trimmed = text.trim();
    if (trimmed.isEmpty && attachment == null) return;

    final isMain = widget.supervisors.any(
      (s) => s.name.toLowerCase().contains(widget.supervisorName.toLowerCase()) && s.role.contains('Main'),
    );

    widget.viewModel.sendSupervisoryMessage(
      candidateId: widget.candidateId,
      channelType: _isPrivateChat ? 'two_party_supervisors_private' : 'three_party_candidate',
      senderName: widget.supervisorName,
      senderRole: isMain ? 'Main Supervisor' : 'Co-Supervisor',
      body: trimmed,
      attachmentName: attachment?.name,
      attachment: attachment,
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final candidateApps = widget.viewModel.getApplicationsForCandidate(widget.candidateId);
    final pendingApp = candidateApps.where(
      (a) => a.stage == ApplicationStage.supervisorVerification ||
          a.waitingWith == WaitingWithParty.supervisor,
    ).firstOrNull;

    final meetings = widget.viewModel.getMeetingsForCandidate(widget.candidateId);
    final extensions = widget.viewModel.getDeadlineExtensions(widget.candidateId);
    final messages = widget.viewModel.getSupervisoryMessages(
      widget.candidateId,
      privateCoSupervisorOnly: _isPrivateChat,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          widget.onClose();
        }
      },
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          color: OrbitColors.surface,
          border: Border(left: BorderSide(color: OrbitColors.border)),
        ),
        child: Column(
          children: [
            // 1. Drawer Header
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              decoration: const BoxDecoration(
                color: Color(0xFF0F2A4A),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFF0284C7),
                    child: Text(
                      widget.candidateName.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join(),
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.candidateName,
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.candidateId} · ${widget.programme}',
                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () {
                    AdminCandidate360Modal.show(
                      context,
                      candidateId: widget.candidateId,
                      candidateName: widget.candidateName,
                      programme: widget.programme,
                      faculty: widget.faculty,
                      intake: widget.intake,
                      currentStage: widget.currentStage,
                      researchTitle: widget.researchTitle,
                      viewModel: widget.viewModel,
                    );
                  },
                  icon: const Icon(Icons.badge_outlined, size: 14, color: Colors.white),
                  label: const Text('360 Profile', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF475569)),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: widget.onClose,
                ),
              ],
            ),
          ),

          // 2. Secondary Navigation Tabs
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF1E293B),
              border: Border(bottom: BorderSide(color: Color(0xFF334155))),
            ),
            child: Row(
              children: [
                _buildTabButton(0, '360 Overview & Progress', Icons.dashboard_outlined),
                _buildTabButton(1, 'Private Supervision Channel', Icons.forum_outlined, badgeCount: messages.length),
                _buildTabButton(2, 'Extensions', Icons.more_time_rounded, badgeCount: extensions.length),
              ],
            ),
          ),

          // 3. Action Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: 8),
            decoration: const BoxDecoration(
              color: OrbitColors.surface,
              border: Border(bottom: BorderSide(color: OrbitColors.border)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (widget.currentStage.toLowerCase().contains('proposal') && !widget.currentStage.toLowerCase().contains('correction')) ...[
                    _buildQuickActionButton(
                      icon: Icons.rate_review_outlined,
                      label: 'PGR03 Verify',
                      color: const Color(0xFF0F2A4A),
                      onTap: () async {
                        await SupervisorProgressVerificationModal.show(
                          context,
                          viewModel: widget.viewModel,
                          candidateId: widget.candidateId,
                          candidateName: widget.candidateName,
                          supervisorName: widget.supervisorName,
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                    const SizedBox(width: 8),
                    Builder(
                      builder: (context) {
                        final pgr12App = candidateApps
                            .where((a) => a.applicationType == ApplicationType.pgr12_1ProposalDefence)
                            .firstOrNull;
                        if (pgr12App == null ||
                            pgr12App.stage == ApplicationStage.draft ||
                            pgr12App.waitingWith == WaitingWithParty.candidate) {
                          return const SizedBox.shrink();
                        }
                        final isReadOnlyCase =
                            !ApplicationsViewModel.isSupervisorEndorsementAllowed(pgr12App.stage) ||
                            widget.currentStage.toLowerCase().contains('ready for pgc');
                        final isReturned = pgr12App.stage == ApplicationStage.returnedForAction ||
                            widget.currentStage.toLowerCase().contains('returned');

                        return _buildQuickActionButton(
                          icon: isReadOnlyCase
                              ? Icons.visibility_outlined
                              : (isReturned ? Icons.edit_outlined : Icons.assignment_turned_in_outlined),
                          label: isReadOnlyCase
                              ? 'View Form PGR12-1'
                              : (isReturned ? 'Edit Form PGR12-1' : 'View Form PGR12-1'),
                          color: isReadOnlyCase ? const Color(0xFF0F2A4A) : const Color(0xFF0284C7),
                          onTap: () {
                            if (widget.onNavigateToRoute != null) {
                              widget.onNavigateToRoute!('supervisor_workspace?tab=pgr12_1&candidate=${widget.candidateId}');
                            }
                            final report = widget.viewModel.getOrCreatePgr12_1Report(pgr12App, supervisorName: widget.supervisorName);
                            report.normalizeChecklist();
                            Pgr12_1SupervisorReportModal.show(
                              context,
                              isReadOnly: isReadOnlyCase,
                              report: report,
                              onSaveDraft: (draft) {
                                widget.viewModel.saveSupervisorPgr12_1Draft(draft);
                              },
                              onSubmit: (submitted) {
                                final mappedNominees = submitted.proposedAssessorNominees.map((n) {
                                  final isDir = n.source == AssessorNominationSource.orbitDirectory;
                                  return ExaminerNominee(
                                    name: n.name,
                                    role: 'External Assessor',
                                    institution: n.institution,
                                    designation: 'External Assessor',
                                    qualification: n.qualification,
                                    expertise: n.expertise,
                                    isCvAttached: n.hasCvAttached,
                                    cvFileName: n.cvFileName,
                                    nominationSource: isDir ? 'ORBIT External Directory' : 'New External Assessor Nomination',
                                    email: n.email.trim().isNotEmpty ? n.email.trim() : null,
                                    phone: n.phone.trim().isNotEmpty ? n.phone.trim() : null,
                                    remarks: n.remarks,
                                    submittedAt: DateTime.now(),
                                    governanceStatus: 'Proposed by Supervisor',
                                    isExternal: true,
                                  );
                                }).toList();
                                widget.viewModel.saveSupervisorPgr12_1Draft(submitted);
                                widget.viewModel.supervisorEndorsePgr12_1(
                                  applicationId: pgr12App.id,
                                  supervisorName: widget.supervisorName,
                                  nominees: mappedNominees,
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ] else if ((widget.currentStage.toLowerCase().contains('correction') && widget.currentStage.toLowerCase().contains('proposal')) || (widget.correctionProgress?.correctionType == CorrectionStageType.proposalDefenceMinor || widget.correctionProgress?.correctionType == CorrectionStageType.proposalDefenceMajor)) ...[
                    _buildQuickActionButton(
                      icon: Icons.fact_check_outlined,
                      label: 'PGR11-3 Verify',
                      color: const Color(0xFF065F46),
                      onTap: () {
                        final corr = widget.correctionProgress ?? widget.viewModel.getCorrectionProgress(widget.candidateId);
                        if (corr != null) {
                          CorrectionMatrixModal.show(
                            context,
                            record: corr,
                            candidateName: widget.candidateName,
                            candidateMatric: widget.candidateId,
                            programme: widget.programme,
                            researchTitle: widget.researchTitle,
                            isSupervisorView: true,
                            onSave: (updated) {
                              widget.viewModel.updateCorrectionProgress(correction: updated);
                            },
                          );
                        }
                      },
                    ),
                  ] else if ((widget.currentStage.toLowerCase().contains('viva') && widget.currentStage.toLowerCase().contains('correction')) || (widget.correctionProgress?.correctionType == CorrectionStageType.vivaVoceMinor || widget.correctionProgress?.correctionType == CorrectionStageType.vivaVoceMajor)) ...[
                    _buildQuickActionButton(
                      icon: Icons.fact_check_outlined,
                      label: 'PGR09-2 Verify',
                      color: const Color(0xFF4338CA),
                      onTap: () {
                        final corr = widget.correctionProgress ?? widget.viewModel.getCorrectionProgress(widget.candidateId);
                        if (corr != null) {
                          CorrectionMatrixModal.show(
                            context,
                            record: corr,
                            candidateName: widget.candidateName,
                            candidateMatric: widget.candidateId,
                            programme: widget.programme,
                            researchTitle: widget.researchTitle,
                            isSupervisorView: true,
                            onSave: (updated) {
                              widget.viewModel.updateCorrectionProgress(correction: updated);
                            },
                          );
                        }
                      },
                    ),
                  ] else if (widget.currentStage.toLowerCase().contains('viva')) ...[
                    _buildQuickActionButton(
                      icon: Icons.assignment_turned_in_outlined,
                      label: 'PGR12-2 Endorsement',
                      color: const Color(0xFF0284C7),
                      onTap: () {
                        final pgr12App = candidateApps.where((a) => a.applicationType == ApplicationType.pgr12_2VivaVoce).firstOrNull;
                        Pgr12_2SupervisorReportModal.show(
                          context,
                          report: widget.viewModel.getPgr12_2Report(pgr12App?.id ?? 'APP-2026-0201') ??
                              Pgr12_2SupervisorReport(
                            id: 'PGR12-2-${pgr12App?.id ?? widget.candidateId}',
                            applicationId: pgr12App?.id ?? 'APP-2026-0201',
                            candidateId: widget.candidateId,
                            candidateName: widget.candidateName,
                            programme: widget.programme,
                            learningCentre: null,
                            icPassportNumber: null,
                            intake: null,
                            currentSemester: null,
                            researchTitle: widget.researchTitle,
                            supervisorName: widget.supervisorName,
                            supervisorAffiliation: AcademicProfileRepository.getProfileByName(widget.supervisorName).faculty,
                            thesisDocumentName: pgr12App?.documents.where((d) => d.name.toLowerCase().contains('thesis')).firstOrNull?.name ?? 'Full_Thesis_Dissertation_Draft.pdf',
                            turnitinReportName: pgr12App?.documents.where((d) => d.name.toLowerCase().contains('turnitin')).firstOrNull?.name ?? 'Learning_Centre_Turnitin_Report.pdf',
                            turnitinSimilarityScore: pgr12App?.turnitinSimilarity ?? 18.0,
                            turnitinGeneratingLearningCentre: 'Learning Centre',
                            formattingChecklistDocumentName: pgr12App?.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                            candidateActualWordCount: pgr12App?.actualWordCount,
                          ),
                          onSaveDraft: (saved) {
                            widget.viewModel.saveSupervisorPgr12_2Draft(saved);
                          },
                          onSubmit: (report) {
                            widget.viewModel.saveSupervisorPgr12_2Draft(report);
                            if (pgr12App != null) {
                              widget.viewModel.supervisorEndorsePgr12_2(
                                applicationId: pgr12App.id,
                                supervisorName: widget.supervisorName,
                              );
                            }
                          },
                        );
                      },
                    ),
                  ] else ...[
                    _buildQuickActionButton(
                      icon: Icons.rate_review_outlined,
                      label: 'PGR03 Verify',
                      color: const Color(0xFF0F2A4A),
                      onTap: () async {
                        await SupervisorProgressVerificationModal.show(
                          context,
                          viewModel: widget.viewModel,
                          candidateId: widget.candidateId,
                          candidateName: widget.candidateName,
                          supervisorName: widget.supervisorName,
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                  ],
                  const SizedBox(width: 8),
                  _buildQuickActionButton(
                    icon: Icons.videocam_rounded,
                    label: 'Video Call / Meet',
                    color: const Color(0xFF059669),
                    onTap: () {
                      SupervisionVideoCallModal.showPrivateSupervisionCall(
                        context,
                        candidateName: widget.candidateName,
                        candidateId: widget.candidateId,
                        mainSupervisorName: _resolvedMainSupervisorName,
                        coSupervisorName: _resolvedCoSupervisorName,
                        activeUserName: widget.supervisorName,
                        activeUserRole: widget.supervisorName
                                .toLowerCase()
                                .contains(_resolvedMainSupervisorName.toLowerCase().split(' ').last)
                            ? 'Main Supervisor'
                            : 'Co-Supervisor',
                        onLogMeetingMessage: (logText) => _handleSendMessage(logText),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildQuickActionButton(
                    icon: Icons.event_available_outlined,
                    label: 'Meetings (${meetings.length})',
                    color: const Color(0xFF0284C7),
                    onTap: () {
                      SupervisionMeetingModal.show(
                        context,
                        viewModel: widget.viewModel,
                        candidateId: widget.candidateId,
                        candidateName: widget.candidateName,
                        supervisorName: widget.supervisorName,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // 4. Tab Body
          Expanded(
            child: _workbenchTab == 0
                ? _buildOverviewTab(candidateApps, pendingApp, meetings)
                : (_workbenchTab == 1
                    ? _buildSupervisoryChatTab(messages)
                    : _buildExtensionsTab(extensions)),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildTabButton(int index, String label, IconData icon, {int? badgeCount}) {
    final isSelected = _workbenchTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _workbenchTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? const Color(0xFF00C7B5) : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: isSelected ? const Color(0xFF00C7B5) : const Color(0xFF94A3B8)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              if (badgeCount != null && badgeCount > 0) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF00C7B5) : const Color(0xFF475569),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? const Color(0xFF0F2A4A) : Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 0: 360 OVERVIEW & PROGRESS
  // ---------------------------------------------------------------------------
  Widget _buildOverviewTab(
    List<ApplicationCase> candidateApps,
    ApplicationCase? pendingApp,
    List<SupervisionMeeting> meetings,
  ) {
    final upcomingMeeting = meetings.where((m) => m.status == 'Scheduled').firstOrNull;
    final transferredOffer = SupervisionHandoffExecutionService.instance
        .getAcceptedOfferForCandidate(widget.candidateId);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (transferredOffer != null &&
              transferredOffer.isChangeOfSupervisor &&
              transferredOffer.transferredProgress.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFF93C5FD)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.history_edu_rounded,
                        color: OrbitColors.blueHorizon,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'TRANSFERRED SUPERVISION PROGRESS FROM ${transferredOffer.previousSupervisorName?.toUpperCase() ?? 'PREVIOUS SUPERVISOR'}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                      ),
                      OrbitBadge(
                        label: 'MJPAU ${transferredOffer.mjpauReference}',
                        variant: OrbitBadgeVariant.info,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Full continuity dossier transferred to ${transferredOffer.incomingSupervisorName}. All semester progress reports, drafts, and consultation notes recorded under ${transferredOffer.previousSupervisorName} remain accessible below:',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF1E40AF),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...transferredOffer.transferredProgress.map(
                    (p) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFDBEAFE)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OrbitBadge(
                            label: '${p.progressPercent.toInt()}%',
                            variant: OrbitBadgeVariant.success,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${p.semesterOrDate} · ${p.milestoneTitle}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: OrbitColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${p.outcomeSummary} (Verified by ${p.recordedBySupervisor})',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: OrbitColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],
          // Pending Supervisor Action Banner if available
          if (pendingApp != null) ...[
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.warning.withValues(alpha: 0.1),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.warning.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.pending_actions_rounded, color: OrbitColors.warning, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'ACTION REQUIRED: ${pendingApp.applicationType.label.toUpperCase()}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: OrbitColors.warning),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (pendingApp.stage == ApplicationStage.blockedAdditionalInfo && pendingApp.blockerReason != null) ...[
                    Container(
                      padding: const EdgeInsets.all(8),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, size: 14, color: Color(0xFFDC2626)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Action Required: ${pendingApp.blockerReason!} (Owner: ${pendingApp.blockerResponsibleParty ?? "Main Supervisor"})',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF991B1B)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const Text(
                      'Candidate has submitted readiness dossier. Complete the standard supervisor evaluation report.',
                      style: TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Builder(
                    builder: (context) {
                      final isReadOnlyCase = !ApplicationsViewModel.isSupervisorEndorsementAllowed(pendingApp.stage);
                      final isReturned = pendingApp.stage == ApplicationStage.returnedForAction;

                      return ElevatedButton.icon(
                        onPressed: () {
                          if (pendingApp.applicationType == ApplicationType.pgr12_1ProposalDefence) {
                            if (widget.onNavigateToRoute != null) {
                              widget.onNavigateToRoute!('supervisor_workspace?tab=pgr12_1&candidate=${widget.candidateId}');
                            }
                            final report = widget.viewModel.getOrCreatePgr12_1Report(
                              pendingApp,
                              supervisorName: widget.supervisorName,
                            );
                            report.normalizeChecklist();
                            Pgr12_1SupervisorReportModal.show(
                              context,
                              isReadOnly: isReadOnlyCase,
                              report: report,
                              onSaveDraft: (draft) {
                                widget.viewModel.saveSupervisorPgr12_1Draft(draft);
                              },
                              onSubmit: (r) {
                                final mappedNominees = r.proposedAssessorNominees.map((n) {
                                  final isDir = n.source == AssessorNominationSource.orbitDirectory;
                                  return ExaminerNominee(
                                    name: n.name,
                                    role: 'External Assessor',
                                    institution: n.institution,
                                    designation: 'External Assessor',
                                    qualification: n.qualification,
                                    expertise: n.expertise,
                                    isCvAttached: n.hasCvAttached,
                                    cvFileName: n.cvFileName,
                                    nominationSource: isDir ? 'ORBIT External Directory' : 'New External Assessor Nomination',
                                    email: n.email.trim().isNotEmpty ? n.email.trim() : null,
                                    phone: n.phone.trim().isNotEmpty ? n.phone.trim() : null,
                                    remarks: n.remarks,
                                    submittedAt: DateTime.now(),
                                    governanceStatus: 'Proposed by Supervisor',
                                    isExternal: true,
                                  );
                                }).toList();
                                widget.viewModel.saveSupervisorPgr12_1Draft(r);
                                widget.viewModel.supervisorEndorsePgr12_1(
                                  applicationId: pendingApp.id,
                                  supervisorName: widget.supervisorName,
                                  nominees: mappedNominees,
                                );
                              },
                            );
                          } else if (pendingApp.applicationType == ApplicationType.pgr12_2VivaVoce) {
                            Pgr12_2SupervisorReportModal.show(
                              context,
                              report: widget.viewModel.getPgr12_2Report(pendingApp.id) ??
                                  Pgr12_2SupervisorReport(
                                id: 'PGR12-2-${pendingApp.id}',
                                applicationId: pendingApp.id,
                                candidateId: widget.candidateId,
                                candidateName: widget.candidateName,
                                programme: widget.programme,
                                learningCentre: null,
                                icPassportNumber: null,
                                intake: null,
                                currentSemester: null,
                                researchTitle: widget.researchTitle,
                                supervisorName: widget.supervisorName,
                                supervisorAffiliation: AcademicProfileRepository.getProfileByName(widget.supervisorName).faculty,
                                thesisDocumentName: pendingApp.documents.where((d) => d.name.toLowerCase().contains('thesis')).firstOrNull?.name ?? 'Full_Thesis_Dissertation_Draft.pdf',
                                turnitinReportName: pendingApp.documents.where((d) => d.name.toLowerCase().contains('turnitin')).firstOrNull?.name ?? 'Learning_Centre_Turnitin_Report.pdf',
                                turnitinSimilarityScore: pendingApp.turnitinSimilarity ?? 18.0,
                                turnitinGeneratingLearningCentre: 'Learning Centre',
                                formattingChecklistDocumentName: pendingApp.documents.where((d) => d.name.toLowerCase().contains('checklist')).firstOrNull?.name ?? 'Thesis_Formatting_Checklist.pdf',
                                candidateActualWordCount: pendingApp.actualWordCount,
                              ),
                              onSaveDraft: (saved) {
                                widget.viewModel.saveSupervisorPgr12_2Draft(saved);
                              },
                              onSubmit: (r) {
                                widget.viewModel.saveSupervisorPgr12_2Draft(r);
                                widget.viewModel.supervisorEndorsePgr12_2(
                                  applicationId: pendingApp.id,
                                  supervisorName: widget.supervisorName,
                                );
                              },
                            );
                          }
                        },
                        icon: Icon(
                          isReadOnlyCase
                              ? Icons.visibility_outlined
                              : (isReturned ? Icons.edit_outlined : Icons.verified_outlined),
                          size: 16,
                        ),
                        label: Text(
                          isReadOnlyCase
                              ? 'View Form ${pendingApp.applicationType.formCode}'
                              : (isReturned
                                  ? 'Edit Form ${pendingApp.applicationType.formCode}'
                                  : 'Open ${pendingApp.applicationType.formCode} Form'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F2A4A),
                          foregroundColor: Colors.white,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],

          // Correction Stage Banner if in correction
          if (widget.correctionProgress != null) ...[
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.primary.withValues(alpha: 0.08),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.primary.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.assignment_turned_in_outlined, color: OrbitColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'CORRECTION STAGE: ${widget.correctionProgress!.correctionType.formCode}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: OrbitColors.primary),
                        ),
                      ),
                      OrbitBadge(
                        label: '${widget.correctionProgress!.remainingDays}d remaining',
                        variant: widget.correctionProgress!.isOverdue ? OrbitBadgeVariant.critical : OrbitBadgeVariant.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.correctionProgress!.correctionReportTitle,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Correction Progress: ${widget.correctionProgress!.completionPercentage.toStringAsFixed(0)}%', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      Text(
                        widget.correctionProgress!.isSupervisorVerified ? 'Supervisor Verified' : 'Pending Verification',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: widget.correctionProgress!.isSupervisorVerified ? OrbitColors.success : OrbitColors.warning,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: widget.correctionProgress!.completionPercentage / 100.0,
                      minHeight: 6,
                      backgroundColor: OrbitColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(OrbitColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],

          // Upcoming Meeting Card if scheduled
          if (upcomingMeeting != null) ...[
            OrbitCard(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.video_call_outlined, color: Color(0xFF0284C7), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Next Scheduled Supervision', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF0284C7))),
                        const SizedBox(height: 2),
                        Text(
                          '${upcomingMeeting.dateTime.day}/${upcomingMeeting.dateTime.month}/${upcomingMeeting.dateTime.year} · ${upcomingMeeting.format}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          upcomingMeeting.agenda,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      SupervisionMeetingModal.show(
                        context,
                        viewModel: widget.viewModel,
                        candidateId: widget.candidateId,
                        candidateName: widget.candidateName,
                        supervisorName: widget.supervisorName,
                      );
                    },
                    child: const Text('View/Log'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],

          // 1. Candidature Info
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CANDIDATURE SUMMARY', style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),
                _buildInfoRow('Student ID', widget.candidateId),
                _buildInfoRow('Programme', widget.programme),
                _buildInfoRow('Faculty', widget.faculty),
                _buildInfoRow('Intake Cohort', widget.intake),
                _buildInfoRow('Current Stage', widget.currentStage),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 2. Active Research Title
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('RESEARCH TITLE', style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),
                Text(widget.researchTitle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary)),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 3. Supervisory Arrangement
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SUPERVISORY COMMITTEE', style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const OrbitBadge(
                        label: 'Main Supervisor',
                        variant: OrbitBadgeVariant.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_resolvedMainSupervisorName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const OrbitBadge(
                        label: 'Co-Supervisor',
                        variant: OrbitBadgeVariant.secondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_resolvedCoSupervisorName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 4. PGR03 Research Writing Progress (Candidate 360 Monitoring)
          Builder(
            builder: (context) {
              final progress = ResearchWritingProgress.progressForCandidate(widget.candidateId);
              return OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(Icons.auto_stories_outlined, size: 18, color: Color(0xFF0F2A4A)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'PGR03 RESEARCH WRITING PROGRESS',
                                  style: OrbitTypography.subsectionTitle(),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OrbitBadge(
                          label: progress.supervisorVerificationStatus,
                          variant: progress.isSupervisorVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: OrbitSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Overall Proposal Progress', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        Text(
                          '${progress.progressPercent}%',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F2A4A)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.progressPercent / 100.0,
                        minHeight: 8,
                        backgroundColor: OrbitColors.border,
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0F2A4A)),
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    Text('COMPONENT BREAKDOWN (30/30/30/10 WEIGHTING)', style: OrbitTypography.tableHeader(color: const Color(0xFF0F2A4A))),
                    const SizedBox(height: 6),
                    _buildProgressComponentRow('Chapter 1', '${progress.chapter1CompletionPercent}%', '${progress.chapter1Contribution.toStringAsFixed(1)} / 30%'),
                    _buildProgressComponentRow('Chapter 2', '${progress.chapter2CompletionPercent}%', '${progress.chapter2Contribution.toStringAsFixed(1)} / 30%'),
                    _buildProgressComponentRow('Chapter 3', '${progress.chapter3CompletionPercent}%', '${progress.chapter3Contribution.toStringAsFixed(1)} / 30%'),
                    _buildProgressComponentRow('Formatting / References', '${progress.formattingReferenceCompletionPercent}%', '${progress.formattingReferenceContribution.toStringAsFixed(1)} / 10%'),
                    const SizedBox(height: OrbitSpacing.md),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    const SizedBox(height: OrbitSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          progress.isSupervisorVerified
                              ? 'Verified by ${progress.verifiedBy ?? widget.supervisorName}'
                              : 'Pending supervisor academic verification',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontStyle: FontStyle.italic,
                            color: progress.isSupervisorVerified ? const Color(0xFF16A34A) : const Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        ElevatedButton.icon(
                          key: const Key('verify_candidate_progress_button'),
                          onPressed: () async {
                            await SupervisorProgressVerificationModal.show(
                              context,
                              viewModel: widget.viewModel,
                              candidateId: widget.candidateId,
                              candidateName: widget.candidateName,
                              supervisorName: widget.supervisorName,
                            );
                            if (mounted) setState(() {});
                          },
                          icon: Icon(
                            progress.isSupervisorVerified ? Icons.check_circle_outlined : Icons.rate_review_outlined,
                            size: 16,
                          ),
                          label: Text(
                            progress.isSupervisorVerified
                                ? 'Update Progress Verification'
                                : 'Verify Candidate Progress',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: progress.isSupervisorVerified ? const Color(0xFF16A34A) : const Color(0xFF0F2A4A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 5. Candidate Applications Dossier
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('APPLICATION DOSSIER HISTORY', style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),
                if (candidateApps.isEmpty)
                  const Text('No application records found.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted))
                else
                  ...candidateApps.map((a) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(a.applicationType.icon, size: 18, color: const Color(0xFF0F2A4A)),
                        title: Text('${a.applicationType.formCode} — ${a.applicationType.label}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        subtitle: Text('Stage: ${a.stage.label} · Ref: ${a.orbitCaseRef}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                        trailing: OrbitBadge(label: a.stage.label, variant: a.stage.badgeVariant),
                      )),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 6. Contextual Panel Evaluation & Examination Reports (VIEW-ONLY RBAC)
          _buildContextualPanelReportsCard(context),
        ],
      ),
    );
  }

  Widget _buildContextualPanelReportsCard(BuildContext context) {
    final isProposalWritingStage = widget.currentStage.toLowerCase().contains('proposal') &&
        !widget.currentStage.toLowerCase().contains('defence') &&
        !widget.currentStage.toLowerCase().contains('correction');

    final isPdStage = widget.currentStage.toLowerCase().contains('defence') ||
        (widget.currentStage.toLowerCase().contains('proposal') && widget.currentStage.toLowerCase().contains('correction')) ||
        widget.candidateId == 'CAND-8821';

    final isVivaStage = widget.currentStage.toLowerCase().contains('viva') ||
        widget.candidateId == 'CGS-2022-9011' ||
        widget.candidateId == 'CGS-2022-7712';

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.rate_review_outlined, size: 18, color: Color(0xFF0F2A4A)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'PANEL EVALUATION & EXAMINATION REPORTS',
                        style: OrbitTypography.subsectionTitle(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const OrbitBadge(
                label: 'View-Only RBAC',
                variant: OrbitBadgeVariant.secondary,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          if (isProposalWritingStage && !isPdStage && !isVivaStage) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline, size: 18, color: Color(0xFF64748B)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Candidate is currently in Research Proposal Writing Stage. Official evaluation panel reports (PGR11-1 / PGR11-2) will be archived here once Proposal Defence is convened.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF475569), height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (isPdStage) ...[
            Builder(
              builder: (context) {
                final pgr11_1Reports = ProposalDefenceReportRepository.instance.getPgr11_1Reports(widget.candidateId);
                final pgr11_2Report = ProposalDefenceReportRepository.instance.getPgr11_2Report(widget.candidateId);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // PGR11-1 Assessor Report Preview
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: (pgr11_1Reports.isNotEmpty ? const Color(0xFF0284C7) : const Color(0xFF64748B)).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.description_outlined,
                              color: pgr11_1Reports.isNotEmpty ? const Color(0xFF0284C7) : const Color(0xFF64748B),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('PGR11-1 Assessor Evaluation Report', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                                const SizedBox(height: 2),
                                if (pgr11_1Reports.isNotEmpty)
                                  Text(
                                    'Assessor: ${pgr11_1Reports.first.assessorName} · Recommendation: ${pgr11_1Reports.first.result.label}',
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  )
                                else
                                  const Text(
                                    'No PGR11-1 assessor report available. Assessor appointment and proposal assessment are pending.',
                                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  ),
                              ],
                            ),
                          ),
                          if (pgr11_1Reports.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: () {
                                Pgr11_1AssessorReportModal.show(
                                  context,
                                  isReadOnly: true,
                                  report: pgr11_1Reports.first,
                                );
                              },
                              icon: const Icon(Icons.visibility_outlined, size: 14),
                              label: const Text('View PGR11-1', style: TextStyle(fontSize: 11.5)),
                            ),
                        ],
                      ),
                    ),
                    // PGR11-2 Consolidated Chairperson Report Preview
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: (pgr11_2Report != null ? const Color(0xFF0F2A4A) : const Color(0xFF64748B)).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.gavel_outlined,
                              color: pgr11_2Report != null ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('PGR11-2 Consolidated Defence Report', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                                const SizedBox(height: 2),
                                if (pgr11_2Report != null)
                                  Text(
                                    'Chairperson: ${pgr11_2Report.chairpersonName} · Panel Outcome: ${pgr11_2Report.agreedResult.label}',
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  )
                                else
                                  const Text(
                                    'No PGR11-2 chairperson report available. The Proposal Defence session has not yet been conducted.',
                                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  ),
                              ],
                            ),
                          ),
                          if (pgr11_2Report != null)
                            OutlinedButton.icon(
                              onPressed: () {
                                Pgr11_2ChairpersonReportModal.show(
                                  context,
                                  isReadOnly: true,
                                  report: pgr11_2Report,
                                );
                              },
                              icon: const Icon(Icons.visibility_outlined, size: 14),
                              label: const Text('View PGR11-2', style: TextStyle(fontSize: 11.5)),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ] else if (isVivaStage) ...[
            // PGR09 Examiner Report Preview
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C3AED).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.school_outlined, color: Color(0xFF7C3AED), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('PGR09 Examiner Thesis Evaluation Report', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                        SizedBox(height: 2),
                        Text('External Examiner: Prof. Dr. Wong · Recommendation: Pass with Minor Corrections', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Pgr09ExaminerReportModal.show(
                        context,
                        isReadOnly: true,
                        report: Pgr09ExaminerReport(
                          id: 'REP-EXAM-${widget.candidateId}',
                          examinerId: 'EXAM-01',
                          examinerName: 'Prof. Dr. Wong',
                          examinerAffiliation: 'Universiti Malaya (External)',
                          candidateId: widget.candidateId,
                          candidateName: widget.candidateName,
                          programme: widget.programme,
                          thesisTitle: widget.researchTitle,
                          overallAssessment: 'A well-structured doctoral thesis that makes a substantive original contribution.',
                          problemStatementObjectives: 'Problem statement and 4 research questions are clearly formulated.',
                          literatureReview: 'Extensive, critical review of both classical and contemporary literature.',
                          methodology: 'Sound mixed-method design with validated survey instruments.',
                          findingsAndDiscussion: 'Rich empirical discussion. Minor clarifications needed on effect sizes.',
                          overallPresentation: 'Excellent academic formatting and scholarly writing tone.',
                          recommendation: Pgr09Recommendation.acceptableWithMinorCorrections,
                        ),
                      );
                    },
                    icon: const Icon(Icons.visibility_outlined, size: 14),
                    label: const Text('View PGR09', style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
            ),
            // PGR09-1 Consolidated Chairperson Report Preview
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2A4A).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.gavel_outlined, color: Color(0xFF0F2A4A), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('PGR09-1 Consolidated Viva Voce Report', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                        SizedBox(height: 2),
                        Text('Viva Chairperson: Prof. Dr. Arifin · Consensus: Pass with Minor Corrections (90 Days)', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Pgr09_1ChairpersonReportModal.show(
                        context,
                        isReadOnly: true,
                        report: Pgr09_1ChairpersonReport(
                          id: 'REP-CHAIR-VIVA-${widget.candidateId}',
                          chairpersonName: 'Prof. Dr. Arifin',
                          candidateId: widget.candidateId,
                          candidateName: widget.candidateName,
                          programme: widget.programme,
                          fieldOfStudy: 'Educational Technology & Leadership',
                          cluster: 'Social Sciences & Humanities',
                          originalTitle: widget.researchTitle,
                          sessionDate: DateTime(2026, 7, 20),
                          overallComments: 'Candidate defended the dissertation convincingly before the Board of Examination.',
                          chapter1Feedback: 'Minor refinement of research scope boundary statement.',
                          chapter2Feedback: 'Integrate additional 2025 citations on digital pedagogies.',
                          chapter3Feedback: 'No amendments required for Chapter 3.',
                          chapter4Feedback: 'Include effect sizes (f²) and predictive relevance (Q²) reporting in Table 4.8.',
                          chapter5Feedback: 'Strengthen practical recommendations for educational policy makers.',
                          recommendations: 'Amendments to be verified by supervisor and endorsed by internal reviewer within 90 days.',
                          agreedRecommendation: Pgr09Recommendation.acceptableWithMinorCorrections,
                          endorsingReviewerName: 'Prof. Dr. Arifin (Viva Chairperson)',
                          panelMembers: const ['Prof. Dr. Arifin (Chair)', 'Prof. Dr. Wong (External Examiner)', 'Assoc. Prof. Dr. Zain (Internal Examiner)'],
                        ),
                      );
                    },
                    icon: const Icon(Icons.visibility_outlined, size: 14),
                    label: const Text('View PGR09-1', style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: PRIVATE SUPERVISION CHANNEL (MAIN SUPERVISOR, CO-SUPERVISOR & SUPERVISEE)
  // ---------------------------------------------------------------------------
  Widget _buildSupervisoryChatTab(List<SupervisoryMessage> messages) {
    final mainSupName = _resolvedMainSupervisorName;
    final coSupName = _resolvedCoSupervisorName;

    return Column(
      children: [
        // Private Supervision Channel Header (Main Supervisor + Co-Supervisor + Supervisee + Video Call)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2A4A).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.lock_person_rounded, size: 16, color: Color(0xFF0F2A4A)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Individual / Private Supervision Channel',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F2A4A),
                          ),
                        ),
                        Text(
                          'Dedicated private supervision workspace for Main Supervisor, Co-Supervisor & ${widget.candidateName}',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      SupervisionVideoCallModal.showPrivateSupervisionCall(
                        context,
                        candidateName: widget.candidateName,
                        candidateId: widget.candidateId,
                        mainSupervisorName: mainSupName,
                        coSupervisorName: coSupName,
                        activeUserName: widget.supervisorName,
                        activeUserRole: widget.supervisorName.toLowerCase().contains(mainSupName.toLowerCase().split(' ').last)
                            ? 'Main Supervisor'
                            : 'Co-Supervisor',
                        onLogMeetingMessage: (logText) => _handleSendMessage(logText),
                      );
                    },
                    icon: const Icon(Icons.videocam_rounded, size: 15),
                    label: const Text(
                      'Video Call / Online Meet',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: () {
                      SupervisionMeetingModal.show(
                        context,
                        viewModel: widget.viewModel,
                        candidateId: widget.candidateId,
                        candidateName: widget.candidateName,
                        supervisorName: widget.supervisorName,
                      );
                    },
                    icon: const Icon(Icons.calendar_month_rounded, size: 14),
                    label: const Text(
                      'Schedule Meet',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F2A4A),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _buildChannelParticipantPill(
                    role: 'Main Supervisor',
                    name: mainSupName,
                    color: const Color(0xFF1D4ED8),
                  ),
                  _buildChannelParticipantPill(
                    role: 'Co-Supervisor',
                    name: coSupName,
                    color: const Color(0xFF7C3AED),
                  ),
                  _buildChannelParticipantPill(
                    role: 'Supervisee',
                    name: widget.candidateName,
                    color: const Color(0xFF059669),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Message List
        Expanded(
          child: messages.isEmpty
              ? Container(
                  alignment: Alignment.center,
                  child: const Text(
                    'No messages in private supervision channel yet.',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final msg = messages[i];
                    final isMe = msg.senderName.toLowerCase().contains(widget.supervisorName.toLowerCase());

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        constraints: const BoxConstraints(maxWidth: 420),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMe ? const Color(0xFF0F2A4A) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                Text(
                                  msg.senderName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11.5,
                                    color: isMe ? Colors.white : const Color(0xFF0F2A4A),
                                  ),
                                ),
                                Text(
                                  '(${msg.senderRole})',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMe ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              msg.body,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isMe ? Colors.white : const Color(0xFF1E293B),
                              ),
                            ),
                            if (msg.attachmentName != null || msg.attachment != null) ...[
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () {
                                  final file = msg.attachment ??
                                      OrbitPlatformFile(
                                        name: msg.attachmentName ?? 'Document',
                                        size: 0,
                                      );
                                  OrbitFilePreviewModal.show(context, file: file);
                                },
                                borderRadius: BorderRadius.circular(4),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isMe ? Colors.white.withValues(alpha: 0.15) : Colors.white,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: isMe ? Colors.white30 : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.attach_file, size: 13, color: isMe ? Colors.white : const Color(0xFF0F2A4A)),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          msg.attachmentName ?? msg.attachment?.name ?? 'Attachment',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: isMe ? Colors.white : const Color(0xFF0F2A4A),
                                            decoration: TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text(
                              '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                fontSize: 9.5,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Universal OrbitChatComposer with Emoji & Attachment Support
        OrbitChatComposer(
          key: ValueKey('supervisee_private_channel_${widget.candidateId}'),
          hintText: 'Write message to ${widget.candidateName} & Co-Supervisor ($coSupName)...',
          sendButtonLabel: 'Send',
          showStorageNote: false,
          onSend: (text, attachment) => _handleSendMessage(text, attachment),
        ),
      ],
    );
  }

  Widget _buildChannelParticipantPill({
    required String role,
    required String name,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.person_rounded, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            '$role: ',
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color),
          ),
          Text(
            name,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: DEADLINE EXTENSIONS (CANDIDATE-ORIGINATED TRACKING)
  // ---------------------------------------------------------------------------
  Widget _buildExtensionsTab(List<DeadlineExtensionRequest> extensions) {
    return Padding(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Candidate-Originated Extension Requests', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              OrbitBadge(
                label: '${extensions.length} Recorded',
                variant: extensions.isNotEmpty ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline, size: 16, color: Color(0xFF1D4ED8)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Extension requests are initiated by the candidate and tracked here contextually for supervisory review.',
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF1E40AF)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (extensions.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              child: const Text('No deadline extension requests recorded for this candidate.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: extensions.length,
                itemBuilder: (context, i) {
                  final ext = extensions[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(ext.taskName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                            OrbitBadge(label: ext.status, variant: OrbitBadgeVariant.warning),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Extension: +${ext.requestedDurationDays} days · Proposed: ${ext.proposedDeadline.day}/${ext.proposedDeadline.month}/${ext.proposedDeadline.year}',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF0284C7), fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text('Reason: ${ext.reason}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569))),
                        if (ext.supportingDocumentName != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.attach_file, size: 12, color: Color(0xFF64748B)),
                              const SizedBox(width: 4),
                              Text(ext.supportingDocumentName!, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontStyle: FontStyle.italic)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressComponentRow(String label, String percent, String contribution) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          Text(percent, style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Text(
              contribution,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF0F2A4A)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
