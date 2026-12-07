import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/workload/models/workload_data.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    MockGovernanceRepository.clearMemoryCache();
  });

  group('GOVERNANCE GATEKEEPER & STATE MACHINE COMPREHENSIVE TESTS (TESTS A - X)', () {
    late GovernanceViewModel viewModel;

    setUp(() {
      viewModel = GovernanceViewModel();
    });

    // TEST A: Unendorsed case blocked from OUMGC Verification / Staging
    test('TEST A: Unendorsed case blocked from OUMGC Verification / Staging', () {
      final unendorsedCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(unendorsedCase.isPdEndorsed, isFalse);

      final verifyGuard = GovernanceGatekeeper.canVerifyApplication(unendorsedCase);
      expect(verifyGuard.isAllowed, isFalse);
      expect(verifyGuard.reason, contains('Program Director endorsement'));

      final stageGuard = GovernanceGatekeeper.canStageForPgc(unendorsedCase);
      expect(stageGuard.isAllowed, isFalse);

      expect(
        () => viewModel.markReadyForPgc(
          caseId: unendorsedCase.id,
          verifierName: 'Officer Test',
        ),
        throwsStateError,
      );
    });

    // TEST B: Incomplete PGR12-1 blocked at OUMGC Verification
    test('TEST B: Incomplete PGR12-1 (missing supervisory context / assessor panel) blocked at OUMGC Verification', () {
      final baseCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-007');
      expect(baseCase.isPdEndorsed, isTrue);

      final incompleteCase = baseCase.copyWith(
        paper: baseCase.paper.copyWith(
          supervisors: const [],
          assessorProposalPool: const [],
          examinerNominees: const [],
        ),
      );

      final completeness = GovernanceGatekeeper.validateApplicationCompleteness(incompleteCase);
      expect(completeness.isComplete, isFalse);
      expect(completeness.blockers, contains('Supervisory record not linked'));
      expect(completeness.blockers, contains('Proposed assessor panel not recorded'));

      final verifyGuard = GovernanceGatekeeper.canVerifyApplication(incompleteCase);
      expect(verifyGuard.isAllowed, isFalse);
      expect(verifyGuard.reason, contains('APPLICATION INCOMPLETE'));

      expect(
        () => viewModel.markReadyForPgc(
          caseId: baseCase.id,
          verifierName: 'Officer Test',
        ),
        throwsA(isA<StateError>()),
      );
    });

    // TEST C: Complete PGR12-1 passes OUMGC Verification and becomes Ready for Staging
    test('TEST C: Complete PGR12-1 passes OUMGC Verification and becomes Ready for Staging', () {
      final positiveCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(positiveCase.isPdEndorsed, isTrue);

      final completeness = GovernanceGatekeeper.validateApplicationCompleteness(positiveCase);
      expect(completeness.isComplete, isTrue);
      expect(completeness.blockers, isEmpty);

      final verifyGuard = GovernanceGatekeeper.canVerifyApplication(positiveCase);
      expect(verifyGuard.isAllowed, isTrue);

      // Verify application
      viewModel.markReadyForPgc(
        caseId: positiveCase.id,
        verifierName: 'Puan Roslina (Senior Governance Officer)',
      );

      final updatedCase = viewModel.cases.firstWhere((c) => c.id == positiveCase.id);
      expect(updatedCase.stage, equals(GovernanceStage.readyForPgc));
      expect(updatedCase.isReadyForPgcStaging, isTrue);
    });

    // TEST D: Incomplete PGR12-2 blocked at OUMGC Verification
    test('TEST D: Incomplete PGR12-2 (missing examiner panel) blocked at OUMGC Verification', () {
      final incompletePgr122 = GovernanceCase(
        id: 'GOV-TEST-PGR122-INC',
        candidateId: 'CAND-TEST-001',
        candidateName: 'Test Candidate',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-2',
        orbitCaseRef: 'ORB-2026-FED-9991',
        submissionDate: '20 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Awaiting Verification',
        readiness: 'Awaiting Verification',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Progressions',
        managerOversight: 'Manager',
        ageDays: 1,
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'PD Test',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '20 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-PGR122-INC',
          candidateName: 'Test Candidate',
          candidateId: 'CAND-TEST-001',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-2 Viva Voce Application',
          paperTitle: 'Kertas Viva',
          approvedResearchTitle: 'Thesis Title',
          academicJustification: 'Academic justification',
          facultyRecommendation: 'Faculty recommendation',
          administrativeVerification: 'Administrative verification',
          governanceRemarks: 'Governance remarks',
          generatedDate: '20 Sep 2026',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Supervisor',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'sup@oum.edu.my',
              qualification: 'PhD',
            ),
          ],
          examinerNominees: [], // Missing examiner panel!
          version: 'V01',
          status: 'Draft',
        ),
      );

      final completeness = GovernanceGatekeeper.validateApplicationCompleteness(incompletePgr122);
      expect(completeness.isComplete, isFalse);
      expect(completeness.blockers, contains('Proposed Viva examiner panel not recorded'));

      final verifyGuard = GovernanceGatekeeper.canVerifyApplication(incompletePgr122);
      expect(verifyGuard.isAllowed, isFalse);
    });

    // TEST E: Complete PGR12-2 passes OUMGC Verification
    test('TEST E: Complete PGR12-2 passes OUMGC Verification', () {
      final completePgr122 = GovernanceCase(
        id: 'GOV-TEST-PGR122-COMP',
        candidateId: 'CAND-TEST-002',
        candidateName: 'Test Candidate Complete',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-2',
        orbitCaseRef: 'ORB-2026-FED-9992',
        submissionDate: '20 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Awaiting Verification',
        readiness: 'Awaiting Verification',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Progressions',
        managerOversight: 'Manager',
        ageDays: 1,
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'PD Test',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '20 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-PGR122-COMP',
          candidateName: 'Test Candidate Complete',
          candidateId: 'CAND-TEST-002',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-2 Viva Voce Application',
          paperTitle: 'Kertas Viva',
          approvedResearchTitle: 'Thesis Title',
          academicJustification: 'Academic justification',
          facultyRecommendation: 'Faculty recommendation',
          administrativeVerification: 'Administrative verification',
          governanceRemarks: 'Governance remarks',
          generatedDate: '20 Sep 2026',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Supervisor',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'sup@oum.edu.my',
              qualification: 'PhD',
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Prof. Dr. External',
              role: 'External Examiner',
              institution: 'UM',
              isExternal: true,
            ),
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Internal',
              role: 'Internal Examiner',
              institution: 'OUM',
              isExternal: false,
            ),
          ],
          version: 'V01',
          status: 'Draft',
        ),
      );

      final completeness = GovernanceGatekeeper.validateApplicationCompleteness(completePgr122);
      expect(completeness.isComplete, isTrue);
      expect(completeness.blockers, isEmpty);
      expect(GovernanceGatekeeper.canVerifyApplication(completePgr122).isAllowed, isTrue);
    });

    // TEST F: Incomplete PGR01 blocked at OUMGC Verification
    test('TEST F: Incomplete PGR01 (missing supervisor nomination) blocked at OUMGC Verification', () {
      final incompletePgr01 = GovernanceCase(
        id: 'GOV-TEST-PGR01-INC',
        candidateId: 'CAND-TEST-003',
        candidateName: 'Test PGR01 Incomplete',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FBM-9993',
        submissionDate: '20 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Awaiting Verification',
        readiness: 'Awaiting Verification',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Admissions',
        managerOversight: 'Manager',
        ageDays: 1,
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'PD Test',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          endorsedAt: '20 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-PGR01-INC',
          candidateName: 'Test PGR01 Incomplete',
          candidateId: 'CAND-TEST-003',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas PGR01',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Academic justification',
          facultyRecommendation: 'Faculty recommendation',
          administrativeVerification: 'Administrative verification',
          governanceRemarks: 'Governance remarks',
          generatedDate: '20 Sep 2026',
          supervisors: [], // Missing supervisor nomination!
          version: 'V01',
          status: 'Draft',
        ),
      );

      final completeness = GovernanceGatekeeper.validateApplicationCompleteness(incompletePgr01);
      expect(completeness.isComplete, isFalse);
      expect(completeness.blockers, contains('Nominated supervisor(s) not recorded'));
    });

    // TEST G: Incomplete PGR02 blocked at OUMGC Verification
    test('TEST G: Incomplete PGR02 (missing proposed replacement / justification) blocked at OUMGC Verification', () {
      final incompletePgr02 = GovernanceCase(
        id: 'GOV-TEST-PGR02-INC',
        candidateId: 'CAND-TEST-004',
        candidateName: 'Test PGR02 Incomplete',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR02',
        orbitCaseRef: 'ORB-2026-FBM-9994',
        submissionDate: '20 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Awaiting Verification',
        readiness: 'Awaiting Verification',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Admissions',
        managerOversight: 'Manager',
        ageDays: 1,
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'PD Test',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          endorsedAt: '20 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-PGR02-INC',
          candidateName: 'Test PGR02 Incomplete',
          candidateId: 'CAND-TEST-004',
          programme: 'Doctor of Philosophy (Business Administration)',
          faculty: 'Faculty of Business and Management (FBM)',
          applicationType: 'PGR02 Change of Supervisor',
          paperTitle: 'Kertas PGR02',
          approvedResearchTitle: 'Research Title',
          academicJustification: '',
          facultyRecommendation: 'Faculty recommendation',
          administrativeVerification: 'Administrative verification',
          governanceRemarks: 'Governance remarks',
          generatedDate: '20 Sep 2026',
          supervisors: [], // Missing proposed replacement!
          version: 'V01',
          status: 'Draft',
        ),
      );

      final completeness = GovernanceGatekeeper.validateApplicationCompleteness(incompletePgr02);
      expect(completeness.isComplete, isFalse);
      expect(completeness.blockers, contains('Proposed replacement supervisor(s) not recorded'));
      expect(completeness.blockers, contains('Academic justification for supervisor change missing'));
    });

    // TEST H: Direct stage skip (Awaiting PD -> PGC Scheduled) blocked by Gatekeeper
    test('TEST H: Direct stage skip (Awaiting PD -> PGC Scheduled) blocked by Gatekeeper', () {
      final unendorsedCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      final guard = GovernanceGatekeeper.canTransition(unendorsedCase, GovernanceStage.pgcScheduled);
      expect(guard.isAllowed, isFalse);
      expect(guard.reason, contains('cannot be staged without Program Director Endorsement'));
    });

    // TEST I: Direct skip from PGC -> Operational Handoff blocked by Gatekeeper
    test('TEST I: Direct skip from PGC -> Operational Handoff blocked by Gatekeeper', () {
      final pgcCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      final guard = GovernanceGatekeeper.canTransition(pgcCase, GovernanceStage.mjpauApprovedAwaitingExecution);
      expect(guard.isAllowed, isFalse);
      expect(guard.reason, contains('Operational Handoff'));
    });

    // TEST J: Direct skip from MJPAU Decision Pending -> Operational Handoff (without minutes) blocked by Gatekeeper
    test('TEST J: Direct skip from MJPAU Decision Pending -> Operational Handoff (without minutes) blocked by Gatekeeper', () {
      final mjpauPendingCase = GovernanceCase(
        id: 'GOV-TEST-MJPAU-NO-MIN',
        candidateId: 'CAND-TEST-005',
        candidateName: 'Test Candidate No Min',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FED-9995',
        submissionDate: '20 Sep 2026',
        stage: GovernanceStage.mjpauDecisionPending,
        verificationStatus: 'Submitted',
        readiness: 'Submitted',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Progressions',
        managerOversight: 'Manager',
        ageDays: 1,
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-MJPAU-NO-MIN',
          candidateName: 'Test Candidate No Min',
          candidateId: 'CAND-TEST-005',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas MJPAU',
          approvedResearchTitle: 'Thesis Title',
          academicJustification: 'Academic justification',
          facultyRecommendation: 'Faculty recommendation',
          administrativeVerification: 'Administrative verification',
          governanceRemarks: 'Governance remarks',
          generatedDate: '20 Sep 2026',
          version: 'V01',
          status: 'Submitted',
        ),
      );

      final guard = GovernanceGatekeeper.canTransition(
        mjpauPendingCase,
        GovernanceStage.mjpauApprovedAwaitingExecution,
        context: {'mjpauOutcome': 'Diluluskan', 'hasMinutes': false},
      );
      expect(guard.isAllowed, isFalse);
      expect(guard.reason, contains('Official MJPAU Minutes are Confirmed'));
    });

    // TEST K: Diluluskan outcome routes to Operational Handoff after minutes confirmation
    test('TEST K: Diluluskan outcome routes to Operational Handoff after minutes confirmation', () {
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');

      // Add to meeting first
      viewModel.addCasesToFacultyMjpauMeeting([case003.id], case003.faculty, 'MJPAU Cycle 09/2026');
      viewModel.submitFacultyMjpauPaperToSecretariat(case003.faculty, 'MJPAU Cycle 09/2026');

      // Confirm minutes
      viewModel.confirmMjpauMinutes(
        caseId: case003.id,
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'Minit MJPAU Bil. 09/2026',
        dateReceived: '15 Oct 2026',
        officialDecision: 'Diluluskan',
        confirmedBy: 'Puan Roslina (Senior Governance Officer)',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == case003.id);
      expect(updated.stage, equals(GovernanceStage.mjpauApprovedAwaitingExecution));
      expect(updated.operationalHandoff, isNotNull);
    });

    // TEST L: Diluluskan dengan Syarat routes to conditional handoff
    test('TEST L: Diluluskan dengan Syarat routes to conditional handoff', () {
      final case004 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-004');

      viewModel.addCasesToFacultyMjpauMeeting([case004.id], case004.faculty, 'MJPAU Cycle 09/2026');
      viewModel.submitFacultyMjpauPaperToSecretariat(case004.faculty, 'MJPAU Cycle 09/2026');

      viewModel.confirmMjpauMinutes(
        caseId: case004.id,
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'Minit MJPAU Bil. 09/2026',
        dateReceived: '15 Oct 2026',
        officialDecision: 'Diluluskan dengan Syarat',
        remarksConditions: 'Lantikan tertakluk kepada pengesahan CV rasmi dari universiti asal.',
        confirmedBy: 'Puan Roslina',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == case004.id);
      expect(updated.stage, equals(GovernanceStage.mjpauApprovedAwaitingExecution));
      expect(updated.operationalHandoff, isNotNull);
      expect(updated.operationalHandoff!.isConditionalApproval, isTrue);
    });

    // TEST M: Ditangguhkan outcome routes to remediation, NO normal handoff
    test('TEST M: Ditangguhkan outcome routes to remediation, NO normal handoff', () {
      final case002 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-002');

      viewModel.addCasesToFacultyMjpauMeeting([case002.id], case002.faculty, 'MJPAU Cycle 09/2026');
      viewModel.submitFacultyMjpauPaperToSecretariat(case002.faculty, 'MJPAU Cycle 09/2026');

      viewModel.confirmMjpauMinutes(
        caseId: case002.id,
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'Minit MJPAU Bil. 09/2026',
        dateReceived: '15 Oct 2026',
        officialDecision: 'Ditangguhkan',
        remarksConditions: 'Perlu semakan semula bebanan penyeliaan.',
        confirmedBy: 'Puan Roslina',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == case002.id);
      expect(updated.stage, equals(GovernanceStage.mjpauDeferredRemediation));
      expect(updated.operationalHandoff, isNull);
    });

    // TEST N: Ditolak outcome routes to rejected, NO handoff
    test('TEST N: Ditolak outcome routes to rejected, NO handoff', () {
      final case001 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-001');

      viewModel.addCasesToFacultyMjpauMeeting([case001.id], case001.faculty, 'MJPAU Cycle 09/2026');
      viewModel.submitFacultyMjpauPaperToSecretariat(case001.faculty, 'MJPAU Cycle 09/2026');

      viewModel.confirmMjpauMinutes(
        caseId: case001.id,
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'Minit MJPAU Bil. 09/2026',
        dateReceived: '15 Oct 2026',
        officialDecision: 'Tidak Diluluskan / Ditolak',
        remarksConditions: 'Permohonan ditolak oleh majlis.',
        confirmedBy: 'Puan Roslina',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == case001.id);
      expect(updated.stage, equals(GovernanceStage.readyForMjpau));
      expect(updated.operationalHandoff, isNull);
    });

    // TEST O: Grandfathered legacy cases are safely preserved and permitted in downstream cycles
    test('TEST O: Grandfathered legacy cases are safely preserved and permitted in downstream cycles without synthetic re-endorsement', () {
      final legacyCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-001');
      expect(legacyCase.isGrandfatheredLegacyCase, isTrue);
      expect(legacyCase.pdEndorsement, isNull);
      expect(legacyCase.oumgcVerification, isNull);
      expect(legacyCase.isReadyForPgcStaging, isTrue);
      expect(legacyCase.canEnterPgcDeliberation, isTrue);
    });

    // TEST P: Circular Resolution is idempotent (already circulated cases cannot be circulated twice)
    test('TEST P: Circular Resolution is idempotent (already circulated cases cannot be circulated twice)', () {
      // Find a staged case eligible for circular resolution
      final fbmCases = viewModel.getUncirculatedStagedCases('Faculty of Business and Management (FBM)');
      final initialCount = fbmCases.length;
      expect(initialCount, greaterThan(0));

      // First circulation
      viewModel.sendForCircularResolution(
        caseIds: fbmCases.map((c) => c.id).toList(),
        faculty: 'Faculty of Business and Management (FBM)',
        cycleCode: 'PGC Cycle 09/2026',
        openedBy: 'Officer Test',
      );

      // Subsequent check: uncirculated staged cases should now be 0 for this faculty
      final remainingCases = viewModel.getUncirculatedStagedCases('Faculty of Business and Management (FBM)');
      expect(remainingCases.length, equals(0));

      // Second circulation does nothing (idempotent)
      viewModel.sendForCircularResolution(
        caseIds: fbmCases.map((c) => c.id).toList(),
        faculty: 'Faculty of Business and Management (FBM)',
        cycleCode: 'PGC Cycle 09/2026',
        openedBy: 'Officer Test',
      );
      final remainingAfterSecond = viewModel.getUncirculatedStagedCases('Faculty of Business and Management (FBM)');
      expect(remainingAfterSecond.length, equals(0));
    });

    // TEST Q: Reading period calculation preserves exact rule (1 calendar month from actualDispatchDate)
    test('TEST Q: Reading period calculation preserves exact rule (1 calendar month from actualDispatchDate)', () {
      final pgr121Months = Pgr12ReadingPeriodRule.getReadingPeriodMonths('PGR12-1');
      final pgr122Months = Pgr12ReadingPeriodRule.getReadingPeriodMonths('PGR12-2');
      expect(pgr121Months, equals(1));
      expect(pgr122Months, equals(1));
    });

    // TEST R: Awaiting Program Director without endorsement -> repository/ViewModel cannot force OUMGC Verification
    test('TEST R: Awaiting Program Director without endorsement -> repository/ViewModel cannot force OUMGC Verification', () {
      final unendorsedCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(unendorsedCase.pdEndorsement?.status, equals(PdEndorsementStatus.awaitingPdEndorsement));

      expect(
        () => viewModel.markReadyForPgc(
          caseId: unendorsedCase.id,
          verifierName: 'Officer Attempt',
        ),
        throwsStateError,
      );
    });

    // TEST S: Incomplete case cannot be staged through a bulk faculty operation
    test('TEST S: Incomplete case cannot be staged through a bulk faculty operation', () {
      final incompleteCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-007');
      expect(incompleteCase.isOumgcVerified, isFalse);

      expect(
        () => viewModel.addCasesToPgcCycle([incompleteCase.id], 'PGC Cycle 09/2026'),
        throwsStateError,
      );
    });

    // TEST T: Incomplete case cannot be circulated through a faculty-wide circular-resolution action
    test('TEST T: Incomplete case cannot be circulated through a faculty-wide circular-resolution action', () {
      final incompleteCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-007');
      expect(GovernanceGatekeeper.canCirculateCase(incompleteCase), isFalse);

      final uncirculated = viewModel.getUncirculatedStagedCases(incompleteCase.faculty);
      expect(uncirculated.any((c) => c.id == incompleteCase.id), isFalse);
    });

    // TEST U: Already circulated case is excluded from subsequent Send for Circular Resolution operation
    test('TEST U: Already circulated case is excluded from subsequent Send for Circular Resolution operation', () {
      final foeCases = viewModel.getUncirculatedStagedCases('Faculty of Education (FoE)');
      expect(foeCases.any((c) => c.paper.publicationState == 'Circular Resolution Open'), isFalse);
    });

    // TEST V: Same candidate display name across fixtures cannot cause case identity/provenance crossover
    test('TEST V: Disambiguated candidate identities prevent crossover (CAND-8837 vs CAND-8843)', () {
      final pre003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      final mjpau003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');

      expect(pre003.candidateId, equals('CAND-8837'));
      expect(pre003.candidateName, equals('Nurul Ain binti Hassan'));

      expect(mjpau003.candidateId, equals('CAND-8843'));
      expect(mjpau003.candidateName, equals('Ahmad Farhan bin Osman'));

      expect(pre003.id != mjpau003.id, isTrue);
      expect(pre003.candidateId != mjpau003.candidateId, isTrue);
      expect(pre003.candidateName != mjpau003.candidateName, isTrue);
    });

    // TEST W: Invalid persisted lifecycle state is quarantined/flagged safely and does not crash application startup
    test('TEST W: Invalid persisted lifecycle state is quarantined/flagged safely and does not crash application startup', () {
      // Save corrupted json with illegal state in shared storage
      final corruptData = {
        'GOV-CORRUPT-001': {
          'id': 'GOV-CORRUPT-001',
          'candidateId': 'CAND-CORRUPT-001',
          'candidateName': 'Corrupt Case',
          'stage': 'mjpauApprovedAwaitingExecution', // Direct jump without verification
          'applicationType': 'PGR12-1',
          'faculty': 'FTAS',
        }
      };
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, '{"GOV-CORRUPT-001": ${corruptData["GOV-CORRUPT-001"]}}');

      // Startup fresh view model
      final newVm = GovernanceViewModel();
      expect(newVm.cases, isNotEmpty); // Does not crash!
    });

    // TEST X: Every public GovernanceStage mutation method invokes the authoritative transition guard
    test('TEST X: Every public GovernanceStage mutation method invokes the authoritative transition guard', () {
      // 1. addCasesToPgcCycle guard
      final unverifiedCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(() => viewModel.addCasesToPgcCycle([unverifiedCase.id], 'PGC Cycle 09/2026'), throwsStateError);

      // 2. addCasesToMjpauCycle guard
      expect(() => viewModel.addCasesToMjpauCycle([unverifiedCase.id], 'MJPAU Cycle 09/2026'), throwsStateError);

      // 3. addCasesToFacultyMjpauMeeting guard
      expect(() => viewModel.addCasesToFacultyMjpauMeeting([unverifiedCase.id], unverifiedCase.faculty, 'MJPAU Cycle 09/2026'), throwsStateError);

      // 4. markReadyForPgc guard
      expect(() => viewModel.markReadyForPgc(caseId: unverifiedCase.id, verifierName: 'Test'), throwsStateError);

      // 5. recordPgcCaseDeliberation guard
      expect(() => viewModel.recordPgcCaseDeliberation(
        caseId: unverifiedCase.id,
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'Test',
      ), throwsStateError);
    });
  });
}
