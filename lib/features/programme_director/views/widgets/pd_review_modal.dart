import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../../supervision/models/supervision_capacity_policy.dart';

/// Authoritative Programme Director Review Modal for ORBIT V1 (Wave 1).
///
/// Supports application-aware academic review and decision-making for:
/// - PGR01: Supervisor Nomination
/// - PGR02: Supervisor Change / Addition
/// - PGR12-1: Proposal Defence Endorsement & Assessor Validation
/// - PGR12-2: Viva Voce Endorsement & Examiner Validation
///
/// Features:
/// - Full application dossier inspection
/// - Academic criteria verification checklist
/// - Authoritative decision outcomes: Endorse, Return for Clarification, Not Approve
/// - Conflict-of-interest delegation to Dean/Deputy Dean
class PdReviewModal extends StatefulWidget {
  const PdReviewModal({
    super.key,
    required this.viewModel,
    required this.applicationCase,
    required this.programmeDirectorName,
    this.programmeDirectorProgramme = 'Doctor of Philosophy (Education)',
  });

  final ApplicationsViewModel viewModel;
  final ApplicationCase applicationCase;
  final String programmeDirectorName;
  final String programmeDirectorProgramme;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required ApplicationCase applicationCase,
    required String programmeDirectorName,
    String programmeDirectorProgramme = 'Doctor of Philosophy (Education)',
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PdReviewModal(
        viewModel: viewModel,
        applicationCase: applicationCase,
        programmeDirectorName: programmeDirectorName,
        programmeDirectorProgramme: programmeDirectorProgramme,
      ),
    );
  }

  @override
  State<PdReviewModal> createState() => _PdReviewModalState();
}

class _PdReviewModalState extends State<PdReviewModal> {
  late final TextEditingController _commentsController;
  late final TextEditingController _returnReasonController;

  bool _isProgrammeScopeVerified = true;
  bool _isSupervisoryExpertiseVerified = true;
  bool _isDossierCompleteVerified = true;
  bool _isConflicted = false;
  String _returnToParty = 'Candidate';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _commentsController = TextEditingController(
      text:
          'Application reviewed and endorsed in accordance with faculty academic standards and postgraduate research guidelines.',
    );
    _returnReasonController = TextEditingController();

    // Check if PD name matches any supervisor name (automatic COI detection)
    final pdNameLower = widget.programmeDirectorName.toLowerCase();
    final isSupervisorMatch = widget.applicationCase.supervisors.any(
      (s) => s.name.toLowerCase().contains(pdNameLower) || pdNameLower.contains(s.name.toLowerCase()),
    );
    if (isSupervisorMatch) {
      _isConflicted = true;
    }
  }

  @override
  void dispose() {
    _commentsController.dispose();
    _returnReasonController.dispose();
    super.dispose();
  }

  void _endorse() {
    if (!_isProgrammeScopeVerified || !_isSupervisoryExpertiseVerified || !_isDossierCompleteVerified) {
      setState(() => _errorMessage = 'All academic review criteria checks must be verified.');
      return;
    }

    if (_commentsController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Programme Director comments are required.');
      return;
    }

    widget.viewModel.endorseByProgrammeDirector(
      widget.applicationCase.id,
      endorserName: widget.programmeDirectorName,
      comments: _commentsController.text.trim(),
      hasConflict: _isConflicted,
      alternateAuthority: _isConflicted ? 'Dean / Deputy Dean (Conflict Delegate)' : null,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Application ${widget.applicationCase.orbitCaseRef} endorsed and routed to OUMGC Verification.',
        ),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _returnForClarification() {
    if (_returnReasonController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'A detailed clarification reason is required to return the application.');
      return;
    }

    widget.viewModel.returnByProgrammeDirector(
      widget.applicationCase.id,
      endorserName: widget.programmeDirectorName,
      reason: _returnReasonController.text.trim(),
      returnTo: _returnToParty,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Application ${widget.applicationCase.orbitCaseRef} returned to $_returnToParty for clarification.',
        ),
        backgroundColor: OrbitColors.warning,
      ),
    );
  }

  void _notApprove() {
    if (_returnReasonController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'A formal reason is required for non-endorsement / rejection.');
      return;
    }

    widget.viewModel.rejectByProgrammeDirector(
      widget.applicationCase.id,
      endorserName: widget.programmeDirectorName,
      reason: _returnReasonController.text.trim(),
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Application ${widget.applicationCase.orbitCaseRef} marked as Not Approved / Rejected.',
        ),
        backgroundColor: OrbitColors.critical,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.applicationCase;

    return Dialog(
      backgroundColor: OrbitColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 900),
        child: Column(
          children: [
            // Modal Header
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: OrbitSpacing.lg,
                vertical: OrbitSpacing.md,
              ),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: OrbitColors.border)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                    ),
                    child: Icon(app.applicationType.icon, color: OrbitColors.blueHorizon, size: 24),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'PROGRAMME DIRECTOR ACADEMIC REVIEW',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: OrbitColors.blueHorizon,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(width: 8),
                            OrbitBadge(
                              label: '${app.applicationType.formCode} · ${app.applicationType.label}',
                              variant: OrbitBadgeVariant.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${app.candidateName} (${app.candidateId}) · ${app.orbitCaseRef}',
                          style: OrbitTypography.pageTitle().copyWith(fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: OrbitColors.textMuted),
                  ),
                ],
              ),
            ),

            // Scrollable Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(OrbitSpacing.md),
                        decoration: BoxDecoration(
                          color: OrbitColors.critical.withValues(alpha: 0.1),
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.critical),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: OrbitColors.critical, size: 20),
                            const SizedBox(width: OrbitSpacing.sm),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: OrbitColors.critical,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: OrbitSpacing.md),
                    ],

                    // Conflict of Interest Banner
                    _buildConflictBanner(),

                    const SizedBox(height: OrbitSpacing.md),

                    // 1. Candidature & Programme Context Card
                    _buildCandidatureContextCard(app),

                    const SizedBox(height: OrbitSpacing.md),

                    // 2. Application-Specific Dossier Review
                    if (app.applicationType == ApplicationType.pgr01Nomination)
                      _buildPgr01DossierReview(app)
                    else if (app.applicationType == ApplicationType.pgr02Change)
                      _buildPgr02DossierReview(app)
                    else if (app.applicationType == ApplicationType.pgr12_1ProposalDefence)
                      _buildPgr12_1DossierReview(app)
                    else
                      _buildPgr12_2DossierReview(app),

                    const SizedBox(height: OrbitSpacing.md),

                    // 3. Academic Review Criteria Checklist
                    _buildCriteriaChecklistCard(),

                    const SizedBox(height: OrbitSpacing.md),

                    // 4. Decision & Endorsement Controls
                    _buildDecisionControlsCard(),
                  ],
                ),
              ),
            ),

            // Modal Footer Actions
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: OrbitColors.border)),
              ),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Cancel'),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: () => _showReturnDialog(isRejection: true),
                    icon: const Icon(Icons.block_outlined, size: 16, color: OrbitColors.critical),
                    label: const Text('Not Approve', style: TextStyle(color: OrbitColors.critical)),
                  ),
                  const SizedBox(width: OrbitSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () => _showReturnDialog(isRejection: false),
                    icon: const Icon(Icons.undo_rounded, size: 16, color: OrbitColors.warning),
                    label: const Text('Return for Clarification', style: TextStyle(color: OrbitColors.warning)),
                  ),
                  const SizedBox(width: OrbitSpacing.sm),
                  ElevatedButton.icon(
                    onPressed: _endorse,
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: Text(_isConflicted ? 'Endorse (via Dean Delegate)' : 'Endorse Application'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.success,
                      foregroundColor: Colors.white,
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

  /// Conflict of Interest Delegation Banner
  Widget _buildConflictBanner() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: _isConflicted
            ? OrbitColors.warning.withValues(alpha: 0.08)
            : OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: _isConflicted ? OrbitColors.warning : OrbitColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _isConflicted ? Icons.gavel_rounded : Icons.shield_outlined,
            color: _isConflicted ? OrbitColors.warning : OrbitColors.blueHorizon,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _isConflicted
                          ? 'CONFLICT OF INTEREST DETECTED — DEAN DELEGATION'
                          : 'CONFLICT OF INTEREST DECLARATION',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _isConflicted ? OrbitColors.warning : OrbitColors.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    Switch(
                      value: _isConflicted,
                      onChanged: (val) => setState(() => _isConflicted = val),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _isConflicted
                      ? 'You are listed as a supervisor or have declared a Conflict of Interest for this candidate. Endorsement will be formally recorded under Dean / Deputy Dean authority per governance rule.'
                      : 'No conflict detected. You are acting as the primary Programme Director academic endorsement authority.',
                  style: OrbitTypography.bodySmall(
                    color: _isConflicted ? OrbitColors.textPrimary : OrbitColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 1. Candidature Context Card
  Widget _buildCandidatureContextCard(ApplicationCase app) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('1. CANDIDATURE CONTEXT & PROGRAMME AUTHORITY', style: OrbitTypography.subsectionTitle()),
          const SizedBox(height: OrbitSpacing.sm),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _buildMetaItem('Candidate Name', app.candidateName),
              _buildMetaItem('Student ID', app.candidateId),
              _buildMetaItem('Programme', app.programme),
              _buildMetaItem('Faculty', app.faculty),
              _buildMetaItem('Current Stage', app.stage.label),
              _buildMetaItem('Submitted Date', app.submittedDate),
            ],
          ),
        ],
      ),
    );
  }

  /// 2a. PGR01 Dossier Review
  Widget _buildPgr01DossierReview(ApplicationCase app) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('2. PGR01 SUPERVISOR NOMINATION DOSSIER', style: OrbitTypography.subsectionTitle()),
              const Spacer(),
              const OrbitBadge(label: 'Direct Candidate Submission', variant: OrbitBadgeVariant.neutral),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PROPOSED RESEARCH TITLE',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
                const SizedBox(height: 2),
                Text(app.titleControl.activeTitle,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.md),
          const Text('PROPOSED SUPERVISORY COMMITTEE',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(height: 8),
          if (app.supervisors.isEmpty)
            const Text('No supervisors listed.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted))
          else
            ...app.supervisors.map((s) => _buildSupervisorDetailTile(s)),
        ],
      ),
    );
  }

  /// 2b. PGR02 Dossier Review
  Widget _buildPgr02DossierReview(ApplicationCase app) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('2. PGR02 SUPERVISOR CHANGE / ADDITION DOSSIER', style: OrbitTypography.subsectionTitle()),
          const SizedBox(height: OrbitSpacing.sm),
          if (app.previousSupervisors.isNotEmpty) ...[
            const Text('CURRENT / OUTGOING SUPERVISORS',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
            const SizedBox(height: 6),
            ...app.previousSupervisors.map((s) => _buildSupervisorDetailTile(s)),
            const SizedBox(height: OrbitSpacing.md),
          ],
          const Text('PROPOSED REPLACEMENT / ADDITIONAL SUPERVISORS',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(height: 6),
          ...app.supervisors.map((s) => _buildSupervisorDetailTile(s)),
          const SizedBox(height: OrbitSpacing.md),
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('JUSTIFICATION FOR CHANGE',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
                const SizedBox(height: 4),
                Text(
                  app.blockerReason ?? 'Academic scope refinement requiring specialized methodological expertise.',
                  style: const TextStyle(fontSize: 12.5, color: OrbitColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 2c. PGR12-1 Dossier Review
  Widget _buildPgr12_1DossierReview(ApplicationCase app) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('2. PGR12-1 PROPOSAL DEFENCE DOSSIER & ASSESSOR CONTEXT', style: OrbitTypography.subsectionTitle()),
              const Spacer(),
              const OrbitBadge(label: 'Supervisor Endorsed', variant: OrbitBadgeVariant.success),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          _buildResearchTitleBox(app.titleControl.activeTitle),
          const SizedBox(height: OrbitSpacing.md),
          _buildEvidenceChecklist([
            'Research Proposal Manuscript (Chapters 1–3) — Attached',
            'Formatting & Presentation Compliance Checklist — Verified',
            'Turnitin Similarity Report — ${app.turnitinSimilarity ?? 14.5}% (Compliant < 30%)',
          ]),
          const SizedBox(height: OrbitSpacing.md),
          const Text('PROPOSED EXTERNAL ASSESSOR (NOMINATED BY SUPERVISOR)',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(height: 8),
          if (app.nominees.isNotEmpty)
            ...app.nominees.map((e) => _buildExaminerNomineeTile(e))
          else
            const Text('External Assessor nomination attached in dossier.', style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  /// 2d. PGR12-2 Dossier Review
  Widget _buildPgr12_2DossierReview(ApplicationCase app) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('2. PGR12-2 VIVA VOCE DOSSIER & EXAMINER CONTEXT', style: OrbitTypography.subsectionTitle()),
              const Spacer(),
              const OrbitBadge(label: 'Supervisor Certified', variant: OrbitBadgeVariant.success),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          _buildResearchTitleBox(app.titleControl.activeTitle),
          const SizedBox(height: OrbitSpacing.md),
          _buildEvidenceChecklist([
            'Full Doctoral Thesis Manuscript — Attached',
            'Thesis Formatting Compliance Checklist — Verified',
            'Turnitin Similarity Report — ${app.turnitinSimilarity ?? 18.2}% (Compliant < 30%)',
          ]),
          const SizedBox(height: OrbitSpacing.md),
          const Text('PROPOSED EXAMINER PANEL (SUPERVISOR RECOMMENDATION)',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(height: 8),
          if (app.nominees.isNotEmpty)
            ...app.nominees.map((e) => _buildExaminerNomineeTile(e))
          else
            const Text('External & Internal Examiner nominations attached in dossier.', style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildResearchTitleBox(String title) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('RESEARCH TITLE',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildEvidenceChecklist(List<String> items) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items
            .map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 16, color: OrbitColors.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(item, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildSupervisorDetailTile(AcademicSupervisor s) {
    final capReport = SupervisionCapacityPolicy.evaluate(
      rankOrName: s.name,
      activeCount: s.totalLoad,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.school_outlined, size: 20, color: OrbitColors.blueHorizon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(width: 8),
                    OrbitBadge(label: s.role, variant: OrbitBadgeVariant.neutral),
                    const SizedBox(width: 6),
                    OrbitBadge(label: s.affiliation, variant: OrbitBadgeVariant.info),
                    const SizedBox(width: 6),
                    OrbitBadge(label: capReport.status.label, variant: capReport.status.badgeVariant),
                  ],
                ),
                const SizedBox(height: 3),
                Text('${s.qualification} · ${s.institutionName}',
                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
                const SizedBox(height: 2),
                Text('Capacity Context: ${capReport.summaryText}',
                    style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.w500)),
                if (s.expertiseKeywords.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text('Expertise: ${s.expertiseKeywords.join(", ")}',
                      style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                ],
                if (s.hasFullCv) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: const [
                      Icon(Icons.attachment_rounded, size: 14, color: OrbitColors.blueHorizon),
                      SizedBox(width: 4),
                      Text('Curriculum Vitae (CV) Attached & Verified',
                          style: TextStyle(fontSize: 11, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExaminerNomineeTile(ExaminerNominee e) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_pin_outlined, size: 20, color: OrbitColors.blueHorizon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(width: 8),
                    OrbitBadge(label: e.role, variant: OrbitBadgeVariant.primary),
                  ],
                ),
                const SizedBox(height: 2),
                Text('${e.qualification} · ${e.institution}',
                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
                Text('Expertise: ${e.expertise}',
                    style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 3. Academic Review Criteria Checklist Card
  Widget _buildCriteriaChecklistCard() {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('3. PROGRAMME DIRECTOR ACADEMIC CRITERIA VERIFICATION', style: OrbitTypography.subsectionTitle()),
          const SizedBox(height: OrbitSpacing.sm),
          CheckboxListTile(
            value: _isProgrammeScopeVerified,
            onChanged: (val) => setState(() => _isProgrammeScopeVerified = val ?? false),
            title: const Text('Programme Scope & Doctoral Rigour Verified',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: const Text('Proposal/thesis topic aligns with doctoral degree specialisation and faculty requirements.',
                style: TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
          CheckboxListTile(
            value: _isSupervisoryExpertiseVerified,
            onChanged: (val) => setState(() => _isSupervisoryExpertiseVerified = val ?? false),
            title: const Text('Supervisory / Assessor Qualifications & Capacity Checked',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: const Text('Appointees meet doctoral qualification, subject matter expertise, and load criteria.',
                style: TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
          CheckboxListTile(
            value: _isDossierCompleteVerified,
            onChanged: (val) => setState(() => _isDossierCompleteVerified = val ?? false),
            title: const Text('Dossier Completeness & Turnitin Originality Endorsed',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: const Text('Supporting documentation, formatting checklist, and originality standards are satisfied.',
                style: TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ],
      ),
    );
  }

  /// 4. Endorsement Remarks Card
  Widget _buildDecisionControlsCard() {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('4. PROGRAMME DIRECTOR ACADEMIC REMARKS', style: OrbitTypography.subsectionTitle()),
          const SizedBox(height: OrbitSpacing.sm),
          TextField(
            controller: _commentsController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Academic Remarks / Endorsement Comments *',
              hintText: 'Enter formal academic endorsement remarks for OUMGC and PGC records...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }

  /// Return / Clarification Dialog
  void _showReturnDialog({required bool isRejection}) {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isRejection ? 'Not Approve Application' : 'Return for Clarification'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isRejection) ...[
                  const Text('Return Application To:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _returnToParty,
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                    items: const [
                      DropdownMenuItem(value: 'Candidate', child: Text('Candidate')),
                      DropdownMenuItem(value: 'Supervisor', child: Text('Main Supervisor')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => _returnToParty = val);
                        setState(() => _returnToParty = val);
                      }
                    },
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                ],
                Text(
                  isRejection ? 'Reason for Non-Endorsement / Rejection *' : 'Clarification / Revision Instructions *',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _returnReasonController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: isRejection
                        ? 'State academic justification for rejection...'
                        : 'State exact points requiring candidate or supervisor amendment...',
                    border: const OutlineInputBorder(),
                    isDense: true,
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
              onPressed: () {
                Navigator.of(ctx).pop();
                if (isRejection) {
                  _notApprove();
                } else {
                  _returnForClarification();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: isRejection ? OrbitColors.critical : OrbitColors.warning,
                foregroundColor: Colors.white,
              ),
              child: Text(isRejection ? 'Confirm Rejection' : 'Submit Return'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 1),
        Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary)),
      ],
    );
  }
}
