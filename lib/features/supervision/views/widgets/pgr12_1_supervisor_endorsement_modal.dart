import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../models/academic_report_forms.dart';
import '../../../../canonical/services/proposal_payload_repository.dart';
import 'pgr12_1_proposal_viewer_modal.dart';

/// Modal for Main Supervisor endorsing PGR12-1 Proposal Defence readiness.
class Pgr121SupervisorEndorsementModal extends StatefulWidget {
  const Pgr121SupervisorEndorsementModal({
    super.key,
    required this.viewModel,
    required this.applicationCase,
    required this.supervisorName,
  });

  final ApplicationsViewModel viewModel;
  final ApplicationCase applicationCase;
  final String supervisorName;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required ApplicationCase applicationCase,
    required String supervisorName,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Pgr121SupervisorEndorsementModal(
        viewModel: viewModel,
        applicationCase: applicationCase,
        supervisorName: supervisorName,
      ),
    );
  }

  @override
  State<Pgr121SupervisorEndorsementModal> createState() =>
      _Pgr121SupervisorEndorsementModalState();
}

class _Pgr121SupervisorEndorsementModalState
    extends State<Pgr121SupervisorEndorsementModal> {
  late final TextEditingController _remarksController;
  late final TextEditingController _extAssessorNameController;
  late final TextEditingController _extAssessorInstController;
  late final TextEditingController _extAssessorQualController;
  late final TextEditingController _extAssessorExpertiseController;

  bool _isProposalVerified = true;
  bool _isOriginalityVerified = true;
  bool _isReadinessCertified = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _remarksController = TextEditingController(
      text:
          'Candidate has completed Chapters 1 to 3 with rigorous research methodology and conceptual framework. Ready for Proposal Defence.',
    );
    _extAssessorNameController = TextEditingController(text: 'Prof. Dr. Kenneth Tan');
    _extAssessorInstController = TextEditingController(text: 'Universiti Malaya (UM)');
    _extAssessorQualController = TextEditingController(text: 'PhD in Management & Business (UM)');
    _extAssessorExpertiseController =
        TextEditingController(text: 'Strategic Management, Public Sector Performance');

    final actualWords = widget.applicationCase.actualWordCount;
    final proposalFile = ProposalPayloadRepository.getProposalFileForCandidate(
      widget.applicationCase.candidateId,
      applicationId: widget.applicationCase.id,
    );
    if (_hasIdentityMismatch) {
      final marker = proposalFile.detectedConflictingMarker;
      _errorMessage = marker != null && marker.isNotEmpty
          ? 'Supervisor endorsement blocked: Detected conflicting candidate marker "$marker" in uploaded proposal. OUMGC review is required.'
          : 'Supervisor endorsement blocked: Uploaded proposal identity does not match this candidate. OUMGC review is required.';
    } else if (!isValidPgr12WordCount(actualWords)) {
      _errorMessage = (actualWords == null || actualWords <= 0)
          ? 'Validation Notice: Candidate actual word count is required (compulsory minimum 30,000 words; reference range: 30,000–35,000 words). Supervisor endorsement is blocked until word count is provided.'
          : 'Validation Notice: Candidate actual proposal word count ($actualWords words) is below compulsory minimum (30,000 words; reference range: 30,000–35,000 words). Supervisor endorsement is blocked.';
    }
  }

  @override
  void dispose() {
    _remarksController.dispose();
    _extAssessorNameController.dispose();
    _extAssessorInstController.dispose();
    _extAssessorQualController.dispose();
    _extAssessorExpertiseController.dispose();
    super.dispose();
  }

  bool get _hasIdentityMismatch {
    final file = ProposalPayloadRepository.getProposalFileForCandidate(
      widget.applicationCase.candidateId,
      applicationId: widget.applicationCase.id,
    );
    return file.hasIdentityMismatch;
  }

  bool get _isWordCountValid => isValidPgr12WordCount(widget.applicationCase.actualWordCount);

  void _endorse() {
    final proposalFile = ProposalPayloadRepository.getProposalFileForCandidate(
      widget.applicationCase.candidateId,
      applicationId: widget.applicationCase.id,
    );
    if (_hasIdentityMismatch) {
      final marker = proposalFile.detectedConflictingMarker;
      setState(() => _errorMessage = marker != null && marker.isNotEmpty
          ? 'Supervisor endorsement blocked: Detected conflicting candidate marker "$marker" in uploaded proposal. OUMGC review is required.'
          : 'Supervisor endorsement blocked: Uploaded proposal identity does not match this candidate. OUMGC review is required.');
      return;
    }
    if (!_isWordCountValid) {
      final actualWords = widget.applicationCase.actualWordCount;
      final msg = (actualWords == null || actualWords <= 0)
          ? 'Supervisor endorsement blocked: Candidate actual proposal word count is missing. Compulsory minimum 30,000 words is required (reference range: 30,000–35,000 words).'
          : 'Supervisor endorsement blocked: Candidate actual proposal word count ($actualWords words) is below compulsory minimum (30,000 words; reference range: 30,000–35,000 words).';
      setState(() => _errorMessage = msg);
      return;
    }
    if (_remarksController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Supervisor professional remarks are required.');
      return;
    }
    if (!_isReadinessCertified) {
      setState(() => _errorMessage = 'Readiness certification check is required.');
      return;
    }

    final nominees = <ExaminerNominee>[];
    if (_extAssessorNameController.text.trim().isNotEmpty) {
      nominees.add(
        ExaminerNominee(
          name: _extAssessorNameController.text.trim(),
          role: 'External Assessor',
          institution: _extAssessorInstController.text.trim(),
          designation: 'Professor',
          qualification: _extAssessorQualController.text.trim(),
          expertise: _extAssessorExpertiseController.text.trim(),
          isCvAttached: true,
          cvFileName: 'CV_${_extAssessorNameController.text.replaceAll(' ', '_')}.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
        ),
      );
    }

    widget.viewModel.endorseSupervisorReadiness(
      widget.applicationCase.id,
      supervisorName: widget.supervisorName,
      remarks: _remarksController.text.trim(),
      nominees: nominees,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Proposal Defence readiness endorsed for ${widget.applicationCase.candidateName}. Advanced to Programme Director review.',
        ),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _returnForRevision() {
    if (_remarksController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Please provide revision feedback in remarks.');
      return;
    }

    widget.viewModel.returnBySupervisor(
      widget.applicationCase.id,
      supervisorName: widget.supervisorName,
      reason: _remarksController.text.trim(),
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Application returned to ${widget.applicationCase.candidateName} for revision.',
        ),
        backgroundColor: OrbitColors.warning,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.applicationCase;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        width: 820,
        constraints: const BoxConstraints(maxHeight: 840),
        decoration: BoxDecoration(
          color: OrbitColors.surface,
          borderRadius: OrbitSpacing.borderRadiusLg,
          border: Border.all(color: OrbitColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            // Modal Header
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: OrbitColors.border)),
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                    ),
                    child: const Icon(Icons.assignment_turned_in_outlined,
                        color: OrbitColors.blueHorizon, size: 22),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              'PGR12-1 — Proposal Defence Readiness Endorsement',
                              style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary)
                                  .copyWith(fontSize: 17, fontWeight: FontWeight.w700),
                            ),
                            const OrbitBadge(label: 'Supervisor Action', variant: OrbitBadgeVariant.warning),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${app.candidateName} (${app.candidateId}) · ${app.programme}',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Modal Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                children: [
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: OrbitColors.critical.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: OrbitColors.critical, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: OrbitColors.critical, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                  ],

                  // 1. Candidate Submission Dossier Context
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('1. SUBMITTED RESEARCH PROPOSAL',
                                  style: OrbitTypography.subsectionTitle()),
                            ),
                            OutlinedButton.icon(
                              key: const Key('endorsement_view_submitted_proposal_button'),
                              onPressed: () {
                                final propDoc = app.documents
                                    .where((d) => d.name.toLowerCase().contains('proposal'))
                                    .firstOrNull;
                                Pgr12_1ProposalViewerModal.show(
                                  context,
                                  candidateName: app.candidateName,
                                  candidateId: app.candidateId,
                                  programme: app.programme,
                                  faculty: 'Faculty of Business & Management',
                                  researchTitle: app.titleControl.activeTitle,
                                  documentName: propDoc?.name ?? 'Proposal document not available',
                                  isDocumentAvailable: propDoc != null,
                                  applicationId: app.id,
                                  applicationStage: app.stage,
                                );
                              },
                              icon: const Icon(Icons.description_outlined, size: 14),
                              label: const Text('View Submitted Proposal', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Text(
                          app.titleControl.activeTitle,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Builder(
                              builder: (context) {
                                final wc = app.actualWordCount;
                                if (wc == null || wc <= 0) {
                                  return const OrbitBadge(
                                    label: 'Proposal Word Count: Pending Candidate Word Count (30,000–35,000 required)',
                                    variant: OrbitBadgeVariant.warning,
                                  );
                                } else if (wc < 30000) {
                                  return OrbitBadge(
                                    label: 'Proposal Word Count: $wc words (Non-Compliant · Min. 30,000 required)',
                                    variant: OrbitBadgeVariant.critical,
                                  );
                                }
                                return OrbitBadge(
                                  label: 'Proposal Word Count: $wc words (Compliant: Min. 30,000 met · Ref. 30,000–35,000)',
                                  variant: OrbitBadgeVariant.success,
                                );
                              },
                            ),
                            OrbitBadge(
                              label: 'Title Word Count: ${app.titleControl.wordCount} words (<=16 Limit)',
                              variant: OrbitBadgeVariant.primary,
                            ),
                            OrbitBadge(
                              label: '${app.documents.length} Dossier Files Attached',
                              variant: OrbitBadgeVariant.neutral,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // 2. Proposed External Assessor Panel Nominee
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text('2. PROPOSED EXTERNAL ASSESSOR NOMINEE',
                                style: OrbitTypography.subsectionTitle()),
                            const OrbitBadge(label: 'Main Supervisor Role', variant: OrbitBadgeVariant.primary),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: _extAssessorNameController,
                                decoration: const InputDecoration(
                                  labelText: 'Proposed External Assessor Name',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.sm),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _extAssessorInstController,
                                decoration: const InputDecoration(
                                  labelText: 'Institution (External)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _extAssessorQualController,
                                decoration: const InputDecoration(
                                  labelText: 'Qualification (Doctorate)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.sm),
                            Expanded(
                              child: TextField(
                                controller: _extAssessorExpertiseController,
                                decoration: const InputDecoration(
                                  labelText: 'Domain Expertise',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // 3. Supervisor Readiness Remarks
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('3. SUPERVISOR READINESS ASSESSMENT & REMARKS',
                            style: OrbitTypography.subsectionTitle()),
                        const SizedBox(height: OrbitSpacing.sm),
                        TextField(
                          controller: _remarksController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Academic Remarks / Verification Note',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Material(
                          type: MaterialType.transparency,
                          child: Column(
                            children: [
                              CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Proposal Manuscript Chapters 1-3 academically sound and complete', style: TextStyle(fontSize: 12)),
                                value: _isProposalVerified,
                                onChanged: (v) => setState(() => _isProposalVerified = v ?? true),
                              ),
                              CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Proposal formatting and presentation compliance verified (13 items)', style: TextStyle(fontSize: 12)),
                                value: _isOriginalityVerified,
                                onChanged: (v) => setState(() => _isOriginalityVerified = v ?? true),
                              ),
                              CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('I certify that the candidate is ready for formal Proposal Defence',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                value: _isReadinessCertified,
                                onChanged: (v) => setState(() => _isReadinessCertified = v ?? true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Modal Footer
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: OrbitColors.border)),
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: _returnForRevision,
                    icon: const Icon(Icons.replay_rounded, size: 16, color: OrbitColors.warning),
                    label: const Text('Return for Revision', style: TextStyle(color: OrbitColors.warning)),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: OrbitSpacing.md),
                      ElevatedButton.icon(
                        onPressed: (_isWordCountValid && !_hasIdentityMismatch) ? _endorse : null,
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                        label: const Text('Endorse for Proposal Defence'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.blueHorizon,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFE2E8F0),
                          disabledForegroundColor: const Color(0xFF94A3B8),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        ),
                      ),
                    ],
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
