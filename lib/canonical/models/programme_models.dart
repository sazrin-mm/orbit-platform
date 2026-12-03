/// Canonical Academic Programme Model for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md and PROGRAMS BY FACULTY.xlsx.
class Programme {
  const Programme({
    required this.programmeId,
    required this.canonicalProgrammeCode,
    required this.displayProgrammeCode,
    required this.programmeName,
    required this.programmeLevelCode,
    required this.owningFacultyId,
    this.isActive = true,
    this.sourceProgrammeCode,
  });

  /// Canonical Programme Identifier (e.g., 'PRG-DBA', 'PRG-PHD-BA', 'PRG-MED')
  final String programmeId;

  /// Normalized Canonical Code for machine-readable relational keys (e.g., 'DBA', 'PHD(ARTS)', 'PHD(ARTS)-220', 'MEd')
  final String canonicalProgrammeCode;

  /// Human UI Display Code (e.g., 'PHD (ARTS)-220', 'MEd')
  final String displayProgrammeCode;

  /// Full official academic name
  final String programmeName;

  /// Programme Level (5 = Master/PgDip, 6 = Doctoral)
  final int programmeLevelCode;

  /// Owning Faculty ID (e.g., 'FAC-FBM', 'FAC-FSSH', 'FAC-FoE', 'FAC-FTAS', 'FAC-FCA')
  final String owningFacultyId;

  /// Active status in curriculum
  final bool isActive;

  /// Raw uploaded legacy code for audit provenance
  final String? sourceProgrammeCode;

  bool get isDoctoral => programmeLevelCode == 6;
  bool get isMasterOrPgDip => programmeLevelCode == 5;

  /// Normalizes any raw/legacy programme code to canonical uppercase key format.
  /// - Strips whitespace in PhD codes (e.g. 'PHD (ARTS)' -> 'PHD(ARTS)').
  /// - Strips space before suffix hyphens (e.g. 'PHD (ARTS) -220' -> 'PHD(ARTS)-220').
  /// - Preserves 'MEd' specifically as canonical mixed-case if matched.
  static String normalizeCode(String rawCode) {
    final trimmed = rawCode.trim();
    if (trimmed.toUpperCase() == 'MED') {
      return 'MEd';
    }
    // Remove space between PHD and (
    var normalized = trimmed.replaceAllMapped(
      RegExp(r'PHD\s*\(', caseSensitive: false),
      (match) => 'PHD(',
    );
    // Remove whitespace around hyphen suffixes
    normalized = normalized.replaceAllMapped(
      RegExp(r'\)\s*-\s*'),
      (match) => ')-',
    );
    // Remove remaining internal consecutive whitespace
    normalized = normalized.replaceAll(RegExp(r'\s+'), '');
    return normalized.toUpperCase().replaceAll('MED', 'MEd');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Programme &&
          runtimeType == other.runtimeType &&
          programmeId == other.programmeId;

  @override
  int get hashCode => programmeId.hashCode;

  @override
  String toString() => '$canonicalProgrammeCode - $programmeName ($owningFacultyId)';
}
