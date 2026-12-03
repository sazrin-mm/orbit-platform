import '../registries/faculty_registry.dart';
import '../registries/organisational_assignment_resolver.dart';
import '../registries/programme_registry.dart';
import 'supervision_resolver.dart';

/// Analytics Scope Resolver for ORBIT.
///
/// Provides role-based query scope definitions for:
///   - Faculty Dean
///   - Programme Director
///   - Budget Coordinator
///   - PGC Member
///   - OUMGC (Institutional Scope)
///
/// These are relationship-ready query helpers for Phase 2B.
/// Actual analytics dashboards are not yet implemented (Phase 5).
///
/// Reference: ORBIT_SYSTEM_ARCHITECTURE.md §9, §11.3
class AnalyticsScopeResolver {
  const AnalyticsScopeResolver._();

  // ===========================================================================
  // FACULTY DEAN SCOPE
  // ===========================================================================

  /// Returns the analytics scope for a Faculty Dean.
  ///
  /// Dean scope:
  ///   Academic → DeanAssignment → Faculty
  ///     → Programmes in that Faculty
  ///     → Candidates in those Programmes
  ///
  /// If no active Dean assignment exists, returns an empty scope.
  static DeanAnalyticsScope getDeanScope(String deanAcademicId) {
    // Find this academic's Dean assignment (if any)
    final deanAssignment = OrganisationalAssignmentResolver.deanAssignments
        .where(
          (d) =>
              d.academicId.toUpperCase() == deanAcademicId.trim().toUpperCase() &&
              d.isActive,
        )
        .firstOrNull;

    if (deanAssignment == null) {
      return DeanAnalyticsScope(
        deanAcademicId: deanAcademicId,
        facultyId: null,
        programmeIds: [],
      );
    }

    final facultyId = deanAssignment.facultyId;
    final programmeIds = ProgrammeRegistry.all
        .where((p) =>
            p.owningFacultyId.toUpperCase() == facultyId.toUpperCase())
        .map((p) => p.programmeId)
        .toList();

    return DeanAnalyticsScope(
      deanAcademicId: deanAcademicId,
      facultyId: facultyId,
      programmeIds: programmeIds,
    );
  }

  // ===========================================================================
  // PROGRAMME DIRECTOR SCOPE
  // ===========================================================================

  /// Returns the analytics scope for a Programme Director.
  ///
  /// PD scope:
  ///   Academic → ProgrammeDirectorAssignment → Programme
  ///     → Candidates in that Programme
  ///     → PGR12-1 cases awaiting PD verification
  static PdAnalyticsScope getProgrammeDirectorScope(String pdAcademicId) {
    final pdAssignments =
        OrganisationalAssignmentResolver.programmeDirectorAssignments
            .where(
              (pd) =>
                  pd.academicId.toUpperCase() ==
                      pdAcademicId.trim().toUpperCase() &&
                  pd.isActive,
            )
            .toList();

    final programmeIds = pdAssignments.map((pd) => pd.programmeId).toList();

    return PdAnalyticsScope(
      pdAcademicId: pdAcademicId,
      programmeIds: programmeIds,
    );
  }

  // ===========================================================================
  // BUDGET COORDINATOR SCOPE
  // ===========================================================================

  /// Returns the analytics scope for a Budget Coordinator.
  ///
  /// BC scope:
  ///   Academic → BudgetCoordinatorAssignment → Faculty / BudgetAccount
  ///     → PaymentRecords where Faculty matches
  ///     → Grouped by semester, role, Academic
  static BudgetAnalyticsScope getBudgetCoordinatorScope(String bcAcademicId) {
    final bcAssignments =
        OrganisationalAssignmentResolver.budgetCoordinatorAssignments
            .where(
              (bc) =>
                  bc.academicId.toUpperCase() ==
                      bcAcademicId.trim().toUpperCase() &&
                  bc.isActive,
            )
            .toList();

    final entries = bcAssignments
        .map(
          (bc) => BudgetScopeEntry(
            facultyId: bc.facultyId,
            costCentreCode: bc.costCentreCode,
            budgetCode: bc.budgetCode,
          ),
        )
        .toList();

    return BudgetAnalyticsScope(
      bcAcademicId: bcAcademicId,
      budgetEntries: entries,
    );
  }

  // ===========================================================================
  // PGC SCOPE
  // ===========================================================================

  /// Returns the analytics scope for a PGC Member.
  ///
  /// PGC scope:
  ///   Academic → PgcMembership → Faculty scope
  ///     → ApplicationCases with stage IN [readyForPgc, submittedToPgc, pgcConsideration]
  static PgcAnalyticsScope getPgcScope(String pgcAcademicId) {
    final memberships =
        OrganisationalAssignmentResolver.pgcMemberships
            .where(
              (m) =>
                  m.academicId.toUpperCase() ==
                      pgcAcademicId.trim().toUpperCase() &&
                  m.isActive,
            )
            .toList();

    final roles = memberships.map((m) => m.membershipRole).toList();

    // PGC has access to cases in these stages
    const pgcRelevantStages = {
      'readyForPgc',
      'submittedToPgc',
      'pgcConsideration',
    };

    return PgcAnalyticsScope(
      pgcAcademicId: pgcAcademicId,
      membershipRoles: roles,
      relevantStages: pgcRelevantStages,
    );
  }

  // ===========================================================================
  // OUMGC INSTITUTIONAL SCOPE
  // ===========================================================================

  /// Returns the OUMGC institutional scope.
  ///
  /// OUMGC scope is institution-wide — no Faculty filter applied.
  ///   All Candidates
  ///   All ApplicationCases
  ///   All PaymentRecords (all lifecycle stages)
  static InstitutionalAnalyticsScope getOumgcInstitutionalScope() {
    final allFacultyIds = FacultyRegistry.all.map((f) => f.facultyId).toList();
    final allProgrammeIds =
        ProgrammeRegistry.all.map((p) => p.programmeId).toList();

    return InstitutionalAnalyticsScope(
      facultyIds: allFacultyIds,
      programmeIds: allProgrammeIds,
      isInstitutionWide: true,
    );
  }

  // ===========================================================================
  // SUPERVISOR SCOPE
  // ===========================================================================

  /// Returns the doctoral supervisee candidateIds for a supervisor.
  ///
  /// Enforces V1 doctoral-only scope.
  static List<String> getSupervisorDoctoralScope(String supervisorAcademicId) {
    return SupervisionResolver.getActiveDoctorialSupervisees(supervisorAcademicId)
        .map((a) => a.candidateId)
        .toList();
  }
}

// ===========================================================================
// SCOPE RESULT MODELS
// ===========================================================================

/// Analytics scope for a Faculty Dean.
class DeanAnalyticsScope {
  const DeanAnalyticsScope({
    required this.deanAcademicId,
    required this.facultyId,
    required this.programmeIds,
  });

  final String deanAcademicId;
  final String? facultyId;
  final List<String> programmeIds;

  bool get isActive => facultyId != null;

  @override
  String toString() =>
      'DeanScope($deanAcademicId): facultyId=$facultyId, '
      'programmes=${programmeIds.length}';
}

/// Analytics scope for a Programme Director.
class PdAnalyticsScope {
  const PdAnalyticsScope({
    required this.pdAcademicId,
    required this.programmeIds,
  });

  final String pdAcademicId;
  final List<String> programmeIds;

  bool get isActive => programmeIds.isNotEmpty;

  @override
  String toString() =>
      'PdScope($pdAcademicId): programmes=${programmeIds.length}';
}

/// A single budget scope entry for a Budget Coordinator.
class BudgetScopeEntry {
  const BudgetScopeEntry({
    required this.facultyId,
    required this.costCentreCode,
    required this.budgetCode,
  });

  final String facultyId;
  final String costCentreCode;
  final String budgetCode;
}

/// Analytics scope for a Budget Coordinator.
class BudgetAnalyticsScope {
  const BudgetAnalyticsScope({
    required this.bcAcademicId,
    required this.budgetEntries,
  });

  final String bcAcademicId;
  final List<BudgetScopeEntry> budgetEntries;

  bool get isActive => budgetEntries.isNotEmpty;

  List<String> get facultyIds => budgetEntries.map((e) => e.facultyId).toList();
  List<String> get costCentreCodes =>
      budgetEntries.map((e) => e.costCentreCode).toList();

  @override
  String toString() =>
      'BudgetScope($bcAcademicId): entries=${budgetEntries.length}';
}

/// Analytics scope for a PGC Member.
class PgcAnalyticsScope {
  const PgcAnalyticsScope({
    required this.pgcAcademicId,
    required this.membershipRoles,
    required this.relevantStages,
  });

  final String pgcAcademicId;
  final List<String> membershipRoles;
  final Set<String> relevantStages;

  bool get isActive => membershipRoles.isNotEmpty;

  @override
  String toString() =>
      'PgcScope($pgcAcademicId): roles=${membershipRoles.join(", ")}';
}

/// OUMGC Institution-wide analytics scope.
class InstitutionalAnalyticsScope {
  const InstitutionalAnalyticsScope({
    required this.facultyIds,
    required this.programmeIds,
    required this.isInstitutionWide,
  });

  final List<String> facultyIds;
  final List<String> programmeIds;
  final bool isInstitutionWide;

  @override
  String toString() =>
      'OumgcInstitutionalScope: faculties=${facultyIds.length}, '
      'programmes=${programmeIds.length}, wide=$isInstitutionWide';
}
