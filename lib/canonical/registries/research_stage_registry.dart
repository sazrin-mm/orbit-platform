import '../models/assessment_attempt_models.dart';
import '../models/stage_models.dart';

/// Canonical Research Stage Registry for ORBIT.
///
/// Derived authoritatively from ORBIT_Research_Stage_Canonical_Reference_v1.md.
/// Strictly maintains the nineteen (19) approved stages.
class ResearchStageRegistry {
  const ResearchStageRegistry._();

  // ===========================================================================
  // PRE-RESEARCH PHASE (1)
  // ===========================================================================

  static const ResearchStageDefinition pre01 = ResearchStageDefinition(
    stageCode: 'PRE-01',
    stageName: 'Coursework / Pre-Research Requirements',
    phaseName: 'Pre-Research',
    sequenceOrder: 1,
    description: 'Completion of prerequisite coursework and research methodology modules.',
  );

  // ===========================================================================
  // PROPOSAL PHASE (5)
  // ===========================================================================

  static const ResearchStageDefinition prp01 = ResearchStageDefinition(
    stageCode: 'PRP-01',
    stageName: 'Topic Identification & Supervisor Appointment',
    phaseName: 'Proposal Phase',
    sequenceOrder: 2,
    description: 'Formal MJPAU appointment of Supervisor & Co-Supervisor(s).',
  );

  static const ResearchStageDefinition prp02 = ResearchStageDefinition(
    stageCode: 'PRP-02',
    stageName: 'Research Proposal Development',
    phaseName: 'Proposal Phase',
    sequenceOrder: 3,
    description: 'Proposal drafting and supervisor readiness verification (PGR12-1).',
  );

  static const ResearchStageDefinition prp03 = ResearchStageDefinition(
    stageCode: 'PRP-03',
    stageName: 'Proposal Under Assessment',
    phaseName: 'Proposal Phase',
    sequenceOrder: 4,
    description: 'Assessor panel evaluation and PGR11-1 report submission.',
  );

  static const ResearchStageDefinition prp04 = ResearchStageDefinition(
    stageCode: 'PRP-04',
    stageName: 'Proposal Defence',
    phaseName: 'Proposal Phase',
    sequenceOrder: 5,
    description: 'Conduct of Proposal Defence oral evaluation session.',
  );

  static const ResearchStageDefinition prp05 = ResearchStageDefinition(
    stageCode: 'PRP-05',
    stageName: 'Post-Proposal Defence Correction',
    phaseName: 'Proposal Phase',
    sequenceOrder: 6,
    description: 'Reviewer formal approval of Post-PD correction matrix.',
  );

  // ===========================================================================
  // PROPOSAL RESUBMISSION REPEAT LOOP (3)
  // ===========================================================================

  static const ResearchStageDefinition prpR1 = ResearchStageDefinition(
    stageCode: 'PRP-R1',
    stageName: 'Proposal Redevelopment for Resubmission',
    phaseName: 'Proposal Repeat Loop',
    isRepeatLoop: true,
    sequenceOrder: 7,
    description: 'Proposal redevelopment following PD-RESUB outcome.',
  );

  static const ResearchStageDefinition prpR2 = ResearchStageDefinition(
    stageCode: 'PRP-R2',
    stageName: 'Proposal Resubmitted for Assessment',
    phaseName: 'Proposal Repeat Loop',
    isRepeatLoop: true,
    sequenceOrder: 8,
    description: 'Resubmission of revised proposal for repeat assessment.',
  );

  static const ResearchStageDefinition prpR3 = ResearchStageDefinition(
    stageCode: 'PRP-R3',
    stageName: 'Repeat Proposal Defence',
    phaseName: 'Proposal Repeat Loop',
    isRepeatLoop: true,
    sequenceOrder: 9,
    description: 'Conduct of repeat Proposal Defence session (attemptNo = 2+).',
  );

  // ===========================================================================
  // THESIS PHASE (2)
  // ===========================================================================

  static const ResearchStageDefinition ths01 = ResearchStageDefinition(
    stageCode: 'THS-01',
    stageName: 'Thesis Research & Writing',
    phaseName: 'Thesis Phase',
    sequenceOrder: 10,
    description: 'Active research, fieldwork, data analysis, and thesis drafting.',
  );

  static const ResearchStageDefinition ths02 = ResearchStageDefinition(
    stageCode: 'THS-02',
    stageName: 'Thesis Under Examination',
    phaseName: 'Thesis Phase',
    sequenceOrder: 11,
    description: 'Supervisor readiness (PGR12-2) and Examiner evaluation (PGR09).',
  );

  // ===========================================================================
  // VIVA VOCE PHASE (2)
  // ===========================================================================

  static const ResearchStageDefinition vva01 = ResearchStageDefinition(
    stageCode: 'VVA-01',
    stageName: 'Viva Voce',
    phaseName: 'Viva Phase',
    sequenceOrder: 12,
    description: 'Conduct of Viva Voce oral examination session.',
  );

  static const ResearchStageDefinition vva02 = ResearchStageDefinition(
    stageCode: 'VVA-02',
    stageName: 'Post-Viva Correction',
    phaseName: 'Viva Phase',
    sequenceOrder: 13,
    description: 'Reviewer formal approval of Post-Viva correction matrix.',
  );

  // ===========================================================================
  // VIVA RESUBMISSION REPEAT LOOP (3)
  // ===========================================================================

  static const ResearchStageDefinition vvaR1 = ResearchStageDefinition(
    stageCode: 'VVA-R1',
    stageName: 'Thesis Revision for Resubmission',
    phaseName: 'Viva Repeat Loop',
    isRepeatLoop: true,
    sequenceOrder: 14,
    description: 'Major thesis revision following VV-RESUB outcome.',
  );

  static const ResearchStageDefinition vvaR2 = ResearchStageDefinition(
    stageCode: 'VVA-R2',
    stageName: 'Thesis Resubmitted for Examination',
    phaseName: 'Viva Repeat Loop',
    isRepeatLoop: true,
    sequenceOrder: 15,
    description: 'Resubmission of revised thesis for repeat examination.',
  );

  static const ResearchStageDefinition vvaR3 = ResearchStageDefinition(
    stageCode: 'VVA-R3',
    stageName: 'Repeat Viva Voce',
    phaseName: 'Viva Repeat Loop',
    isRepeatLoop: true,
    sequenceOrder: 16,
    description: 'Conduct of repeat Viva Voce oral examination (attemptNo = 2+).',
  );

  // ===========================================================================
  // COMPLETION & GRADUATION PHASE (3)
  // ===========================================================================

  static const ResearchStageDefinition cmp01 = ResearchStageDefinition(
    stageCode: 'CMP-01',
    stageName: 'Final Thesis Submission & Completion Clearance',
    phaseName: 'Completion Phase',
    sequenceOrder: 17,
    description: 'Final thesis deposit, library clearance, and bursary clearance.',
  );

  static const ResearchStageDefinition cmp02 = ResearchStageDefinition(
    stageCode: 'CMP-02',
    stageName: 'Completed / Eligible for Graduation',
    phaseName: 'Completion Phase',
    sequenceOrder: 18,
    description: 'Senate formal endorsement of degree completion.',
  );

  static const ResearchStageDefinition cmp03 = ResearchStageDefinition(
    stageCode: 'CMP-03',
    stageName: 'Graduated',
    phaseName: 'Completion Phase',
    sequenceOrder: 19,
    description: 'Formal convocation and degree conferment.',
  );

  // ===========================================================================
  // OUTCOME DEFINITIONS
  // ===========================================================================

  static const ResearchOutcomeDefinition pdMinor = ResearchOutcomeDefinition(
    outcomeCode: 'PD-MINOR',
    outcomeName: 'Minor Modification',
    assessmentType: AssessmentType.proposalDefence,
    isResubmission: false,
    maximumDurationMonths: 3,
  );

  static const ResearchOutcomeDefinition pdMajor = ResearchOutcomeDefinition(
    outcomeCode: 'PD-MAJOR',
    outcomeName: 'Major Modification',
    assessmentType: AssessmentType.proposalDefence,
    isResubmission: false,
    maximumDurationMonths: 6,
  );

  static const ResearchOutcomeDefinition pdResub = ResearchOutcomeDefinition(
    outcomeCode: 'PD-RESUB',
    outcomeName: 'Resubmission Required',
    assessmentType: AssessmentType.proposalDefence,
    isResubmission: true,
    maximumDurationMonths: 12,
  );

  static const ResearchOutcomeDefinition vvAccept = ResearchOutcomeDefinition(
    outcomeCode: 'VV-ACCEPT',
    outcomeName: 'Accepted Without Modification',
    assessmentType: AssessmentType.vivaVoce,
    isResubmission: false,
    maximumDurationMonths: 1,
  );

  static const ResearchOutcomeDefinition vvMinor = ResearchOutcomeDefinition(
    outcomeCode: 'VV-MINOR',
    outcomeName: 'Minor Modification',
    assessmentType: AssessmentType.vivaVoce,
    isResubmission: false,
    maximumDurationMonths: 3,
  );

  static const ResearchOutcomeDefinition vvMajor = ResearchOutcomeDefinition(
    outcomeCode: 'VV-MAJOR',
    outcomeName: 'Major Modification',
    assessmentType: AssessmentType.vivaVoce,
    isResubmission: false,
    maximumDurationMonths: 6,
  );

  static const ResearchOutcomeDefinition vvResub = ResearchOutcomeDefinition(
    outcomeCode: 'VV-RESUB',
    outcomeName: 'Resubmission Required',
    assessmentType: AssessmentType.vivaVoce,
    isResubmission: true,
    maximumDurationMonths: 12,
  );

  // ===========================================================================
  // ALL APPROVED STAGES (EXACTLY 19)
  // ===========================================================================

  static const List<ResearchStageDefinition> allStages = [
    pre01,
    prp01,
    prp02,
    prp03,
    prp04,
    prp05,
    prpR1,
    prpR2,
    prpR3,
    ths01,
    ths02,
    vva01,
    vva02,
    vvaR1,
    vvaR2,
    vvaR3,
    cmp01,
    cmp02,
    cmp03,
  ];

  static const List<ResearchOutcomeDefinition> allOutcomes = [
    pdMinor,
    pdMajor,
    pdResub,
    vvAccept,
    vvMinor,
    vvMajor,
    vvResub,
  ];

  static ResearchStageDefinition? getByCode(String stageCode) {
    final clean = stageCode.trim().toUpperCase();
    for (final s in allStages) {
      if (s.stageCode.toUpperCase() == clean) return s;
    }
    return null;
  }

  static ResearchOutcomeDefinition? getOutcomeByCode(String outcomeCode) {
    final clean = outcomeCode.trim().toUpperCase();
    for (final o in allOutcomes) {
      if (o.outcomeCode.toUpperCase() == clean) return o;
    }
    return null;
  }

  static int get stageCount => allStages.length;
}
