import '../models/assessment_attempt_models.dart';
import '../registries/organisational_assignment_resolver.dart';
import '../registries/programme_registry.dart';
import 'supervision_resolver.dart';

/// Workflow Relationship Resolver for ORBIT.
///
/// Resolves ApplicationCase, ResearchAssessmentAttempt, and PanelAppointment
/// relationships. Enforces PGR12 stage-based locking at the business-logic layer.
///
/// INVARIANTS ENFORCED:
/// - PGR12 stage-based locking: supervisor cannot edit after facultyReview.
/// - PGR12-1 conflict routing: Supervisor == PD → Dean verifies.
/// - PGR12-2: zero Supervisor Examiner nominations (strict).
/// - Assessment attempt sequence: attemptNo is data-driven (1, 2, 3...).
///
/// Reference: ORBIT_SYSTEM_ARCHITECTURE.md §6.3, §11.3
class WorkflowRelationshipResolver {
  const WorkflowRelationshipResolver._();

  // ===========================================================================
  // PGR12 STAGE LOCKING
  // ===========================================================================

  /// Set of ApplicationCase stages where the Supervisor MAY edit the case.
  ///
  /// All stages NOT in this set are LOCKED for supervisor mutation.
  /// Business logic enforced here — UI read-only rendering is supplementary.
  static const Set<String> supervisorEditableStages = {
    'draft',
    'returnedForAction',
    'returnedForAmendment',
  };

  /// Returns true if a supervisor is permitted to edit the given ApplicationCase.
  ///
  /// This is the canonical business-logic guard.
  /// Do NOT rely solely on UI rendering to enforce this.
  static bool canSupervisorEditCase(String applicationCaseStage) {
    return supervisorEditableStages.contains(applicationCaseStage);
  }

  /// Returns true if a supervisor is permitted to call endorseSupervisorReadiness.
  ///
  /// Guards against overwriting a later-stage case back to facultyReview.
  /// Supervisor may only endorse if stage is in the editable set.
  static bool canEndorseReadiness(String currentStage) {
    return canSupervisorEditCase(currentStage);
  }

  // ===========================================================================
  // PGR12 VERIFICATION ROUTING
  // ===========================================================================

  /// Resolves the verifier academicId for a PGR12 application case.
  ///
  /// Routes via canonical OrganisationalAssignmentResolver:
  ///   - Supervisor != Programme Director → Programme Director verifies.
  ///   - Supervisor == Programme Director → Faculty Dean verifies [CONFLICT].
  ///
  /// Uses programmeId to resolve the Programme Director and Faculty Dean.
  /// Never uses display names as routing keys.
  static String resolveVerifierAcademicId({
    required String supervisorAcademicId,
    required String programmeId,
  }) {
    return OrganisationalAssignmentResolver.resolvePgr12Verifier(
      supervisorAcademicId: supervisorAcademicId,
      programmeId: programmeId,
    );
  }

  // ===========================================================================
  // ASSESSMENT ATTEMPT HELPERS
  // ===========================================================================

  /// Returns the next attempt number for a candidate's assessment type.
  ///
  /// Given a list of existing attempts, the next attempt is max(attemptNo) + 1.
  /// If no existing attempts, the next is 1 (initial attempt).
  static int resolveNextAttemptNumber(
    List<ResearchAssessmentAttempt> existingAttempts,
    AssessmentType assessmentType,
  ) {
    final relevant = existingAttempts
        .where((a) => a.assessmentType == assessmentType)
        .toList();
    if (relevant.isEmpty) return 1;
    return relevant.map((a) => a.attemptNo).reduce((a, b) => a > b ? a : b) +
        1;
  }

  /// Creates a new repeat assessment attempt linked to the previous attempt.
  ///
  /// Enforces invariant: Candidate record is never duplicated.
  /// Only a new ResearchAssessmentAttempt is created with:
  ///   - attemptNo = previousAttempt.attemptNo + 1
  ///   - previousAttemptId = previousAttempt.assessmentAttemptId
  static ResearchAssessmentAttempt createRepeatAttempt({
    required String newAttemptId,
    required ResearchAssessmentAttempt previousAttempt,
    required String applicationCaseId,
  }) {
    return ResearchAssessmentAttempt(
      assessmentAttemptId: newAttemptId,
      candidateId: previousAttempt.candidateId,
      applicationCaseId: applicationCaseId,
      assessmentType: previousAttempt.assessmentType,
      attemptNo: previousAttempt.attemptNo + 1,
      previousAttemptId: previousAttempt.assessmentAttemptId,
      createdAt: DateTime.now(),
    );
  }

  // ===========================================================================
  // DOCTORAL SCOPE FILTER FOR PGR12 QUEUES
  // ===========================================================================

  /// Returns the PGR12-1 relevant stages for supervisor queue display.
  ///
  /// The PGR12-1 queue for a supervisor consists of:
  ///   - Authenticated Supervisor's active doctoral supervisees' ApplicationCases
  ///   - Filtered to PGR12-1 type (Proposal Defence)
  ///   - Further filtered by lifecycle relevance
  static const Set<String> pgr121RelevantStages = {
    'draft',
    'returnedForAction',
    'returnedForAmendment',
    'facultyReview',
    'oumgcVerification',
    'readyForPgc',
    'submittedToPgc',
    'pgcConsideration',
    'mjpauApproved',
    'assessorAppointed',
    'readingPeriod',
    'sessionScheduled',
    'sessionConducted',
    'correctionInProgress',
    'reviewerAppointed',
    'correctionApproved',
  };

  /// Returns the PGR12-2 relevant stages for supervisor queue display.
  static const Set<String> pgr122RelevantStages = {
    'draft',
    'returnedForAction',
    'returnedForAmendment',
    'facultyReview',
    'oumgcVerification',
    'readyForPgc',
    'submittedToPgc',
    'pgcConsideration',
    'mjpauApproved',
    'examinerAppointed',
    'readingPeriod',
    'sessionScheduled',
    'sessionConducted',
    'correctionInProgress',
    'reviewerAppointed',
    'correctionApproved',
  };

  // ===========================================================================
  // PANEL APPOINTMENT
  // ===========================================================================

  /// Canonical panel roles in an assessment.
  static const Set<String> proposalDefencePanelRoles = {
    'ASSESSOR',
    'CHAIRPERSON',
  };

  static const Set<String> vivaVocePanelRoles = {
    'EXAMINER',
    'CHAIRPERSON',
  };

  static const Set<String> reviewerRole = {
    'REVIEWER',
  };

  /// Validates that a PGR12-2 case has zero Supervisor-nominated Examiners.
  ///
  /// The strict invariant: Supervisor proposes ZERO Examiner nominees
  /// in PGR12-2. Examiners are appointed centrally by OUMGC/MJPAU.
  ///
  /// Returns true if the case correctly has zero examiner nominations from Supervisor.
  static bool validateZeroSupervisorExaminerNominations(
    int supervisorNominatedExaminerCount,
  ) {
    return supervisorNominatedExaminerCount == 0;
  }

  // ===========================================================================
  // SUPERVISION SCOPE FOR PGR12 QUEUES
  // ===========================================================================

  /// Returns doctoral supervisee candidateIds for the given supervisor.
  ///
  /// Used to filter ApplicationCase queues to the supervisor's canonical scope.
  static List<String> getDoctoralSuperviseeIds(String supervisorAcademicId) {
    return SupervisionResolver.getActiveDoctorialSupervisees(supervisorAcademicId)
        .map((a) => a.candidateId)
        .toList();
  }

  // ===========================================================================
  // PROGRAMME RESOLUTION
  // ===========================================================================

  /// Resolves the owning Faculty ID for a given Programme ID.
  /// Used for budget resolution chain and Dean conflict routing.
  static String? resolveFacultyForProgramme(String programmeId) {
    return ProgrammeRegistry.getById(programmeId)?.owningFacultyId;
  }

  // ===========================================================================
  // CANONICAL ATTEMPT & PANEL QUERIES
  // ===========================================================================

  /// Seeded assessment attempts for canonical candidates (Phase 2B).
  static final List<ResearchAssessmentAttempt> _canonicalAttempts = [
    // Chong Mei Ling — Proposal Defence (First attempt — Minor Correction)
    ResearchAssessmentAttempt(
      assessmentAttemptId: 'ATT-CHONG-MEI-PD-1',
      candidateId: 'CAND-CHONG-MEI-LING',
      applicationCaseId: 'APP-CHONG-MEI-PGR12-1',
      assessmentType: AssessmentType.proposalDefence,
      attemptNo: 1,
      createdAt: DateTime(2023, 9, 1),
      submittedAt: DateTime(2023, 9, 20),
      outcomeCode: 'PD-MINOR',
    ),
  ];

  /// Returns all assessment attempts for a given candidate.
  static List<ResearchAssessmentAttempt> getAssessmentAttemptsForCandidate(
    String candidateId,
  ) {
    return _canonicalAttempts
        .where((a) => a.candidateId == candidateId)
        .toList();
  }

  /// Canonical panel appointments for assessment attempts.
  static final List<PanelAppointment> _canonicalPanelAppointments = [
    PanelAppointment(
      panelAppointmentId: 'PANEL-ATT-CHONG-01',
      assessmentAttemptId: 'ATT-CHONG-MEI-PD-1',
      academicId: 'ACAD-PROF-ZULKIFLI',
      panelRole: PanelRole.assessor,
      appointmentStatus: PanelAppointmentStatus.acceptedByAcademic,
      isExternal: true,
      appointedAt: DateTime(2023, 10, 1),
      acceptedAt: DateTime(2023, 10, 3),
    ),
    PanelAppointment(
      panelAppointmentId: 'PANEL-ATT-CHONG-02',
      assessmentAttemptId: 'ATT-CHONG-MEI-PD-1',
      academicId: 'ACAD-DR-CHOO',
      panelRole: PanelRole.chairperson,
      appointmentStatus: PanelAppointmentStatus.acceptedByAcademic,
      isExternal: false,
      appointedAt: DateTime(2023, 10, 1),
      acceptedAt: DateTime(2023, 10, 2),
    ),
  ];

  /// Returns all panel appointments for a given assessment attempt.
  static List<PanelAppointment> getPanelAppointmentsForAttempt(
    String assessmentAttemptId,
  ) {
    return _canonicalPanelAppointments
        .where((p) => p.assessmentAttemptId == assessmentAttemptId)
        .toList();
  }

  /// Invariant: PGR12-2 Viva Voce strictly disallows Supervisor Examiner nominations.
  /// Only PGR12-1 permits Supervisor Assessor nominations.
  static bool isSupervisorExaminerNominationAllowed(String applicationType) {
    final clean = applicationType.toUpperCase().replaceAll('-', '').replaceAll(' ', '');
    if (clean.contains('PGR122') || clean.contains('VIVA')) {
      return false;
    }
    return true;
  }
}

