import '../models/assessment_attempt_models.dart';
import '../models/faculty_models.dart';
import '../models/payment_policy_models.dart';
import '../models/programme_models.dart';
import '../models/supervision_models.dart';
import '../registries/academic_registry.dart';
import '../registries/faculty_registry.dart';
import '../registries/programme_registry.dart';
import 'analytics_scope_resolver.dart';
import 'supervision_resolver.dart';
import 'workflow_relationship_resolver.dart';


/// Canonical Compatibility Adapter for ORBIT.
///
/// Serves as the transitional bridge connecting legacy view models, mock
/// data, and UI components to the unified Canonical System Architecture.
///
/// Invariants Enforced:
/// - Candidate -> Programme -> Owning Faculty derivation
/// - One Academic identity with distinct role assignments
/// - Doctoral-only V1 supervision scope
/// - Grace Wong Ling exclusion from Prof. Hamzah's doctoral workspace
/// - Supervisor capacity maxima (Prof: 50, Assoc Prof: 45, Senior Lect: 40, Lect: 20)
/// - PGR12 stage-locking at the business-logic layer
/// - PGR12-1 conflict routing: Supervisor == PD -> Dean verifies
/// - PGR12-2: strictly zero supervisor examiner nominations
/// - Universal Budget Code: '611004' with Faculty-derived Cost Centres
///
/// Reference: ORBIT_SYSTEM_ARCHITECTURE.md §13 (Backward Compatibility Strategy)
class CanonicalCompatibilityAdapter {
  const CanonicalCompatibilityAdapter._();

  // ===========================================================================
  // 1. CANDIDATE -> PROGRAMME -> FACULTY DERIVATION
  // ===========================================================================

  /// Derives the Owning Faculty ID for a given Programme code or ID.
  /// Candidate Faculty must NEVER be stored independently.
  static String? deriveOwningFacultyId(String programmeCodeOrId) {
    final prog = ProgrammeRegistry.getById(programmeCodeOrId) ??
        ProgrammeRegistry.getByCode(programmeCodeOrId);
    return prog?.owningFacultyId;
  }

  /// Resolves a canonical Faculty entity from any code or alias string.
  static Faculty? resolveFaculty(String facultyCodeOrAlias) {
    return FacultyRegistry.getById(facultyCodeOrAlias) ??
        FacultyRegistry.getByCode(facultyCodeOrAlias);
  }

  /// Resolves a canonical Programme entity from any code or alias string.
  static Programme? resolveProgramme(String programmeCodeOrAlias) {
    return ProgrammeRegistry.getById(programmeCodeOrAlias) ??
        ProgrammeRegistry.getByCode(programmeCodeOrAlias);
  }


  /// Checks if a programme is doctoral (Level 6).
  static bool isDoctoralProgramme(String programmeCodeOrId) {
    final prog = resolveProgramme(programmeCodeOrId);
    return prog?.programmeLevelCode == 6;
  }

  /// Checks if a candidate is in a doctoral programme.
  static bool isDoctoralCandidate(String candidateId) {
    // In Phase 2B seeded via candidate level map in SupervisionResolver
    return SupervisionResolver.isSuperviseeOf(
          AcademicRegistry.profHamzah.academicId,
          candidateId,
        ) ||
        candidateId == 'CAND-AHMAD-RAZAK' ||
        candidateId == 'CAND-CHONG-MEI-LING' ||
        candidateId == 'CAND-KAVITHA-RAJAN' ||
        candidateId == 'CAND-SITI-HAJAR-OSMAN';
  }

  // ===========================================================================
  // 2. ACADEMIC IDENTITY & ROLES
  // ===========================================================================

  /// Resolves the Primary Faculty ID for an Academic.
  static String? resolvePrimaryFacultyForAcademic(String academicId) {
    return AcademicRegistry.getPrimaryFacultyId(academicId);
  }

  /// Resolves supervision capacity for an Academic.
  static SupervisionCapacityResult resolveSupervisorCapacity(
    String academicId,
  ) {
    return SupervisionResolver.getSupervisorCapacity(academicId);
  }

  /// Returns active doctoral supervisee appointments for a supervisor.
  static List<SupervisionAppointment> getActiveDoctoralSupervisees(
    String supervisorAcademicId,
  ) {
    return SupervisionResolver.getActiveDoctorialSupervisees(
      supervisorAcademicId,
    );
  }

  /// Verifies that Grace Wong Ling is excluded from the given supervisor's workspace.
  static bool isGraceWongExcludedFromSupervisor(String supervisorAcademicId) {
    return !SupervisionResolver.isSuperviseeOf(
      supervisorAcademicId,
      'CAND-GRACE-WONG-LING',
    );
  }

  // ===========================================================================
  // 3. WORKFLOW & PGR12 GOVERNANCE
  // ===========================================================================

  /// Resolves the canonical PGR12 verifier academicId.
  /// Enforces conflict of interest: if Supervisor == PD, Dean verifies.
  static String resolvePgr12Verifier({
    required String supervisorAcademicId,
    required String programmeId,
  }) {
    return WorkflowRelationshipResolver.resolveVerifierAcademicId(
      supervisorAcademicId: supervisorAcademicId,
      programmeId: programmeId,
    );
  }

  /// Canonical set of ApplicationCase stage names where Supervisor mutation is permitted.
  static const Set<String> canonicalSupervisorEditableStages =
      WorkflowRelationshipResolver.supervisorEditableStages;

  /// Returns true if the supervisor is permitted to edit a case at the given stage.
  static bool canSupervisorEditCase(String stage) {
    return WorkflowRelationshipResolver.canSupervisorEditCase(stage);
  }

  /// Evaluates whether an operational stage string is supervisor-editable.
  /// Strictly: draft, returnedForAction, returnedForAmendment.
  static bool isSupervisorEditableStage(String stage) {
    return WorkflowRelationshipResolver.canSupervisorEditCase(stage);
  }

  /// Evaluates whether supervisor endorsement is permitted at the given stage,
  /// incorporating backwards compatibility for legacy Wave 1 candidate submissions.
  ///
  /// CANONICAL RULE:
  /// Supervisor editable stages are strictly: draft, returnedForAction, returnedForAmendment.
  ///
  /// LEGACY WAVE 1 COMPATIBILITY:
  /// In Wave 1 mock workflows, candidates submitted directly to 'supervisorVerification'.
  /// This adapter bridges legacy 'supervisorVerification' specifically as an upstream
  /// pre-endorsement operational state without redefining the canonical editable stage set.
  static bool isEndorsementPermittedWithLegacyCompatibility(String stage) {
    if (isSupervisorEditableStage(stage)) return true;
    return stage == 'supervisorVerification';
  }

  /// Returns true if supervisor readiness endorsement is permitted at current stage.
  static bool canEndorseReadiness(String currentStage) {
    return WorkflowRelationshipResolver.canEndorseReadiness(currentStage);
  }

  /// Validates the PGR12-2 invariant: zero supervisor examiner nominations.
  static bool validateZeroSupervisorExaminerNominations(int nomineeCount) {
    return WorkflowRelationshipResolver.validateZeroSupervisorExaminerNominations(
      nomineeCount,
    );
  }

  // ===========================================================================
  // 4. RESEARCH ATTEMPTS & REPEAT CYCLES
  // ===========================================================================

  /// Resolves the next data-driven attempt number for an assessment.
  static int resolveNextAttemptNumber(
    List<ResearchAssessmentAttempt> existingAttempts,
    AssessmentType type,
  ) {
    return WorkflowRelationshipResolver.resolveNextAttemptNumber(
      existingAttempts,
      type,
    );
  }

  /// Creates a linked repeat attempt for a resubmission cycle.
  static ResearchAssessmentAttempt createRepeatAttempt({
    required String newAttemptId,
    required ResearchAssessmentAttempt previousAttempt,
    required String applicationCaseId,
  }) {
    return WorkflowRelationshipResolver.createRepeatAttempt(
      newAttemptId: newAttemptId,
      previousAttempt: previousAttempt,
      applicationCaseId: applicationCaseId,
    );
  }

  // ===========================================================================
  // 5. BUDGET & PAYMENT CHAIN RESOLUTION
  // ===========================================================================

  /// Universal Budget Code
  static const String universalBudgetCode = '611004';

  /// Resolves operating Cost Centre for a Faculty ID.
  static String resolveCostCentreForFaculty(String facultyId) {
    final faculty = FacultyRegistry.getById(facultyId);
    return faculty?.costCentreCode ?? '5410';
  }

  /// Resolves operating Cost Centre for a Programme ID.
  static String resolveCostCentreForProgramme(String programmeId) {
    final facultyId = deriveOwningFacultyId(programmeId);
    if (facultyId == null) return '5410';
    return resolveCostCentreForFaculty(facultyId);
  }

  /// Creates a canonical PaymentRecord with full relational integrity.
  static PaymentRecord buildPaymentRecord({
    required String paymentRecordId,
    required String academicId,
    required String appointmentId,
    required String candidateId,
    required String programmeId,
    required String policyRoleName,
    required double honorariumAmount,
    PaymentRecordStatus recordStatus = PaymentRecordStatus.appointmentRegistered,
    DateTime? createdAt,
  }) {
    final facultyId = deriveOwningFacultyId(programmeId) ?? 'FAC-FoE';
    final costCentre = resolveCostCentreForFaculty(facultyId);
    final budgetAccountId = 'ACC-$facultyId-$universalBudgetCode';

    return PaymentRecord(
      paymentRecordId: paymentRecordId,
      academicId: academicId,
      appointmentId: appointmentId,
      candidateId: candidateId,
      programmeId: programmeId,
      facultyId: facultyId,
      budgetAccountId: budgetAccountId,
      policyRoleName: policyRoleName,
      honorariumAmount: honorariumAmount,
      recordStatus: recordStatus,
      costCentreCode: costCentre,
      budgetCode: universalBudgetCode,
      createdAt: createdAt ?? DateTime.now(),
    );
  }

  // ===========================================================================
  // 6. ROLE-BASED ANALYTICS SCOPE
  // ===========================================================================

  /// Returns Dean analytics scope.
  static DeanAnalyticsScope getDeanScope(String deanAcademicId) {
    return AnalyticsScopeResolver.getDeanScope(deanAcademicId);
  }

  /// Returns Programme Director analytics scope.
  static PdAnalyticsScope getPdScope(String pdAcademicId) {
    return AnalyticsScopeResolver.getProgrammeDirectorScope(pdAcademicId);
  }

  /// Returns Budget Coordinator analytics scope.
  static BudgetAnalyticsScope getBudgetScope(String bcAcademicId) {
    return AnalyticsScopeResolver.getBudgetCoordinatorScope(bcAcademicId);
  }

  /// Returns PGC Member analytics scope.
  static PgcAnalyticsScope getPgcScope(String pgcAcademicId) {
    return AnalyticsScopeResolver.getPgcScope(pgcAcademicId);
  }

  /// Returns OUMGC Institutional analytics scope.
  static InstitutionalAnalyticsScope getOumgcScope() {
    return AnalyticsScopeResolver.getOumgcInstitutionalScope();
  }
}
