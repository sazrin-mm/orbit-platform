/// Authoritative Research Length Policy & Configuration Registry.
///
/// Governs mandatory Word Count and Page Count requirements for Proposal Defence
/// and Thesis / Dissertation Viva Voce across Open University Malaysia postgraduate programmes.
///
/// Implements exact Product Owner-authorized matrix across all 12 programmes.
library;

enum AcademicStage {
  proposal('Proposal Defence'),
  thesis('Thesis / Dissertation Viva');

  const AcademicStage(this.label);
  final String label;
}

enum ResearchLengthUnit {
  words('words'),
  pages('pages');

  const ResearchLengthUnit(this.label);
  final String label;
}

enum ResearchLengthAssessment {
  withinRange('Within Required Range'),
  belowMinimum('Below Minimum'),
  aboveMaximum('Above Maximum'),
  notRecorded('Not Recorded / Candidate Action Required');

  const ResearchLengthAssessment(this.label);
  final String label;

  bool get isCompliant => this == ResearchLengthAssessment.withinRange || this == ResearchLengthAssessment.aboveMaximum;
  bool get isNonCompliant => this == ResearchLengthAssessment.belowMinimum;
}

class ResearchLengthRequirement {
  const ResearchLengthRequirement({
    required this.programmeName,
    required this.stage,
    required this.unit,
    required this.min,
    required this.max,
    required this.inclusionExclusionBasis,
    this.notes,
  });

  final String programmeName;
  final AcademicStage stage;
  final ResearchLengthUnit unit;
  final int min;
  final int max;
  final String inclusionExclusionBasis;
  final String? notes;

  bool get isWordBased => unit == ResearchLengthUnit.words;
  bool get isPageBased => unit == ResearchLengthUnit.pages;

  String get formattedRange {
    final formatter = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final formattedMin = min.toString().replaceAllMapped(formatter, (m) => '${m[1]},');
    final formattedMax = max.toString().replaceAllMapped(formatter, (m) => '${m[1]},');
    return '$formattedMin–$formattedMax ${unit.label}';
  }

  String get formattedSpecification {
    return '$formattedRange $inclusionExclusionBasis';
  }

  ResearchLengthAssessment assess(int? actualValue) {
    if (actualValue == null || actualValue <= 0) {
      return ResearchLengthAssessment.notRecorded;
    }
    if (actualValue < min) {
      return ResearchLengthAssessment.belowMinimum;
    }
    if (actualValue > max) {
      return ResearchLengthAssessment.aboveMaximum;
    }
    return ResearchLengthAssessment.withinRange;
  }
}

class ResearchLengthPolicy {
  ResearchLengthPolicy._();

  static const String excludingStandard = 'excluding tables, figures, references and appendices';
  static const String includingStandard = 'INCLUDING tables, figures, references and appendices';

  /// Resolves the exact policy-governed research length requirement.
  static ResearchLengthRequirement getRequirement({
    required String programme,
    required AcademicStage stage,
    String? intake,
  }) {
    final clean = programme.trim().toLowerCase();

    // 1 & 2. EdD
    if (clean.contains('edd') || clean.contains('doctor of education')) {
      final isBeforeMay2015 = _isIntakeBefore(intake, 2015, 5);
      if (stage == AcademicStage.proposal) {
        return isBeforeMay2015
            ? const ResearchLengthRequirement(
                programmeName: 'Doctor of Education (EdD)',
                stage: AcademicStage.proposal,
                unit: ResearchLengthUnit.words,
                min: 15000,
                max: 20000,
                inclusionExclusionBasis: excludingStandard,
                notes: 'Intake before May 2015 Semester',
              )
            : const ResearchLengthRequirement(
                programmeName: 'Doctor of Education (EdD)',
                stage: AcademicStage.proposal,
                unit: ResearchLengthUnit.words,
                min: 35000,
                max: 40000,
                inclusionExclusionBasis: excludingStandard,
                notes: 'Intake starting May 2015 Semester',
              );
      } else {
        return isBeforeMay2015
            ? const ResearchLengthRequirement(
                programmeName: 'Doctor of Education (EdD)',
                stage: AcademicStage.thesis,
                unit: ResearchLengthUnit.words,
                min: 50000,
                max: 60000,
                inclusionExclusionBasis: excludingStandard,
                notes: 'Intake before May 2015 Semester',
              )
            : const ResearchLengthRequirement(
                programmeName: 'Doctor of Education (EdD)',
                stage: AcademicStage.thesis,
                unit: ResearchLengthUnit.words,
                min: 60000,
                max: 70000,
                inclusionExclusionBasis: excludingStandard,
                notes: 'Intake starting May 2015 Semester',
              );
      }
    }

    // 3 & 4. Doctor of Nursing
    if (clean.contains('nursing')) {
      final isBeforeSep2016 = _isIntakeBefore(intake, 2016, 9);
      if (stage == AcademicStage.proposal) {
        return isBeforeSep2016
            ? const ResearchLengthRequirement(
                programmeName: 'Doctor of Nursing',
                stage: AcademicStage.proposal,
                unit: ResearchLengthUnit.words,
                min: 15000,
                max: 20000,
                inclusionExclusionBasis: excludingStandard,
                notes: 'Intake before September 2016 Semester',
              )
            : const ResearchLengthRequirement(
                programmeName: 'Doctor of Nursing',
                stage: AcademicStage.proposal,
                unit: ResearchLengthUnit.words,
                min: 19000,
                max: 25000,
                inclusionExclusionBasis: excludingStandard,
                notes: 'Intake starting September 2016 Semester',
              );
      } else {
        return isBeforeSep2016
            ? const ResearchLengthRequirement(
                programmeName: 'Doctor of Nursing',
                stage: AcademicStage.thesis,
                unit: ResearchLengthUnit.words,
                min: 50000,
                max: 60000,
                inclusionExclusionBasis: excludingStandard,
                notes: 'Intake before September 2016 Semester',
              )
            : const ResearchLengthRequirement(
                programmeName: 'Doctor of Nursing',
                stage: AcademicStage.thesis,
                unit: ResearchLengthUnit.words,
                min: 60000,
                max: 70000,
                inclusionExclusionBasis: excludingStandard,
                notes: 'Intake starting September 2016 Semester',
              );
      }
    }

    // 5. DBA
    if (clean.contains('dba') || clean.contains('doctor of business administration (dba)')) {
      return stage == AcademicStage.proposal
          ? const ResearchLengthRequirement(
              programmeName: 'Doctor of Business Administration (DBA)',
              stage: AcademicStage.proposal,
              unit: ResearchLengthUnit.words,
              min: 30000,
              max: 35000,
              inclusionExclusionBasis: excludingStandard,
            )
          : const ResearchLengthRequirement(
              programmeName: 'Doctor of Business Administration (DBA)',
              stage: AcademicStage.thesis,
              unit: ResearchLengthUnit.words,
              min: 60000,
              max: 70000,
              inclusionExclusionBasis: excludingStandard,
            );
    }

    // 6. PhD (Business Administration) - Page-based Proposal
    if ((clean.contains('business') || clean.contains('phd-ba') || clean.contains('phd_ba')) &&
        (clean.contains('phd') || clean.contains('philosophy'))) {
      return stage == AcademicStage.proposal
          ? const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Business Administration)',
              stage: AcademicStage.proposal,
              unit: ResearchLengthUnit.pages,
              min: 75,
              max: 150,
              inclusionExclusionBasis: includingStandard,
            )
          : const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Business Administration)',
              stage: AcademicStage.thesis,
              unit: ResearchLengthUnit.words,
              min: 80000,
              max: 100000,
              inclusionExclusionBasis: excludingStandard,
            );
    }

    // 7. PhD in Early Childhood Education
    if (clean.contains('early childhood')) {
      return stage == AcademicStage.proposal
          ? const ResearchLengthRequirement(
              programmeName: 'PhD in Early Childhood Education',
              stage: AcademicStage.proposal,
              unit: ResearchLengthUnit.words,
              min: 30000,
              max: 35000,
              inclusionExclusionBasis: excludingStandard,
            )
          : const ResearchLengthRequirement(
              programmeName: 'PhD in Early Childhood Education',
              stage: AcademicStage.thesis,
              unit: ResearchLengthUnit.words,
              min: 60000,
              max: 70000,
              inclusionExclusionBasis: excludingStandard,
            );
    }

    // 8. PhD (Education)
    if (clean.contains('education') && (clean.contains('phd') || clean.contains('philosophy'))) {
      return stage == AcademicStage.proposal
          ? const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Education)',
              stage: AcademicStage.proposal,
              unit: ResearchLengthUnit.words,
              min: 31500,
              max: 65000,
              inclusionExclusionBasis: excludingStandard,
            )
          : const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Education)',
              stage: AcademicStage.thesis,
              unit: ResearchLengthUnit.words,
              min: 80000,
              max: 100000,
              inclusionExclusionBasis: excludingStandard,
            );
    }

    // 9. PhD (Arts)
    if (clean.contains('arts') && (clean.contains('phd') || clean.contains('philosophy'))) {
      return stage == AcademicStage.proposal
          ? const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Arts)',
              stage: AcademicStage.proposal,
              unit: ResearchLengthUnit.words,
              min: 31500,
              max: 65000,
              inclusionExclusionBasis: excludingStandard,
            )
          : const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Arts)',
              stage: AcademicStage.thesis,
              unit: ResearchLengthUnit.words,
              min: 80000,
              max: 100000,
              inclusionExclusionBasis: excludingStandard,
            );
    }

    // 10. PhD (Science) - Page-based Proposal
    if ((clean.contains('science') || clean.contains('phd-sc')) && (clean.contains('phd') || clean.contains('philosophy'))) {
      return stage == AcademicStage.proposal
          ? const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Science)',
              stage: AcademicStage.proposal,
              unit: ResearchLengthUnit.pages,
              min: 75,
              max: 150,
              inclusionExclusionBasis: includingStandard,
            )
          : const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Science)',
              stage: AcademicStage.thesis,
              unit: ResearchLengthUnit.words,
              min: 80000,
              max: 100000,
              inclusionExclusionBasis: excludingStandard,
            );
    }

    // 11. PhD (Information Technology) - Page-based Proposal
    if ((clean.contains('information technology') || clean.contains('phd-it') || clean.contains('phd_it')) &&
        (clean.contains('phd') || clean.contains('philosophy'))) {
      return stage == AcademicStage.proposal
          ? const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Information Technology)',
              stage: AcademicStage.proposal,
              unit: ResearchLengthUnit.pages,
              min: 75,
              max: 150,
              inclusionExclusionBasis: includingStandard,
            )
          : const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Information Technology)',
              stage: AcademicStage.thesis,
              unit: ResearchLengthUnit.words,
              min: 80000,
              max: 100000,
              inclusionExclusionBasis: excludingStandard,
            );
    }

    // 12. PhD (Engineering) - Page-based Proposal
    if ((clean.contains('engineering') || clean.contains('phd-eng')) &&
        (clean.contains('phd') || clean.contains('philosophy'))) {
      return stage == AcademicStage.proposal
          ? const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Engineering)',
              stage: AcademicStage.proposal,
              unit: ResearchLengthUnit.pages,
              min: 75,
              max: 150,
              inclusionExclusionBasis: includingStandard,
            )
          : const ResearchLengthRequirement(
              programmeName: 'Doctor of Philosophy (Engineering)',
              stage: AcademicStage.thesis,
              unit: ResearchLengthUnit.words,
              min: 80000,
              max: 100000,
              inclusionExclusionBasis: excludingStandard,
            );
    }

    // Default Fallback for general Doctoral Programmes
    return stage == AcademicStage.proposal
        ? const ResearchLengthRequirement(
            programmeName: 'Doctoral Programme',
            stage: AcademicStage.proposal,
            unit: ResearchLengthUnit.words,
            min: 30000,
            max: 40000,
            inclusionExclusionBasis: excludingStandard,
          )
        : const ResearchLengthRequirement(
            programmeName: 'Doctoral Programme',
            stage: AcademicStage.thesis,
            unit: ResearchLengthUnit.words,
            min: 80000,
            max: 100000,
            inclusionExclusionBasis: excludingStandard,
          );
  }

  static bool _isIntakeBefore(String? intake, int yearBoundary, int monthBoundary) {
    if (intake == null || intake.isEmpty) return false;
    final yearMatch = RegExp(r'(\d{4})').firstMatch(intake);
    if (yearMatch == null) return false;
    final year = int.tryParse(yearMatch.group(1) ?? '') ?? 9999;
    if (year < yearBoundary) return true;
    if (year > yearBoundary) return false;

    final lower = intake.toLowerCase();
    int month = 1;
    if (lower.contains('jan')) month = 1;
    if (lower.contains('may')) month = 5;
    if (lower.contains('sep')) month = 9;

    return month < monthBoundary;
  }
}
