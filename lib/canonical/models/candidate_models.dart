import '../registries/programme_registry.dart';

/// Canonical Candidate Identity Model for ORBIT.
///
/// Invariant: Exactly ONE Candidate record per institutional Student ID.
/// Candidate Faculty is strictly derived through Programme -> Owning Faculty.
class Candidate {
  const Candidate({
    required this.candidateId,
    required this.studentId,
    required this.fullName,
    required this.email,
    required this.programmeId,
    required this.intakeSemesterCode,
    required this.currentStageCode,
    this.candidatureStatus = 'ACTIVE',
    this.phone,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? const _DefaultDateTime();

  /// Canonical Candidate ID
  final String candidateId;

  /// Institutional Matric / Student ID (e.g. 'CGS01899031', 'C001')
  final String studentId;

  /// Full Legal Name
  final String fullName;

  /// Contact Email
  final String email;

  /// Contact Phone
  final String? phone;

  /// Enrolled Academic Programme ID (e.g. 'PRG-PHD-IT', 'PRG-DBA')
  final String programmeId;

  /// Registration / Intake Semester (e.g. '261' for Jan 2026)
  final String intakeSemesterCode;

  /// Current Canonical Research Stage Code (e.g. 'PRE-01', 'PRP-01', 'THS-01')
  final String currentStageCode;

  /// General Candidature Status ('ACTIVE', 'GRADUATED', 'WITHDRAWN', 'DEFERRED')
  final String candidatureStatus;

  /// Record creation timestamp
  final DateTime createdAt;

  /// Derived Owning Faculty ID through the Programme registry.
  String? get owningFacultyId =>
      ProgrammeRegistry.getById(programmeId)?.owningFacultyId;

  /// Derived Canonical Programme Code.
  String? get canonicalProgrammeCode =>
      ProgrammeRegistry.getById(programmeId)?.canonicalProgrammeCode;

  /// Derived Programme Level Code (5 or 6).
  int? get programmeLevelCode =>
      ProgrammeRegistry.getById(programmeId)?.programmeLevelCode;

  bool get isDoctoral => programmeLevelCode == 6;

  /// Backward-compatibility getter for legacy views expecting a Faculty code.
  String get faculty => owningFacultyId ?? 'UNKNOWN';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Candidate &&
          runtimeType == other.runtimeType &&
          candidateId == other.candidateId;

  @override
  int get hashCode => candidateId.hashCode;

  @override
  String toString() => '$fullName ($studentId) - $programmeId';
}

class _DefaultDateTime implements DateTime {
  const _DefaultDateTime();

  DateTime get _now => DateTime.now();

  @override
  bool isAfter(DateTime other) => _now.isAfter(other);
  @override
  bool isBefore(DateTime other) => _now.isBefore(other);
  @override
  bool isAtSameMomentAs(DateTime other) => _now.isAtSameMomentAs(other);
  @override
  int compareTo(DateTime other) => _now.compareTo(other);
  @override
  DateTime add(Duration duration) => _now.add(duration);
  @override
  DateTime subtract(Duration duration) => _now.subtract(duration);
  @override
  Duration difference(DateTime other) => _now.difference(other);
  @override
  int get year => _now.year;
  @override
  int get month => _now.month;
  @override
  int get day => _now.day;
  @override
  int get hour => _now.hour;
  @override
  int get minute => _now.minute;
  @override
  int get second => _now.second;
  @override
  int get millisecond => _now.millisecond;
  @override
  int get microsecond => _now.microsecond;
  @override
  int get weekday => _now.weekday;
  @override
  bool get isUtc => _now.isUtc;
  @override
  String toIso8601String() => _now.toIso8601String();
  @override
  DateTime toLocal() => _now.toLocal();
  @override
  DateTime toUtc() => _now.toUtc();
  @override
  int get millisecondsSinceEpoch => _now.millisecondsSinceEpoch;
  @override
  int get microsecondsSinceEpoch => _now.microsecondsSinceEpoch;
  @override
  String get timeZoneName => _now.timeZoneName;
  @override
  Duration get timeZoneOffset => _now.timeZoneOffset;

  DateTime copyWith({
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
    int? millisecond,
    int? microsecond,
    bool? isUtc,
  }) =>
      _now.copyWith(
        year: year,
        month: month,
        day: day,
        hour: hour,
        minute: minute,
        second: second,
        millisecond: millisecond,
        microsecond: microsecond,
        isUtc: isUtc,
      );
}
