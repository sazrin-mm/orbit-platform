import '../../features/supervision/models/academic_report_forms.dart';
import '../../features/supervision/models/supervisee_models.dart';

/// Enum representing each step of the Proposal Defence lifecycle simulation.
enum SazrinSimulationStage {
  initialPendingPgr12,
  pgr12Endorsed,
  assessorsAppointed,
  assessorsAccepted,
  pgr11_1Submitted,
  defenceSessionConducted,
  pgr11_2Submitted,
  pgr11_3Created,
}

/// Authoritative Repository for Proposal Defence Evaluation & Chairperson Reports
/// (PGR11-1, PGR11-2, and PGR11-3).
///
/// Enforces strict candidate isolation, lifecycle gating, and simulation control.
class ProposalDefenceReportRepository {
  ProposalDefenceReportRepository._() {
    _seedInitialState();
  }

  static final ProposalDefenceReportRepository instance =
      ProposalDefenceReportRepository._();

  /// Internal storage keyed by normalized candidateId.
  final Map<String, List<Pgr11_1AssessorReport>> _pgr11_1Store = {};
  final Map<String, Pgr11_2ChairpersonReport?> _pgr11_2Store = {};
  final Map<String, CorrectionProgressRecord?> _pgr11_3Store = {};

  /// Current simulation step for Sazrin bin Mohd
  SazrinSimulationStage _sazrinStage = SazrinSimulationStage.initialPendingPgr12;

  SazrinSimulationStage get sazrinSimulationStage => _sazrinStage;

  /// Normalizes candidate identifiers to ensure strict candidate isolation.
  static String normalizeCandidateKey(String candidateId) {
    final clean = candidateId.trim().toUpperCase();
    if (clean == 'CGS-2026-PROP' ||
        clean == 'CAND-SAZRIN-MOHD' ||
        clean == 'APP-2026-SAZRIN-PGR12-1' ||
        clean.contains('SAZRIN')) {
      return 'CGS-2026-PROP';
    }
    if (clean == 'CAND-8821' ||
        clean == 'CGS-2022-8821' ||
        clean.contains('CHONG')) {
      return 'CAND-8821';
    }
    if (clean == 'CGS-2023-8819' ||
        clean == 'CAND-AHMAD-RAZAK' ||
        clean.contains('AHMAD-RAZAK')) {
      return 'CGS-2023-8819';
    }
    if (clean == 'CGS-2022-9011' ||
        clean == 'CAND-KAVITHA-RAJAN' ||
        clean.contains('KAVITHA')) {
      return 'CGS-2022-9011';
    }
    if (clean == 'CGS-2022-7712' ||
        clean == 'CAND-SITI-HAJAR-OSMAN' ||
        clean.contains('SITI-HAJAR')) {
      return 'CGS-2022-7712';
    }
    return clean;
  }

  /// Seeds initial authoritative state.
  /// Sazrin has NO reports. Chong Mei Ling retains her authentic reports.
  void _seedInitialState() {
    _pgr11_1Store.clear();
    _pgr11_2Store.clear();
    _pgr11_3Store.clear();

    // Sazrin bin Mohd (CGS-2026-PROP) starts at initial stage:
    // Has not yet completed PGR12-1 verification or PD session.
    _pgr11_1Store['CGS-2026-PROP'] = [];
    _pgr11_2Store['CGS-2026-PROP'] = null;
    _pgr11_3Store['CGS-2026-PROP'] = null;
    _sazrinStage = SazrinSimulationStage.initialPendingPgr12;

    // Chong Mei Ling (CAND-8821) — Post-PD Correction Candidate (Faculty of Education).
    // Valid historical reports for Chong Mei Ling are isolated to her candidate key.
    _pgr11_1Store['CAND-8821'] = [
      Pgr11_1AssessorReport(
        id: 'REP-PD-CAND-8821-01',
        assessorId: 'ASSESSOR-LEE',
        assessorName: 'Assoc. Prof. Dr. Lee',
        assessorAffiliation: 'Faculty of Education',
        candidateId: 'CAND-8821',
        candidateName: 'Chong Mei Ling',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        intake: 'Sept 2022 (Sem 5)',
        researchTitle:
            'Gamified Assessment Models in Malaysian Secondary Science Classrooms',
        titleFeedback: 'Title is clear and aligned with research objectives.',
        introductionBackgroundFeedback: 'Introduction provides adequate context.',
        problemStatementObjectivesFeedback:
            'Problem statement well justified with recent citations. 3 clear research objectives formulated.',
        significanceFeedback:
            'Substantial practical contribution to secondary education.',
        operationalDefinitionsFeedback:
            'Key operational constructs defined accurately.',
        literatureReviewFeedback:
            'Comprehensive literature coverage across 2020-2025.',
        methodologyFeedback: 'Clarify target sampling frame in Table 3.2.',
        recommendationsForImprovement:
            'Feasible Gantt chart timeline provided. Strengthen sampling frame.',
        result: Pgr11_1AssessmentResult.passedWithMinorCorrections,
        isDraft: false,
        submittedAt: DateTime(2026, 8, 10),
        isLocked: true,
      ),
    ];

    _pgr11_2Store['CAND-8821'] = Pgr11_2ChairpersonReport(
      id: 'REP-CHAIR-PD-CAND-8821',
      chairpersonName: 'Prof. Dr. Siti',
      candidateId: 'CAND-8821',
      candidateName: 'Chong Mei Ling',
      programme: 'Doctor of Philosophy (Education)',
      originalTitle:
          'Gamified Assessment Models in Malaysian Secondary Science Classrooms',
      sessionDate: DateTime(2026, 8, 15),
      titleFeedback: 'Title is clear and aligned with research objectives.',
      backgroundFeedback: 'Introduction provides adequate context.',
      problemStatementFeedback:
          'Elaborate on the theoretical gap connecting construct A to construct B.',
      significanceFeedback:
          'Substantial practical contribution to secondary education.',
      literatureReviewFeedback:
          'Comprehensive literature coverage across 2020-2025.',
      methodologyFeedback:
          'Clarify target population justification and sampling frame parameters.',
      recommendationsForImprovement:
          'Address sampling parameters and theoretical framing within 30 days.',
      agreedResult: Pgr11_1AssessmentResult.passedWithMinorCorrections,
      endorsingReviewerName: 'Prof. Dr. Siti (PD Chairperson)',
      panelMembers: const [
        'Prof. Dr. Siti (Chair)',
        'Assoc. Prof. Dr. Lee (Assessor)',
        'Dr. Faridah (Internal Reviewer)',
      ],
      isFinalised: true,
      submittedAt: DateTime(2026, 8, 15),
    );

    _pgr11_3Store['CAND-8821'] = CorrectionProgressRecord(
      candidateId: 'CAND-8821',
      correctionType: CorrectionStageType.proposalDefenceMinor,
      outcomeRecordedDate: DateTime.now().subtract(const Duration(days: 15)),
      submissionDeadline: DateTime.now().add(const Duration(days: 75)),
      correctionReportTitle:
          'Proposal Defence Corrections — Gamified Assessment Models',
      completionPercentage: 85.0,
      isAmendedProposalUploaded: true,
      isReviewerEndorsed: false,
      isSupervisorVerified: false,
    );
  }

  /// Reset to initial authoritative state
  void resetToInitialState() {
    _seedInitialState();
  }

  // ===========================================================================
  // QUERY METHODS (Candidate Isolation Enforced)
  // ===========================================================================

  /// Returns all PGR11-1 assessor reports for the candidate.
  List<Pgr11_1AssessorReport> getPgr11_1Reports(String candidateId) {
    final key = normalizeCandidateKey(candidateId);
    return List.unmodifiable(_pgr11_1Store[key] ?? []);
  }

  /// Returns true if at least one PGR11-1 report exists for the candidate.
  bool hasPgr11_1(String candidateId) {
    return getPgr11_1Reports(candidateId).isNotEmpty;
  }

  /// Persists or updates a PGR11-1 assessor report for a candidate.
  void savePgr11_1Report(Pgr11_1AssessorReport report) {
    final key = normalizeCandidateKey(report.candidateId);
    final list = _pgr11_1Store.putIfAbsent(key, () => []);
    final idx = list.indexWhere((r) => r.id == report.id || r.assessorId == report.assessorId);
    if (idx >= 0) {
      list[idx] = report;
    } else {
      list.add(report);
    }
  }

  /// Returns the PGR11-2 chairperson report for the candidate, or null if none.
  Pgr11_2ChairpersonReport? getPgr11_2Report(String candidateId) {
    final key = normalizeCandidateKey(candidateId);
    return _pgr11_2Store[key];
  }

  /// Returns true if a PGR11-2 chairperson report exists for the candidate.
  bool hasPgr11_2(String candidateId) {
    return getPgr11_2Report(candidateId) != null;
  }

  /// Returns the PGR11-3 correction record for the candidate, or null if none.
  CorrectionProgressRecord? getPgr11_3Report(String candidateId) {
    final key = normalizeCandidateKey(candidateId);
    return _pgr11_3Store[key];
  }

  /// Returns true if a PGR11-3 correction record exists for the candidate.
  bool hasPgr11_3(String candidateId) {
    return getPgr11_3Report(candidateId) != null;
  }

  // ===========================================================================
  // LIFECYCLE GATES VALIDATION
  // ===========================================================================

  /// Gate 1: PGR11-1 may be created ONLY after:
  /// - PGR12-1 is approved/endorsed
  /// - Assessor(s) are formally appointed
  /// - Assessor(s) accept the appointment
  /// - The proposal is made available to the appointed assessor(s)
  bool canCreatePgr11_1({
    required String candidateId,
    bool isPgr12Endorsed = false,
    bool areAssessorsAppointed = false,
    bool areAssessorsAccepted = false,
    bool isProposalAvailable = false,
  }) {
    final key = normalizeCandidateKey(candidateId);

    if (key == 'CGS-2026-PROP') {
      // In simulation mode, evaluate according to simulation stage or parameters
      if (isPgr12Endorsed &&
          areAssessorsAppointed &&
          areAssessorsAccepted &&
          isProposalAvailable) {
        return true;
      }
      return _sazrinStage.index >= SazrinSimulationStage.assessorsAccepted.index;
    }

    // Default for other candidates: check explicit gate parameters
    return isPgr12Endorsed &&
        areAssessorsAppointed &&
        areAssessorsAccepted &&
        isProposalAvailable;
  }

  /// Gate 2: PGR11-2 may be created ONLY after:
  /// - The Proposal Defence session is scheduled and conducted
  /// - The appointed chairperson submits the consolidated report
  bool canCreatePgr11_2({
    required String candidateId,
    bool isSessionConducted = false,
    bool hasAssessorReportSubmitted = false,
  }) {
    final key = normalizeCandidateKey(candidateId);

    if (key == 'CGS-2026-PROP') {
      if (isSessionConducted && hasAssessorReportSubmitted) {
        return true;
      }
      return _sazrinStage.index >=
          SazrinSimulationStage.defenceSessionConducted.index;
    }

    return isSessionConducted && hasAssessorReportSubmitted;
  }

  /// Gate 3: PGR11-3 may be created ONLY when:
  /// - PGR11-2 records a correction outcome such as Minor Corrections, Major Corrections or Resubmission
  bool canCreatePgr11_3({
    required String candidateId,
    Pgr11_1AssessmentResult? outcome,
  }) {
    final report = getPgr11_2Report(candidateId);
    final effectiveOutcome = outcome ?? report?.agreedResult;
    if (effectiveOutcome == null) return false;

    return effectiveOutcome ==
            Pgr11_1AssessmentResult.passedWithMinorCorrections ||
        effectiveOutcome ==
            Pgr11_1AssessmentResult.passedWithMajorCorrections ||
        effectiveOutcome == Pgr11_1AssessmentResult.resubmission;
  }

  // ===========================================================================
  // SIMULATION ADVANCEMENT CONTROLLER (SAZRIN'S ACTUAL DATA ONLY)
  // ===========================================================================

  /// Advances Sazrin bin Mohd through the controlled simulation steps.
  ///
  /// Lifecycle order:
  /// 0. Initial: PGR12-1 Pending → Zero reports
  /// 1. PGR12-1 Approved/Endorsed
  /// 2. Assessors Appointed (Dr. Abdul Mutalib & Assoc. Prof. Dr. Zabeda)
  /// 3. Assessors Accept
  /// 4. PGR11-1 Submitted (Dr. Abdul Mutalib submits authentic DBA assessment)
  /// 5. Proposal Defence Session Conducted (4 Nov 2026)
  /// 6. PGR11-2 Submitted (Chairperson Assoc. Prof. Ts. Dr. Shishi Kumar submits)
  /// 7. PGR11-3 Created (Minor Corrections Matrix created)
  void advanceSazrinSimulation(SazrinSimulationStage targetStage) {
    _sazrinStage = targetStage;

    // 1. Initial State or before PGR11-1
    if (targetStage.index < SazrinSimulationStage.pgr11_1Submitted.index) {
      _pgr11_1Store['CGS-2026-PROP'] = [];
      _pgr11_2Store['CGS-2026-PROP'] = null;
      _pgr11_3Store['CGS-2026-PROP'] = null;
      return;
    }

    // 2. PGR11-1 Submitted stage
    if (targetStage.index >= SazrinSimulationStage.pgr11_1Submitted.index) {
      _pgr11_1Store['CGS-2026-PROP'] = [
        Pgr11_1AssessorReport(
          id: 'PGR11-1-SAZRIN-MUTALIB',
          assessorId: 'ACAD-ABDUL-MUTALIB',
          assessorName: 'Dr. Abdul Mutalib bin Mohamed Azim',
          assessorAffiliation: 'Faculty of Business & Management',
          candidateId: 'CGS-2026-PROP',
          candidateName: 'Sazrin bin Mohd',
          programme: 'Doctor of Business Administration (DBA)',
          learningCentre: 'Main Campus (Kuala Lumpur)',
          intake: 'January 2026 (Sem 2)',
          researchTitle:
              'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          titleFeedback:
              'The research title is clear, focused, and accurately reflects the DBA research scope within Malaysian public sector human resource management.',
          introductionBackgroundFeedback:
              'Background provides comprehensive context on the Malaysian Public Service Modernisation and public employee performance frameworks.',
          problemStatementObjectivesFeedback:
              'Problem statement thoroughly articulates the gap in public service motivation and leadership mediation. Four research objectives are well formulated.',
          significanceFeedback:
              'Substantial applied practical contributions to Malaysian Public Service governance, JPA appraisal frameworks, and organizational productivity.',
          operationalDefinitionsFeedback:
              'Key operational constructs (Public Service Motivation, Job Performance, Transformational Leadership) defined with validated academic citations.',
          literatureReviewFeedback:
              'Rigorous literature review spanning contemporary 2020-2025 empirical public sector studies and Self-Determination Theory foundation.',
          methodologyFeedback:
              'Quantitative cross-sectional survey design is appropriate. Recommend ensuring G*Power sample size calculation aligns with federal department sampling units.',
          recommendationsForImprovement:
              'Address the sampling frame distribution across federal versus state departments. Feasible 24-month research roadmap presented.',
          result: Pgr11_1AssessmentResult.passedWithMinorCorrections,
          isDraft: false,
          submittedAt: DateTime(2026, 11, 2),
          isLocked: true,
        ),
      ];
    }

    // 3. PGR11-2 Submitted stage (Proposal Defence Conducted + Chairperson Report)
    if (targetStage.index >= SazrinSimulationStage.pgr11_2Submitted.index) {
      _pgr11_2Store['CGS-2026-PROP'] = Pgr11_2ChairpersonReport(
        id: 'PGR11-2-SAZRIN-CONSOLIDATED',
        chairpersonName: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        programme: 'Doctor of Business Administration (DBA)',
        originalTitle:
            'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        sessionDate: DateTime(2026, 11, 4, 10, 0),
        sessionVenue: 'Google Meet (Online Session)',
        titleFeedback:
            'Title confirmed and approved by panel as original proposed title.',
        backgroundFeedback:
            'Candidate demonstrated authoritative mastery of the research background and national policy imperatives.',
        problemStatementFeedback:
            'Panel commended the clarity of the public service performance problem statement.',
        significanceFeedback:
            'High industry and managerial relevance for public administration human capital planning in Malaysia.',
        literatureReviewFeedback:
            'Sound theoretical basis connecting transformational leadership to motivation constructs.',
        methodologyFeedback:
            'Clarify sampling criteria in Chapter 3 to specify ministerial grade ranges for survey respondents.',
        recommendationsForImprovement:
            'Incorporate sampling parameters into PGR11-3 matrix with page references within 30 days.',
        suggestionsForNextPresentation:
            'Maintain current methodological rigor for Phase 2 data collection.',
        agreedResult: Pgr11_1AssessmentResult.passedWithMinorCorrections,
        endorsingReviewerName:
            'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal (PD Chairperson)',
        panelMembers: const [
          'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal (Chairperson)',
          'Dr. Abdul Mutalib bin Mohamed Azim (Internal Assessor)',
          'Assoc. Prof. Dr. Zabeda Abdul Hamid (External Assessor)',
        ],
        isFinalised: true,
        submittedAt: DateTime(2026, 11, 4, 12, 30),
      );
    } else {
      _pgr11_2Store['CGS-2026-PROP'] = null;
    }

    // 4. PGR11-3 Created stage (Post-PD Minor Corrections Matrix)
    if (targetStage.index >= SazrinSimulationStage.pgr11_3Created.index) {
      _pgr11_3Store['CGS-2026-PROP'] = CorrectionProgressRecord(
        candidateId: 'CGS-2026-PROP',
        correctionType: CorrectionStageType.proposalDefenceMinor,
        outcomeRecordedDate: DateTime(2026, 11, 4),
        submissionDeadline: DateTime(2026, 12, 4),
        correctionReportTitle:
            'PGR11-3 Post-Proposal Defence Minor Corrections — Job Performance Public Sector',
        completionPercentage: 0.0,
        isAmendedProposalUploaded: false,
        isReviewerEndorsed: false,
        isSupervisorVerified: false,
      );
    } else {
      _pgr11_3Store['CGS-2026-PROP'] = null;
    }
  }

  /// Direct method to record an assessor report with strict gate checks
  void addPgr11_1Report({
    required String candidateId,
    required Pgr11_1AssessorReport report,
    bool bypassGate = false,
  }) {
    if (!bypassGate && !canCreatePgr11_1(candidateId: candidateId)) {
      throw StateError(
        'Cannot create PGR11-1 report: Prerequisites (PGR12-1 endorsement, assessor appointment, acceptance, and proposal access) are incomplete.',
      );
    }

    final key = normalizeCandidateKey(candidateId);
    _pgr11_1Store.putIfAbsent(key, () => []).add(report);
  }

  /// Direct method to record a chairperson report with strict gate checks
  void setPgr11_2Report({
    required String candidateId,
    required Pgr11_2ChairpersonReport report,
    bool bypassGate = false,
  }) {
    if (!bypassGate && !canCreatePgr11_2(candidateId: candidateId)) {
      throw StateError(
        'Cannot create PGR11-2 report: Proposal Defence session has not been conducted.',
      );
    }

    final key = normalizeCandidateKey(candidateId);
    _pgr11_2Store[key] = report;
  }
}
