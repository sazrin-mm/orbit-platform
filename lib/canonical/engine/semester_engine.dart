/// Canonical Semester Engine for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md.
/// Formula: YY + Semester Number (1 = January, 2 = May, 3 = September)
/// Examples: '261' = Jan 2026, '262' = May 2026, '263' = Sep 2026, '271' = Jan 2027
class SemesterEngine {
  const SemesterEngine._();

  /// Parses two-digit YY and returns four-digit calendar year (e.g., '26' -> 2026).
  static int parseYear(String semesterCode) {
    _validateCode(semesterCode);
    final raw = semesterCode.trim();
    // If 4-digit programme-level code (e.g., '6261'), strip the leading level digit
    final cleanCode = raw.length == 4 ? raw.substring(1) : raw;
    final yy = int.parse(cleanCode.substring(0, 2));
    return 2000 + yy;
  }

  /// Parses the semester index (1 = Jan, 2 = May, 3 = Sep).
  static int parseSemesterNumber(String semesterCode) {
    _validateCode(semesterCode);
    final raw = semesterCode.trim();
    final cleanCode = raw.length == 4 ? raw.substring(1) : raw;
    return int.parse(cleanCode.substring(2, 3));
  }

  /// Returns the human-readable semester title (e.g. 'January 2026').
  static String formatSemesterName(String semesterCode) {
    final year = parseYear(semesterCode);
    final num = parseSemesterNumber(semesterCode);
    switch (num) {
      case 1:
        return 'January $year';
      case 2:
        return 'May $year';
      case 3:
        return 'September $year';
      default:
        return 'Semester $num $year';
    }
  }

  /// Generates the next sequential semester code (e.g., '261' -> '262', '263' -> '271').
  static String nextSemester(String semesterCode) {
    return addSemesters(semesterCode, 1);
  }

  /// Generates the previous sequential semester code (e.g., '271' -> '263', '262' -> '261').
  static String previousSemester(String semesterCode) {
    return addSemesters(semesterCode, -1);
  }

  /// Adds [count] semesters (can be positive or negative) to [semesterCode].
  static String addSemesters(String semesterCode, int count) {
    final year = parseYear(semesterCode);
    final semNum = parseSemesterNumber(semesterCode);

    // Convert to linear semester index: (year - 2000) * 3 + (semNum - 1)
    final linearIndex = (year - 2000) * 3 + (semNum - 1) + count;
    if (linearIndex < 0) {
      throw ArgumentError('Resulting semester code is before year 2000.');
    }

    final targetYY = linearIndex ~/ 3;
    final targetSemNum = (linearIndex % 3) + 1;

    final yyStr = targetYY.toString().padLeft(2, '0');
    return '$yyStr$targetSemNum';
  }

  /// Computes the number of semesters elapsed between [startSemesterCode] and [endSemesterCode].
  /// Returns 0 if identical, positive if end is after start, negative if end is before start.
  static int semestersBetween(String startSemesterCode, String endSemesterCode) {
    final startYear = parseYear(startSemesterCode);
    final startNum = parseSemesterNumber(startSemesterCode);
    final endYear = parseYear(endSemesterCode);
    final endNum = parseSemesterNumber(endSemesterCode);

    final startLinear = (startYear - 2000) * 3 + (startNum - 1);
    final endLinear = (endYear - 2000) * 3 + (endNum - 1);

    return endLinear - startLinear;
  }

  /// Generates composite Programme-Level Semester Code (e.g., 5 + '261' -> '5261', 6 + '261' -> '6261').
  static String programmeLevelSemesterCode(int levelCode, String semesterCode) {
    final raw = semesterCode.trim();
    final cleanCode = raw.length == 4 ? raw.substring(1) : raw;
    return '$levelCode$cleanCode';
  }

  /// Calculates the 1-based Candidature Semester Index (Candidature Clock).
  /// Start point is the Intake Semester (Semester 1).
  static int candidatureSemesterNumber(
    String intakeSemesterCode,
    String currentSemesterCode,
  ) {
    final elapsed = semestersBetween(intakeSemesterCode, currentSemesterCode);
    if (elapsed < 0) return 0;
    return elapsed + 1;
  }

  /// Calculates the 1-based Research Semester Index (Research Clock).
  /// Start point is the effective Supervisor Appointment Semester (Semester 1).
  static int researchSemesterNumber(
    String supervisorAppointmentSemesterCode,
    String currentSemesterCode,
  ) {
    final elapsed = semestersBetween(
      supervisorAppointmentSemesterCode,
      currentSemesterCode,
    );
    if (elapsed < 0) return 0;
    return elapsed + 1;
  }

  static void _validateCode(String code) {
    final clean = code.trim();
    if (clean.length == 3) {
      final semNum = int.tryParse(clean.substring(2));
      if (semNum == null || semNum < 1 || semNum > 3) {
        throw ArgumentError('Invalid semester number in code: $code');
      }
    } else if (clean.length == 4) {
      final semNum = int.tryParse(clean.substring(3));
      if (semNum == null || semNum < 1 || semNum > 3) {
        throw ArgumentError('Invalid semester number in code: $code');
      }
    } else {
      throw ArgumentError(
        'Semester code must be 3 digits (YYN) or 4 digits (LYYN): $code',
      );
    }
  }
}
