import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/presentation_window_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';

/// Formatted Committee-Ready Paper Preview Modal with Automatic Paper Engine extraction, 16-word title check, versioning & locked snapshot audit.
class CommitteePaperPreviewModal extends StatefulWidget {
  const CommitteePaperPreviewModal({
    super.key,
    required this.governanceCase,
    required this.viewModel,
    required this.onFinalisePaper,
  });

  final GovernanceCase governanceCase;
  final GovernanceViewModel viewModel;
  final ValueChanged<String> onFinalisePaper;

  static void show(
    BuildContext context, {
    required GovernanceCase governanceCase,
    required GovernanceViewModel viewModel,
    required ValueChanged<String> onFinalisePaper,
  }) {
    if (governanceCase.id == 'APP-2026-SAZRIN-PGR01' ||
        governanceCase.id.contains('PGR01')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Committee paper generation is not available for completed historical PGR01 records.'),
          backgroundColor: OrbitColors.textSecondary,
        ),
      );
      return;
    }
    if (governanceCase.paper.caseId != governanceCase.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Paper context mismatch: paper is bound to ${governanceCase.paper.caseId}, expected ${governanceCase.id}.'),
          backgroundColor: OrbitColors.crimson,
        ),
      );
      return;
    }
    if (!viewModel.isEligibleForPgc(governanceCase)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.'),
          backgroundColor: OrbitColors.warning,
        ),
      );
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => CommitteePaperPreviewModal(
        governanceCase: governanceCase,
        viewModel: viewModel,
        onFinalisePaper: onFinalisePaper,
      ),
    );
  }

  @override
  State<CommitteePaperPreviewModal> createState() => _CommitteePaperPreviewModalState();
}

class _CommitteePaperPreviewModalState extends State<CommitteePaperPreviewModal> {
  late TextEditingController _titleController;
  late TextEditingController _remarksController;
  bool _isEditingTitle = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.governanceCase.paper.activeTitle);
    _remarksController = TextEditingController(text: widget.governanceCase.paper.governanceRemarks);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  void _onTitleChanged(String val) {
    widget.viewModel.updateDraftPaper(
      widget.governanceCase.id,
      proposedResearchTitle: val,
      hasTitleAmendment: val != widget.governanceCase.paper.approvedResearchTitle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.governanceCase;
    final paper = c.paper;

    return OrbitWindowModal(
      title: 'Committee Paper Preview: ${c.applicationType}',
      subtitle: 'ORBIT Reference: ${c.orbitCaseRef} • Generated: ${paper.generatedDate}',
      titleIcon: Icons.description_outlined,
      versionBadge: paper.version,
      statusBadge: paper.status,
      statusBadgeVariant: paper.status == 'Finalised' ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
      onOpenPresentationWindow: () {
        if (!widget.viewModel.isEligibleForPgc(c)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.'),
              backgroundColor: OrbitColors.warning,
            ),
          );
          return;
        }
        PresentationWindowService.openPresentationWindow(
          context,
          type: 'paper',
          documentId: c.id,
          version: paper.version,
          cycleCode: c.assignedCycleCode,
        );
      },
      body: (paper.caseId != c.id)
          ? Padding(
              padding: const EdgeInsets.all(OrbitSpacing.xl),
              child: Container(
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.crimson),
                ),
                child: Text(
                  'Case Context Mismatch: This committee paper is bound to ${paper.caseId}, but active case is ${c.id}. Refusing to render mismatched case paper.',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: OrbitColors.crimson),
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Official Institution Paper Header
            _buildOfficialPaperHeader(c, paper),

            const SizedBox(height: OrbitSpacing.lg),

            // Section 1: Candidate & Programme Information
            _buildCandidateProfileSection(c),

            const SizedBox(height: OrbitSpacing.md),

            // Section 2: Research Title Control & 16-Word Rule Checker
            _buildTitleControlSection(c, paper),

            const SizedBox(height: OrbitSpacing.md),

            // Application-Aware Deliberation Subject (Section 3) & Supporting Context
            ..._buildApplicationAwareDeliberationSections(c, paper),

            const SizedBox(height: OrbitSpacing.md),

            // Section 4: Academic Justification & Faculty Endorsement
            _buildAcademicJustificationSection(paper),

            const SizedBox(height: OrbitSpacing.md),

            // Section 5: Verification Checkpoints Snapshot from M02
            _buildVerificationSnapshotSection(c),

            const SizedBox(height: OrbitSpacing.md),

            // Section 6: Version History & Locked Snapshot Audit Trail
            _buildVersionControlSection(paper),
          ],
        ),
      ),
      footer: Container(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        decoration: const BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_done_outlined, size: 14, color: OrbitColors.success),
                const SizedBox(width: 4),
                Text(
                  'Autosave Active: ${widget.viewModel.lastSavedStatus}',
                  style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            Wrap(
              spacing: OrbitSpacing.sm,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
                if (c.mjpauMinutesRecord != null ||
                    c.mjpauDecisionSnapshot != null ||
                    c.stage == GovernanceStage.mjpauApprovedAwaitingExecution ||
                    c.stage == GovernanceStage.mjpauDeferredRemediation)
                  OrbitBadge(
                    label: c.stage == GovernanceStage.mjpauApprovedAwaitingExecution
                        ? 'PAPER IMMUTABLE — MJPAU DILULUSKAN'
                        : c.stage == GovernanceStage.mjpauDeferredRemediation
                            ? 'PAPER IMMUTABLE — REMEDIATION ROUTE REQUIRED'
                            : 'PAPER IMMUTABLE — DECISION RECORDED',
                    variant: c.stage == GovernanceStage.mjpauApprovedAwaitingExecution
                        ? OrbitBadgeVariant.success
                        : OrbitBadgeVariant.warning,
                  )
                else if (paper.isLocked)
                  ElevatedButton.icon(
                    onPressed: () {
                      _showRevisionReasonDialog(context, c);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.warning,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 14),
                    label: Text(
                      'Create Revised Version (V0${int.parse(paper.version.replaceAll("V", "")) + 1})',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: () {
                      _showFinaliseConfirmDialog(context, c);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                    icon: const Icon(Icons.lock_rounded, size: 14),
                    label: const Text(
                      'Finalise Case Paper',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfficialPaperHeader(GovernanceCase c, CommitteePaper paper) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OPEN UNIVERSITY MALAYSIA',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: OrbitColors.blueHorizon),
                  ),
                  Text(
                    'OUM GRADUATE CENTRE • COMMITTEE SUBMISSION PAPER',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: OrbitColors.textMuted),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Document: ${paper.canonicalPaperTitle}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  Text('Target: ${c.assignedCycleCode ?? c.proposedCycleCode ?? "Upcoming Cycle"}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary)),
                ],
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
              borderRadius: OrbitSpacing.borderRadiusSm,
            ),
            child: const Text(
              'FOR FORMAL COMMITTEE DELIBERATION AND MJPAU RECORDING (COMPILED AUTOMATICALLY BY ORBIT GOVERNANCE MODULE)',
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, letterSpacing: 0.3),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCandidateProfileSection(GovernanceCase c) {
    return _buildPaperSectionCard(
      title: '1. Candidate & Programme Profile',
      icon: Icons.person_outline_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildDetailBox('Full Name', c.candidateName, minWidth: 180),
              _buildDetailBox('Matriculation ID', c.candidateId, minWidth: 140),
              _buildDetailBox('Programme', '${c.programmeShortForm} (${c.programme})', minWidth: 200),
              _buildDetailBox('Intake & Cohort', 'INTAKE: ${c.formattedIntake}${c.isRepeatExam ? " • ${c.repeatExamIndicator}" : ""}', minWidth: 160),
              _buildDetailBox('Faculty', c.faculty, minWidth: 200),
            ],
          ),
          if (c.isProposalDefense || c.isViva) ...[
            const SizedBox(height: OrbitSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(OrbitSpacing.sm),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.school_outlined, size: 14, color: OrbitColors.blueHorizon),
                      SizedBox(width: 6),
                      Text(
                        '1.1 Maklumat Penyeliaan Calon',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: OrbitColors.blueHorizon,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (c.paper.supervisors.isEmpty)
                    _buildIncompleteDataBox(
                      'Rekod Penyeliaan Sedia Ada Belum Dipautkan',
                      'Tiada rekod penyeliaan sedia ada dipautkan kepada rekod kes ini dalam ORBIT.',
                      isContextualNotice: true,
                    )
                  else
                    ...c.paper.supervisors.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final s = entry.value;
                      final isMain = c.paper.isSupervisorMain(s, idx);
                      final roleMalay = c.paper.resolveSupervisorMalayRole(s, idx);
                      return _buildSupervisorCard(
                        supervisor: s,
                        roleLabel: roleMalay,
                        isMain: isMain,
                        isContextual: true,
                      );
                    }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTitleControlSection(GovernanceCase c, CommitteePaper paper) {
    final wordCount = paper.wordCount;
    final isWithinLimit = wordCount <= 16;

    return _buildPaperSectionCard(
      title: '2. Kawalan Tajuk Penyelidikan & Peraturan 16 Patah Perkataan',
      icon: Icons.title_rounded,
      headerAction: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OrbitBadge(
            label: '$wordCount / 16 Words',
            variant: isWithinLimit ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: () => setState(() => _isEditingTitle = !_isEditingTitle),
            icon: Icon(_isEditingTitle ? Icons.check_rounded : Icons.edit_note_rounded, size: 16),
            tooltip: _isEditingTitle ? 'Lock Title Edit' : 'Propose Title Amendment',
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isEditingTitle) ...[
            TextField(
              controller: _titleController,
              onChanged: _onTitleChanged,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Proposed Research Title (Autosaves to Draft)',
                border: const OutlineInputBorder(),
                helperText: 'Must adhere to University 16-word limit guidelines.',
                helperStyle: TextStyle(
                  color: isWithinLimit ? OrbitColors.success : OrbitColors.critical,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ] else ...[
            Text(
              paper.activeTitle,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
            ),
          ],
          if (paper.hasTitleAmendment) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: OrbitColors.warning.withValues(alpha: 0.1),
                borderRadius: OrbitSpacing.borderRadiusSm,
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 12, color: OrbitColors.warning),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Title amendment recorded against original: "${paper.approvedResearchTitle}"',
                      style: const TextStyle(fontSize: 10.5, color: OrbitColors.warning, fontWeight: FontWeight.w600),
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

  List<Widget> _buildApplicationAwareDeliberationSections(GovernanceCase c, CommitteePaper paper) {
    if (c.isPgr01) {
      return [_buildPgr01SupervisorAppointmentSection(c, paper)];
    } else if (c.isPgr02) {
      return [_buildPgr02SupervisorChangeSection(c, paper)];
    } else if (c.isProposalDefense) {
      return [
        _buildPgr12_1PdAssessorSection(c, paper),
      ];
    } else if (c.isViva) {
      return [
        _buildPgr12_2VivaExaminerSection(c, paper),
      ];
    } else {
      // General fallback
      return [
        _buildPgr01SupervisorAppointmentSection(c, paper),
        if (paper.examinerNominees.isNotEmpty) ...[
          const SizedBox(height: OrbitSpacing.md),
          _buildPgr12_2VivaExaminerSection(c, paper),
        ],
      ];
    }
  }

  // --- PGR01: SUPERVISOR APPOINTMENT (PELANTIKAN PENYELIA) ---
  Widget _buildPgr01SupervisorAppointmentSection(GovernanceCase c, CommitteePaper paper) {
    return _buildPaperSectionCard(
      title: '3. Cadangan Pelantikan Penyelia',
      icon: Icons.school_outlined,
      headerAction: OrbitBadge(
        label: paper.supervisors.isEmpty
            ? 'Tiada Rekod'
            : '${paper.supervisors.length} Appointed Supervisors',
        variant: paper.supervisors.isEmpty ? OrbitBadgeVariant.warning : OrbitBadgeVariant.primary,
      ),
      child: paper.supervisors.isEmpty
          ? _buildIncompleteDataBox(
              'Maklumat Pelantikan Penyelia Belum Direkodkan',
              'Tiada rekod cadangan pelantikan penyelia dijumpai dalam draf kertas permohonan ini. (Proposed Supervisory Appointment data not available).',
            )
          : Column(
              children: paper.supervisors.asMap().entries.map((entry) {
                final idx = entry.key;
                final s = entry.value;
                final isMain = paper.isSupervisorMain(s, idx);
                final roleMalay = paper.resolveSupervisorMalayRole(s, idx);
                final isPgcAdded = s.appointmentSource == 'PENAMBAHAN PGC' ||
                    (paper.originalSupervisors != null && !paper.originalSupervisors!.contains(s));
                return _buildSupervisorCard(
                  supervisor: s,
                  roleLabel: roleMalay,
                  isMain: isMain,
                  isPgcAdded: isPgcAdded,
                );
              }).toList(),
            ),
    );
  }

  // --- PGR02: SUPERVISOR CHANGE / ADDITION (PERTUKARAN PENYELIA) ---
  Widget _buildPgr02SupervisorChangeSection(GovernanceCase c, CommitteePaper paper) {
    final prevSup = paper.previousSupervisor ?? c.previousSupervisor ?? 'Prof. Dr. Ismail bin Zakaria, OUM';
    final prevRole = paper.previousSupervisorRole ?? c.previousSupervisorRole ?? 'Penyelia Utama (Terdahulu)';

    return _buildPaperSectionCard(
      title: '3. Cadangan Pertukaran / Penambahan Penyelia',
      icon: Icons.swap_horiz_rounded,
      headerAction: const OrbitBadge(
        label: 'Pertukaran / Penambahan Penyelia',
        variant: OrbitBadgeVariant.primary,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: OrbitSpacing.sm),
            padding: const EdgeInsets.all(OrbitSpacing.sm),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const OrbitBadge(label: 'PENYELIA TERDAHULU', variant: OrbitBadgeVariant.secondary),
                    const SizedBox(width: 8),
                    Text(
                      prevRole,
                      style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  prevSup,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.xs),
          const Text(
            'PENYELIA BAHARU DICADANGKAN:',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon, letterSpacing: 0.3),
          ),
          const SizedBox(height: OrbitSpacing.xs),
          if (paper.supervisors.isEmpty)
            _buildIncompleteDataBox(
              'Maklumat Penyelia Baharu Belum Direkodkan',
              'Tiada rekod cadangan penyelia baharu dijumpai dalam draf permohonan ini.',
            )
          else
            Column(
              children: paper.supervisors.asMap().entries.map((entry) {
                final idx = entry.key;
                final s = entry.value;
                final isMain = paper.isSupervisorMain(s, idx);
                final customRoleLabel = isMain ? 'PENYELIA UTAMA (BAHARU)' : 'PENYELIA BERSAMA';
                return _buildSupervisorCard(
                  supervisor: s,
                  roleLabel: customRoleLabel,
                  isMain: isMain,
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  // --- PGR12-1: PROPOSAL DEFENCE ASSESSOR PANEL (PELANTIKAN PENILAI PD) ---
  Widget _buildPgr12_1PdAssessorSection(GovernanceCase c, CommitteePaper paper) {
    final pool = paper.proposedExternalAssessors;
    final internalAssessor = paper.pdInternalAssessor;
    final hasAssessors = pool.isNotEmpty || internalAssessor != null;

    return _buildPaperSectionCard(
      title: '3. Cadangan Panel Penilai Proposal Defence',
      icon: Icons.groups_outlined,
      headerAction: OrbitBadge(
        label: !hasAssessors
            ? 'Tiada Rekod'
            : '${pool.length + (internalAssessor != null ? 1 : 0)} Calon Penilai',
        variant: !hasAssessors ? OrbitBadgeVariant.warning : OrbitBadgeVariant.primary,
      ),
      child: !hasAssessors
          ? _buildIncompleteDataBox(
              'Maklumat Cadangan Panel Penilai Belum Direkodkan',
              'Proposed Proposal Defence Assessor Panel data not available. Tiada rekod calon penilai luar atau penilai dalam dijumpai dalam draf permohonan ini.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (pool.isNotEmpty) ...[
                  const Text(
                    'CALON-CALON PENILAI LUAR (CADANGAN PENYELIA):',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon, letterSpacing: 0.3),
                  ),
                  const SizedBox(height: 6),
                  ...pool.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final ex = entry.value;
                    final isPgcRecommended = ex.nominationStatus == 'DIPERAKUKAN PGC';
                    return _buildExaminerCard(
                      examiner: ex,
                      rolePrefix: 'Calon Penilai Luar $idx',
                      statusBadge: isPgcRecommended ? 'DIPERAKUKAN PGC' : 'DICADANGKAN OLEH PENYELIA',
                      statusBadgeVariant: isPgcRecommended ? OrbitBadgeVariant.success : OrbitBadgeVariant.secondary,
                    );
                  }),
                ],
                if (internalAssessor != null) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'PENILAI DALAM (OUM):',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon, letterSpacing: 0.3),
                  ),
                  const SizedBox(height: 6),
                  _buildExaminerCard(
                    examiner: internalAssessor,
                    rolePrefix: 'Penilai Dalam',
                  ),
                ],
              ],
            ),
    );
  }

  // --- PGR12-2: VIVA VOCE EXAMINATION PANEL (PELANTIKAN PEMERIKSA VIVA) ---
  Widget _buildPgr12_2VivaExaminerSection(GovernanceCase c, CommitteePaper paper) {
    final activeExaminers = paper.activeExaminers;

    return _buildPaperSectionCard(
      title: '3. Cadangan Panel Pemeriksa Viva Voce',
      icon: Icons.gavel_outlined,
      headerAction: OrbitBadge(
        label: activeExaminers.isEmpty
            ? 'Tiada Rekod'
            : '${activeExaminers.length} Calon Pemeriksa',
        variant: activeExaminers.isEmpty ? OrbitBadgeVariant.warning : OrbitBadgeVariant.primary,
      ),
      child: activeExaminers.isEmpty
          ? _buildIncompleteDataBox(
              'Maklumat Cadangan Panel Pemeriksa Belum Direkodkan',
              'Proposed Examination Panel data not available. Tiada rekod calon pemeriksa dalam atau pemeriksa luar dijumpai dalam draf permohonan ini.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...activeExaminers.map((ex) {
                  final isContinuity = ex.isPdContinuity || ex.appointmentSource == 'LANTIKAN PD';
                  final isReplaced = ex.isReplacedByPgc;
                  final displayEx = ex.effectiveExaminer;

                  return _buildExaminerCard(
                    examiner: displayEx,
                    rolePrefix: ex.roleLabel,
                    provenanceBadge: isContinuity && !isReplaced ? 'Kontinuiti Lantikan PD' : null,
                    isReplaced: isReplaced,
                    replacementReason: ex.replacementReason,
                  );
                }),
              ],
            ),
    );
  }


  // --- SUPERVISOR CARD COMPONENT ---
  Widget _buildSupervisorCard({
    required AcademicSupervisor supervisor,
    required String roleLabel,
    required bool isMain,
    bool isPgcAdded = false,
    bool isContextual = false,
  }) {
    final inst = (supervisor.affiliation == 'Internal OUM' || supervisor.institutionName.contains('Open University Malaysia'))
        ? 'OUM'
        : supervisor.institutionName;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${supervisor.name}, $inst', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    OrbitBadge(
                      label: roleLabel,
                      variant: isMain ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
                    ),
                    if (isPgcAdded || supervisor.appointmentSource == 'PENAMBAHAN PGC')
                      const OrbitBadge(label: 'Syor PGC', variant: OrbitBadgeVariant.info),
                  ],
                ),
                const SizedBox(height: 2),
                Text('Bidang: ${supervisor.expertise}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Load: ${supervisor.mainSupervisionCount} Main / ${supervisor.coSupervisionCount} Co',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                Text(supervisor.capacityStatus, style: const TextStyle(fontSize: 10.5, color: OrbitColors.success)),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 13, color: OrbitColors.success),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        supervisor.coiStatus,
                        style: const TextStyle(fontSize: 10.5, color: OrbitColors.success, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () {
                    AssessorCvViewerModal.show(
                      context,
                      name: supervisor.name,
                      institution: supervisor.institutionName,
                      expertise: supervisor.expertise,
                      cvFileName: supervisor.cvUrl.isNotEmpty ? supervisor.cvUrl : null,
                    );
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.description_outlined, size: 12, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 3),
                        Text(
                          supervisor.cvUrl.isNotEmpty ? 'CV: ${supervisor.cvVersion}' : 'Lihat CV Rasmi',
                          style: const TextStyle(
                            fontSize: 10,
                            color: OrbitColors.blueHorizon,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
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

  // --- EXAMINER / ASSESSOR CARD COMPONENT ---
  Widget _buildExaminerCard({
    required ExaminerNominee examiner,
    String? rolePrefix,
    String? statusBadge,
    OrbitBadgeVariant statusBadgeVariant = OrbitBadgeVariant.secondary,
    String? provenanceBadge,
    bool isReplaced = false,
    String? replacementReason,
  }) {
    final inst = examiner.institution.contains('Open University Malaysia') ? 'OUM' : examiner.institution;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('${examiner.name}, $inst', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                        if (rolePrefix != null)
                          OrbitBadge(
                            label: rolePrefix,
                            variant: examiner.isExternal ? OrbitBadgeVariant.warning : OrbitBadgeVariant.secondary,
                          ),
                        if (statusBadge != null)
                          OrbitBadge(label: statusBadge, variant: statusBadgeVariant),
                        if (provenanceBadge != null)
                          OrbitBadge(label: provenanceBadge, variant: OrbitBadgeVariant.primary),
                        if (isReplaced)
                          const OrbitBadge(label: 'PENGGANTIAN PGC', variant: OrbitBadgeVariant.info),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${examiner.role} • Bidang: ${examiner.expertise}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Load: ${examiner.activeEvaluationCount} tugasan', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    if (examiner.nearestDueDate.isNotEmpty)
                      Text('Due: ${examiner.nearestDueDate}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, size: 13, color: OrbitColors.success),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            examiner.coiStatus,
                            style: const TextStyle(fontSize: 10.5, color: OrbitColors.success, fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () {
                        AssessorCvViewerModal.show(
                          context,
                          name: examiner.name,
                          cvFileName: examiner.cvUrl.isNotEmpty ? examiner.cvUrl : null,
                          institution: examiner.institution,
                          qualification: examiner.qualification,
                          expertise: examiner.expertise,
                        );
                      },
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.description_outlined, size: 12, color: OrbitColors.blueHorizon),
                            const SizedBox(width: 3),
                            Text(
                              examiner.cvUrl.isNotEmpty ? 'CV: ${examiner.cvVersion}' : 'Lihat CV Rasmi',
                              style: const TextStyle(
                                fontSize: 10,
                                color: OrbitColors.blueHorizon,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isReplaced && replacementReason != null) ...[
            const SizedBox(height: 4),
            Text(
              'Sebab Penggantian: $replacementReason',
              style: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: OrbitColors.warning),
            ),
          ],
        ],
      ),
    );
  }

  // --- NEUTRAL INCOMPLETE DATA BOX COMPONENT ---
  Widget _buildIncompleteDataBox(String title, String description, {bool isContextualNotice = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: isContextualNotice ? OrbitColors.surfaceSubdued : OrbitColors.warning.withValues(alpha: 0.08),
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(
          color: isContextualNotice ? OrbitColors.border : OrbitColors.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isContextualNotice ? Icons.info_outline_rounded : Icons.warning_amber_rounded,
            size: 18,
            color: isContextualNotice ? OrbitColors.textSecondary : OrbitColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isContextualNotice ? OrbitColors.textPrimary : const Color(0xFFB45309),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 11,
                    color: isContextualNotice ? OrbitColors.textSecondary : const Color(0xFF92400E),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAcademicJustificationSection(CommitteePaper paper) {
    return _buildPaperSectionCard(
      title: '4. Academic Justification & Faculty Endorsement',
      icon: Icons.rate_review_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailRow('Faculty Recommendation', paper.facultyRecommendation),
          const SizedBox(height: 8),
          _buildDetailRow('Academic Justification', paper.academicJustification),
          const SizedBox(height: 8),
          _buildDetailRow('IPS Governance Remarks', paper.governanceRemarks),
        ],
      ),
    );
  }

  Widget _buildVerificationSnapshotSection(GovernanceCase c) {
    return _buildPaperSectionCard(
      title: '5. Administrative Verification Snapshot (M02 Source Data)',
      icon: Icons.verified_user_outlined,
      headerAction: OrbitBadge(label: c.verificationStatus, variant: OrbitBadgeVariant.success),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          _buildDetailBox('M02 Case ID', c.orbitCaseRef, minWidth: 160),
          _buildDetailBox('Submission Date', c.submissionDate, minWidth: 140),
          _buildDetailBox('Assigned Officer', c.currentOwner, minWidth: 180),
          _buildDetailBox('Backup Officer', c.backupOwner, minWidth: 180),
        ],
      ),
    );
  }

  Widget _buildVersionControlSection(CommitteePaper paper) {
    return _buildPaperSectionCard(
      title: '6. Version Control & Locked Snapshots (DEC-403)',
      icon: Icons.history_rounded,
      headerAction: Text('Active Version: ${paper.version}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (paper.versionHistory.isEmpty)
            const Text('Initial draft version (V01). No prior finalised versions archived yet.', style: TextStyle(fontSize: 11, color: OrbitColors.textMuted))
          else
            Column(
              children: paper.versionHistory.map((v) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(OrbitSpacing.sm),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  children: [
                    OrbitBadge(label: v.version, variant: OrbitBadgeVariant.info),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Finalised by ${v.finalisedBy} on ${v.finalisedDate}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          Text(v.summaryChanges, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                        ],
                      ),
                    ),
                    const OrbitBadge(label: 'Locked Snapshot', variant: OrbitBadgeVariant.secondary),
                  ],
                ),
              )).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildPaperSectionCard({
    required String title,
    required IconData icon,
    Widget? headerAction,
    required Widget child,
  }) {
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Icon(icon, size: 14, color: OrbitColors.blueHorizon),
                  Text(title, style: OrbitTypography.bodySmall(fontWeight: FontWeight.w800)),
                ],
              ),
              ?headerAction,
            ],
          ),
          const Divider(height: OrbitSpacing.md, color: OrbitColors.border),
          child,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
      ],
    );
  }

  Widget _buildDetailBox(String label, String value, {double minWidth = 140}) {
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
        ],
      ),
    );
  }

  void _showFinaliseConfirmDialog(BuildContext context, GovernanceCase c) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Finalise Case Paper for ${c.candidateName}?'),
        content: Text(
          'This action will lock the case paper snapshot as an immutable audit record (${c.paper.version}). It does NOT move the case out of its current workflow stage. After finalisation, the status displays "${c.paper.version} Finalised — Ready for MJPAU Staging".',
          style: const TextStyle(fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.onFinalisePaper(c.id);
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Case Paper for ${c.candidateName} finalised (${c.paper.version} Finalised — Ready for MJPAU Staging).'),
                  duration: const Duration(seconds: 3),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.blueHorizon, foregroundColor: Colors.white),
            child: const Text('Confirm Finalisation'),
          ),
        ],
      ),
    );
  }

  void _showRevisionReasonDialog(BuildContext context, GovernanceCase c) {
    final nextVerNum = int.parse(c.paper.version.replaceAll("V", "")) + 1;
    final nextVer = 'V0$nextVerNum';
    String selectedReason = 'Clerical Correction';
    final remarksController = TextEditingController();
    final officerController = TextEditingController(text: 'Puan Roslina (Senior Governance Officer)');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Create Revised Version ($nextVer) for ${c.candidateName}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Text(
                    'Version ${c.paper.version} will remain permanently locked as an immutable audit record. A new editable $nextVer Draft will be created for necessary amendments.',
                    style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                  ),
                ),
                const SizedBox(height: OrbitSpacing.md),
                const Text('Revision Reason Category', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: selectedReason,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Clerical Correction', child: Text('Clerical / Typographical Correction', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: 'Title Refinement', child: Text('Title Refinement / Word Count Adjustment', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: 'Examiner Replacement', child: Text('Examiner Replacement / Update', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: 'Supervisory Adjustment', child: Text('Supervisory Role / Capacity Adjustment', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: 'Governance Condition Remediation', child: Text('Governance Condition Compliance', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: 'Other Administrative Amendment', child: Text('Other Administrative Amendment', style: TextStyle(fontSize: 12))),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedReason = val);
                    }
                  },
                ),
                const SizedBox(height: OrbitSpacing.md),
                const Text('Revision Remarks / Justification (Mandatory)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                TextField(
                  controller: remarksController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    hintText: 'Enter specific details of changes required in $nextVer...',
                    contentPadding: const EdgeInsets.all(10),
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: OrbitSpacing.md),
                const Text('Authorised Officer', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                TextField(
                  controller: officerController,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  style: const TextStyle(fontSize: 12),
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
              onPressed: () {
                final remarks = remarksController.text.trim();
                if (remarks.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter revision remarks before proceeding.'),
                      backgroundColor: OrbitColors.critical,
                    ),
                  );
                  return;
                }
                Navigator.of(ctx).pop();
                widget.viewModel.createRevisedPaperVersion(
                  caseId: c.id,
                  reasonType: selectedReason,
                  revisionRemarks: remarks,
                  authorisedOfficer: officerController.text.trim(),
                );
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Revised version $nextVer draft created for ${c.candidateName}. Locked ${c.paper.version} archived in audit history.'),
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.warning, foregroundColor: Colors.white),
              child: Text('Create $nextVer Draft'),
            ),
          ],
        ),
      ),
    );
  }
}
