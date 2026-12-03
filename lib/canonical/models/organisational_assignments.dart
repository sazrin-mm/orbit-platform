/// Canonical Effective-Dated Organisational Assignments for ORBIT.
///
/// Derived authoritatively from dean_by_faculty.xlsx,
/// programme_director_by_programme.xlsx, pgc_members_by_faculty.xlsx,
/// and budget_costcentre_coordinator_by_faculty.xlsx.
library;

/// Dean Assignment to an Academic Faculty.
class DeanAssignment {
  const DeanAssignment({
    required this.assignmentId,
    required this.academicId,
    required this.facultyId,
    required this.effectiveFrom,
    this.effectiveTo,
    this.isActive = true,
  });

  final String assignmentId;
  final String academicId;
  final String facultyId;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final bool isActive;

  @override
  String toString() => 'Dean: $academicId -> $facultyId (active: $isActive)';
}

/// Programme Director Assignment to an Academic Programme.
class ProgrammeDirectorAssignment {
  const ProgrammeDirectorAssignment({
    required this.assignmentId,
    required this.academicId,
    required this.programmeId,
    required this.effectiveFrom,
    this.effectiveTo,
    this.isActive = true,
  });

  final String assignmentId;
  final String academicId;
  final String programmeId;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final bool isActive;

  @override
  String toString() =>
      'ProgrammeDirector: $academicId -> $programmeId (active: $isActive)';
}

/// Postgraduate Committee (PGC) Membership.
class PgcMembership {
  const PgcMembership({
    required this.membershipId,
    required this.academicId,
    required this.membershipRole,
    this.facultyId,
    required this.effectiveFrom,
    this.effectiveTo,
    this.isActive = true,
  });

  final String membershipId;
  final String academicId;
  final String membershipRole; // 'CHAIRPERSON', 'FACULTY_REPRESENTATIVE', 'MEMBER'
  final String? facultyId;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final bool isActive;

  bool get isChairperson => membershipRole.toUpperCase() == 'CHAIRPERSON';

  @override
  String toString() =>
      'PGC: $academicId -> ${facultyId ?? "University"} ($membershipRole, active: $isActive)';
}

/// Faculty Budget & Cost Centre Coordinator Assignment.
class BudgetCoordinatorAssignment {
  const BudgetCoordinatorAssignment({
    required this.assignmentId,
    required this.academicId,
    required this.facultyId,
    required this.costCentreCode,
    required this.budgetCode,
    required this.effectiveFrom,
    this.effectiveTo,
    this.isActive = true,
  });

  final String assignmentId;
  final String academicId;
  final String facultyId;
  final String costCentreCode; // String identifier: '5410', '5420', etc.
  final String budgetCode; // String identifier: '611004'
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final bool isActive;

  @override
  String toString() =>
      'BudgetCoordinator: $academicId -> $facultyId (CC: $costCentreCode, Budget: $budgetCode, active: $isActive)';
}
