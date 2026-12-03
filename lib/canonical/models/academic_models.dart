/// Canonical Academician and Affiliation Models for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md.
/// Unified Academic identity: one person may hold multiple appointments.
library;

enum InstitutionalRelationship {
  internal,
  external,
}

enum AcademicCategory {
  regularFaculty('Regular Faculty'),
  adjunctProfessor('Adjunct Professor'),
  externalMalaysian('External Malaysian Academic'),
  externalInternational('External International Academic');

  const AcademicCategory(this.label);
  final String label;
}

enum PaymentTreatment {
  salariedInternal,
  directHonorarium,
}

enum AcademicRank {
  professor(maxDoctoralCapacity: 50, titlePrefix: 'Prof. Dr.'),
  associateProfessor(maxDoctoralCapacity: 45, titlePrefix: 'Assoc. Prof. Dr.'),
  seniorLecturer(maxDoctoralCapacity: 40, titlePrefix: 'Dr.'),
  lecturer(maxDoctoralCapacity: 20, titlePrefix: 'Dr.');

  const AcademicRank({
    required this.maxDoctoralCapacity,
    required this.titlePrefix,
  });

  final int maxDoctoralCapacity;
  final String titlePrefix;
}

enum AffiliationType {
  primary,
  additional,
}

class Academic {
  const Academic({
    required this.academicId,
    required this.title,
    this.legalName,
    required this.academicRank,
    required this.institutionalRelationship,
    required this.academicCategory,
    required this.paymentTreatment,
    this.employerInstitution,
    this.email,
    this.staffNumber,
    this.phone,
    this.profileStatus = 'ACTIVE',
    this.customSupervisionCapacity,
  });

  final String academicId;
  final String? staffNumber;
  final String title;
  final String? legalName;
  final AcademicRank academicRank;
  final InstitutionalRelationship institutionalRelationship;
  final AcademicCategory academicCategory;
  final PaymentTreatment paymentTreatment;
  final String? employerInstitution;
  final String? email;
  final String? phone;
  final String profileStatus;
  final int? customSupervisionCapacity;

  String get displayLegalName => legalName ?? 'Not Recorded';
  String get displayEmployerInstitution =>
      employerInstitution ?? (isInternal ? 'Open University Malaysia' : academicCategory.label);
  String get displayEmail => email ?? 'Not Recorded';

  int get supervisionCapacity =>
      customSupervisionCapacity ?? academicRank.maxDoctoralCapacity;

  bool get isPayableHonorarium =>
      paymentTreatment == PaymentTreatment.directHonorarium;

  bool get isInternal =>
      institutionalRelationship == InstitutionalRelationship.internal;

  bool get isExternal =>
      institutionalRelationship == InstitutionalRelationship.external;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Academic &&
          runtimeType == other.runtimeType &&
          academicId == other.academicId;

  @override
  int get hashCode => academicId.hashCode;

  @override
  String toString() => '$title $legalName ($academicId)';
}

/// Academic Faculty Affiliation entity.
/// Models 1 Academic to Many Faculty Affiliations (e.g. Primary vs Additional).
class AcademicFacultyAffiliation {
  const AcademicFacultyAffiliation({
    required this.affiliationId,
    required this.academicId,
    required this.facultyId,
    required this.affiliationType,
    required this.effectiveFrom,
    this.effectiveTo,
    this.isActive = true,
  });

  final String affiliationId;
  final String academicId;
  final String facultyId;
  final AffiliationType affiliationType;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final bool isActive;

  bool get isPrimary => affiliationType == AffiliationType.primary;

  @override
  String toString() =>
      '$academicId -> $facultyId (${affiliationType.name}, active: $isActive)';
}
