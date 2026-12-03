import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/widgets/academic_form_dialog_shell.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/academic_profile_models.dart';
import '../../models/academic_report_forms.dart';
import 'academic_document_viewer.dart';
import 'assessor_cv_viewer_modal.dart';
import '../../../../shared/services/notifications/orbit_notification_service.dart';
import '../../../../canonical/services/assessor_appointment_service.dart';
import '../../../../canonical/services/proposal_payload_repository.dart';
import '../../../../config/institution_config.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../../candidate/models/candidate_models.dart' show ResearchWritingProgress;
import 'supervisor_progress_verification_modal.dart';
import 'pgr12_1_proposal_viewer_modal.dart';
import '../../../../shared/widgets/orbit_in_app_pdf_viewer.dart';
import '../../../../shared/widgets/orbit_ai_word_count_card.dart';

/// Text formatter that automatically converts entered text to uppercase while preserving selection and paste.
class UpperCaseTextFormatter extends TextInputFormatter {
  const UpperCaseTextFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

/// Interactive modal for PGR12-1 — Supervisor Report (Proposal Defence Readiness).
///
/// Implements exact form structure from `PGR12-1 supervisor_proposal.docx.docx`:
/// - PART A: Student's Background Information & Research Title (Read-only)
/// - PART B: Supervisor Report with 6 structured qualitative sections
/// - PART C: Proposed Proposal Defence Assessor Nominees
///   * Sourced via ORBIT Academician Directory or Manual External Entry
///   * Minimum 2 nominees required for professional doctorates (DBA, EdD, DN); optional third nominee
///   * Email and CV are optional at supervisor-nomination stage
///   * Ready for PGC cases are strictly locked and read-only
/// - 3 Official Readiness Certifications
/// - Save Draft & Final Submission with digital signature and audit timestamp
/// - Strictly maintains NO Turnitin requirement.
class Pgr12_1SupervisorReportModal extends StatefulWidget {
  const Pgr12_1SupervisorReportModal({
    super.key,
    required this.report,
    this.onSubmit,
    this.onSaveDraft,
    this.isReadOnly = false,
    this.returnedForActionReason,
    this.isOumgcAdmin = false,
    this.viewModel,
  });

  final Pgr12_1SupervisorReport report;
  final ValueChanged<Pgr12_1SupervisorReport>? onSubmit;
  final ValueChanged<Pgr12_1SupervisorReport>? onSaveDraft;
  final bool isReadOnly;
  final String? returnedForActionReason;
  final bool isOumgcAdmin;
  final ApplicationsViewModel? viewModel;

  static Future<void> show(
    BuildContext context, {
    required Pgr12_1SupervisorReport report,
    ValueChanged<Pgr12_1SupervisorReport>? onSubmit,
    ValueChanged<Pgr12_1SupervisorReport>? onSaveDraft,
    bool isReadOnly = false,
    String? returnedForActionReason,
    bool isOumgcAdmin = false,
    ApplicationsViewModel? viewModel,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Pgr12_1SupervisorReportModal(
        report: report,
        onSubmit: onSubmit,
        onSaveDraft: onSaveDraft,
        isReadOnly: isReadOnly,
        returnedForActionReason: returnedForActionReason,
        isOumgcAdmin: isOumgcAdmin,
        viewModel: viewModel,
      ),
    );
  }

  @override
  State<Pgr12_1SupervisorReportModal> createState() => _Pgr12_1SupervisorReportModalState();
}

class _Pgr12_1SupervisorReportModalState extends State<Pgr12_1SupervisorReportModal> {
  late final TextEditingController _overallCtrl;
  late final TextEditingController _problemCtrl;
  late final TextEditingController _litCtrl;
  late final TextEditingController _methodCtrl;
  late final TextEditingController _presCtrl;
  late final TextEditingController _otherCtrl;
  late Pgr12_1ReadinessCertification _certification;
  late List<ExternalAssessorNominee> _nominees;
  bool _isSubmitted = false;

  bool _isFormattingChecklistVerified = false;
  DateTime? _formattingChecklistVerifiedAt;
  String? _formattingChecklistVerifiedBy;

  final ScrollController _scrollController = ScrollController();
  String? _validationErrorMessage;

  @override
  void initState() {
    super.initState();
    final isReadOnly = widget.isReadOnly || !widget.report.isDraft;
    _overallCtrl = TextEditingController(
      text: (isReadOnly || widget.report.overallAssessment.isNotEmpty)
          ? widget.report.overallAssessment
          : 'Overall, the research done is appropriate for doctoral-level research.',
    );
    _problemCtrl = TextEditingController(
      text: (isReadOnly || widget.report.problemStatementObjectives.isNotEmpty)
          ? widget.report.problemStatementObjectives
          : 'The candidate has provided clear empirical and theoretical evidence related to the research problem.',
    );
    _litCtrl = TextEditingController(
      text: (isReadOnly || widget.report.literatureReview.isNotEmpty)
          ? widget.report.literatureReview
          : 'Theoretical framework is sound with up-to-date scholarly citations and conceptual clarity.',
    );
    _methodCtrl = TextEditingController(
      text: (isReadOnly || widget.report.methodology.isNotEmpty)
          ? widget.report.methodology
          : 'Research design, sampling strategy, instrumentation, and data analysis procedures are clearly justified.',
    );
    _presCtrl = TextEditingController(
      text: (isReadOnly || widget.report.overallPresentation.isNotEmpty)
          ? widget.report.overallPresentation
          : 'Chapters, figures/tables, and APA references are properly organized.',
    );
    _otherCtrl = TextEditingController(
      text: (isReadOnly || widget.report.otherComments.isNotEmpty)
          ? widget.report.otherComments
          : 'Candidate has shown high commitment and responsiveness during supervisory consultations.',
    );
    _certification = widget.report.certification;
    _nominees = widget.report.proposedAssessorNominees
        .map((n) {
          final copy = n.copyWith();
          // Business rule: All academics listed in ORBIT Directory have mandatory CV on file
          if (copy.isOrbitDirectoryAcademic ||
              copy.academicProfileId != null ||
              copy.source == AssessorNominationSource.orbitDirectory) {
            copy.isCvReused = true;
            if (copy.cvFileName == null || copy.cvFileName!.trim().isEmpty) {
              final prof = copy.academicProfileId != null
                  ? AcademicProfileRepository.getProfile(copy.academicProfileId!)
                  : null;
              copy.cvFileName = prof?.supportingCvFileName ??
                  '${copy.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')}_CV_2026.pdf';
            }
          }
          return copy;
        })
        .toList();
    _isSubmitted = !widget.report.isDraft;
    _normalizeReportState();
    _cachedProposalFile = _getResolvedProposalFile();
    if (_cachedProposalFile == null ||
        _cachedProposalFile!.bytes == null ||
        _cachedProposalFile!.bytes!.isEmpty) {
      ProposalPayloadRepository.ensureHydratedAsync(
        widget.report.candidateId,
        applicationId: widget.report.applicationId,
        documentName: widget.report.proposalDocumentName.isNotEmpty ? widget.report.proposalDocumentName : null,
      ).then((loaded) {
        if (mounted && loaded != null && loaded.bytes != null && loaded.bytes!.isNotEmpty) {
          setState(() {
            _cachedProposalFile = loaded;
          });
        }
      });
    }
  }

  void _syncNomineesToReport() {
    widget.report.proposedAssessorNominees = List.from(_nominees);
    widget.onSaveDraft?.call(widget.report);
  }

  void _normalizeReportState() {
    widget.report.normalizeChecklist();
    final isValid = _isWordCountValidForPgr12_1();
    if (!isValid) {
      widget.report.isFormattingChecklistVerifiedBySupervisor = false;
      widget.report.formattingChecklistVerifiedAt = null;
      widget.report.formattingChecklistVerifiedBy = null;
      _isFormattingChecklistVerified = false;
      _formattingChecklistVerifiedAt = null;
      _formattingChecklistVerifiedBy = null;
      for (final it in widget.report.formattingChecklistItems) {
        if (it.number == 13) {
          it.supervisorStatus = SupervisorItemVerificationStatus.pendingReview;
        }
      }
    } else {
      _isFormattingChecklistVerified = widget.report.isFormattingChecklistVerifiedBySupervisor;
      _formattingChecklistVerifiedAt = widget.report.formattingChecklistVerifiedAt;
      _formattingChecklistVerifiedBy = widget.report.formattingChecklistVerifiedBy;
    }
  }

  OrbitPlatformFile? _cachedProposalFile;

  OrbitPlatformFile _getResolvedProposalFile() {
    return _cachedProposalFile ??= ProposalPayloadRepository.getProposalFileForCandidate(
      widget.report.candidateId,
      applicationId: widget.report.applicationId,
      documentName: widget.report.proposalDocumentName.isNotEmpty ? widget.report.proposalDocumentName : null,
    );
  }

  Timer? _draftDebounceTimer;

  void _debounceDraftSave() {
    if (_effectiveReadOnly) return;
    _draftDebounceTimer?.cancel();
    _draftDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted && !_effectiveReadOnly) {
        widget.onSaveDraft?.call(widget.report);
      }
    });
  }

  @override
  void dispose() {
    _draftDebounceTimer?.cancel();
    _scrollController.dispose();
    _overallCtrl.dispose();
    _problemCtrl.dispose();
    _litCtrl.dispose();
    _methodCtrl.dispose();
    _presCtrl.dispose();
    _otherCtrl.dispose();
    super.dispose();
  }

  bool get _effectiveReadOnly => widget.isReadOnly || !widget.report.isDraft || _isSubmitted;

  String _resolveCanonicalStageLabel() {
    final app = ApplicationsViewModel.currentInstance?.applications
        .where((a) =>
            a.id == widget.report.applicationId ||
            (a.candidateId == widget.report.candidateId &&
                a.applicationType == ApplicationType.pgr12_1ProposalDefence))
        .firstOrNull;
    if (app != null) {
      return 'Status: ${app.stage.label}${_effectiveReadOnly ? ' · Read Only' : ''}';
    }
    return 'Status: ${widget.report.isDraft ? "Draft" : "Supervisor Verification"}${_effectiveReadOnly ? ' · Read Only' : ''}';
  }

  bool get _canViewOutboundEmails {
    final profile = InstitutionConfig.activeProfile;
    if (profile.isAcademicRole) return false;
    return profile.isManager || profile.id == 'manager' || profile.roleTitle.contains('OUMGC Manager');
  }

  bool _isWordCountValidForPgr12_1() {
    return isValidPgr12WordCount(
      widget.report.candidateActualWordCount,
      programme: widget.report.programme,
      stage: AcademicStage.proposal,
      intake: widget.report.intake,
    );
  }

  bool get _isProfessionalDoctorate {
    final lower = widget.report.programme.toLowerCase();
    if (lower.contains('philosophy') || lower.contains('phd')) return false;
    return lower.contains('dba') ||
        lower.contains('doctor of business administration') ||
        lower.contains('edd') ||
        (lower.contains('doctor of education') && !lower.contains('philosophy')) ||
        lower.contains('doctor of nursing') ||
        lower.contains('dn');
  }

  int? get _requiredNomineeCount =>
      ProgrammeGovernancePolicy.getRequiredExternalAssessorNomineeCount(
        widget.report.programme,
      );

  int? get _requiredAssessors =>
      ProgrammeGovernancePolicy.getRequiredExternalAssessors(widget.report.programme) ?? 2;

  int? get _minimumNominees =>
      ProgrammeGovernancePolicy.getMinimumExternalAssessorNominees(widget.report.programme) ??
      _requiredNomineeCount ?? 2;

  bool get _isPolicyConfigured => _requiredNomineeCount != null;

  int get _completeNomineeCount {
    int count = 0;
    final seenNames = <String>{};
    final supervisorLower = widget.report.supervisorName.toLowerCase();

    for (final n in _nominees) {
      if (n.name.trim().isEmpty) {
        continue;
      }

      final nameLower = n.name.trim().toLowerCase();
      // Main supervisor conflict
      if (nameLower == supervisorLower ||
          supervisorLower.contains(nameLower) ||
          (supervisorLower.contains('zaidi') && nameLower.contains('zaidi')) ||
          (supervisorLower.contains('hamzah') && nameLower.contains('hamzah'))) {
        continue;
      }
      // Duplicate protection
      if (seenNames.contains(nameLower)) {
        continue;
      }
      seenNames.add(nameLower);
      count++;
    }
    return count;
  }

  void _confirmAssessorNomination() {
    if (_effectiveReadOnly) return;
    final minReq = _isProfessionalDoctorate ? 2 : (_minimumNominees ?? 1);
    if (_nominees.length < minReq) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isProfessionalDoctorate
              ? 'Please propose at least 2 external assessor nominees before confirming nomination. Internal academics are not permitted.'
              : 'Please propose at least $minReq assessor nominees before confirming nomination.'),
          backgroundColor: OrbitColors.warning,
        ),
      );
      return;
    }

    // Disallow Internal Academics or Nominees with OUM Affiliate Institution from being confirmed as Proposal Defence Assessors
    final invalidInternal = _nominees.where((n) {
      final inst = n.institution.toLowerCase();
      return SupervisorAcademicProfile.isOumAlias(inst) || inst.contains('internal oum');
    }).toList();

    if (invalidInternal.isNotEmpty) {
      final msg = 'Cannot confirm nomination: "${invalidInternal.first.name}" has an invalid institution (${invalidInternal.first.institution}). Internal Academics (OUM) cannot be nominated as Proposal Defence assessors. Only External Academics with verified non-OUM affiliate institutions may be nominated.';
      setState(() => _validationErrorMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: OrbitColors.error,
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    setState(() {
      for (final nom in _nominees) {
        nom.governanceStatus = AssessorNominationGovernanceStatus.proposedBySupervisor;
      }
    });

    // Persist nominees to Sazrin's case
    widget.report.proposedAssessorNominees = _nominees;
    widget.onSaveDraft?.call(widget.report);

    // Register with canonical AssessorAppointmentService
    for (final nom in _nominees) {
      AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: widget.report.candidateId,
        candidateName: widget.report.candidateName,
        candidateMatric: widget.report.candidateId,
        programmeName: widget.report.programme,
        researchTitle: widget.report.researchTitle,
        supervisorId: 'ACAD-AHMAD-ZAIDI',
        supervisorName: widget.report.supervisorName,
        proposedAssessorName: nom.name,
        assessorType: nom.institution.toLowerCase().contains('open university') ? 'Internal Assessor' : 'External Assessor',
        nominationRationale: nom.remarks ?? 'Nominated by supervisor for Proposal Defence',
        institution: nom.institution.isNotEmpty ? nom.institution : 'Not specified',
        email: nom.email.trim().isNotEmpty ? nom.email.trim() : null,
        phone: nom.phone.trim().isNotEmpty ? nom.phone.trim() : null,
        qualification: nom.qualification.isNotEmpty ? nom.qualification : 'Not specified',
        expertise: nom.expertise.isNotEmpty ? nom.expertise : 'Business & Management',
        cvFileName: nom.cvFileName,
        remarks: nom.remarks,
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Assessor nomination confirmed and saved for ${widget.report.candidateName} (${widget.report.candidateId} / ${widget.report.applicationId}). Status: Proposed — Pending Governance Review.',
        ),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _save(bool isFinal) {
    if (_effectiveReadOnly) return;

    if (isFinal && !_isPolicyConfigured) {
      const msg = 'Cannot submit: Governance policy for this programme is not configured. Please contact an administrator.';
      setState(() => _validationErrorMessage = msg);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(msg),
          backgroundColor: OrbitColors.error,
        ),
      );
      return;
    }

    // MANDATORY REQUIREMENT 1: Supervisor endorsement of candidate's Proposal Writing Progress (PGR03) is compulsory
    final candProgress = ResearchWritingProgress.progressForCandidate(widget.report.candidateId);
    if (isFinal && !candProgress.isSupervisorVerified) {
      const msg = 'Cannot submit: Supervisor endorsement of candidate proposal writing progress (PGR03) is mandatory before certifying Form PGR12-1. Please verify candidate progress using the "Verify Progress Now" button above.';
      setState(() => _validationErrorMessage = msg);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(msg),
          backgroundColor: OrbitColors.error,
        ),
      );
      return;
    }

    // MANDATORY REQUIREMENT 1b: Candidate Actual Word Count must be present and valid
    if (isFinal && !_isWordCountValidForPgr12_1()) {
      final actualWords = widget.report.candidateActualWordCount;
      final wcReason = (actualWords == null || actualWords <= 0)
          ? 'Candidate actual proposal word count is required (compulsory minimum 30,000 words; reference range: 30,000–35,000 words). Current status: Pending Candidate Word Count.'
          : 'Candidate proposal word count ($actualWords words) is below compulsory minimum (30,000 words; reference range: 30,000–35,000 words).';
      final msg = 'Cannot submit: All 13 Proposal Formatting Checklist items must be verified by the supervisor. $wcReason';
      setState(() => _validationErrorMessage = msg);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: OrbitColors.error,
        ),
      );
      return;
    }

    // MANDATORY REQUIREMENT 1b: All 13 Proposal Formatting Checklist items must be verified
    final checklist = widget.report.formattingChecklistItems;
    final verifiedChecklistCount = checklist.where((i) => i.isSupervisorVerified).length;
    final isChecklistComplete = checklist.length >= 13 &&
        verifiedChecklistCount == checklist.length &&
        _isWordCountValidForPgr12_1() &&
        (_isFormattingChecklistVerified || widget.report.isFormattingChecklistVerifiedBySupervisor);

    if (isFinal && !isChecklistComplete) {
      final msg = 'Cannot submit: All 13 Proposal Formatting Checklist items must be verified by the supervisor ($verifiedChecklistCount/13 verified). Please review and verify the checklist before submission.';
      setState(() => _validationErrorMessage = msg);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: OrbitColors.error,
        ),
      );
      return;
    }

    // MANDATORY REQUIREMENT 2: Required qualitative assessment sections completed
    if (isFinal &&
        (_overallCtrl.text.trim().isEmpty ||
         _problemCtrl.text.trim().isEmpty ||
         _litCtrl.text.trim().isEmpty ||
         _methodCtrl.text.trim().isEmpty ||
         _presCtrl.text.trim().isEmpty)) {
      const msg = 'Cannot submit: All required qualitative assessment sections in Part B must be completed before submission.';
      setState(() => _validationErrorMessage = msg);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(msg),
          backgroundColor: OrbitColors.error,
        ),
      );
      return;
    }

    // MANDATORY REQUIREMENT 2.5: Document Identity Verification
    if (isFinal) {
      final proposalRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: widget.report.applicationId,
        candidateId: widget.report.candidateId,
        documentVersion: 'v1.0',
      );
      if (proposalRes.status == ProposalIdentityStatus.identityMismatch || proposalRes.file.hasIdentityMismatch) {
        final marker = proposalRes.file.detectedConflictingMarker ?? 'CGS02049529';
        final msg = 'Cannot submit: Document identity mismatch detected (Conflicting marker "$marker"). Supervisor endorsement is blocked pending OUMGC review.';
        setState(() => _validationErrorMessage = msg);
        if (_scrollController.hasClients) {
          _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: OrbitColors.error,
          ),
        );
        return;
      }
    }

    // MANDATORY REQUIREMENT 3: Minimum 2 valid external nominees for DBA / professional doctorates
    final minReq = _isProfessionalDoctorate ? 2 : (_minimumNominees ?? 1);
    if (isFinal && _nominees.length < minReq) {
      final msg = _isProfessionalDoctorate
          ? 'Cannot submit: At least 2 external assessor nominees are required for Doctor of Business Administration (DBA). Current nominated: ${_nominees.length}.'
          : 'Cannot submit: This programme requires at least $minReq External Assessor nominee(s). Current nominated: ${_nominees.length}.';
      setState(() => _validationErrorMessage = msg);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: OrbitColors.error,
        ),
      );
      return;
    }

    // MANDATORY REQUIREMENT 4: No nominee marked Internal Academic or with invalid OUM affiliate-institution data
    if (isFinal) {
      for (final nom in _nominees) {
        final isInternal = nom.institution.toLowerCase().contains('open university') ||
            nom.institution.toLowerCase() == 'oum' ||
            nom.institution.toLowerCase().contains('internal oum');
        final isOumAffiliate = SupervisorAcademicProfile.isOumAlias(nom.institution);
        if (isInternal || isOumAffiliate) {
          final msg = 'Cannot submit: Nominee "${nom.name}" has invalid institution data (${nom.institution}). Proposal Defence assessors must be External Academics from verified non-OUM institutions.';
          setState(() => _validationErrorMessage = msg);
          if (_scrollController.hasClients) {
            _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(msg),
              backgroundColor: OrbitColors.error,
            ),
          );
          return;
        }
      }
    }

    widget.report.overallAssessment = _overallCtrl.text;
    widget.report.problemStatementObjectives = _problemCtrl.text;
    widget.report.literatureReview = _litCtrl.text;
    widget.report.methodology = _methodCtrl.text;
    widget.report.overallPresentation = _presCtrl.text;
    widget.report.otherComments = _otherCtrl.text;
    widget.report.certification = _certification;
    widget.report.proposedAssessorNominees = _nominees;
    widget.report.isDraft = !isFinal;

    if (isFinal) {
      setState(() => _validationErrorMessage = null);
      widget.report.submittedAt = DateTime.now();
      widget.report.digitalSignature =
          'Verified by ${widget.report.supervisorName} (${widget.report.supervisorAffiliation})';

      // Submit nominations & queue prototype outbound emails
      for (final nom in _nominees) {
        AssessorAppointmentService.submitPgr12_1Nomination(
          candidateId: widget.report.candidateId,
          candidateName: widget.report.candidateName,
          candidateMatric: widget.report.candidateId,
          programmeName: widget.report.programme,
          researchTitle: widget.report.researchTitle,
          supervisorId: 'ACAD-AHMAD-ZAIDI',
          supervisorName: widget.report.supervisorName,
          proposedAssessorName: nom.name,
          assessorType: 'External Assessor',
          nominationRationale: nom.remarks ?? 'Nominated by supervisor for Proposal Defence',
          institution: nom.institution,
          email: nom.email.trim().isNotEmpty ? nom.email.trim() : null,
          phone: nom.phone.trim().isNotEmpty ? nom.phone.trim() : null,
          qualification: nom.qualification,
          expertise: nom.expertise,
          cvFileName: nom.cvFileName,
          remarks: nom.remarks,
        );
      }

      // Deterministic notification for Dr. Nusrah binti Samat (Programme Director)
      final appKey = widget.report.applicationId.isNotEmpty
          ? widget.report.applicationId
          : 'APP-2026-SAZRIN-PGR12-1';
      final rev = widget.report.resubmissionVersion;

      // Purge any supervisor self-notification if present
      OrbitNotificationService.instance.removeNotificationsWhere(
        personaId: 'ACAD-AHMAD-ZAIDI',
        test: (item) =>
            item.title == 'PGR12-1 Supervisor Readiness Verification Submitted' &&
            (item.targetEntityId == widget.report.candidateId || item.message.contains(appKey)),
      );

      final isEdu = widget.report.programme.toLowerCase().contains('education');
      final pdPersonaId = isEdu ? 'ACAD-HARVINDER-KAUR' : 'ACAD-NUSRAH-SAMAT';
      final pdName = isEdu ? 'Assoc. Prof. Dr. Harvinder Kaur Dharam Singh' : 'Dr. Nusrah binti Samat';

      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: OrbitNotificationService.generateDeterministicKey(
            applicationId: appKey,
            eventType: 'supervisor_verification_to_pd',
            revision: rev,
          ),
          personaId: pdPersonaId,
          title: 'PGR12-1 Supervisor Verification Submitted — Programme Director Review Required',
          message: 'Candidate ${widget.report.candidateName} (${widget.report.candidateId}, ${widget.report.programme}) submitted for Programme Director verification by ${widget.report.supervisorName}.',
          timestamp: DateTime.now(),
          isRead: false,
          destinationRoute: 'programme_director',
          subTab: 'pending',
          targetEntityId: appKey,
          requiredRole: 'programme_director',
        ),
      );

      widget.onSubmit?.call(widget.report);
      setState(() => _isSubmitted = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PGR12-1 submitted successfully to $pdName for Programme Director review.'),
          backgroundColor: OrbitColors.success,
        ),
      );
      Navigator.of(context).pop();
    } else {
      widget.onSaveDraft?.call(widget.report);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGR12-1 Supervisor Report draft saved successfully.'),
          backgroundColor: OrbitColors.blueHorizon,
        ),
      );
    }
  }

  void _showProposalFormattingChecklistDialog() {
    _normalizeReportState();
    showDialog(
      context: context,
      builder: (ctx) => _ProposalFormattingChecklistDialog(
        report: widget.report,
        resolvedFile: _getResolvedProposalFile(),
        isVerified: _isFormattingChecklistVerified && _isWordCountValidForPgr12_1(),
        verifiedAt: _formattingChecklistVerifiedAt,
        verifiedBy: _formattingChecklistVerifiedBy,
        isSubmitted: _isSubmitted,
        isReadOnly: _effectiveReadOnly,
        onVerify: (updatedItems) {
          if (_effectiveReadOnly) return;
          _draftDebounceTimer?.cancel();
          if (!_isWordCountValidForPgr12_1()) {
            _normalizeReportState();
            final words = widget.report.candidateActualWordCount;
            final msg = (words == null || words <= 0)
                ? 'Verification blocked: Candidate actual proposal word count is missing.'
                : 'Verification blocked: Candidate proposal word count ($words words) is below the DBA compulsory minimum (30,000 words).';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(msg),
                backgroundColor: OrbitColors.error,
              ),
            );
            return;
          }
          setState(() {
            widget.report.formattingChecklistItems = updatedItems;
            _isFormattingChecklistVerified = true;
            _formattingChecklistVerifiedAt = DateTime.now();
            _formattingChecklistVerifiedBy = widget.report.supervisorName;
            widget.report.isFormattingChecklistVerifiedBySupervisor = true;
            widget.report.formattingChecklistVerifiedAt = _formattingChecklistVerifiedAt;
            widget.report.formattingChecklistVerifiedBy = _formattingChecklistVerifiedBy;
          });
          widget.onSaveDraft?.call(widget.report);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Proposal Formatting Checklist (13/13 items) verified and endorsed by ${widget.report.supervisorName}.'),
              backgroundColor: OrbitColors.success,
            ),
          );
        },
        onItemsUpdated: (updatedItems) {
          if (_effectiveReadOnly) return;
          widget.report.formattingChecklistItems = updatedItems;
          _normalizeReportState();
          _debounceDraftSave();
        },
      ),
    ).then((_) {
      if (mounted && !_effectiveReadOnly) {
        setState(() {
          _normalizeReportState();
        });
      }
    });
  }

  void _openCvViewer(SupervisorAcademicProfile profile) {
    AssessorCvViewerModal.show(
      context,
      name: profile.displayNameWithTitle,
      academicProfileId: profile.id,
      institution: profile.authenticPrimaryFaculty,
      qualification: profile.academicRank,
      cvFileName: profile.supportingCvFileName,
    );
  }

  /// Opens responsive Academician Search Directory for supervisor assessor nomination
  void _openAcademicianDirectoryBrowser() {
    final allProfiles = AcademicProfileRepository.getAllProfiles();
    final supervisorClean = widget.report.supervisorName.toLowerCase().trim();

    String search = '';
    String selectedFaculty = 'All Faculties';
    String selectedInstitution = 'All Institutions';
    String selectedCategory = 'All Categories';

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final nominatedIds = _nominees.map((n) => n.academicProfileId).whereType<String>().toSet();
            final nominatedNames = _nominees.map((n) => n.name.toLowerCase().trim()).toSet();

            // COI & Independence exclusion and External Academic restriction for PGR12-1:
            final displayProfiles = allProfiles.where((p) {
              // Hide all Internal Academic profiles from PGR12-1 assessor nomination context:
              if (!p.academicCategory.isExternal) {
                return false;
              }
              // Rule 3: Exclude external academics with invalid OUM affiliate-institution data
              if (p.hasInvalidOumAffiliateInstitution) {
                return false;
              }
              final pFull = p.fullName.toLowerCase().trim();
              final pDisplay = p.displayNameWithTitle.toLowerCase().trim();
              if (pFull.contains(supervisorClean) ||
                  supervisorClean.contains(pFull) ||
                  pDisplay.contains(supervisorClean) ||
                  supervisorClean.contains(pDisplay) ||
                  (supervisorClean.contains('zaidi') && pFull.contains('zaidi')) ||
                  (supervisorClean.contains('hamzah') && pFull.contains('hamzah')) ||
                  p.id == 'supervisor_ahmad_zaidi' ||
                  p.id == 'supervisor_hamzah') {
                return false;
              }
              return true;
            }).toList();

            // Filtered list
            final filteredProfiles = displayProfiles.where((p) {
              // Search query
              final q = search.toLowerCase().trim();
              if (q.isNotEmpty) {
                final matchName = p.fullName.toLowerCase().contains(q) || p.displayNameWithTitle.toLowerCase().contains(q);
                final matchDept = p.department.toLowerCase().contains(q) || p.faculty.toLowerCase().contains(q);
                final matchExp = p.expertiseKeywords.any((k) => k.toLowerCase().contains(q)) ||
                    p.researchInterests.any((r) => r.toLowerCase().contains(q));
                final matchPos = p.currentPosition.toLowerCase().contains(q);
                if (!matchName && !matchDept && !matchExp && !matchPos) {
                  return false;
                }
              }

              // Faculty filter
              if (selectedFaculty != 'All Faculties') {
                if (p.faculty != selectedFaculty && p.primaryHomeFaculty != selectedFaculty) {
                  return false;
                }
              }

              // Institution filter
              if (selectedInstitution != 'All Institutions') {
                final instLower = selectedInstitution.toLowerCase();
                final employerMatch = p.employerInstitution?.toLowerCase().contains(instLower) ?? false;
                final verifiedMatch = p.verifiedExternalInstitution.toLowerCase().contains(instLower);
                final affMatch = p.affiliateInstitutions.any((a) => a.toLowerCase().contains(instLower));
                final officeMatch = p.officeAddress.toLowerCase().contains(instLower);
                final phdInstMatch = p.phdQualification?.awardingInstitution.toLowerCase().contains(instLower) ?? false;
                final isOumInternal = selectedInstitution == 'Open University Malaysia' && p.academicCategory.isInternal;
                if (!employerMatch && !verifiedMatch && !affMatch && !officeMatch && !phdInstMatch && !isOumInternal) {
                  return false;
                }
              }

              // Category filter
              if (selectedCategory == 'Internal Academic' && !p.academicCategory.isInternal) {
                return false;
              }
              if (selectedCategory == 'External Academic' && !p.academicCategory.isExternal) {
                return false;
              }

              return true;
            }).toList();

            final candidateFaculty = widget.report.supervisorAffiliation.isNotEmpty
                ? widget.report.supervisorAffiliation
                : (widget.report.programme.toLowerCase().contains('education')
                    ? 'Faculty of Education'
                    : (widget.report.programme.toLowerCase().contains('information') || widget.report.programme.toLowerCase().contains('computing')
                        ? 'Faculty of Computing and Analytics'
                        : 'Faculty of Business and Management'));

            // Recommendations for candidate based on their actual programme and faculty
            final recommendedProfiles = displayProfiles.where((p) {
              return AcademicProfileRepository.isSuitableRecommendationForCandidate(
                profile: p,
                candidateProgramme: widget.report.programme,
                candidateFaculty: candidateFaculty,
                researchTitle: widget.report.researchTitle,
                supervisorName: widget.report.supervisorName,
              );
            }).toList();

            final minRequired = _isProfessionalDoctorate ? 2 : (_minimumNominees ?? 1);
            final progSubLabel = _isProfessionalDoctorate ? 'DBA' : 'PhD';
            final footerNomineeText = 'Current Nominees Proposed: ${_nominees.length} (Min $minRequired required for $progSubLabel submission)';

            return OrbitWindowModal(
              keyPrefix: 'browse_directory',
              title: 'Browse Academician Directory',
              subtitle: 'Browse verified external academics suitable for Proposal Defence assessor nomination.',
              titleIcon: Icons.menu_book_outlined,
              versionBadge: 'ORBIT DIRECTORY',
              statusBadge: '${filteredProfiles.length} External Academics Found',
              statusBadgeVariant: OrbitBadgeVariant.info,
              normalMaxWidth: 1040,
              normalMaxHeight: 820,
              onClose: () => Navigator.of(ctx).pop(),
              footer: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isNarrow = constraints.maxWidth < 900;
                    if (isNarrow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            footerNomineeText,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F2A4A)),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  _openManualExternalAcademicDialog();
                                },
                                icon: const Icon(Icons.person_add_alt_1_outlined, size: 14),
                                label: const Text('Add External Academic Manually', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF2563EB),
                                  side: const BorderSide(color: Color(0xFF2563EB)),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F2A4A),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                ),
                                child: const Text('Close Directory'),
                              ),
                            ],
                          ),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(
                          child: Text(
                            footerNomineeText,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F2A4A)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            _openManualExternalAcademicDialog();
                          },
                          icon: const Icon(Icons.person_add_alt_1_outlined, size: 14),
                          label: const Text('Add External Academic Manually', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF2563EB),
                            side: const BorderSide(color: Color(0xFF2563EB)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F2A4A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          ),
                          child: const Text('Close Directory'),
                        ),
                      ],
                    );
                  },
                ),
              ),
              body: SelectionArea(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                  // Search & Filters Bar
                    Container(
                      padding: const EdgeInsets.all(14),
                      color: const Color(0xFFF8FAFC),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            decoration: const InputDecoration(
                              hintText: 'Search by academician name, expertise keywords, or research interests...',
                              prefixIcon: Icon(Icons.search, size: 20),
                              border: OutlineInputBorder(),
                              isDense: true,
                              fillColor: Colors.white,
                              filled: true,
                            ),
                            onChanged: (val) => setModalState(() => search = val),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              // Faculty filter
                              SizedBox(
                                width: 260,
                                child: DropdownButtonFormField<String>(
                                  value: selectedFaculty,
                                  isDense: true,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Filter by Faculty',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    fillColor: Colors.white,
                                    filled: true,
                                  ),
                                  items: const [
                                    DropdownMenuItem(value: 'All Faculties', child: Text('All Faculties', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'Faculty of Business and Management', child: Text('Faculty of Business & Management', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'Faculty of Education', child: Text('Faculty of Education', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'Faculty of Technology & Applied Sciences', child: Text('Faculty of Technology & Applied Sciences', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'Faculty of Computing and Analytics', child: Text('Faculty of Computing and Analytics', style: TextStyle(fontSize: 12))),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) setModalState(() => selectedFaculty = val);
                                  },
                                ),
                              ),

                              // Institution filter
                              SizedBox(
                                width: 260,
                                child: DropdownButtonFormField<String>(
                                  value: selectedInstitution,
                                  isDense: true,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Filter by Institution',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    fillColor: Colors.white,
                                    filled: true,
                                  ),
                                  items: const [
                                    DropdownMenuItem(value: 'All Institutions', child: Text('All Institutions', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'Universiti Malaya', child: Text('Universiti Malaya (UM)', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'Universiti Kebangsaan Malaysia', child: Text('Universiti Kebangsaan Malaysia (UKM)', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'Universiti Sains Malaysia', child: Text('Universiti Sains Malaysia (USM)', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'Universiti Teknologi MARA', child: Text('Universiti Teknologi MARA (UiTM)', style: TextStyle(fontSize: 12))),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) setModalState(() => selectedInstitution = val);
                                  },
                                ),
                              ),

                              // Category filter (Fixed to External Academic for Proposal Defence Assessors)
                              SizedBox(
                                width: 230,
                                child: DropdownButtonFormField<String>(
                                  value: 'External Academic',
                                  isDense: true,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Academic Category',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    fillColor: Colors.white,
                                    filled: true,
                                  ),
                                  items: const [
                                    DropdownMenuItem(value: 'External Academic', child: Text('External Academic Only (Required)', style: TextStyle(fontSize: 12))),
                                  ],
                                  onChanged: null,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Directory cards list
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Recommended Assessors section
                          if (search.isEmpty && selectedFaculty == 'All Faculties' && selectedInstitution == 'All Institutions' && selectedCategory == 'All Categories') ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Builder(
                                    builder: (context) {
                                      final isPhd = widget.report.programme.toLowerCase().contains('philosophy') ||
                                          widget.report.programme.toLowerCase().contains('phd');
                                      final progCode = isPhd
                                          ? 'PhD'
                                          : (widget.report.programme.contains('(') && widget.report.programme.contains(')')
                                              ? widget.report.programme.substring(widget.report.programme.indexOf('(') + 1, widget.report.programme.indexOf(')'))
                                              : (_isProfessionalDoctorate ? 'DBA' : 'PhD'));
                                      final facShort = candidateFaculty.toLowerCase().contains('education')
                                          ? 'FED'
                                          : (candidateFaculty.toLowerCase().contains('computing') || candidateFaculty.toLowerCase().contains('analytic') ? 'FCA' : 'FBM');
                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(Icons.stars, color: Color(0xFF2563EB), size: 18),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'RECOMMENDED ASSESSORS FOR ${widget.report.candidateName.toUpperCase()} ($progCode, $facShort)',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF1E3A8A),
                                                    letterSpacing: 0.3,
                                                  ),
                                                ),
                                              ),
                                              const OrbitBadge(
                                                label: 'Recommended Match',
                                                variant: OrbitBadgeVariant.info,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Recommended based on ${widget.report.candidateName}\'s ${widget.report.programme}, $candidateFaculty, research title "${widget.report.researchTitle.toUpperCase()}", and conflict-of-interest checks.',
                                            style: const TextStyle(fontSize: 11, color: Color(0xFF1E40AF), fontStyle: FontStyle.italic),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  ...recommendedProfiles.map((p) => _buildAcademicianDirectoryCard(
                                        profile: p,
                                        isRecommended: true,
                                        nominatedIds: nominatedIds,
                                        nominatedNames: nominatedNames,
                                        setModalState: setModalState,
                                      )),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'ALL REGISTERED ACADEMICIANS',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: OrbitColors.textMuted, letterSpacing: 0.5),
                            ),
                            const SizedBox(height: 8),
                          ],

                          Builder(
                            builder: (context) {
                              // Prevent duplicate records on screen: If recommendations are shown above,
                              // exclude those recommended profiles from the lower section.
                              final isDefaultView = search.isEmpty &&
                                  selectedFaculty == 'All Faculties' &&
                                  selectedInstitution == 'All Institutions' &&
                                  selectedCategory == 'All Categories';
                              final listToDisplay = isDefaultView
                                  ? filteredProfiles.where((p) => !recommendedProfiles.any((r) => r.id == p.id)).toList()
                                  : filteredProfiles;

                              if (listToDisplay.isEmpty) {
                                if (isDefaultView && recommendedProfiles.isNotEmpty) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: Center(
                                      child: Text(
                                        'All suitable external academicians are listed above in Recommendations.',
                                        style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary, fontStyle: FontStyle.italic),
                                      ),
                                    ),
                                  );
                                }
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(32),
                                    child: Column(
                                      children: [
                                        Icon(Icons.person_search_outlined, size: 40, color: OrbitColors.textMuted),
                                        SizedBox(height: 8),
                                        Text('No academicians match the query and filter criteria.', style: TextStyle(color: OrbitColors.textSecondary)),
                                      ],
                                    ),
                                  ),
                                );
                              }

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: listToDisplay.map((p) => _buildAcademicianDirectoryCard(
                                  profile: p,
                                  isRecommended: false,
                                  nominatedIds: nominatedIds,
                                  nominatedNames: nominatedNames,
                                  setModalState: setModalState,
                                )).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          );
        },
      );
    }

  Widget _buildAcademicianDirectoryCard({
    required SupervisorAcademicProfile profile,
    required bool isRecommended,
    required Set<String> nominatedIds,
    required Set<String> nominatedNames,
    required StateSetter setModalState,
  }) {
    final hasExistingCv = profile.supportingCvFileName != null && profile.supportingCvFileName!.trim().isNotEmpty;
    final awardingInst = profile.phdQualification?.awardingInstitution ??
        profile.masterQualification?.awardingInstitution ??
        profile.employerInstitution ??
        'Awarding Institution Not Recorded';
    final qualificationLine = '${profile.highestQualificationTitle} · $awardingInst';
    final currentInst = profile.academicCategory.isExternal
        ? profile.verifiedExternalInstitution
        : (profile.employerInstitution ??
            (profile.academicCategory.isInternal
                ? 'Open University Malaysia'
                : (profile.affiliateInstitutions.firstOrNull ?? awardingInst)));
    final hasEmail = profile.institutionalEmail.trim().isNotEmpty;
    final hasPhone = profile.mobilePhone.trim().isNotEmpty;
    final isAlreadyAdded = nominatedIds.contains(profile.id) ||
        nominatedNames.contains(profile.displayNameWithTitle.toLowerCase().trim()) ||
        nominatedNames.contains(profile.fullName.toLowerCase().trim());

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isRecommended ? const Color(0xFF93C5FD) : const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 640;

          final actionButtons = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: isNarrow ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              if (profile.hasInvalidOumAffiliateInstitution)
                OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.block, size: 14, color: Colors.grey),
                  label: const Text('Invalid Affiliate Institution', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                )
              else if (isAlreadyAdded)
                OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.check, size: 14, color: Colors.green),
                  label: const Text('Already Proposed', style: TextStyle(fontSize: 11.5, color: Colors.green)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _nominees.add(
                        ExternalAssessorNominee(
                          name: profile.displayNameWithTitle,
                          institution: currentInst,
                          country: profile.nationality ?? 'Malaysia',
                          qualification: profile.phdQualification != null && profile.masterQualification != null
                              ? '${profile.phdQualification!.degreeTitle}; ${profile.masterQualification!.degreeTitle}'
                              : profile.highestQualificationTitle,
                          expertise: profile.expertiseKeywords.isNotEmpty
                              ? profile.expertiseKeywords.join(', ')
                              : profile.researchInterests.join(', '),
                          email: profile.institutionalEmail,
                          phone: profile.mobilePhone,
                          source: AssessorNominationSource.orbitDirectory,
                          academicProfileId: profile.id,
                          isCvReused: true,
                          cvFileName: (profile.supportingCvFileName != null && profile.supportingCvFileName!.trim().isNotEmpty)
                              ? profile.supportingCvFileName!
                              : '${profile.fullName.trim().replaceAll(RegExp(r'\s+'), '_')}_CV_2026.pdf',
                          governanceStatus: AssessorNominationGovernanceStatus.proposedBySupervisor,
                        ),
                      );
                    });
                    _syncNomineesToReport();
                    setModalState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${profile.displayNameWithTitle} added as Proposed Assessor.'),
                        backgroundColor: OrbitColors.success,
                      ),
                    );
                  },
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 14),
                  label: const Text('Add as Proposed Assessor', style: TextStyle(fontSize: 11.5)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F2A4A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              if (hasExistingCv) ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () => _openCvViewer(profile),
                  icon: const Icon(Icons.visibility_outlined, size: 13),
                  label: const Text('View CV', style: TextStyle(fontSize: 11)),
                ),
              ],
            ],
          );

          final profileContent = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar / photo
              CircleAvatar(
                radius: 24,
                backgroundColor: isRecommended ? const Color(0xFF2563EB) : const Color(0xFF0F2A4A),
                child: Text(
                  profile.fullName.isNotEmpty ? profile.fullName[0] : 'A',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              // Main profile details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          profile.displayNameWithTitle,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Color(0xFF0F2A4A)),
                        ),
                        const OrbitBadge(
                          label: 'Verified Academic Profile',
                          variant: OrbitBadgeVariant.success,
                        ),
                        OrbitBadge(
                          label: profile.academicCategory.isInternal ? 'Internal Academic' : 'External Academic',
                          variant: profile.academicCategory.isInternal ? OrbitBadgeVariant.info : OrbitBadgeVariant.neutral,
                        ),
                        const OrbitBadge(
                          label: 'ORBIT Account Active',
                          variant: OrbitBadgeVariant.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Structured PhD and Master Qualifications
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (profile.phdQualification != null)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(Icons.school, size: 14, color: Color(0xFF1E3A8A)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
                                      children: [
                                        TextSpan(
                                          text: profile.phdQualification!.degreeTitle,
                                          style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                                        ),
                                        TextSpan(
                                          text: ' · ${profile.phdQualification!.awardingInstitution} (${profile.phdQualification!.graduationYear})',
                                          style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF475569)),
                                        ),
                                        if (profile.phdQualification!.fieldOfStudy.isNotEmpty &&
                                            !profile.phdQualification!.degreeTitle.toLowerCase().contains(profile.phdQualification!.fieldOfStudy.toLowerCase()))
                                          TextSpan(
                                            text: '\nField: ${profile.phdQualification!.fieldOfStudy}',
                                            style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Color(0xFF64748B)),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          if (profile.masterQualification != null) ...[
                            if (profile.phdQualification != null) const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(Icons.workspace_premium_outlined, size: 14, color: Color(0xFF0D9488)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155)),
                                      children: [
                                        TextSpan(
                                          text: profile.masterQualification!.degreeTitle,
                                          style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF134E4A)),
                                        ),
                                        TextSpan(
                                          text: ' · ${profile.masterQualification!.awardingInstitution} (${profile.masterQualification!.graduationYear})',
                                          style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF475569)),
                                        ),
                                        if (profile.masterQualification!.fieldOfStudy.isNotEmpty &&
                                            !profile.masterQualification!.degreeTitle.toLowerCase().contains(profile.masterQualification!.fieldOfStudy.toLowerCase()))
                                          TextSpan(
                                            text: '\nField: ${profile.masterQualification!.fieldOfStudy}',
                                            style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Color(0xFF64748B)),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (profile.phdQualification == null && profile.masterQualification == null)
                            Text(
                              qualificationLine,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Current Institution: $currentInst (${profile.currentPosition})',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155)),
                    ),
                    if (profile.displayAffiliateInstitutions.isNotEmpty)
                      Text(
                        'Affiliate Institution: ${profile.displayAffiliateInstitutions.join(", ")}',
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                      ),
                    if (profile.hasInvalidOumAffiliateInstitution)
                      Container(
                        margin: const EdgeInsets.only(top: 4, bottom: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, size: 14, color: Color(0xFFDC2626)),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Data-Quality Warning: External Academic cannot have Open University Malaysia as affiliate institution.',
                                style: TextStyle(fontSize: 10.5, color: Color(0xFF991B1B), fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 6),
                    // About Me / pitch
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        (profile.aboutMe != null && profile.aboutMe!.isNotEmpty)
                            ? profile.aboutMe!
                            : 'Academician in ${profile.department} specializing in ${profile.researchInterests.take(2).join(", ")} with doctoral supervision experience.',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF475569), height: 1.3),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Research expertise
                    if (profile.expertiseKeywords.isNotEmpty || profile.researchInterests.isNotEmpty)
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          const Text('Expertise: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: OrbitColors.textMuted)),
                          ...(profile.expertiseKeywords.isNotEmpty ? profile.expertiseKeywords : profile.researchInterests)
                              .take(4)
                              .map((k) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(k, style: const TextStyle(fontSize: 10.5, color: Color(0xFF1E293B))),
                                  )),
                        ],
                      ),
                    const SizedBox(height: 6),
                    // Contact Info
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 340),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(hasEmail ? Icons.email_outlined : Icons.mail_lock_outlined, size: 14, color: hasEmail ? const Color(0xFF2563EB) : Colors.orange[800]),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  hasEmail ? 'Verified Contact: ${profile.institutionalEmail}' : 'Contact Email: Not on file',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: hasEmail ? const Color(0xFF2563EB) : Colors.orange[900]),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (hasPhone)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.phone_outlined, size: 14, color: OrbitColors.textMuted),
                              const SizedBox(width: 4),
                              Text('Phone: ${profile.mobilePhone}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                            ],
                          ),
                        OrbitBadge(
                          label: hasExistingCv ? 'CV Available' : 'CV Not on File',
                          variant: hasExistingCv ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                profileContent,
                const SizedBox(height: 12),
                actionButtons,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: profileContent),
              const SizedBox(width: 12),
              actionButtons,
            ],
          );
        },
      ),
    );
  }

  /// Dialog for adding an external academic manually
  void _openManualExternalAcademicDialog() {
    final nameCtrl = TextEditingController();
    final qualCtrl = TextEditingController();
    final instCtrl = TextEditingController();
    final expertCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final remarksCtrl = TextEditingController();
    String? attachedCvFileName;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return OrbitWindowModal(
              keyPrefix: 'add_external_academic',
              title: 'Add External Academic Manually',
              subtitle: 'Propose an external academic assessor for Proposal Defence',
              titleIcon: Icons.person_add_alt_1_outlined,
              normalMaxWidth: 740,
              normalMaxHeight: 820,
              onClose: () => Navigator.of(ctx).pop(),
              footer: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      key: const Key('manual_external_academic_cancel_button'),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      key: const Key('manual_external_academic_add_button'),
                      onPressed: () {
                        final rawName = nameCtrl.text.trim();
                        if (rawName.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Full name is required.'),
                              backgroundColor: OrbitColors.error,
                            ),
                          );
                          return;
                        }

                        if (attachedCvFileName == null || attachedCvFileName!.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Attaching Curriculum Vitae (CV) is mandatory for external academic nomination.'),
                              backgroundColor: OrbitColors.error,
                            ),
                          );
                          return;
                        }

                        final rawInst = instCtrl.text.trim();
                        if (SupervisorAcademicProfile.isOumAlias(rawInst)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Invalid Institution: External academics cannot have Open University Malaysia as affiliate institution.'),
                              backgroundColor: OrbitColors.error,
                            ),
                          );
                          return;
                        }

                        final qualVal = qualCtrl.text.trim();
                        final String formattedQual = qualVal.isNotEmpty ? qualVal : 'ACADEMIC QUALIFICATION PENDING';

                        final defaultExpertise = widget.report.programme.toLowerCase().contains('education')
                            ? 'EDUCATIONAL LEADERSHIP & PEDAGOGY'
                            : (widget.report.programme.toLowerCase().contains('computing') || widget.report.programme.toLowerCase().contains('information')
                                ? 'INFORMATION TECHNOLOGY & COMPUTING'
                                : 'BUSINESS & MANAGEMENT');

                        setState(() {
                          _nominees.add(
                            ExternalAssessorNominee(
                              name: rawName,
                              institution: instCtrl.text.trim().isNotEmpty ? instCtrl.text.trim() : 'EXTERNAL ACADEMIC INSTITUTION',
                              qualification: formattedQual,
                              expertise: expertCtrl.text.trim().isNotEmpty ? expertCtrl.text.trim() : defaultExpertise,
                              email: emailCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                              country: 'Malaysia',
                              source: AssessorNominationSource.newExternalNomination,
                              cvFileName: attachedCvFileName,
                              isCvReused: false,
                              remarks: remarksCtrl.text.trim().isNotEmpty ? remarksCtrl.text.trim() : null,
                              governanceStatus: AssessorNominationGovernanceStatus.proposedBySupervisor,
                            ),
                          );
                        });
                        _syncNomineesToReport();
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('$rawName added as Proposed Assessor.'),
                            backgroundColor: OrbitColors.success,
                          ),
                        );
                      },
                      icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                      label: const Text('Add as Proposed Assessor'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F2A4A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 560;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, size: 16, color: Color(0xFF475569)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Propose an external academic not currently listed in the ORBIT Academic Directory. Full name is required; current affiliated institution, qualification, expertise, phone, and email are optional. Curriculum Vitae (CV) attachment is mandatory.',
                                  style: TextStyle(fontSize: 12, color: Color(0xFF334155)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          key: const Key('manual_nominee_name_field'),
                          controller: nameCtrl,
                          inputFormatters: const [UpperCaseTextFormatter()],
                          decoration: const InputDecoration(
                            labelText: 'Full Name with Title *',
                            hintText: 'e.g. PROF. DR. AHMAD ZABIDI BIN ABDUL RAZAK',
                            helperText: 'Include academic title (Prof. Dr., Assoc. Prof. Dr., or Dr.)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Academic Qualification & Current Affiliated Institution
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextField(
                                  key: const Key('manual_nominee_qualification_field'),
                                  controller: qualCtrl,
                                  inputFormatters: const [UpperCaseTextFormatter()],
                                  decoration: const InputDecoration(
                                    labelText: 'Academic Qualification (PhD / Master) (Optional)',
                                    hintText: 'e.g. PHD (EDU) - INSTRUCTIONAL TECHNOLOGY',
                                    helperText: 'e.g. PhD (IT), PhD (Edu), PhD (Arts), MSc (Nanotechnology)',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  key: const Key('manual_nominee_institution_field'),
                                  controller: instCtrl,
                                  inputFormatters: const [UpperCaseTextFormatter()],
                                  decoration: const InputDecoration(
                                    labelText: 'Current Affiliated Institution / Employer (Optional)',
                                    hintText: 'e.g. UNIVERSITI MALAYA (UM)',
                                    helperText: 'Current university / organisation where academic is employed',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                          )
                        else ...[
                          TextField(
                            key: const Key('manual_nominee_qualification_field'),
                            controller: qualCtrl,
                            inputFormatters: const [UpperCaseTextFormatter()],
                            decoration: const InputDecoration(
                              labelText: 'Academic Qualification (PhD / Master) (Optional)',
                              hintText: 'e.g. PHD (EDU) - INSTRUCTIONAL TECHNOLOGY',
                              helperText: 'e.g. PhD (IT), PhD (Edu), PhD (Arts), MSc (Nanotechnology)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            key: const Key('manual_nominee_institution_field'),
                            controller: instCtrl,
                            inputFormatters: const [UpperCaseTextFormatter()],
                            decoration: const InputDecoration(
                              labelText: 'Current Affiliated Institution / Employer (Optional)',
                              hintText: 'e.g. UNIVERSITI MALAYA (UM)',
                              helperText: 'Current university / organisation where academic is employed',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        // Research Expertise
                        TextField(
                          key: const Key('manual_nominee_expertise_field'),
                          controller: expertCtrl,
                          inputFormatters: const [UpperCaseTextFormatter()],
                          decoration: const InputDecoration(
                            labelText: 'Research Expertise / Discipline (Optional)',
                            hintText: 'e.g. EDUCATIONAL LEADERSHIP & DIGITAL ASSESSMENT',
                            helperText: 'Key subject specialisation and research area',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Academic Status & Phone Number
                        if (isWide)
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  key: const Key('manual_nominee_category_field'),
                                  initialValue: 'External Academic',
                                  readOnly: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Academic Status (Fixed)',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                    prefixIcon: Icon(Icons.lock_outline, size: 16),
                                    helperText: 'Restricted to External Academics only.',
                                    helperStyle: TextStyle(fontSize: 10.5),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  key: const Key('manual_nominee_phone_field'),
                                  controller: phoneCtrl,
                                  inputFormatters: const [UpperCaseTextFormatter()],
                                  decoration: const InputDecoration(
                                    labelText: 'Phone Number (Optional - OUMGC Follow-up)',
                                    hintText: 'e.g. +60 12-345 6789',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                    helperText: 'For OUMGC administrative follow-up only; hidden from candidate views.',
                                    helperStyle: TextStyle(fontSize: 10.5),
                                  ),
                                ),
                              ),
                            ],
                          )
                        else ...[
                          TextFormField(
                            key: const Key('manual_nominee_category_field'),
                            initialValue: 'External Academic',
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'Academic Status (Fixed)',
                              border: OutlineInputBorder(),
                              isDense: true,
                              prefixIcon: Icon(Icons.lock_outline, size: 16),
                              helperText: 'Restricted to External Academics only.',
                              helperStyle: TextStyle(fontSize: 10.5),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            key: const Key('manual_nominee_phone_field'),
                            controller: phoneCtrl,
                            inputFormatters: const [UpperCaseTextFormatter()],
                            decoration: const InputDecoration(
                              labelText: 'Phone Number (Optional - OUMGC Follow-up)',
                              hintText: 'e.g. +60 12-345 6789',
                              border: OutlineInputBorder(),
                              isDense: true,
                              helperText: 'For OUMGC administrative follow-up only; hidden from candidate views.',
                              helperStyle: TextStyle(fontSize: 10.5),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        // Official Email (Preserves normal casing!)
                        TextField(
                          key: const Key('manual_nominee_email_field'),
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Official Email (Optional)',
                            hintText: 'academic@institution.edu.my',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // CV Attachment (Mandatory)
                        Row(
                          children: [
                            OutlinedButton.icon(
                              key: const Key('manual_nominee_cv_upload_button'),
                              onPressed: () async {
                                final res = await OrbitFileService.pickDocument(allowedExtensions: ['pdf', 'doc', 'docx']);
                                if (res.isSuccess && res.file != null) {
                                  setDialogState(() => attachedCvFileName = res.file!.name);
                                }
                              },
                              icon: const Icon(Icons.attach_file, size: 14),
                              label: const Text('Attach CV * (Mandatory)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: attachedCvFileName != null ? Colors.green[800] : const Color(0xFF2563EB),
                                side: BorderSide(
                                  color: attachedCvFileName != null ? Colors.green : const Color(0xFF2563EB),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                attachedCvFileName != null ? 'Attached: $attachedCvFileName' : 'No CV attached * (Mandatory)',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: attachedCvFileName != null ? Colors.green[800] : OrbitColors.error,
                                  fontWeight: attachedCvFileName != null ? FontWeight.w600 : FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Supervisor Remarks / Rationale
                        TextField(
                          key: const Key('manual_nominee_remarks_field'),
                          controller: remarksCtrl,
                          inputFormatters: const [UpperCaseTextFormatter()],
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Supervisor Remarks / Rationale (Optional)',
                            hintText: 'Nomination justification or background notes',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Dialog for reviewing proposed nominees before confirmation
  void _openReviewProposedNomineesDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setReviewState) {
          return OrbitWindowModal(
            keyPrefix: 'review_nominees',
            title: 'Review Proposed Nominees',
            subtitle: 'Review assessor nominee details before formal confirmation.',
            titleIcon: Icons.fact_check_outlined,
            versionBadge: 'PROPOSAL DEFENCE',
            statusBadge: '${_nominees.length} Nominees',
            statusBadgeVariant: OrbitBadgeVariant.info,
            normalMaxWidth: 820,
            normalMaxHeight: 740,
            onClose: () => Navigator.of(ctx).pop(),
            footer: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const Key('close_review_dialog_button'),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    key: const Key('confirm_from_review_dialog_button'),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _confirmAssessorNomination();
                    },
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Confirm Assessor Nomination'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
            body: SelectionArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Review nominee details before confirmation. The supervisor proposes nominees; PGC/MJPAU/OUMGC will evaluate and formally appoint the panel.',
                    style: TextStyle(fontSize: 12, color: OrbitColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  if (_nominees.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No nominees to review.')),
                    )
                  else
                    ..._nominees.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final nom = entry.value;
                      final isInternal = nom.institution.toLowerCase().contains('open university') ||
                          nom.institution.toLowerCase() == 'oum' ||
                          nom.institution.toLowerCase().contains('internal oum');
                      final hasEmail = nom.email.trim().isNotEmpty;
                      final hasCv = nom.hasCvAttached;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isInternal ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1),
                            width: isInternal ? 1.5 : 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: const Color(0xFF0F2A4A),
                                  child: Text(
                                    '${idx + 1}',
                                    style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    nom.name,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F2A4A)),
                                  ),
                                ),
                                if (isInternal)
                                  const OrbitBadge(
                                    label: 'INVALID: Internal Academic (External Assessor Required)',
                                    variant: OrbitBadgeVariant.critical,
                                  )
                                else
                                  const OrbitBadge(
                                    label: 'Proposed — Pending Governance Review',
                                    variant: OrbitBadgeVariant.warning,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 16,
                              runSpacing: 6,
                              children: [
                                _buildNomineeDetail('Institution', nom.institution.isNotEmpty ? nom.institution : 'Not specified'),
                                _buildNomineeDetail('Qualification', nom.qualification.isNotEmpty ? nom.qualification : 'Academic Qualification Pending'),
                                _buildNomineeDetail('Domain Expertise', nom.expertise.isNotEmpty ? nom.expertise : 'Business & Management'),
                                _buildNomineeDetail('Academic Category', isInternal ? 'Internal Academic (Disallowed)' : 'External Academic'),
                                _buildNomineeDetail('Email Status', hasEmail ? 'Email Available (${nom.email})' : 'Email Not Provided (OUMGC Follow-up)'),
                                _buildNomineeDetail('Phone Number', nom.phone.isNotEmpty ? nom.phone : 'Not Provided (OUMGC Follow-up)'),
                                _buildNomineeDetail('CV Status', hasCv ? (nom.isCvReused ? 'CV Reused from Directory (${nom.cvFileName})' : 'CV Uploaded (${nom.cvFileName})') : 'CV Pending (OUMGC Follow-up)'),
                                _buildNomineeDetail('Conflict of Interest', 'Cleared — Independent Evaluator (No Conflict Declared)'),
                                _buildNomineeDetail('Governance Status', 'Proposed — Pending Governance Review'),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showNomineeDetailsDialog(ExternalAssessorNominee nominee) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.person_outline, color: Color(0xFF0F2A4A)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                nominee.name,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNomineeDetail('Institution', '${nominee.institution} (${nominee.country})'),
              const SizedBox(height: 8),
              _buildNomineeDetail('Highest Qualification', nominee.qualification),
              const SizedBox(height: 8),
              _buildNomineeDetail('Area of Expertise', nominee.expertise),
              const SizedBox(height: 8),
              _buildNomineeDetail('Official Email', nominee.email.isNotEmpty ? nominee.email : 'Not provided'),
              const SizedBox(height: 8),
              _buildNomineeDetail('Contact Phone', nominee.phone.isNotEmpty ? nominee.phone : 'Not provided'),
              const SizedBox(height: 8),
              _buildNomineeDetail('Nomination Source', nominee.source.label),
              const SizedBox(height: 8),
              _buildNomineeDetail('CV Status', nominee.cvStatusLabel),
              if (nominee.cvFileName != null) ...[
                const SizedBox(height: 4),
                _buildNomineeDetail('CV Document', nominee.cvFileName!),
              ],
              if (nominee.remarks != null && nominee.remarks!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildNomineeDetail('Supervisor Remarks', nominee.remarks!),
              ],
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

  @override
  Widget build(BuildContext context) {
    _normalizeReportState();
    final r = widget.report;
    final reqCount = _requiredNomineeCount;

    return AcademicFormDialogShell(
      badge: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF00C7B5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'FORM PGR12-1',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF091E42)),
        ),
      ),
      title: 'Supervisor Readiness Verification for Proposal Defence Application',
      subtitle: 'Official Academic Supervisor Verification and Endorsement for Proposal Defence',
      defaultWidthFactor: 0.88,
      defaultHeightFactor: 0.90,
      minWidth: 720.0,
      minHeight: 560.0,
      bodyBuilder: (context, constraints) {
        return SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top validation error message banner if any
              if (_validationErrorMessage != null) ...[
                Container(
                  key: const Key('pgr12_1_validation_error_banner'),
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: OrbitSpacing.lg),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFEF4444)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'VERIFICATION & NOMINATION INCOMPLETE',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF991B1B)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _validationErrorMessage!,
                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF7F1D1D), height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
                // Returned for Action / Revision Banner
                if (widget.returnedForActionReason != null && widget.returnedForActionReason!.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: OrbitSpacing.lg),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.assignment_return_outlined, color: Color(0xFFD97706), size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ACTION REQUIRED / REVISION MANDATED',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF92400E)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.returnedForActionReason!,
                                style: const TextStyle(fontSize: 12.5, color: Color(0xFF78350F), height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Read-Only Banner if locked
                if (_effectiveReadOnly) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: OrbitSpacing.lg),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF3B82F6)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.lock_outline, color: Color(0xFF1D4ED8), size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    widget.report.isFormattingChecklistOfficeVerified
                                        ? 'STATUS: READY FOR PGC — READ ONLY'
                                        : 'STATUS: OUMGC VERIFICATION — READ ONLY',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E40AF)),
                                  ),
                                  const SizedBox(width: 8),
                                  const OrbitBadge(label: 'LOCKED', variant: OrbitBadgeVariant.info),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.report.isFormattingChecklistOfficeVerified
                                    ? 'This PGR12-1 submission has reached Ready for PGC and is read-only. Modification of candidate responses, qualitative sections, external assessor nominations, and CV attachments is locked unless formally returned for amendment.'
                                    : 'This PGR12-1 submission has been endorsed and transferred to OUMGC Verification. Supervisory assessment, external assessor nominations, and compliance checklist are locked in read-only mode.',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF1E3A8A), height: 1.35),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Governance Policy Alert if unconfigured
                if (!_isPolicyConfigured) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: OrbitSpacing.lg),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF87171)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  const Text(
                                    'GOVERNANCE CONFIGURATION REQUIRED',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF991B1B)),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDC2626),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'CONFIGURATION REQUIRED',
                                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'The External Assessor nominee policy for programme "${r.programme}" is not yet configured in ProgrammeGovernancePolicy. Drafts may be saved, but final certification and submission are blocked until an authorised administrator configures the programme governance requirement.',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF7F1D1D), height: 1.35),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // PGR03 Research Writing Progress Verification Gate
                Builder(
                  builder: (context) {
                    final candProgress = ResearchWritingProgress.progressForCandidate(r.candidateId);
                    final isVerified = candProgress.isSupervisorVerified;
                    return Container(
                      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
                      padding: const EdgeInsets.all(OrbitSpacing.md),
                      decoration: BoxDecoration(
                        color: isVerified ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: isVerified ? const Color(0xFF86EFAC) : const Color(0xFFFCD34D)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isVerified ? Icons.verified_rounded : Icons.pending_actions_rounded,
                            color: isVerified ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      isVerified
                                          ? 'PGR03 PROPOSAL WRITING PROGRESS VERIFIED'
                                          : 'PREREQUISITE PENDING: PGR03 PROGRESS VERIFICATION REQUIRED',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                        color: isVerified ? const Color(0xFF166534) : const Color(0xFF92400E),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OrbitBadge(
                                      label: candProgress.supervisorVerificationStatus,
                                      variant: isVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isVerified
                                      ? 'Supervisor-verified progress: ${candProgress.progressPercent}% across Chapters 1–3 and formatting. Prerequisite satisfied for PGR12-1 certification.'
                                      : 'Candidate reported progress: ${candProgress.progressPercent}%. Supervisor endorsement of candidate proposal writing progress is mandatory before certifying Form PGR12-1.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isVerified ? const Color(0xFF14532D) : const Color(0xFF78350F),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            key: const Key('pgr12_1_verify_progress_button'),
                            onPressed: () async {
                              await SupervisorProgressVerificationModal.show(
                                context,
                                viewModel: widget.viewModel ?? ApplicationsViewModel(),
                                candidateId: r.candidateId,
                                candidateName: r.candidateName,
                                supervisorName: r.supervisorName,
                              );
                              if (mounted) setState(() {});
                            },
                            icon: Icon(isVerified ? Icons.tune_rounded : Icons.rate_review_outlined, size: 15),
                            label: Text(isVerified ? 'Re-evaluate' : 'Verify Progress Now'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isVerified ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // PART A: Student Background (Read-only)
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.badge_outlined, size: 18, color: Color(0xFF0F2A4A)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text('PART A: CANDIDATE INFORMATION', style: OrbitTypography.sectionTitle()),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            key: const Key('view_submitted_proposal_button'),
                            onPressed: () {
                              Pgr12_1ProposalViewerModal.show(
                                context,
                                candidateName: r.candidateName,
                                candidateId: r.candidateId,
                                applicationId: r.applicationId,
                                programme: r.programme,
                                faculty: r.supervisorAffiliation.isNotEmpty
                                    ? r.supervisorAffiliation
                                    : (r.programme.toLowerCase().contains('education')
                                        ? 'Faculty of Education'
                                        : 'Faculty of Business & Management'),
                                researchTitle: r.researchTitle,
                                documentName: r.proposalDocumentName,
                                isDocumentAvailable: true,
                                proposalFile: _getResolvedProposalFile(),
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
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 24,
                        runSpacing: 10,
                        children: [
                          _buildInfoField('Candidate Name', r.candidateName),
                          _buildInfoField('Matric Number', r.candidateId),
                          _buildInfoField('Programme', r.programme),
                          _buildInfoField('Learning Centre', r.learningCentre),
                          _buildInfoField('IC / Passport', r.icPassportNumber),
                          _buildInfoField('Intake / Semester', '${r.intake} (${r.currentSemester})'),
                          _buildInfoField('Supervisor', r.supervisorName),
                          _buildInfoField('Affiliation', r.supervisorAffiliation),
                          _buildInfoField(
                            'Actual Word Count',
                            (r.candidateActualWordCount == null || r.candidateActualWordCount! <= 0)
                                ? 'Pending Candidate Word Count'
                                : (r.candidateActualWordCount! < 30000
                                    ? '${r.candidateActualWordCount} words (Non-compliant: Min. 30,000 required)'
                                    : '${r.candidateActualWordCount} words (Compliant: Min. 30,000 met · Ref. 30,000–35,000)'),
                          ),
                          _buildInfoField(
                            'Submitted Proposal File',
                            r.proposalDocumentName.isNotEmpty
                                ? r.proposalDocumentName
                                : 'No proposal file uploaded',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TITLE OF RESEARCH PROPOSAL',
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: OrbitColors.textMuted),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              r.researchTitle,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // PROPOSAL FORMATTING CHECKLIST
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.fact_check_outlined, size: 18, color: Color(0xFF0F2A4A)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'PROPOSAL FORMATTING CHECKLIST (For PhD & Doctorate)',
                              style: OrbitTypography.sectionTitle(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      OrbitBadge(
                        label: ((_isFormattingChecklistVerified && _isWordCountValidForPgr12_1()) || widget.report.areAllChecklistItemsVerified || _effectiveReadOnly)
                            ? '13/13 ITEMS VERIFIED'
                            : '${widget.report.verifiedChecklistCount}/13 ITEMS VERIFIED',
                        variant: ((_isFormattingChecklistVerified && _isWordCountValidForPgr12_1()) || widget.report.areAllChecklistItemsVerified || _effectiveReadOnly)
                            ? OrbitBadgeVariant.success
                            : OrbitBadgeVariant.warning,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Authoritative OUM formatting compliance checklist (13 items). The candidate completes declaration during proposal submission, and the supervisor reviews and verifies compliance.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 550),
                            child: Text(
                              ((_isFormattingChecklistVerified && _isWordCountValidForPgr12_1()) || widget.report.areAllChecklistItemsVerified || _effectiveReadOnly)
                                  ? '✓ 13/13 items verified · Verified by ${_formattingChecklistVerifiedBy ?? r.supervisorName} on ${_formattingChecklistVerifiedAt?.toLocal().toString().substring(0, 16) ?? "10/10/2026"}'
                                  : (_effectiveReadOnly
                                      ? 'Authoritative formatting checklist verification locked (Read-Only).'
                                      : (!_isWordCountValidForPgr12_1()
                                          ? 'Verification Incomplete: Item 13 (Research Length Requirement) requires valid candidate word count (30,000–35,000 words). Status: Pending Candidate Word Count.'
                                          : 'Verification Required: Supervisor must review and verify the candidate\'s completed 13-item proposal formatting checklist.')),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: ((_isFormattingChecklistVerified && _isWordCountValidForPgr12_1()) || widget.report.areAllChecklistItemsVerified || _effectiveReadOnly) ? FontWeight.w600 : FontWeight.normal,
                                color: ((_isFormattingChecklistVerified && _isWordCountValidForPgr12_1()) || widget.report.areAllChecklistItemsVerified || _effectiveReadOnly) ? const Color(0xFF166534) : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _showProposalFormattingChecklistDialog,
                            icon: Icon(
                              ((_isFormattingChecklistVerified && _isWordCountValidForPgr12_1()) || _effectiveReadOnly || widget.report.areAllChecklistItemsVerified) ? Icons.visibility_outlined : Icons.verified_outlined,
                              size: 16,
                            ),
                            label: Text(((_isFormattingChecklistVerified && _isWordCountValidForPgr12_1()) || _effectiveReadOnly || widget.report.areAllChecklistItemsVerified) ? 'View Formatting Checklist' : 'Verify Formatting Checklist'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0F2A4A),
                              side: const BorderSide(color: Color(0xFF0F2A4A)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // PART B: Structured Supervisor Report
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.rate_review_outlined, size: 18, color: Color(0xFF0F2A4A)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text('PART B: SUPERVISOR ACADEMIC ASSESSMENT', style: OrbitTypography.sectionTitle()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildSectionInput('1. Overall Assessment', _overallCtrl, 'Assessment of depth, rigor, and readiness for doctoral level...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('2. Problem Statement, Objectives & Research Questions', _problemCtrl, 'Clarity of problem, theoretical/empirical gap, alignment...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('3. Literature Review (Theoretical Framework & Past Research)', _litCtrl, 'Coverage of theories, currency of citations, conceptual grounding...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('4. Methodology (Design, Sampling, Instrumentation, Data Analysis)', _methodCtrl, 'Rigor of research design, validity/reliability, analysis tools...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('5. Overall Presentation (Tables, Citations, Language, Chapter Structure)', _presCtrl, 'Organization, formatting, academic writing quality...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('6. Other Comments (Attitude, Commitment, Consultation Records)', _otherCtrl, 'Candidate responsiveness, meeting attendance, diligence...'),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // PART C: EXTERNAL ASSESSOR NOMINATION (SUPERVISOR PROPOSAL)
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_add_alt_1_outlined, size: 18, color: Color(0xFF0F2A4A)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'PART C: PROPOSED PROPOSAL DEFENCE ASSESSOR NOMINEES',
                              style: OrbitTypography.sectionTitle(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_isPolicyConfigured)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OrbitBadge(
                            label: _isProfessionalDoctorate
                                ? 'At least 2 assessor nominees are required for this programme. You may propose a third nominee. | Complete: $_completeNomineeCount'
                                : 'Approved Panel: ${_requiredAssessors ?? reqCount} ${_requiredAssessors == 1 ? 'Assessor' : 'Assessors'} | Required Nominees: Min $_minimumNominees | Complete: $_completeNomineeCount/$_minimumNominees',
                            variant: _completeNomineeCount >= (_isProfessionalDoctorate ? 2 : (_minimumNominees ?? 1))
                                ? OrbitBadgeVariant.success
                                : OrbitBadgeVariant.warning,
                          ),
                        )
                      else
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: OrbitBadge(
                            label: 'CONFIGURATION REQUIRED',
                            variant: OrbitBadgeVariant.critical,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, size: 16, color: Color(0xFF475569)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _isProfessionalDoctorate
                                    ? 'At least 2 assessor nominees are required for this programme. You may propose a third nominee. Proposal Defence panels are considered by PGC and formally appointed by MJPAU.'
                                    : 'Governance Invariant: The Main Supervisor proposes External Assessor nominee(s). Proposal Defence panels are considered by PGC and formally appointed by MJPAU. Nominee count is policy-driven.',
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155), fontStyle: FontStyle.italic),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Nomination Action Cards (Visible when NOT read-only)
                      if (!_effectiveReadOnly) ...[
                        Container(
                          key: const Key('part_c_nominee_action_box'),
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Proposed Proposal Defence Assessor Nominees',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: OrbitColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              LayoutBuilder(
                                builder: (context, actionConstraints) {
                                  final isCompact = actionConstraints.maxWidth < 640;
                                  final browseBtn = ElevatedButton.icon(
                                    key: const Key('browse_academician_directory_button'),
                                    onPressed: _openAcademicianDirectoryBrowser,
                                    icon: const Icon(Icons.menu_book_outlined, size: 16),
                                    label: const Text('Browse Academician Directory', textAlign: TextAlign.center),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0F2A4A),
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(44),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    ),
                                  );

                                  final addManualBtn = OutlinedButton.icon(
                                    key: const Key('add_external_academic_manually_button'),
                                    onPressed: _openManualExternalAcademicDialog,
                                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                                    label: const Text('Add External Academic Manually', textAlign: TextAlign.center),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF2563EB),
                                      side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                                      minimumSize: const Size.fromHeight(44),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    ),
                                  );

                                  final reviewBtn = OutlinedButton.icon(
                                    key: const Key('review_proposed_nominees_button'),
                                    onPressed: _openReviewProposedNomineesDialog,
                                    icon: const Icon(Icons.fact_check_outlined, size: 16),
                                    label: const Text('Review Proposed Nominees', textAlign: TextAlign.center),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF0F2A4A),
                                      side: const BorderSide(color: Color(0xFF0F2A4A), width: 1.5),
                                      minimumSize: const Size.fromHeight(44),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    ),
                                  );

                                  final confirmBtn = ElevatedButton.icon(
                                    key: const Key('confirm_assessor_nomination_button'),
                                    onPressed: _confirmAssessorNomination,
                                    icon: const Icon(Icons.check_circle_outline, size: 16),
                                    label: const Text('Confirm Assessor Nomination', textAlign: TextAlign.center),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF16A34A),
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(44),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    ),
                                  );

                                  if (isCompact) {
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        browseBtn,
                                        const SizedBox(height: 10),
                                        addManualBtn,
                                        if (_nominees.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          reviewBtn,
                                        ],
                                        if (_nominees.length >= 2) ...[
                                          const SizedBox(height: 10),
                                          confirmBtn,
                                        ],
                                      ],
                                    );
                                  }

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(child: browseBtn),
                                          const SizedBox(width: 12),
                                          Expanded(child: addManualBtn),
                                        ],
                                      ),
                                      if (_nominees.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Expanded(child: reviewBtn),
                                            if (_nominees.length >= 2) ...[
                                              const SizedBox(width: 12),
                                              Expanded(child: confirmBtn),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Nominees Cards List
                      if (_nominees.isEmpty)
                        Container(
                          key: const Key('part_c_empty_state_box'),
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Center(
                            child: Text(
                              'No Proposal Defence Assessor nominees proposed yet.\nUse "Browse Academician Directory" or "Add External Academic Manually" above to nominate assessors.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: OrbitColors.textMuted, fontSize: 13),
                            ),
                          ),
                        )
                      else
                        ..._nominees.asMap().entries.map((entry) {
                          final index = entry.key;
                          final nominee = entry.value;
                          final isDirectory = nominee.isOrbitDirectoryAcademic;
                          final cvLabel = nominee.cvStatusLabel;
                          final isInternal = nominee.institution.toLowerCase().contains('open university') ||
                              nominee.institution.toLowerCase() == 'oum' ||
                              nominee.institution.toLowerCase().contains('internal oum');

                          return Container(
                            key: Key('part_c_nominee_card_$index'),
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isInternal
                                    ? const Color(0xFFEF4444)
                                    : (nominee.hasCvAttached ? const Color(0xFFCBD5E1) : const Color(0xFFFCA5A5)),
                                width: isInternal ? 1.5 : 1.0,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: const Color(0xFF0F2A4A),
                                          child: Text(
                                            '#${index + 1}',
                                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          nominee.name.isNotEmpty ? nominee.name : 'Untitled Nominee',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A)),
                                        ),
                                      ],
                                    ),
                                    Wrap(
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        if (isInternal)
                                          const OrbitBadge(
                                            label: 'INVALID: INTERNAL ACADEMIC DISALLOWED',
                                            variant: OrbitBadgeVariant.critical,
                                          )
                                        else
                                          OrbitBadge(
                                            label: isDirectory ? 'Academic Directory' : 'External Entry',
                                            variant: isDirectory ? OrbitBadgeVariant.info : OrbitBadgeVariant.neutral,
                                          ),
                                        OrbitBadge(
                                          label: cvLabel,
                                          variant: nominee.hasCvAttached ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                                        ),
                                        const OrbitBadge(
                                          label: 'Proposed — Pending Governance Review',
                                          variant: OrbitBadgeVariant.warning,
                                        ),
                                        if (!_effectiveReadOnly)
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                            onPressed: () {
                                              setState(() => _nominees.removeAt(index));
                                              _syncNomineesToReport();
                                            },
                                            tooltip: 'Remove Nominee',
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (isInternal) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: const Color(0xFFFCA5A5)),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.error_outline, size: 16, color: Color(0xFFDC2626)),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Proposal Defence assessors must be External Academics. Please remove this internal nominee to proceed with confirmation.',
                                            style: TextStyle(fontSize: 12, color: Color(0xFFB91C1C), fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                const Divider(height: 1),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 20,
                                  runSpacing: 6,
                                  children: [
                                    _buildNomineeDetail('Institution', '${nominee.institution} (${nominee.country})'),
                                    _buildNomineeDetail('Highest Qualification', nominee.qualification),
                                    _buildNomineeDetail('Domain Expertise', nominee.expertise),
                                    if (nominee.email.isNotEmpty) _buildNomineeDetail('Official Email', nominee.email),
                                    if (nominee.phone.isNotEmpty) _buildNomineeDetail('Phone', nominee.phone),
                                    if (nominee.remarks != null && nominee.remarks!.isNotEmpty)
                                      _buildNomineeDetail('Supervisor Remarks', nominee.remarks!),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: nominee.hasCvAttached ? const Color(0xFFF8FAFC) : const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: nominee.hasCvAttached ? const Color(0xFFE2E8F0) : const Color(0xFFFCA5A5),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        nominee.hasCvAttached
                                            ? (nominee.isCvReused ? Icons.verified_outlined : Icons.attach_file)
                                            : Icons.error_outline,
                                        size: 16,
                                        color: nominee.hasCvAttached ? Colors.green[800] : const Color(0xFFDC2626),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          nominee.hasCvAttached
                                              ? (nominee.isCvReused
                                                  ? 'Curriculum Vitae: Reused from ORBIT Directory (${nominee.cvFileName ?? "Verified Profile CV"})'
                                                  : 'Curriculum Vitae: Uploaded (${nominee.cvFileName})')
                                              : 'Curriculum Vitae: Missing — CV is required for this nominee before PGR12-1 submission.',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: nominee.hasCvAttached ? Colors.green[900] : const Color(0xFF991B1B),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      TextButton.icon(
                                        onPressed: () => _showNomineeDetailsDialog(nominee),
                                        icon: const Icon(Icons.info_outline, size: 14),
                                        label: const Text('View Details', style: TextStyle(fontSize: 11)),
                                      ),
                                      if (nominee.hasCvAttached) ...[
                                        const SizedBox(width: 4),
                                        TextButton.icon(
                                          onPressed: () {
                                            AssessorCvViewerModal.show(
                                              context,
                                              name: nominee.name,
                                              cvFileName: nominee.cvFileName,
                                              institution: nominee.institution,
                                              qualification: nominee.qualification,
                                              expertise: nominee.expertise,
                                              academicProfileId: nominee.academicProfileId,
                                              source: nominee.source,
                                            );
                                          },
                                          icon: const Icon(Icons.description_outlined, size: 14),
                                          label: const Text('View CV', style: TextStyle(fontSize: 11)),
                                        ),
                                      ],
                                      if (!_effectiveReadOnly) ...[
                                        if (!nominee.hasCvAttached) ...[
                                          const SizedBox(width: 4),
                                          ElevatedButton.icon(
                                            onPressed: () async {
                                              final res = await OrbitFileService.pickDocument(
                                                allowedExtensions: ['pdf', 'doc', 'docx'],
                                              );
                                              if (res.isSuccess && res.file != null) {
                                                setState(() {
                                                  nominee.cvFileName = res.file!.name;
                                                  nominee.isCvReused = false;
                                                });
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(
                                                      content: Text('CV attached for ${nominee.name}: ${res.file!.name}'),
                                                      backgroundColor: OrbitColors.success,
                                                    ),
                                                  );
                                                }
                                              }
                                            },
                                            icon: const Icon(Icons.upload_file, size: 14),
                                            label: const Text('Upload CV', style: TextStyle(fontSize: 11)),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(0xFF0F2A4A),
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            ),
                                          ),
                                        ] else ...[
                                          const SizedBox(width: 4),
                                          OutlinedButton.icon(
                                            onPressed: () async {
                                              final res = await OrbitFileService.pickDocument(
                                                allowedExtensions: ['pdf', 'doc', 'docx'],
                                              );
                                              if (res.isSuccess && res.file != null) {
                                                setState(() {
                                                  nominee.cvFileName = res.file!.name;
                                                  nominee.isCvReused = false;
                                                });
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(
                                                      content: Text('CV replaced for ${nominee.name}: ${res.file!.name}'),
                                                      backgroundColor: OrbitColors.blueHorizon,
                                                    ),
                                                  );
                                                }
                                              }
                                            },
                                            icon: const Icon(Icons.sync, size: 14),
                                            label: const Text('Replace CV', style: TextStyle(fontSize: 11)),
                                            style: OutlinedButton.styleFrom(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),

                      // Outbound Email Preview & Outbox (Prototype Dispatch) - Authorised OUMGC Administrator only
                      if (_canViewOutboundEmails && _nominees.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.mail_outline, size: 18, color: Color(0xFF0F2A4A)),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'OUTBOUND EMAIL PREVIEW & OUTBOX (PROTOTYPE DISPATCH)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F2A4A),
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                  const OrbitBadge(
                                    label: 'PROTOTYPE OUTBOX',
                                    variant: OrbitBadgeVariant.info,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ..._nominees.map((nominee) {
                                final hasEmail = nominee.email.trim().isNotEmpty;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: hasEmail ? const Color(0xFFE2E8F0) : const Color(0xFFFED7AA),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            hasEmail ? Icons.mark_email_read_outlined : Icons.mark_email_unread_outlined,
                                            size: 16,
                                            color: hasEmail ? const Color(0xFF2563EB) : const Color(0xFFEA580C),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              nominee.name,
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                                            ),
                                          ),
                                          OrbitBadge(
                                            label: hasEmail ? 'EMAIL QUEUED' : 'CONTACT FOLLOW-UP NOTICE',
                                            variant: hasEmail ? OrbitBadgeVariant.info : OrbitBadgeVariant.warning,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      if (hasEmail) ...[
                                        Text(
                                          'Recipient: ${nominee.email} | Subject: ORBIT Assessor Nomination Consideration — ${widget.report.candidateName}',
                                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Status: Prototype email queued — preview only; no external email was sent.',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.blue[900],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Notice: Nominated for academic consideration only by Main Supervisor (${widget.report.supervisorName}). Not a confirmed appointment until PGC/MJPAU endorsement.',
                                          style: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: Color(0xFF64748B)),
                                        ),
                                      ] else ...[
                                        const Text(
                                          'Official email address not supplied. An OUM Graduate Centre (OUMGC) follow-up task notice will be created to obtain contact details before formal appointment proceedings. Nomination saved.',
                                          style: TextStyle(fontSize: 11.5, color: Color(0xFF9A3412)),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // CERTIFICATION SECTION
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified_user_outlined, size: 18, color: Color(0xFF0F2A4A)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text('SUPERVISOR READINESS CERTIFICATION', style: OrbitTypography.sectionTitle()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'I have read the candidate proposal and hereby certify that:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 8),
                      ...Pgr12_1ReadinessCertification.values.map((cert) {
                        final isSelected = _certification == cert;
                        return InkWell(
                          onTap: _effectiveReadOnly ? null : () => setState(() => _certification = cert),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF0F2A4A).withValues(alpha: 0.05) : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFFE2E8F0),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Radio<Pgr12_1ReadinessCertification>(
                                  value: cert,
                                  groupValue: _certification,
                                  onChanged: _effectiveReadOnly
                                      ? null
                                      : (val) {
                                          if (val != null) setState(() => _certification = val);
                                        },
                                  activeColor: const Color(0xFF0F2A4A),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '[Option ${cert.code}]  ${cert.label}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF334155),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
        footer: LayoutBuilder(
          builder: (context, fConstraints) {
            final r = widget.report;
            final fWidth = fConstraints.maxWidth;
            if (fWidth >= 860) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                child: Row(
                  children: [
                    if (r.submittedAt != null)
                      Expanded(
                        child: Text(
                          'Submitted: ${r.submittedAt!.toLocal().toString().substring(0, 16)} · ${r.digitalSignature ?? ""}',
                          style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    else if (_effectiveReadOnly)
                      Text(
                        _resolveCanonicalStageLabel(),
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.bold),
                      )
                    else
                      const Spacer(),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                    if (!_effectiveReadOnly) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _save(false),
                        icon: const Icon(Icons.save_outlined, size: 16),
                        label: const Text('Save Draft'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        key: const Key('pgr12_1_submit_button'),
                        onPressed: _effectiveReadOnly ? null : () => _save(true),
                        icon: const Icon(Icons.check_circle_outline, size: 16),
                        label: const Text('Certify & Submit (PGR12-1)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F2A4A),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey[300],
                          disabledForegroundColor: Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            } else {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (r.submittedAt != null) ...[
                      Text(
                        'Submitted: ${r.submittedAt!.toLocal().toString().substring(0, 16)} · ${r.digitalSignature ?? ""}',
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                    ] else if (_effectiveReadOnly) ...[
                      Text(
                        _resolveCanonicalStageLabel(),
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Close'),
                        ),
                        if (!_effectiveReadOnly) ...[
                          OutlinedButton.icon(
                            onPressed: () => _save(false),
                            icon: const Icon(Icons.save_outlined, size: 16),
                            label: const Text('Save Draft'),
                          ),
                          ElevatedButton.icon(
                            key: const Key('pgr12_1_submit_button_wide'),
                            onPressed: _effectiveReadOnly ? null : () => _save(true),
                            icon: const Icon(Icons.check_circle_outline, size: 16),
                            label: const Text('Certify & Submit (PGR12-1)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F2A4A),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey[300],
                              disabledForegroundColor: Colors.grey[600],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            }
          },
        ),
      );
  }

  Widget _buildInfoField(String label, String value) {
    return SizedBox(
      width: 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(label, style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          SelectableText(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
        ],
      ),
    );
  }

  Widget _buildNomineeDetail(String label, String value) {
    return SizedBox(
      width: 260,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: OrbitColors.textMuted)),
          const SizedBox(height: 1),
          Text(value, style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildSectionInput(String title, TextEditingController ctrl, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          enabled: !_effectiveReadOnly,
          maxLines: 3,
          style: const TextStyle(fontSize: 12.5, height: 1.4),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
      ],
    );
  }
}

/// Dialog for viewing and verifying the authoritative 13-item Proposal Formatting Checklist
class _ProposalFormattingChecklistDialog extends StatefulWidget {
  const _ProposalFormattingChecklistDialog({
    required this.report,
    required this.isVerified,
    required this.verifiedAt,
    required this.verifiedBy,
    required this.isSubmitted,
    this.isReadOnly = false,
    required this.onVerify,
    this.onItemsUpdated,
    this.resolvedFile,
  });

  final Pgr12_1SupervisorReport report;
  final bool isVerified;
  final DateTime? verifiedAt;
  final String? verifiedBy;
  final bool isSubmitted;
  final bool isReadOnly;
  final void Function(List<ProposalFormattingChecklistItem> items) onVerify;
  final void Function(List<ProposalFormattingChecklistItem> items)? onItemsUpdated;
  final OrbitPlatformFile? resolvedFile;

  @override
  State<_ProposalFormattingChecklistDialog> createState() => _ProposalFormattingChecklistDialogState();
}

class _ProposalFormattingChecklistDialogState extends State<_ProposalFormattingChecklistDialog> {
  late List<ProposalFormattingChecklistItem> _items;
  late Map<int, TextEditingController> _remarkControllers;
  OrbitPlatformFile? _hydratedProposalFile;
  double _splitRatio = 0.50;

  Widget _buildSplitPresetButton(String label, double ratio) {
    final isSelected = (_splitRatio - ratio).abs() < 0.04;
    return InkWell(
      onTap: () => setState(() => _splitRatio = ratio),
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F2A4A) : Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _items = widget.report.formattingChecklistItems.map((i) => i.copyWith()).toList();
    _hydratedProposalFile = widget.resolvedFile ??
        ProposalPayloadRepository.getProposalFileForCandidate(
          widget.report.candidateId,
          applicationId: widget.report.applicationId,
          documentName: widget.report.proposalDocumentName.isNotEmpty
              ? widget.report.proposalDocumentName
              : null,
        );
    if (_hydratedProposalFile == null ||
        _hydratedProposalFile!.bytes == null ||
        _hydratedProposalFile!.bytes!.isEmpty) {
      ProposalPayloadRepository.ensureHydratedAsync(
        widget.report.candidateId,
        applicationId: widget.report.applicationId,
        documentName: widget.report.proposalDocumentName.isNotEmpty
            ? widget.report.proposalDocumentName
            : null,
      ).then((loaded) {
        if (mounted && loaded != null && loaded.bytes != null && loaded.bytes!.isNotEmpty) {
          setState(() {
            _hydratedProposalFile = loaded;
          });
        }
      });
    }
    _normalizeItems();
    _remarkControllers = {
      for (final it in _items)
        it.number: TextEditingController(text: it.supervisorRemarks ?? ''),
    };
  }

  void _normalizeItems() {
    if (!_isWordCountValid) {
      for (final it in _items) {
        if (it.number == 13) {
          it.supervisorStatus = SupervisorItemVerificationStatus.pendingReview;
        }
      }
    }
  }

  @override
  void dispose() {
    for (final ctrl in _remarkControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  bool get _isWordCountValid => isValidPgr12WordCount(
        widget.report.candidateActualWordCount,
        programme: widget.report.programme,
        stage: AcademicStage.proposal,
        intake: widget.report.intake,
      );

  bool get _allVerified {
    if (!_isWordCountValid) return false;
    _normalizeItems();
    return _items.isNotEmpty &&
        _items.every((i) =>
            i.isSupervisorVerified ||
            (i.isOptional &&
                i.supervisorStatus != SupervisorItemVerificationStatus.requiresCorrection));
  }

  int get _verifiedCount {
    _normalizeItems();
    return _items.where((i) => i.isSupervisorVerified).length;
  }

  int get _requiresCorrectionCount => _items.where((i) => i.requiresCorrection).length;

  void _updateItemStatus(ProposalFormattingChecklistItem item, SupervisorItemVerificationStatus newStatus) {
    if (widget.isSubmitted) return;
    if (item.number == 13 &&
        newStatus == SupervisorItemVerificationStatus.verified &&
        !_isWordCountValid) {
      setState(() {
        item.supervisorStatus = SupervisorItemVerificationStatus.pendingReview;
        _normalizeItems();
      });
      final words = widget.report.candidateActualWordCount;
      final msg = (words == null || words <= 0)
          ? 'Cannot verify: Candidate actual proposal word count is missing (compulsory minimum 30,000 words; reference range: 30,000–35,000 words).'
          : 'Cannot verify: Candidate proposal word count ($words words) is below compulsory minimum (30,000 words; reference range: 30,000–35,000 words).';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: OrbitColors.error,
        ),
      );
      return;
    }
    setState(() {
      item.supervisorStatus = newStatus;
      _normalizeItems();
    });
    widget.onItemsUpdated?.call(_items);
  }

  void _verifyAll() {
    if (widget.isSubmitted || widget.isReadOnly) return;
    setState(() {
      for (final it in _items) {
        if (it.number == 13 && !_isWordCountValid) {
          it.supervisorStatus = SupervisorItemVerificationStatus.pendingReview;
          continue;
        }
        it.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      _normalizeItems();
    });
    widget.onItemsUpdated?.call(_items);
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Pending';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildSupervisorStatusChip({
    required ProposalFormattingChecklistItem item,
    required SupervisorItemVerificationStatus targetStatus,
    required String label,
    required IconData icon,
    required Color activeColor,
    required Color activeBg,
    required Color activeBorder,
  }) {
    final isSelected = item.supervisorStatus == targetStatus;
    final isItem13Blocked = item.number == 13 &&
        targetStatus == SupervisorItemVerificationStatus.verified &&
        !_isWordCountValid;
    final isEnabled = !widget.isSubmitted && !widget.isReadOnly && !isItem13Blocked;

    return InkWell(
      onTap: isEnabled ? () => _updateItemStatus(item, targetStatus) : null,
      borderRadius: BorderRadius.circular(4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected ? activeBorder : const Color(0xFFCBD5E1),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? icon : Icons.circle_outlined,
              size: 13,
              color: isSelected ? activeColor : const Color(0xFF64748B),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? activeColor : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _normalizeItems();
    return AcademicFormDialogShell(
      badge: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(Icons.fact_check_outlined, color: Colors.white, size: 18),
      ),
      title: 'PROPOSAL FORMATTING CHECKLIST (For PhD & Doctorate)',
      subtitle: 'Authoritative OUM Format Checklist (For PhD & Doctorate ONLY) — 13 Items',
      defaultWidthFactor: 0.95,
      defaultHeightFactor: 0.86,
      minWidth: 960.0,
      minHeight: 620.0,
      bodyBuilder: (context, constraints) {
        final modalWidth = constraints.maxWidth;
        final effectiveProposalFile = (_hydratedProposalFile != null &&
                _hydratedProposalFile!.bytes != null &&
                _hydratedProposalFile!.bytes!.isNotEmpty)
            ? _hydratedProposalFile!
            : widget.resolvedFile ??
            ProposalPayloadRepository.getProposalFileForCandidate(
              widget.report.candidateId,
              applicationId: widget.report.applicationId,
              documentName: widget.report.proposalDocumentName.isNotEmpty ? widget.report.proposalDocumentName : null,
            );
        return Column(
          children: [
            // Status Banner with 3-Tier Digital Responsibility Chain
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: widget.isVerified ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  modalWidth >= 760
                      ? Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Candidate: ${widget.report.candidateName} (${widget.report.candidateId}) · ${widget.report.programme}',
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Document: ${widget.report.formattingChecklistDocumentName}',
                                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            if (!widget.isSubmitted && !widget.isReadOnly)
                              OutlinedButton.icon(
                                onPressed: _verifyAll,
                                icon: const Icon(Icons.done_all, size: 14),
                                label: const Text('Verify All 13 Items', style: TextStyle(fontSize: 11.5)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF166534),
                                  side: const BorderSide(color: Color(0xFF86EFAC)),
                                  backgroundColor: const Color(0xFFF0FDF4),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                ),
                              ),
                            const SizedBox(width: 8),
                            OrbitBadge(
                              label: (widget.isVerified && _isWordCountValid) || _allVerified || widget.isReadOnly
                                  ? '13/13 ITEMS VERIFIED'
                                  : '$_verifiedCount/13 ITEMS VERIFIED',
                              variant: (widget.isVerified && _isWordCountValid) || _allVerified || widget.isReadOnly
                                  ? OrbitBadgeVariant.success
                                  : OrbitBadgeVariant.warning,
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Candidate: ${widget.report.candidateName} (${widget.report.candidateId}) · ${widget.report.programme}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Document: ${widget.report.formattingChecklistDocumentName}',
                              style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (!widget.isSubmitted && !widget.isReadOnly)
                                  OutlinedButton.icon(
                                    onPressed: _verifyAll,
                                    icon: const Icon(Icons.done_all, size: 14),
                                    label: const Text('Verify All 13 Items', style: TextStyle(fontSize: 11.5)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF166534),
                                      side: const BorderSide(color: Color(0xFF86EFAC)),
                                      backgroundColor: const Color(0xFFF0FDF4),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    ),
                                  ),
                                OrbitBadge(
                                  label: (widget.isVerified && _isWordCountValid) || _allVerified || widget.isReadOnly
                                      ? '13/13 ITEMS VERIFIED'
                                      : '$_verifiedCount/13 ITEMS VERIFIED',
                                  variant: (widget.isVerified && _isWordCountValid) || _allVerified || widget.isReadOnly
                                      ? OrbitBadgeVariant.success
                                      : OrbitBadgeVariant.warning,
                                ),
                              ],
                            ),
                          ],
                        ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.account_tree_outlined, size: 14, color: Color(0xFF0F2A4A)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('Responsibility Chain: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
                              const Text('1. Candidate Declared Compliant (✓)  →  ', style: TextStyle(fontSize: 11, color: Color(0xFF166534), fontWeight: FontWeight.w600)),
                              Text(
                                '2. Supervisor ${widget.isVerified ? "13/13 Items Verified (✓)" : (_allVerified ? "13/13 Items Verified (Ready to Endorse)" : "Review ($_verifiedCount/13 Verified)")}  →  ',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: widget.isVerified ? const Color(0xFF166534) : (_allVerified ? const Color(0xFF2563EB) : const Color(0xFFB45309)),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '3. Office Use Only (${widget.report.isFormattingChecklistOfficeVerified ? "Verified ✓" : "Locked / Pending OUMGC"})',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: widget.report.isFormattingChecklistOfficeVerified ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                                  fontStyle: FontStyle.italic,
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
            const Divider(height: 1),

            // Side-by-Side Proposal Manuscript (PDF) & 13-Item Verification Checklist
            Expanded(
              child: modalWidth >= 800
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Left Pane: Candidate's Uploaded PDF Proposal Manuscript (Adjustable)
                        Expanded(
                          flex: (_splitRatio * 100).round(),
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Color(0xFFF8FAFC),
                              border: Border(
                                right: BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  color: const Color(0xFFF1F5F9),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.picture_as_pdf, size: 16, color: Color(0xFFDC2626)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'PROPOSAL MANUSCRIPT (PDF): ${widget.report.proposalDocumentName.isNotEmpty ? widget.report.proposalDocumentName : (effectiveProposalFile.name.isNotEmpty ? effectiveProposalFile.name : "Proposal Manuscript")}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F2A4A),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      // Frame adjustment preset buttons
                                      Wrap(
                                        spacing: 4,
                                        children: [
                                          _buildSplitPresetButton('40:60', 0.40),
                                          _buildSplitPresetButton('50:50', 0.50),
                                          _buildSplitPresetButton('65:35', 0.65),
                                        ],
                                      ),
                                      if (effectiveProposalFile.bytes != null && effectiveProposalFile.bytes!.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE2E8F0),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            '${(effectiveProposalFile.bytes!.length / 1024).toStringAsFixed(1)} KB',
                                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: OrbitAiWordCountCard(
                                    isProposal: true,
                                    initialWordCount: widget.report.candidateActualWordCount ?? 34400,
                                    programme: widget.report.programme,
                                    showApplyButton: !widget.isSubmitted && !widget.isReadOnly,
                                    applyButtonLabel: 'Apply to Item 13 (Verify Compliance)',
                                    onApplyWordCount: (count) {
                                      final item13 = _items.firstWhere((it) => it.number == 13);
                                      _updateItemStatus(item13, SupervisorItemVerificationStatus.verified);
                                      _remarkControllers[13]?.text =
                                          'AI Body Word Count Verified: $count words (Chapters 1â€“3). Meets ${widget.report.programme} minimum threshold.';
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('AI Verified Word Count ($count words) applied to Checklist Item 13.'),
                                          backgroundColor: OrbitColors.success,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                Expanded(
                                  child: OrbitInAppPdfViewer(
                                    bytes: effectiveProposalFile.bytes,
                                    filename: effectiveProposalFile.name,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Draggable Split Divider
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragUpdate: (details) {
                            setState(() {
                              final newRatio = _splitRatio + (details.primaryDelta ?? 0) / modalWidth;
                              _splitRatio = newRatio.clamp(0.25, 0.75);
                            });
                          },
                          child: MouseRegion(
                            cursor: SystemMouseCursors.resizeColumn,
                            child: Container(
                              width: 12,
                              color: const Color(0xFFE2E8F0),
                              child: Center(
                                child: Container(
                                  width: 4,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF94A3B8),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Right Pane: 13-Item Verification Checklist (Adjustable)
                        Expanded(
                          flex: ((1.0 - _splitRatio) * 100).round(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                color: const Color(0xFFF1F5F9),
                                child: const Row(
                                  children: [
                                    Icon(Icons.checklist_rtl, size: 16, color: Color(0xFF0F2A4A)),
                                    SizedBox(width: 8),
                                    Text(
                                      'VERIFICATION CHECKLIST (13 AUTHORITATIVE ITEMS)',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0F2A4A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              Expanded(
                                child: _buildChecklistListView(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : _buildChecklistListView(),
            ),
          ],
        );
      },

      footer: LayoutBuilder(
        builder: (context, fConstraints) {
            final r = widget.report;
          final fWidth = fConstraints.maxWidth;
          final proposalFile = widget.resolvedFile ??
              ProposalPayloadRepository.getProposalFileForCandidate(
                widget.report.candidateId,
                applicationId: widget.report.applicationId,
                documentName: widget.report.proposalDocumentName.isNotEmpty ? widget.report.proposalDocumentName : null,
              );
          final bool hasIdentityMismatch = proposalFile.hasIdentityMismatch;
          final bool canEndorse = !widget.isSubmitted &&
              !widget.isReadOnly &&
              _allVerified &&
              _isWordCountValid &&
              !hasIdentityMismatch;

          Widget statusMessage() {
            if (hasIdentityMismatch) {
              return Row(
                children: [
                  const Icon(Icons.gpp_bad_rounded, size: 16, color: Color(0xFFDC2626)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      proposalFile.detectedConflictingMarker != null && proposalFile.detectedConflictingMarker!.isNotEmpty
                          ? 'Uploaded proposal identity mismatch: Conflicting marker "${proposalFile.detectedConflictingMarker}" detected · Approval blocked until correct candidate file is uploaded'
                          : 'Uploaded proposal identity mismatch · Approval blocked until correct candidate file is uploaded',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            } else if (!_isWordCountValid) {
              final words = widget.report.candidateActualWordCount;
              final text = (words == null || words <= 0)
                  ? 'Item 13: Pending Candidate Word Count · Word count required for verification'
                  : 'Item 13: Proposal word count ($words words) below compulsory minimum · 30,000 words required';
              return Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFFB45309)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFFB45309), fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            } else if (widget.isVerified || widget.isReadOnly) {
              return Row(
                children: [
                  const Icon(Icons.verified, size: 16, color: Color(0xFF16A34A)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '13/13 items verified · Endorsed by ${widget.verifiedBy ?? widget.report.supervisorName} on ${_formatDate(widget.verifiedAt)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF166534)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            } else if (_requiresCorrectionCount > 0) {
              return Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFFB45309)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$_requiresCorrectionCount item(s) require candidate correction · Endorsement blocked',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFFB45309), fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            } else if (!_allVerified) {
              return Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: Color(0xFF475569)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$_verifiedCount of ${_items.length} items verified · All 13 items must be Verified before endorsement',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            } else {
              return const Row(
                children: [
                  Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF16A34A)),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'All 13 items verified · Ready for official supervisor endorsement',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF166534), fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            }
          }

          if (fWidth >= 700) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Expanded(child: statusMessage()),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                  if (!widget.isReadOnly) ...[
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: canEndorse
                          ? () {
                              widget.onVerify(_items);
                              Navigator.of(context).pop();
                            }
                          : null,
                      icon: const Icon(Icons.verified, size: 15),
                      label: const Text('Endorse & Save Verification'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF166534),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFE2E8F0),
                        disabledForegroundColor: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ],
              ),
            );
          } else {
            return Container(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  statusMessage(),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                      if (!widget.isReadOnly) ...[
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: canEndorse
                              ? () {
                                  widget.onVerify(_items);
                                  Navigator.of(context).pop();
                                }
                              : null,
                          icon: const Icon(Icons.verified, size: 15),
                          label: const Text('Endorse & Save'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF166534),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFE2E8F0),
                            disabledForegroundColor: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildChecklistListView() {
    return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, idx) {
                  final item = _items[idx];
                  final ctrl = _remarkControllers[item.number]!;

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: item.requiresCorrection
                          ? const Color(0xFFFFFBEB)
                          : (item.isSupervisorVerified ? const Color(0xFFF8FAFC) : Colors.white),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: item.requiresCorrection
                            ? const Color(0xFFF59E0B)
                            : (item.isSupervisorVerified ? const Color(0xFFBBF7D0) : const Color(0xFFE2E8F0)),
                        width: item.requiresCorrection ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: item.isSupervisorVerified
                                    ? const Color(0xFF16A34A)
                                    : (item.requiresCorrection ? const Color(0xFFD97706) : const Color(0xFF0F2A4A)),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${item.number}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.item,
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                                        ),
                                      ),
                                      if (item.isOptional)
                                        const OrbitBadge(
                                          label: 'RECOMMENDED',
                                          variant: OrbitBadgeVariant.neutral,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.specification,
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF475569), height: 1.3),
                                  ),
                                  if (item.number == 13) ...[
                                    const SizedBox(height: 8),
                                    Builder(
                                      builder: (context) {
                                        final req = ResearchLengthPolicy.getRequirement(
                                          programme: widget.report.programme,
                                          stage: AcademicStage.proposal,
                                          intake: widget.report.intake,
                                        );
                                        final actual = req.unit == ResearchLengthUnit.words
                                            ? widget.report.candidateActualWordCount
                                            : widget.report.candidateActualPageCount;
                                        final assessment = req.assess(actual);

                                        Color statusColor;
                                        Color statusBg;
                                        Color statusBorder;
                                        IconData statusIcon;

                                        switch (assessment) {
                                          case ResearchLengthAssessment.withinRange:
                                            statusColor = const Color(0xFF166534);
                                            statusBg = const Color(0xFFDCFCE7);
                                            statusBorder = const Color(0xFF86EFAC);
                                            statusIcon = Icons.check_circle_outline;
                                            break;
                                          case ResearchLengthAssessment.aboveMaximum:
                                            // Word counts of 30,000 and above are accepted; 30,000-35,000 is reference range only.
                                            statusColor = const Color(0xFF166534);
                                            statusBg = const Color(0xFFDCFCE7);
                                            statusBorder = const Color(0xFF86EFAC);
                                            statusIcon = Icons.check_circle_outline;
                                            break;
                                          case ResearchLengthAssessment.belowMinimum:
                                            statusColor = const Color(0xFFB91C1C);
                                            statusBg = const Color(0xFFFEE2E2);
                                            statusBorder = const Color(0xFFFCA5A5);
                                            statusIcon = Icons.warning_amber_rounded;
                                            break;
                                          case ResearchLengthAssessment.notRecorded:
                                            statusColor = const Color(0xFFB45309);
                                            statusBg = const Color(0xFFFEF3C7);
                                            statusBorder = const Color(0xFFFCD34D);
                                            statusIcon = Icons.help_outline_rounded;
                                            break;
                                        }

                                        final labelUnit = req.unit == ResearchLengthUnit.words ? 'Actual Word Count' : 'Actual Page Count';
                                        final unitSuffix = req.unit == ResearchLengthUnit.words ? 'words' : 'pages';

                                        return Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: const Color(0xFFCBD5E1)),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  const Text(
                                                    'Required: ',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF0F2A4A),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Text(
                                                      req.formattedSpecification,
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        color: Color(0xFF334155),
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Wrap(
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                spacing: 8,
                                                runSpacing: 4,
                                                children: [
                                                  Text(
                                                    '$labelUnit: ',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF0F2A4A),
                                                    ),
                                                  ),
                                                  Text(
                                                    (actual != null && actual > 0) ? '$actual $unitSuffix' : 'Pending Candidate Word Count',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w600,
                                                      color: (actual != null && actual > 0)
                                                          ? const Color(0xFF0F2A4A)
                                                          : const Color(0xFFB45309),
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: statusBg,
                                                      borderRadius: BorderRadius.circular(4),
                                                      border: Border.all(color: statusBorder),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(statusIcon, size: 12, color: statusColor),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          assessment == ResearchLengthAssessment.belowMinimum
                                                              ? 'Below Minimum (Min. 30,000 words required) · Requires Correction / Non-Compliant'
                                                              : (assessment == ResearchLengthAssessment.aboveMaximum
                                                                  ? 'Compliant · Above Reference Range (Accepted)'
                                                                  : (assessment == ResearchLengthAssessment.notRecorded || !isValidPgr12WordCount(actual)
                                                                      ? 'Pending Candidate Word Count · Candidate Action Required'
                                                                      : 'Within Required Range · Compliant (Accepted)')),
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.bold,
                                                            color: statusColor,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              if (actual == null || actual <= 0) ...[
                                                const SizedBox(height: 4),
                                                  const Text(
                                                    'Note: Candidate actual word count is required (compulsory minimum 30,000 words; reference range: 30,000–35,000 words). Form cannot be endorsed while word count is pending.',
                                                    style: TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: Color(0xFFB45309)),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          );
                                        },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // 3-Tier Digital Workflow Bar
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Candidate Declaration Badge
                            Builder(
                              builder: (context) {
                                final isInvalidWordCount = item.number == 13 && !_isWordCountValid;
                                if (isInvalidWordCount) {
                                  final words = widget.report.candidateActualWordCount;
                                  final label = (words == null || words <= 0)
                                      ? 'Candidate: Pending Candidate Word Count'
                                      : 'Candidate: Non-Compliant ($words words)';
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: const Color(0xFFFCD34D)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.pending_outlined, size: 11, color: Color(0xFFD97706)),
                                        const SizedBox(width: 4),
                                        Text(
                                          label,
                                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFFB45309)),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0FDF4),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: const Color(0xFF86EFAC)),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle_outline, size: 11, color: Color(0xFF16A34A)),
                                      SizedBox(width: 4),
                                      Text(
                                        'Candidate: Compliant (Declared)',
                                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF166534)),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            // Supervisor Verification Status Chips
                            _buildSupervisorStatusChip(
                              item: item,
                              targetStatus: SupervisorItemVerificationStatus.verified,
                              label: 'Verified',
                              icon: Icons.check_circle,
                              activeColor: const Color(0xFF166534),
                              activeBg: const Color(0xFFDCFCE7),
                              activeBorder: const Color(0xFF86EFAC),
                            ),
                            _buildSupervisorStatusChip(
                              item: item,
                              targetStatus: SupervisorItemVerificationStatus.requiresCorrection,
                              label: 'Requires Correction',
                              icon: Icons.error_outline,
                              activeColor: const Color(0xFFB45309),
                              activeBg: const Color(0xFFFEF3C7),
                              activeBorder: const Color(0xFFFCD34D),
                            ),
                            _buildSupervisorStatusChip(
                              item: item,
                              targetStatus: SupervisorItemVerificationStatus.pendingReview,
                              label: 'Pending Review',
                              icon: Icons.hourglass_empty,
                              activeColor: const Color(0xFF475569),
                              activeBg: const Color(0xFFF1F5F9),
                              activeBorder: const Color(0xFFCBD5E1),
                            ),
                            // Separate locked Office Use Only Tier
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: item.isOfficeVerified ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: item.isOfficeVerified ? const Color(0xFF93C5FD) : const Color(0xFFCBD5E1)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    item.isOfficeVerified ? Icons.verified : Icons.lock_outline,
                                    size: 11,
                                    color: item.isOfficeVerified ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.isOfficeVerified ? 'Office: Verified' : 'Office Use Only (Locked)',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: item.isOfficeVerified ? const Color(0xFF1E40AF) : const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        // Supervisor Remark input when Requires Correction is selected
                        if (item.requiresCorrection) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: ctrl,
                            enabled: !widget.isSubmitted && !widget.isReadOnly,
                            onChanged: (val) {
                              item.supervisorRemarks = val;
                              widget.onItemsUpdated?.call(_items);
                            },
                            decoration: InputDecoration(
                              labelText: 'Supervisor Remark (Required for Correction)',
                              labelStyle: const TextStyle(fontSize: 11, color: Color(0xFFB45309), fontWeight: FontWeight.bold),
                              hintText: 'Specify exact formatting correction required for candidate...',
                              hintStyle: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              prefixIcon: const Icon(Icons.edit_note, size: 18, color: Color(0xFFB45309)),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: const BorderSide(color: Color(0xFFF59E0B)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: const BorderSide(color: Color(0xFFF59E0B)),
                              ),
                            ),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
  }
}
