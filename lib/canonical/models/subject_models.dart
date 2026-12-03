/// Canonical Research & Project Subject Models for ORBIT.
///
/// Derived authoritatively from research_subject_by_program.xlsx.
class Subject {
  const Subject({
    required this.subjectCode,
    required this.subjectName,
    this.subjectType = SubjectType.research,
  });

  /// Subject Code identifier (e.g., 'BPDD7201', 'CPPD7103', 'BMPP6106')
  final String subjectCode;

  /// Subject Title (e.g., 'Doctoral Research - 1', 'Master\'s Project')
  final String subjectName;

  /// Nature of the subject
  final SubjectType subjectType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Subject &&
          runtimeType == other.runtimeType &&
          subjectCode == other.subjectCode;

  @override
  int get hashCode => subjectCode.hashCode;

  @override
  String toString() => '$subjectCode: $subjectName';
}

enum SubjectType {
  proposal,
  thesis,
  project,
  practicum,
  coursework,
  research,
}

/// Associative entity linking a Programme to its Research/Project Subject(s).
///
/// Supports 1 Programme to Many Subjects (e.g. Proposal vs Thesis or Project I vs Project II).
class ProgrammeSubject {
  const ProgrammeSubject({
    required this.programmeSubjectId,
    required this.programmeId,
    required this.subjectCode,
    required this.subjectRole,
    this.creditHours,
    this.sequenceOrder = 1,
  });

  final String programmeSubjectId;
  final String programmeId;
  final String subjectCode;
  final String subjectRole; // e.g., 'PROPOSAL', 'THESIS', 'PROJECT_1', 'PROJECT_2'
  final int? creditHours;
  final int sequenceOrder;

  @override
  String toString() => '$programmeId -> $subjectCode ($subjectRole)';
}
