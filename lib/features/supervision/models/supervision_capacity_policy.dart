import '../../../../shared/widgets/orbit_badge.dart';

/// Authoritative Academic Rank classification for OUM postgraduate supervision.
///
/// Implements MJPAU-endorsed supervision capacity limits:
/// - Professor (Profesor) -> 50 active candidates (1:50)
/// - Associate Professor (Profesor Madya) -> 45 active candidates (1:45)
/// - Senior Lecturer (Dr.) (Pensyarah Kanan (Dr.)) -> 40 active candidates (1:40)
/// - Lecturer (Dr.) (Pensyarah (Dr.)) -> 20 active candidates (1:20)
///
/// Approval Authority: MJPAU
/// Approval Reference: Configurable / TBC
enum AcademicRank {
  professor(50, 'Professor', 'Profesor', '1:50'),
  associateProfessor(45, 'Associate Professor', 'Profesor Madya', '1:45'),
  seniorLecturer(40, 'Senior Lecturer (Dr.)', 'Pensyarah Kanan (Dr.)', '1:40'),
  lecturer(20, 'Lecturer (Dr.)', 'Pensyarah (Dr.)', '1:20');

  const AcademicRank(
    this.maxActiveSupervision,
    this.englishTitle,
    this.malayTitle,
    this.ratio,
  );

  final int maxActiveSupervision;
  final String englishTitle;
  final String malayTitle;
  final String ratio;

  /// Reliably parses an academic title, qualification, or name string into an [AcademicRank].
  ///
  /// Returns `null` if the rank cannot be determined (unknown/unmapped rank),
  /// avoiding any invented numeric defaults.
  static AcademicRank? tryParse(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    final lower = text.toLowerCase().trim();

    // Check for Associate Professor / Profesor Madya first to prevent substring collision with Professor
    if (lower.contains('assoc') ||
        lower.contains('associate') ||
        lower.contains('madya') ||
        lower.contains('prof. madya')) {
      return AcademicRank.associateProfessor;
    }

    // Check for Full Professor / Profesor
    if (lower.contains('prof.') ||
        lower.contains('professor') ||
        lower.contains('profesor') ||
        lower.startsWith('prof ')) {
      return AcademicRank.professor;
    }

    // Check for Senior Lecturer / Pensyarah Kanan
    if (lower.contains('senior lecturer') ||
        lower.contains('pensyarah kanan') ||
        lower.contains('snr lecturer')) {
      return AcademicRank.seniorLecturer;
    }

    // Check for Lecturer / Pensyarah
    if (lower.contains('lecturer') ||
        lower.contains('pensyarah')) {
      return AcademicRank.lecturer;
    }

    // Check for Doctor / Dr. designation defaults if explicit rank is specified in string
    if (lower.contains('dr.') || lower.contains('phd')) {
      // If no explicit rank keyword is present, do NOT guess. Return null to trigger verification.
      return null;
    }

    return null;
  }
}

/// Status of supervisory capacity based on active candidates vs academic rank maximum.
enum CapacityStatus {
  available('AVAILABLE', OrbitBadgeVariant.success),
  atCapacity('AT CAPACITY', OrbitBadgeVariant.warning),
  exceedsCapacity('EXCEEDS CAPACITY', OrbitBadgeVariant.critical),
  verificationRequired('CAPACITY VERIFICATION REQUIRED', OrbitBadgeVariant.info);

  const CapacityStatus(this.label, this.badgeVariant);

  final String label;
  final OrbitBadgeVariant badgeVariant;
}

/// Comprehensive evaluation report for a supervisor's active workload capacity.
class SupervisionCapacityReport {
  const SupervisionCapacityReport({
    required this.rank,
    required this.activeSupervisionCount,
    required this.maxCapacity,
    required this.availableCapacity,
    required this.status,
  });

  final AcademicRank? rank;
  final int activeSupervisionCount;
  final int? maxCapacity;
  final int? availableCapacity;
  final CapacityStatus status;

  /// True if a new nomination can proceed; false if at or over capacity.
  bool get isNominationAllowed =>
      status == CapacityStatus.available || status == CapacityStatus.verificationRequired;

  /// Compact summary presentation for UI cards and headers.
  String get summaryText {
    if (maxCapacity == null || availableCapacity == null) {
      return '$activeSupervisionCount Active Candidates (Verification Required)';
    }
    return '$activeSupervisionCount / $maxCapacity Active Candidates · $availableCapacity Places Available';
  }

  /// Compact label for supervisor capacity.
  String get capacityDisplay {
    if (maxCapacity == null) return 'Verification Required';
    return '$activeSupervisionCount / $maxCapacity';
  }
}

/// Central authoritative policy resolver for supervision workload capacity.
class SupervisionCapacityPolicy {
  SupervisionCapacityPolicy._();

  /// Evaluates the capacity of a supervisor given an academic rank string/name and active candidate count.
  static SupervisionCapacityReport evaluate({
    required String? rankOrName,
    required int activeCount,
  }) {
    final rank = AcademicRank.tryParse(rankOrName);
    if (rank == null) {
      return SupervisionCapacityReport(
        rank: null,
        activeSupervisionCount: activeCount,
        maxCapacity: null,
        availableCapacity: null,
        status: CapacityStatus.verificationRequired,
      );
    }

    final max = rank.maxActiveSupervision;
    final available = max - activeCount;

    CapacityStatus status;
    if (activeCount < max) {
      status = CapacityStatus.available;
    } else if (activeCount == max) {
      status = CapacityStatus.atCapacity;
    } else {
      status = CapacityStatus.exceedsCapacity;
    }

    return SupervisionCapacityReport(
      rank: rank,
      activeSupervisionCount: activeCount,
      maxCapacity: max,
      availableCapacity: available,
      status: status,
    );
  }

  /// Direct resolver for maximum active candidates given an [AcademicRank] or rank string.
  static int? maximumSupervisionCapacity(AcademicRank? rank) =>
      rank?.maxActiveSupervision;

  /// Official capacity limit derived from authoritative policy.
  ///
  /// Limits:
  /// - Professor -> 50
  /// - Associate Professor -> 45
  /// - Senior Lecturer -> 40
  /// - Lecturer -> 20
  /// - Unknown/unverified rank -> profile-defined capacity or null (Capacity Verification Required).
  static int? getMaximumCapacity(dynamic rank, {int? profileDefinedCapacity}) {
    if (rank is AcademicRank) return rank.maxActiveSupervision;
    if (rank is String) {
      final parsed = AcademicRank.tryParse(rank);
      if (parsed != null) return parsed.maxActiveSupervision;
      final lower = rank.toLowerCase().trim();
      if (lower.contains('senior lecturer') || lower.contains('pensyarah kanan')) {
        return 40;
      }
      if (lower.contains('associate') || lower.contains('madya')) {
        return 45;
      }
      if (lower.contains('lecturer') || lower.contains('pensyarah')) {
        return 20;
      }
      if (lower.contains('prof')) {
        return 50;
      }
    }
    // Unknown or unverified rank: strictly return profile-defined capacity or null (no silent 40 fallback)
    return profileDefinedCapacity;
  }

  /// Official capacity status derived from authoritative policy
  static CapacityStatus getCapacityStatus({
    dynamic academicRank,
    required int currentSuperviseesCount,
  }) {
    String? rankStr;
    if (academicRank is AcademicRank) {
      rankStr = academicRank.englishTitle;
    } else if (academicRank is String) {
      rankStr = academicRank;
    }
    final report = evaluate(rankOrName: rankStr, activeCount: currentSuperviseesCount);
    return report.status;
  }
}
