/// Canonical Faculty Model for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md.
/// Represents one of the five (5) active OUM academic faculties.
class Faculty {
  const Faculty({
    required this.facultyId,
    required this.facultyCode,
    required this.officialFacultyName,
    required this.costCentreCode,
    this.isActive = true,
  });

  /// Canonical Faculty ID (e.g., 'FAC-FBM', 'FAC-FSSH', 'FAC-FoE', 'FAC-FTAS', 'FAC-FCA')
  final String facultyId;

  /// Short Faculty Code abbreviation (e.g., 'FBM', 'FSSH', 'FoE', 'FTAS', 'FCA')
  final String facultyCode;

  /// Full official institutional name
  final String officialFacultyName;

  /// Operating Cost Centre as a String identifier (e.g., '5410', '5420', '5430', '5440', '5450')
  final String costCentreCode;

  /// Active status in current academic catalogue
  final bool isActive;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Faculty &&
          runtimeType == other.runtimeType &&
          facultyId == other.facultyId;

  @override
  int get hashCode => facultyId.hashCode;

  @override
  String toString() => '$facultyCode ($facultyId)';
}
