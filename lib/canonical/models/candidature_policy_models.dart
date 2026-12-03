/// Canonical Candidature Policy and GOT Roadmap Models for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md.
/// - Candidature Clock: Starts from Intake Semester.
/// - Research Clock: Starts from effective Supervisor Appointment Semester.
/// - GOT Roadmap: Advisory planning guidance only (never auto-advances actual stage).
library;

class ProgrammeCandidaturePolicy {
  const ProgrammeCandidaturePolicy({
    required this.programmeId,
    this.normalStudySemesters = 12,
    this.maximumStudySemesters = 24,
    required this.courseworkSemesters,
    required this.normalResearchSemesters,
    this.candidatureClockStart = 'INTAKE_SEMESTER',
    this.researchClockStart = 'SUPERVISOR_APPOINTMENT_SEMESTER',
    this.description,
  });

  final String programmeId;

  /// Normal overall candidature study duration in semesters (12 semesters = 4 years)
  final int normalStudySemesters;

  /// Standard maximum candidature duration in semesters (24 semesters = 8 years)
  final int maximumStudySemesters;

  /// Duration of coursework phase (6 semesters for DBA/EDD/DN, 1 semester for other PhD)
  final int courseworkSemesters;

  /// Normal duration of active research phase (6 semesters for DBA/EDD/DN, 12 semesters for other PhD)
  final int normalResearchSemesters;

  final String candidatureClockStart;
  final String researchClockStart;
  final String? description;

  @override
  String toString() =>
      'Policy: $programmeId (Coursework: $courseworkSemesters sems, Research: $normalResearchSemesters sems)';
}

/// Advisory Graduate-On-Time (GOT) Milestone Definition.
class GOTMilestone {
  const GOTMilestone({
    required this.researchSemesterNumber,
    required this.milestoneTitle,
    required this.targetStageCode,
    required this.description,
  });

  /// Relative research semester index (1..6 for DBA/EDD/DN, 1..12 for PhD)
  final int researchSemesterNumber;

  /// Milestone Title
  final String milestoneTitle;

  /// Corresponding Canonical Stage Code
  final String targetStageCode;

  final String description;

  @override
  String toString() =>
      'Research Sem $researchSemesterNumber: $milestoneTitle ($targetStageCode)';
}

/// Advisory Research Roadmap Template for a Programme.
class ResearchRoadmapTemplate {
  const ResearchRoadmapTemplate({
    required this.templateId,
    required this.programmeId,
    required this.templateName,
    required this.milestones,
  });

  final String templateId;
  final String programmeId;
  final String templateName;
  final List<GOTMilestone> milestones;

  @override
  String toString() => '$templateName ($programmeId, ${milestones.length} milestones)';
}
