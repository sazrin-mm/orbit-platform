import '../models/candidature_policy_models.dart';

/// Canonical Candidature Policy & GOT Roadmap Registry for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md.
/// - Candidature Clock: Starts from Intake Semester.
/// - Research Clock: Starts from Supervisor Appointment Semester.
/// - GOT Roadmaps: Advisory planning guidance only.
class CandidaturePolicyRegistry {
  const CandidaturePolicyRegistry._();

  // ===========================================================================
  // CANDIDATURE POLICIES
  // ===========================================================================

  static const ProgrammeCandidaturePolicy professionalDoctoratePolicy =
      ProgrammeCandidaturePolicy(
    programmeId: 'POLICY-PROF-DOC',
    normalStudySemesters: 12,
    maximumStudySemesters: 24,
    courseworkSemesters: 6,
    normalResearchSemesters: 6,
    description: 'Policy for Professional Doctorates (EDD, DBA, DN): 6 semesters coursework + 6 semesters research.',
  );

  static const ProgrammeCandidaturePolicy phdPolicy =
      ProgrammeCandidaturePolicy(
    programmeId: 'POLICY-PHD',
    normalStudySemesters: 12,
    maximumStudySemesters: 24,
    courseworkSemesters: 1,
    normalResearchSemesters: 12,
    description: 'Policy for Doctor of Philosophy streams: 1 semester coursework/methodology + 12 semesters research.',
  );

  /// Resolves the specific candidature policy for any given programme code.
  static ProgrammeCandidaturePolicy getPolicyForProgramme(String canonicalProgrammeCode) {
    final clean = canonicalProgrammeCode.trim().toUpperCase();
    if (clean == 'DBA' || clean == 'EDD' || clean == 'DN') {
      return professionalDoctoratePolicy;
    }
    return phdPolicy;
  }

  // ===========================================================================
  // ADVISORY GOT ROADMAP TEMPLATES
  // ===========================================================================

  /// Advisory 6-Semester Research Roadmap for EDD / DBA / DN
  static const ResearchRoadmapTemplate professionalDoctorateGOT =
      ResearchRoadmapTemplate(
    templateId: 'GOT-PROF-DOC',
    programmeId: 'DBA/EDD/DN',
    templateName: 'Professional Doctorate 6-Semester Research Roadmap',
    milestones: [
      GOTMilestone(
        researchSemesterNumber: 1,
        milestoneTitle: 'Research Proposal Construction',
        targetStageCode: 'PRP-01',
        description: 'Topic identification, supervisor appointment, and initial proposal drafting.',
      ),
      GOTMilestone(
        researchSemesterNumber: 2,
        milestoneTitle: 'Submit Proposal Defence (PGR12-1)',
        targetStageCode: 'PRP-02',
        description: 'Supervisor endorsement of readiness and submission for Proposal Defence.',
      ),
      GOTMilestone(
        researchSemesterNumber: 3,
        milestoneTitle: 'Proposal Defence Conducted & Corrections Approved',
        targetStageCode: 'PRP-05',
        description: 'Defence session conducted, corrections verified and approved by Reviewer.',
      ),
      GOTMilestone(
        researchSemesterNumber: 4,
        milestoneTitle: 'Active Research & Thesis Writing',
        targetStageCode: 'THS-01',
        description: 'Data collection, empirical analysis, and thesis manuscript preparation.',
      ),
      GOTMilestone(
        researchSemesterNumber: 5,
        milestoneTitle: 'Submit for Examination (PGR12-2)',
        targetStageCode: 'THS-02',
        description: 'Supervisor endorsement and submission of thesis for examination.',
      ),
      GOTMilestone(
        researchSemesterNumber: 6,
        milestoneTitle: 'Viva Voce Conducted, Corrections Approved & Completion',
        targetStageCode: 'CMP-01',
        description: 'Oral examination conducted, corrections approved by Reviewer, and completion clearance.',
      ),
    ],
  );

  /// Advisory 12-Semester Research Roadmap for PhD streams
  static const ResearchRoadmapTemplate phdGOT = ResearchRoadmapTemplate(
    templateId: 'GOT-PHD',
    programmeId: 'PHD',
    templateName: 'Doctor of Philosophy 12-Semester Research Roadmap',
    milestones: [
      GOTMilestone(
        researchSemesterNumber: 1,
        milestoneTitle: 'Methodology & Proposal Inception',
        targetStageCode: 'PRP-01',
        description: 'Coursework methodology and supervisor appointment.',
      ),
      GOTMilestone(
        researchSemesterNumber: 2,
        milestoneTitle: 'Proposal Development',
        targetStageCode: 'PRP-02',
        description: 'Literature synthesis and theoretical framework formulation.',
      ),
      GOTMilestone(
        researchSemesterNumber: 3,
        milestoneTitle: 'Submit Proposal Defence',
        targetStageCode: 'PRP-03',
        description: 'Proposal readiness verified and submitted for assessment.',
      ),
      GOTMilestone(
        researchSemesterNumber: 4,
        milestoneTitle: 'Proposal Defence & Corrections Approved',
        targetStageCode: 'PRP-05',
        description: 'PD oral defence session conducted and post-PD corrections approved.',
      ),
      GOTMilestone(
        researchSemesterNumber: 6,
        milestoneTitle: 'Fieldwork & Data Collection',
        targetStageCode: 'THS-01',
        description: 'Empirical data collection and instrument validation.',
      ),
      GOTMilestone(
        researchSemesterNumber: 8,
        milestoneTitle: 'Data Analysis & Findings',
        targetStageCode: 'THS-01',
        description: 'Data analysis and draft chapter write-up.',
      ),
      GOTMilestone(
        researchSemesterNumber: 10,
        milestoneTitle: 'Submit Thesis for Viva (PGR12-2)',
        targetStageCode: 'THS-02',
        description: 'Notice of thesis submission and supervisor readiness endorsement.',
      ),
      GOTMilestone(
        researchSemesterNumber: 12,
        milestoneTitle: 'Viva Voce Examination & Senate Award',
        targetStageCode: 'CMP-02',
        description: 'Viva conducted, corrections approved by Reviewer, and Senate conferment.',
      ),
    ],
  );

  static ResearchRoadmapTemplate getGOTTemplateForProgramme(String canonicalProgrammeCode) {
    final clean = canonicalProgrammeCode.trim().toUpperCase();
    if (clean == 'DBA' || clean == 'EDD' || clean == 'DN') {
      return professionalDoctorateGOT;
    }
    return phdGOT;
  }
}
