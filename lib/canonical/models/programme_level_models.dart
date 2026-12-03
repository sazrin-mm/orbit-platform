/// Canonical Programme Level standards for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md.
/// - Level 5: Master & Postgraduate Diploma Programmes
/// - Level 6: Doctoral Programmes
class ProgrammeLevel {
  const ProgrammeLevel({
    required this.levelCode,
    required this.name,
    required this.description,
  });

  /// Numeric Level Code (5 or 6)
  final int levelCode;

  /// Human-readable Level Title
  final String name;

  /// Scope description
  final String description;

  bool get isDoctoral => levelCode == 6;
  bool get isMasterOrPgDip => levelCode == 5;

  static const ProgrammeLevel level5 = ProgrammeLevel(
    levelCode: 5,
    name: 'Master & Postgraduate Diploma',
    description: 'Postgraduate coursework, mixed-mode, and Master research degrees, plus Postgraduate Diplomas.',
  );

  static const ProgrammeLevel level6 = ProgrammeLevel(
    levelCode: 6,
    name: 'Doctoral',
    description: 'All Doctor of Philosophy (PhD) streams and Professional Doctorates (DBA, EDD, DN).',
  );

  static const List<ProgrammeLevel> all = [level5, level6];

  static ProgrammeLevel? getByCode(int code) {
    if (code == 5) return level5;
    if (code == 6) return level6;
    return null;
  }

  @override
  String toString() => 'Level $levelCode: $name';
}
