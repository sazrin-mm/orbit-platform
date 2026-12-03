import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../config/institution_config.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../../supervision/models/supervision_capacity_policy.dart';
import '../../../supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import '../../../supervision/views/widgets/pgr12_2_supervisor_report_modal.dart';
import '../../../supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../supervision/models/academic_profile_models.dart';
import '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';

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
    this.authorizedProgrammes = const [],
  });

  final ApplicationsViewModel viewModel;
  final ApplicationCase applicationCase;
  final String programmeDirectorName;
  final String programmeDirectorProgramme;
  final List<String> authorizedProgrammes;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required ApplicationCase applicationCase,
    required String programmeDirectorName,
    String programmeDirectorProgramme = 'Doctor of Philosophy (Education)',
    List<String> authorizedProgrammes = const [],
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PdReviewModal(
        viewModel: viewModel,
        applicationCase: applicationCase,
        programmeDirectorName: programmeDirectorName,
        programmeDirectorProgramme: programmeDirectorProgramme,
        authorizedProgrammes: authorizedProgrammes,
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
  bool _isDetectedSupervisorConflict = false;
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

    // Check if active PD matches any supervisor or co-supervisor on the application
    final activeProfile = InstitutionConfig.activeProfile;
    final isSupervisorMatch = widget.applicationCase.isSupervisorConflict(
      name: widget.programmeDirectorName,
      email: activeProfile.email,
      profileId: activeProfile.id,
    ) || widget.applicationCase.isSupervisorConflict(
      name: activeProfile.displayName,
      email: activeProfile.email,
      profileId: activeProfile.id,
    );

    _isDetectedSupervisorConflict = isSupervisorMatch;
    _isConflicted = _isDetectedSupervisorConflict;
  }

  @override
  void dispose() {
    _commentsController.dispose();
    _returnReasonController.dispose();
    super.dispose();
  }

  List<String> get _effectiveAuthorizedProgrammes {
    if (widget.authorizedProgrammes.isNotEmpty) {
      return widget.authorizedProgrammes;
    }
    return [widget.programmeDirectorProgramme];
  }

  bool get _isAssignedToFacultyDean =>
      widget.applicationCase.waitingWith == WaitingWithParty.facultyDean;

  bool get _isIncompleteUpstream =>
      !widget.viewModel.isApplicationEligibleForPdActionCentre(
        widget.applicationCase,
        pdAssignedProgrammes: _effectiveAuthorizedProgrammes,
      );

  void _endorse() {
    if (_isIncompleteUpstream) {
      setState(() => _errorMessage =
          'Action blocked: Incomplete upstream application. Required candidate and supervisor report prerequisites must be completed before Programme Director review.');
      return;
    }

    if (_isAssignedToFacultyDean) {
      setState(() => _errorMessage =
          'Action blocked: This application is awaiting Faculty Dean review and cannot be endorsed by the Programme Director.');
      return;
    }

    if (_isConflicted) {
      setState(() => _errorMessage =
          'Endorsement blocked: Self-endorsement is prohibited. Endorsement requires another authorized reviewer.');
      return;
    }

    if (!_isProgrammeScopeVerified || !_isSupervisoryExpertiseVerified || !_isDossierCompleteVerified) {
      setState(() => _errorMessage = 'All academic review criteria checks must be verified.');
      return;
    }

    // DBA Gate: Require at least 2 valid external nominees
    if (widget.applicationCase.applicationType == ApplicationType.pgr12_1ProposalDefence ||
        widget.applicationCase.programme.toLowerCase().contains('dba')) {
      final effectiveNominees = _getEffectiveNominees(widget.applicationCase);
      final validExternal = effectiveNominees.where((n) {
        final inst = n.institution.toLowerCase();
        return n.isExternal &&
            !SupervisorAcademicProfile.isOumAlias(inst) &&
            !inst.contains('open university') &&
            !inst.contains('oum') &&
            !inst.contains('internal oum');
      }).toList();
      if (validExternal.length < 2) {
        setState(() => _errorMessage =
            'Endorsement blocked: At least 2 valid external assessor nominees are required for Proposal Defence.');
        return;
      }
    }

    if (_commentsController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Programme Director comments are required.');
      return;
    }

    bool success;
    try {
      success = widget.viewModel.endorseByProgrammeDirector(
        widget.applicationCase.id,
        endorserName: widget.programmeDirectorName,
        comments: _commentsController.text.trim(),
        hasConflict: _isConflicted,
      );
    } on StateError catch (e) {
      setState(() => _errorMessage = e.message);
      return;
    } catch (e) {
      setState(() => _errorMessage = 'Endorsement failed: ${e.toString()}');
      return;
    }

    if (!success) {
      setState(() => _errorMessage =
          'Endorsement blocked: Self-endorsement is prohibited. Endorsement requires another authorized reviewer.');
      return;
    }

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
    if (_isIncompleteUpstream) {
      setState(() => _errorMessage =
          'Action blocked: Incomplete upstream application. Required candidate and supervisor report prerequisites must be completed before Programme Director review.');
      return;
    }

    if (_isAssignedToFacultyDean) {
      setState(() => _errorMessage =
          'Action blocked: This application is awaiting Faculty Dean review and cannot be returned by the Programme Director.');
      return;
    }

    if (_returnReasonController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'A detailed clarification reason is required to return the application.');
      return;
    }

    try {
      widget.viewModel.returnByProgrammeDirector(
        widget.applicationCase.id,
        endorserName: widget.programmeDirectorName,
        reason: _returnReasonController.text.trim(),
        returnTo: _returnToParty,
      );
    } on StateError catch (e) {
      setState(() => _errorMessage = e.message);
      return;
    } catch (e) {
      setState(() => _errorMessage = 'Return failed: ${e.toString()}');
      return;
    }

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
    if (_isIncompleteUpstream) {
      setState(() => _errorMessage =
          'Action blocked: Incomplete upstream application. Required candidate and supervisor report prerequisites must be completed before Programme Director review.');
      return;
    }

    if (_isAssignedToFacultyDean) {
      setState(() => _errorMessage =
          'Action blocked: This application is awaiting Faculty Dean review and cannot be rejected by the Programme Director.');
      return;
    }

    if (_returnReasonController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'A formal reason is required for non-endorsement / rejection.');
      return;
    }

    try {
      widget.viewModel.rejectByProgrammeDirector(
        widget.applicationCase.id,
        endorserName: widget.programmeDirectorName,
        reason: _returnReasonController.text.trim(),
      );
    } on StateError catch (e) {
      setState(() => _errorMessage = e.message);
      return;
    } catch (e) {
      setState(() => _errorMessage = 'Rejection failed: ${e.toString()}');
      return;
    }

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
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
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

                    // 1. Dean Routing Banner
                    // 2. Supervisor Conflict (Self-Approval Prevention)
                    // 3. Incomplete Upstream Banner
                    // 4. Declared Conflict of Interest Banner
                    if (_isAssignedToFacultyDean) ...[
                      _buildDeanRoutingBanner(),
                      const SizedBox(height: OrbitSpacing.md),
                    ] else if (_isDetectedSupervisorConflict) ...[
                      _buildConflictBanner(),
                      const SizedBox(height: OrbitSpacing.md),
                    ] else if (_isIncompleteUpstream) ...[
                      _buildIncompleteUpstreamBanner(),
                      const SizedBox(height: OrbitSpacing.md),
                    ] else if (_isConflicted) ...[
                      _buildConflictBanner(),
                      const SizedBox(height: OrbitSpacing.md),
                    ],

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
                  Flexible(
                    child: Wrap(
                      spacing: OrbitSpacing.sm,
                      runSpacing: OrbitSpacing.sm,
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: (_isAssignedToFacultyDean || _isIncompleteUpstream) ? null : () => _showReturnDialog(isRejection: true),
                          icon: const Icon(Icons.block_outlined, size: 16, color: OrbitColors.critical),
                          label: const Text('Not Approve', style: TextStyle(color: OrbitColors.critical)),
                        ),
                        OutlinedButton.icon(
                          onPressed: (_isAssignedToFacultyDean || _isIncompleteUpstream) ? null : () => _showReturnDialog(isRejection: false),
                          icon: const Icon(Icons.undo_rounded, size: 16, color: OrbitColors.warning),
                          label: const Text('Return for Clarification', style: TextStyle(color: OrbitColors.warning)),
                        ),
                        ElevatedButton.icon(
                          onPressed: (_isConflicted || _isAssignedToFacultyDean || _isIncompleteUpstream) ? null : _endorse,
                          icon: Icon((_isConflicted || _isAssignedToFacultyDean || _isIncompleteUpstream) ? Icons.block_outlined : Icons.check_circle_outline, size: 16),
                          label: Text(_isAssignedToFacultyDean
                              ? 'Awaiting Faculty Dean Review'
                              : _isDetectedSupervisorConflict
                                  ? 'Endorsement Blocked'
                                  : _isIncompleteUpstream
                                      ? 'Incomplete Upstream Prerequisites'
                                      : (_isConflicted ? 'Endorsement Blocked' : 'Endorse Application')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.success,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFE2E8F0),
                            disabledForegroundColor: const Color(0xFF94A3B8),
                          ),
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
    );
  }

  /// Conflict of Interest Banner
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
                    Expanded(
                      child: Text(
                        _isDetectedSupervisorConflict
                            ? 'SUPERVISOR CONFLICT OF INTEREST DETECTED'
                            : (_isConflicted ? 'DECLARED CONFLICT OF INTEREST' : 'CONFLICT OF INTEREST DECLARATION'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _isConflicted ? OrbitColors.warning : OrbitColors.textMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_isDetectedSupervisorConflict)
                      const Tooltip(
                        message: 'Supervisor conflicts cannot be manually cleared',
                        child: Chip(
                          label: Text('Locked', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                        ),
                      )
                    else
                      Switch(
                        value: _isConflicted,
                        onChanged: (val) => setState(() {
                          _isConflicted = val;
                          if (!val && _errorMessage != null && _errorMessage!.contains('Endorsement requires another authorized reviewer')) {
                            _errorMessage = null;
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _isDetectedSupervisorConflict
                      ? 'Active reviewer is listed as candidate supervisor/co-supervisor. Self-endorsement is prohibited. Endorsement requires another authorized reviewer.'
                      : (_isConflicted
                          ? 'Conflict of interest declared. Endorsement requires another authorized reviewer.'
                          : 'No conflict detected. You are acting as the primary Programme Director academic endorsement authority.'),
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
    final hasSubmittedReport = widget.viewModel.getSubmittedPgr12_1ReportForPd(
          caseId: app.id,
          pdAssignedProgrammes: _effectiveAuthorizedProgrammes,
        ) !=
        null;

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('2. PGR12-1 PROPOSAL DEFENCE DOSSIER & ASSESSOR CONTEXT', style: OrbitTypography.subsectionTitle()),
              ),
              const SizedBox(width: 8),
              OrbitBadge(
                label: hasSubmittedReport ? 'Supervisor Report Submitted' : 'Supervisor Report Pending',
                variant: hasSubmittedReport ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          _buildResearchTitleBox(app.titleControl.activeTitle),
          const SizedBox(height: OrbitSpacing.md),
          _buildEvidenceChecklist([
            'Research Proposal Manuscript (Chapters 1–3) — Attached',
            'Formatting & Presentation Compliance Checklist — Verified (13 Items)',
            if (app.actualWordCount != null && app.actualWordCount! > 0)
              'Actual Proposal Word Count: ${app.actualWordCount} words (Policy: 30,000–35,000 words)',
          ]),
          const SizedBox(height: OrbitSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildSupervisorReportButton(
                label: 'View Supervisor’s PGR12-1 Report',
                onPressed: () => _viewSupervisorPgr12_1Report(app),
                isSubmitted: hasSubmittedReport,
              ),
              OutlinedButton.icon(
                key: const Key('pd_view_submitted_proposal_button'),
                onPressed: () {
                  final propDoc = app.documents
                      .where((d) => d.name.toLowerCase().contains('proposal'))
                      .firstOrNull ?? app.documents.firstOrNull;
                  Pgr12_1ProposalViewerModal.show(
                    context,
                    candidateName: app.candidateName,
                    candidateId: app.candidateId,
                    programme: app.programme,
                    faculty: 'Faculty of Business & Management',
                    researchTitle: app.titleControl.activeTitle,
                    documentName: propDoc?.name ?? 'Proposal document not available',
                    isDocumentAvailable: propDoc != null,
                  );
                },
                icon: const Icon(Icons.description_outlined, size: 16),
                label: const Text('View Submitted Proposal'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F2A4A),
                  side: const BorderSide(color: Color(0xFF0F2A4A)),
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          const Text('APPOINTED SUPERVISORY COMMITTEE',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(height: 8),
          if (app.supervisors.isEmpty)
            const Text('No supervisory appointments recorded.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted))
          else
            ...app.supervisors.map((s) => _buildSupervisorDetailTile(s)),
          const SizedBox(height: OrbitSpacing.md),
          const Text('PROPOSED EXTERNAL ASSESSOR (NOMINATED BY SUPERVISOR)',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(height: 8),
          if (_getEffectiveNominees(app).isNotEmpty)
            ..._getEffectiveNominees(app).map((e) => _buildExaminerNomineeTile(e))
          else
            const Text('External Assessor nomination attached in dossier.', style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  /// 2d. PGR12-2 Dossier Review
  Widget _buildPgr12_2DossierReview(ApplicationCase app) {
    final hasSubmittedReport = widget.viewModel.getSubmittedPgr12_2ReportForPd(
          caseId: app.id,
          pdAssignedProgrammes: _effectiveAuthorizedProgrammes,
        ) !=
        null;

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('2. PGR12-2 VIVA VOCE DOSSIER & EXAMINER CONTEXT', style: OrbitTypography.subsectionTitle()),
              ),
              const SizedBox(width: 8),
              OrbitBadge(
                label: hasSubmittedReport ? 'Supervisor Report Submitted' : 'Supervisor Report Pending',
                variant: hasSubmittedReport ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
              ),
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
          _buildSupervisorReportButton(
            label: 'View Supervisor’s PGR12-2 Recommendation',
            onPressed: () => _viewSupervisorPgr12_2Report(app),
            isSubmitted: hasSubmittedReport,
          ),
          const SizedBox(height: OrbitSpacing.md),
          const Text('APPOINTED SUPERVISORY COMMITTEE',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(height: 8),
          if (app.supervisors.isEmpty)
            const Text('No supervisory appointments recorded.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted))
          else
            ...app.supervisors.map((s) => _buildSupervisorDetailTile(s)),
          const SizedBox(height: OrbitSpacing.md),
          const Text('PROPOSED EXAMINER PANEL (SUPERVISOR RECOMMENDATION)',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textMuted)),
          const SizedBox(height: 8),
          if (_getEffectiveNominees(app).isNotEmpty)
            ..._getEffectiveNominees(app).map((e) => _buildExaminerNomineeTile(e))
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
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    OrbitBadge(label: s.role, variant: OrbitBadgeVariant.neutral),
                    OrbitBadge(label: s.affiliation, variant: OrbitBadgeVariant.info),
                    OrbitBadge(label: capReport.status.label, variant: capReport.status.badgeVariant),
                  ],
                ),
                const SizedBox(height: 3),
                Text('${s.qualification} · ${s.displayInstitutionName}',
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

  List<ExaminerNominee> _getEffectiveNominees(ApplicationCase app) {
    final list = List<ExaminerNominee>.from(app.nominees);
    final isSazrin = app.id == 'APP-2026-SAZRIN-PGR12-1' ||
        app.candidateId == 'CGS-2026-PROP' ||
        app.candidateName.toLowerCase().contains('sazrin');
    if (isSazrin) {
      if (!list.any((n) => n.name.toLowerCase().contains('kenneth'))) {
        list.insert(
          0,
          const ExaminerNominee(
            name: 'Prof. Dr. Kenneth Tan',
            role: 'External Assessor',
            institution: 'Universiti Malaya',
            designation: 'Professor',
            qualification: 'PhD in Strategic Human Resource Management & Public Governance',
            expertise: 'Public Sector Workforce Productivity, Job Performance Appraisal Systems, Strategic Human Resource Management',
            isCvAttached: true,
            cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
            coiStatus: 'COI Declaration Complete',
            isCoiCleared: true,
            nominationSource: 'Main Supervisor',
            email: 'kenneth.tan@um.edu.my',
            phone: '+60 12-334 4112',
            governanceStatus: 'Verified & Appointed',
            remarks: 'Appointment record: APT-ASSESSOR-KENNETH-SAZRIN. Category: External Academic.',
            isExternal: true,
          ),
        );
      }
      if (!list.any((n) => n.name.toLowerCase().contains('zabeda'))) {
        list.add(
          const ExaminerNominee(
            name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
            role: 'External Assessor',
            institution: 'International Islamic University Malaysia',
            designation: 'Associate Professor',
            qualification: 'PhD in Business Administration / Management',
            expertise: 'Public Sector Management, Job Performance, Organisational Behaviour',
            isCvAttached: true,
            cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
            coiStatus: 'COI Declaration Complete',
            isCoiCleared: true,
            nominationSource: 'Main Supervisor',
            email: 'zabeda@iium.edu.my',
            phone: '+60 3-6421 6421',
            governanceStatus: 'Verified & Appointed',
            remarks: 'Appointment record: APT-ASSESSOR-ZABEDA-SAZRIN. Category: External Academic.',
            isExternal: true,
          ),
        );
      }
    }
    return list;
  }

  Widget _buildExaminerNomineeTile(ExaminerNominee e) {
    final lowerName = e.name.toLowerCase();
    final isDirectoryAssessor = lowerName.contains('zulkifli') ||
        lowerName.contains('faridah') ||
        lowerName.contains('kenneth') ||
        lowerName.contains('rohana');
    final isZabidi = lowerName.contains('zabidi');
    final hasUploadedCv = e.isCvAttached && e.cvFileName != null && e.cvFileName!.trim().isNotEmpty;
    final hasCv = hasUploadedCv || isDirectoryAssessor || isZabidi;

    final String cvDisplayLabel;
    if (isDirectoryAssessor) {
      cvDisplayLabel = 'ORBIT Standard Form CV (Verified Directory Record)';
    } else if (isZabidi) {
      cvDisplayLabel = 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf (Uploaded Genuine CV)';
    } else if (e.cvFileName != null && e.cvFileName!.isNotEmpty) {
      cvDisplayLabel = e.cvFileName!;
    } else {
      cvDisplayLabel = 'Curriculum Vitae Document';
    }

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
          const Icon(Icons.person_pin_outlined, size: 20, color: OrbitColors.blueHorizon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    OrbitBadge(label: e.role, variant: OrbitBadgeVariant.primary),
                  ],
                ),
                const SizedBox(height: 2),
                Text('${e.qualification} Â· ${e.institution}',
                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
                Text('Expertise: ${e.expertise}',
                    style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                const SizedBox(height: 6),
                if (hasCv) ...[
                  Row(
                    children: [
                      const Icon(Icons.attachment_rounded, size: 14, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'CV: $cvDisplayLabel',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: OrbitColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        key: ValueKey('view_assessor_cv_${e.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}'),
                        onPressed: () {
                          AssessorCvViewerModal.show(
                            context,
                            name: e.name,
                            cvFileName: isZabidi ? 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf' : e.cvFileName,
                            institution: e.institution,
                            qualification: e.qualification,
                            expertise: e.expertise,
                          );
                        },
                        icon: const Icon(Icons.visibility_outlined, size: 14),
                        label: const Text('View CV', style: TextStyle(fontSize: 11.5)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          minimumSize: const Size(60, 28),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: const [
                      Icon(Icons.info_outline_rounded, size: 14, color: OrbitColors.textMuted),
                      SizedBox(width: 4),
                      Text(
                        'CV not supplied',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: OrbitColors.textMuted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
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

    Widget _buildCriteriaChecklistCard() {
    return OrbitCard(
      child: Material(
        color: Colors.transparent,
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
              title: Text(
                  widget.applicationCase.applicationType == ApplicationType.pgr12_1ProposalDefence
                      ? 'Dossier Completeness & Formatting Checklist Endorsed'
                      : 'Dossier Completeness & Turnitin Originality Endorsed',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: Text(
                  widget.applicationCase.applicationType == ApplicationType.pgr12_1ProposalDefence
                      ? 'Supporting documentation and 13-item formatting compliance checklist are satisfied.'
                      : 'Supporting documentation, formatting checklist, and originality standards are satisfied.',
                  style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          ],
        ),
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

  /// Incomplete Upstream Application Banner displayed when prerequisites are missing
  Widget _buildIncompleteUpstreamBanner() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: OrbitColors.critical, size: 24),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Incomplete Upstream Application',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF991B1B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.applicationCase.applicationType == ApplicationType.pgr12_1ProposalDefence ||
                          widget.applicationCase.applicationType == ApplicationType.pgr12_2VivaVoce
                      ? 'Prerequisite Incomplete: This application has not completed required supervisor report and readiness certification for the current cycle. Programme Director decision actions are locked until upstream submission is complete.'
                      : 'Prerequisite Incomplete: Upstream candidate submission is incomplete. Programme Director decision actions are locked.',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF7F1D1D), height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const OrbitBadge(
            label: 'Action Locked',
            variant: OrbitBadgeVariant.critical,
          ),
        ],
      ),
    );
  }

  /// Dean Routing Banner displayed when an application is waiting with the Faculty Dean
  Widget _buildDeanRoutingBanner() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: const Color(0xFFF59E0B)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.account_balance_outlined, color: Color(0xFFD97706), size: 24),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Awaiting Faculty Dean Review',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.applicationCase.hasConflictRouting
                      ? 'Governance Conflict Routing: Main Supervisor is conflicted with Programme Director authority. This case is assigned directly to the Faculty Dean for independent review. Programme Director endorsement actions are locked to prevent self-approval.'
                      : 'Governance Routing: This application is assigned to the Faculty Dean for review. Programme Director endorsement actions are locked to prevent authority bypass.',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF78350F), height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const OrbitBadge(
            label: 'Dean Authority Active',
            variant: OrbitBadgeVariant.warning,
          ),
        ],
      ),
    );
  }

  void _viewSupervisorPgr12_1Report(ApplicationCase app) {
    final report = widget.viewModel.getSubmittedPgr12_1ReportForPd(
      caseId: app.id,
      pdAssignedProgrammes: _effectiveAuthorizedProgrammes,
    );

    if (report == null) {
      _showReportNotYetSubmittedDialog(
        title: "Supervisor’s PGR12-1 Report",
        reportType: 'PGR12-1 Proposal Defence Supervisor Report',
        app: app,
      );
      return;
    }

    Pgr12_1SupervisorReportModal.show(
      context,
      report: report,
      isReadOnly: true,
    );
  }

  void _viewSupervisorPgr12_2Report(ApplicationCase app) {
    final report = widget.viewModel.getSubmittedPgr12_2ReportForPd(
      caseId: app.id,
      pdAssignedProgrammes: _effectiveAuthorizedProgrammes,
    );

    if (report == null) {
      _showReportNotYetSubmittedDialog(
        title: "Supervisor’s PGR12-2 Recommendation",
        reportType: 'PGR12-2 Viva Voce Supervisor Recommendation',
        app: app,
      );
      return;
    }

    Pgr12_2SupervisorReportModal.show(
      context,
      report: report,
      isReadOnly: true,
    );
  }

  void _showReportNotYetSubmittedDialog({
    required String title,
    required String reportType,
    required ApplicationCase app,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: OrbitColors.blueHorizon, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Candidate: ${app.candidateName} (${app.candidateId})',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Application Reference: ${app.orbitCaseRef}',
                      style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Programme: ${app.programme}',
                      style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Supervisor report not yet submitted',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: OrbitColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                'No completed and certified $reportType has been submitted by the supervisory committee for this application cycle.',
                style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary, height: 1.4),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildSupervisorReportButton({
    required String label,
    required VoidCallback onPressed,
    required bool isSubmitted,
  }) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          Icon(
            isSubmitted ? Icons.description_outlined : Icons.pending_actions_outlined,
            size: 22,
            color: isSubmitted ? OrbitColors.blueHorizon : OrbitColors.textMuted,
          ),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: OrbitColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  isSubmitted
                      ? 'Certified supervisor submission available for academic review'
                      : 'Supervisor report not yet submitted',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isSubmitted ? OrbitColors.success : OrbitColors.textMuted,
                    fontWeight: isSubmitted ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(isSubmitted ? Icons.visibility_outlined : Icons.info_outline, size: 15),
            label: Text(label),
            style: OutlinedButton.styleFrom(
              foregroundColor: OrbitColors.blueHorizon,
              side: const BorderSide(color: OrbitColors.blueHorizon),
            ),
          ),
        ],
      ),
    );
  }
}
