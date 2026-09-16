import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';

void main() {
  group('Post-PGC Decision Liquid Routing & Same-Cycle Intake Gateway Tests (Load 016)', () {
    late MockGovernanceRepository repository;
    late GovernanceViewModel viewModel;

    setUp(() {
      GovernanceViewModel.resetForTesting();
      repository = MockGovernanceRepository();
      viewModel = GovernanceViewModel(repository: repository);
    });

    test('1. Diperakukan case simultaneously has Decision Recorded audit state and readyForMjpau operational stage', () {
      final stagedCase = GovernanceCase(
        id: 'GOV-TEST-LIQUID-001',
        candidateId: 'CAND-9901',
        candidateName: 'Ahmad Danial bin Yusof',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-TEST-9901',
        submissionDate: '2026-08-15',
        stage: GovernanceStage.pgcScheduled,
        readiness: 'Agenda Ready (V01)',
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Assoc. Prof. Dr. Ahmad',
        backupOwner: 'Prof. Dr. Siti',
        team: 'Postgraduate Supervision',
        managerOversight: 'Dr. Noraini',
        ageDays: 14,
        assignedCycleCode: 'PGC Cycle 09/2026',
        pgcMeetingRef: 'Bil. 09/2026',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Siti Hawa',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '2026-08-20',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Puan Roslina',
          verifiedAt: '2026-08-21',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-LIQUID-001',
          candidateName: 'Ahmad Danial bin Yusof',
          candidateId: 'CAND-9901',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Kertas Cadangan Pelantikan Penyelia',
          approvedResearchTitle: 'Research in Educational Leadership',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommends approval.',
          administrativeVerification: 'OUMGC Verified',
          governanceRemarks: 'All M02 checks passed.',
          generatedDate: '2026-09-01, 10:00 AM',
          publicationState: 'Published for PGC Pre-Read',
          version: 'V01',
          status: 'Circulated',
        ),
      );

      viewModel.updateCase(stagedCase);

      // Record Diperakukan decision
      viewModel.recordDecision(
        caseId: stagedCase.id,
        committee: CommitteeType.pgc,
        cycleCode: 'PGC Cycle 09/2026',
        decisionOutcome: 'Diperakukan',
        decisionNotes: 'Cadangan penyelia diluluskan sebulat suara.',
        recordedBy: 'Encik Hafiz',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == stagedCase.id);

      // Verify Dual-Dimension Representation
      expect(updated.pgcDecisionStatus, equals('Diperakukan'));
      expect(updated.stage, equals(GovernanceStage.readyForMjpau));
      expect(updated.pgcMeetingRef, equals('Bil. 09/2026'));
      expect(updated.mjpauMeetingRef, equals('Bil. 09/2026'));
      expect(updated.proposedCycleCode, equals('MJPAU Cycle 09/2026'));
      expect(updated.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(updated.isEligibleForMjpauGateway, isTrue);

      // Verify Helper Classification
      expect(FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(updated), isTrue);
      expect(FacultyWorkspaceStageHelper.resolveStage(updated), equals(FacultyWorkspaceStage.readyForMjpau));
    });

    test('2. Liquid sub-tab filtering: Case appears in Decision Recorded AND Ready for MJPAU without duplication', () {
      final summary = viewModel.getFacultySummary('Faculty of Education (FoE)');
      final decisionRecordedCases = viewModel.getFacultyCases('Faculty of Education (FoE)', subTab: 'Decision Recorded');
      final readyForMjpauCases = viewModel.getFacultyCases('Faculty of Education (FoE)', subTab: 'Ready for MJPAU');

      expect(summary.decisionRecordedCount, equals(decisionRecordedCases.length));
      expect(summary.readyForMjpauCount, equals(readyForMjpauCases.length));

      // Overlap by design
      final overlap = decisionRecordedCases.where((c) => readyForMjpauCases.any((r) => r.id == c.id)).toList();
      expect(overlap.length, equals(readyForMjpauCases.length));
    });

    test('3. Same-cycle progression: Case from PGC Bil. 09/2026 is eligible in MJPAU Bil. 09/2026', () {
      final eligibleInMjpau09 = viewModel.getFacultyMjpauEligibleCases('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      expect(eligibleInMjpau09, isNotEmpty);
      for (final c in eligibleInMjpau09) {
        expect(c.pgcSourceMeetingReference, equals('Bil. 09/2026'));
        expect(c.isEligibleForMjpauGateway, isTrue);
      }
    });

    test('4. Non-endorsed (Ditangguhkan / Tidak Diperakukan) cases do not enter MJPAU gateway', () {
      final deferredCase = GovernanceCase(
        id: 'GOV-TEST-DEFERRED-001',
        candidateId: 'CAND-9902',
        candidateName: 'Zainal bin Abidin',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-TEST-9902',
        submissionDate: '2026-08-15',
        stage: GovernanceStage.pgcScheduled,
        readiness: 'Agenda Ready (V01)',
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Assoc. Prof. Dr. Ahmad',
        backupOwner: 'Prof. Dr. Siti',
        team: 'Postgraduate Supervision',
        managerOversight: 'Dr. Noraini',
        ageDays: 14,
        assignedCycleCode: 'PGC Cycle 09/2026',
        pgcMeetingRef: 'Bil. 09/2026',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Siti Hawa',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '2026-08-20',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Puan Roslina',
          verifiedAt: '2026-08-21',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-DEFERRED-001',
          candidateName: 'Zainal bin Abidin',
          candidateId: 'CAND-9902',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Kertas Cadangan',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommends approval.',
          administrativeVerification: 'OUMGC Verified',
          governanceRemarks: 'All M02 checks passed.',
          generatedDate: '2026-09-01, 10:00 AM',
          publicationState: 'Published for PGC Pre-Read',
          version: 'V01',
          status: 'Circulated',
        ),
      );

      viewModel.updateCase(deferredCase);

      viewModel.recordDecision(
        caseId: deferredCase.id,
        committee: CommitteeType.pgc,
        cycleCode: 'PGC Cycle 09/2026',
        decisionOutcome: 'Ditangguhkan',
        decisionNotes: 'Perlu maklumat lanjut mengenai CV penyelia bersama.',
        recordedBy: 'Encik Hafiz',
      );

      final updatedDeferred = viewModel.cases.firstWhere((c) => c.id == deferredCase.id);

      expect(updatedDeferred.pgcDecisionStatus, equals('Ditangguhkan'));
      expect(updatedDeferred.stage, equals(GovernanceStage.pgcScheduled));
      expect(updatedDeferred.isEligibleForMjpauGateway, isFalse);
      expect(FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(updatedDeferred), isTrue);
      expect(FacultyWorkspaceStageHelper.resolveStage(updatedDeferred), equals(FacultyWorkspaceStage.decisionRecorded));

      final readyCases = viewModel.getFacultyCases('Faculty of Education (FoE)', subTab: 'Ready for MJPAU');
      expect(readyCases.any((c) => c.id == deferredCase.id), isFalse);

      final mjpauEligible = viewModel.getFacultyMjpauEligibleCases('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      expect(mjpauEligible.any((c) => c.id == deferredCase.id), isFalse);
    });

    test('5. Conditional approval (Diperakukan dengan Pindaan) enters MJPAU gateway only after amendment verification', () {
      final condCase = GovernanceCase(
        id: 'GOV-TEST-COND-001',
        candidateId: 'CAND-9903',
        candidateName: 'Mariam binti Othman',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-TEST-9903',
        submissionDate: '2026-08-15',
        stage: GovernanceStage.pgcScheduled,
        readiness: 'Agenda Ready (V01)',
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Assoc. Prof. Dr. Ahmad',
        backupOwner: 'Prof. Dr. Siti',
        team: 'Postgraduate Supervision',
        managerOversight: 'Dr. Noraini',
        ageDays: 14,
        assignedCycleCode: 'PGC Cycle 09/2026',
        pgcMeetingRef: 'Bil. 09/2026',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Siti Hawa',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '2026-08-20',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Puan Roslina',
          verifiedAt: '2026-08-21',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-COND-001',
          candidateName: 'Mariam binti Othman',
          candidateId: 'CAND-9903',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Kertas Cadangan',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommends approval.',
          administrativeVerification: 'OUMGC Verified',
          governanceRemarks: 'All M02 checks passed.',
          generatedDate: '2026-09-01, 10:00 AM',
          publicationState: 'Published for PGC Pre-Read',
          version: 'V01',
          status: 'Circulated',
        ),
      );

      viewModel.updateCase(condCase);

      // Record conditional decision
      viewModel.recordDecision(
        caseId: condCase.id,
        committee: CommitteeType.pgc,
        cycleCode: 'PGC Cycle 09/2026',
        decisionOutcome: 'Diperakukan dengan Pindaan',
        decisionNotes: 'Lulus bersyarat mengemukakan surat perakuan institusi.',
        conditions: 'Surat perakuan majikan penyelia luar',
        recordedBy: 'Encik Hafiz',
      );

      var updated = viewModel.cases.firstWhere((c) => c.id == condCase.id);
      expect(updated.pgcDecisionStatus, equals('Diperakukan dengan Pindaan'));
      expect(updated.isAmendmentVerified, isFalse);
      expect(updated.isEligibleForMjpauGateway, isFalse);
      expect(FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(updated), isTrue);

      // Verify and clear amendment
      viewModel.verifyAndClearAmendment(
        caseId: condCase.id,
        verifiedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
      );

      updated = viewModel.cases.firstWhere((c) => c.id == condCase.id);
      expect(updated.isAmendmentVerified, isTrue);
      expect(updated.stage, equals(GovernanceStage.readyForMjpau));
      expect(updated.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(updated.isEligibleForMjpauGateway, isTrue);
      expect(FacultyWorkspaceStageHelper.resolveStage(updated), equals(FacultyWorkspaceStage.readyForMjpau));
    });

    test('6. Persistence round-trip: Diperakukan cases persist and reload into readyForMjpau cleanly', () {
      final stagedCase = GovernanceCase(
        id: 'GOV-TEST-PERSIST-001',
        candidateId: 'CAND-9904',
        candidateName: 'Norul Huda binti Mansor',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-TEST-9904',
        submissionDate: '2026-08-20',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Prototype Officer A',
        backupOwner: 'Prototype Officer B',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 5,
        assignedCycleCode: 'PGC Cycle 09/2026',
        readiness: 'Ready for Deliberation',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Assoc. Prof. Dr. Siti Hawa',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '2026-08-19',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Senior Governance Officer (Puan Roslina)',
          verifiedAt: '2026-08-20',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-PERSIST-001',
          candidateName: 'Norul Huda binti Mansor',
          candidateId: 'CAND-9904',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Cadangan Pelantikan Penyelia',
          approvedResearchTitle: 'Developing Blended Learning Competency Models for In-Service Teachers',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommends approval.',
          administrativeVerification: 'OUMGC Verified',
          governanceRemarks: 'All M02 checks passed.',
          version: 'V01',
          status: 'Published',
          publicationState: 'Published for PGC Pre-Read',
          generatedDate: '2026-08-20',
        ),
      );

      viewModel.updateCase(stagedCase);

      viewModel.recordDecision(
        caseId: stagedCase.id,
        committee: CommitteeType.pgc,
        cycleCode: 'PGC Cycle 09/2026',
        decisionOutcome: 'Diperakukan',
        decisionNotes: 'Lulus penuh.',
        recordedBy: 'Encik Hafiz',
      );

      // Create a fresh ViewModel backed by the repository to simulate browser reload
      final reloadedRepo = MockGovernanceRepository();
      final reloadedViewModel = GovernanceViewModel(repository: reloadedRepo);

      final reloadedCase = reloadedViewModel.cases.firstWhere((c) => c.id == stagedCase.id);
      expect(reloadedCase.pgcDecisionStatus, equals('Diperakukan'));
      expect(reloadedCase.stage, equals(GovernanceStage.readyForMjpau));
      expect(reloadedCase.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(reloadedCase.pgcMeetingRef, equals('Bil. 09/2026'));
      expect(reloadedCase.mjpauMeetingRef, equals('Bil. 09/2026'));
      expect(reloadedCase.isEligibleForMjpauGateway, isTrue);

      final reloadedSummary = reloadedViewModel.getFacultySummary('Faculty of Education (FoE)');
      expect(reloadedSummary.decisionRecordedCount, isPositive);
      expect(reloadedSummary.readyForMjpauCount, isPositive);
    });

    test('7. Correction 04 Live Case Reconciliation: Nurul Huda (GOV-PGC-008) in FoE same-cycle 09/2026', () {
      final freshRepo = MockGovernanceRepository();
      final freshVm = GovernanceViewModel(repository: freshRepo);

      // Verify Nurul Huda exists and is in canonical readyForMjpau waiting state on startup
      final initialHuda = freshVm.cases.firstWhere((c) => c.candidateId == 'CAND-8809');
      expect(initialHuda.candidateName, equals('Nurul Huda binti Mansor'));
      expect(initialHuda.faculty, equals('Faculty of Education (FoE)'));
      expect(initialHuda.stage, equals(GovernanceStage.readyForMjpau));
      expect(initialHuda.pgcDecisionStatus, equals('Diperakukan'));
      expect(initialHuda.isEligibleForMjpauGateway, isTrue);
      expect(GovernanceMeetingHelper.normalizeCycle(initialHuda.pgcSourceMeetingReference), equals('09/2026'));

      // View A: PGC FoE Workspace "Ready for MJPAU"
      final pgcFoeReady = freshVm.getFacultyCases('Faculty of Education (FoE)', subTab: 'Ready for MJPAU');
      expect(pgcFoeReady.any((c) => c.candidateId == 'CAND-8809'), isTrue);

      // View B: MJPAU Meeting Bil. 09/2026 Landing: FoE Eligible from PGC
      final foeSummary = freshVm.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      expect(foeSummary.eligibleCasesCount, isPositive);
      expect(foeSummary.selectedCasesCount, equals(0));

      // View C: MJPAU FoE Workspace (Bil. 09/2026) "Ready for MJPAU" Tab
      final mjpauFoeEligible = freshVm.getFacultyMjpauEligibleCases('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      expect(mjpauFoeEligible.any((c) => c.candidateId == 'CAND-8809'), isTrue);

      // Verify Provenance
      final hudaInMjpau = mjpauFoeEligible.firstWhere((c) => c.candidateId == 'CAND-8809');
      expect(hudaInMjpau.pgcSourceMeetingReference, equals('Bil. 09/2026'));
      expect(hudaInMjpau.pgcDecisionStatus, equals('Diperakukan'));
      expect(hudaInMjpau.mjpauDestinationMeetingReference, equals('Bil. 09/2026'));

      // Persistence Round-Trip Check without storage wipe
      final roundTripRepo = MockGovernanceRepository();
      final roundTripVm = GovernanceViewModel(repository: roundTripRepo);
      final roundTripHuda = roundTripVm.cases.firstWhere((c) => c.candidateId == 'CAND-8809');
      expect(roundTripHuda.pgcDecisionStatus, equals('Diperakukan'));
      expect(roundTripHuda.stage, equals(GovernanceStage.readyForMjpau));
      expect(roundTripHuda.isEligibleForMjpauGateway, isTrue);

      final reloadedFoeEligible = roundTripVm.getFacultyMjpauEligibleCases(OrbitFaculty.foe, cycleCode: 'MJPAU Cycle 09/2026');
      expect(reloadedFoeEligible.any((c) => c.candidateId == 'CAND-8809'), isTrue);
    });

    test('8. Normalized Cycle Identity Comparison across varied presentation formats', () {
      expect(GovernanceMeetingHelper.normalizeCycle('PGC Cycle 09/2026'), equals('09/2026'));
      expect(GovernanceMeetingHelper.normalizeCycle('MJPAU Cycle 09/2026'), equals('09/2026'));
      expect(GovernanceMeetingHelper.normalizeCycle('Bil. 09/2026'), equals('09/2026'));
      expect(GovernanceMeetingHelper.normalizeCycle('PGC Meeting Bil. 09/2026'), equals('09/2026'));
      expect(GovernanceMeetingHelper.normalizeCycle('MJPAU Meeting Bil. 09/2026'), equals('09/2026'));
      expect(GovernanceMeetingHelper.normalizeCycle('09/2026'), equals('09/2026'));
      expect(GovernanceMeetingHelper.normalizeCycle('9/2026'), equals('09/2026'));
      expect(GovernanceMeetingHelper.normalizeCycle('pgc_09_2026'), equals('09/2026'));
      expect(GovernanceMeetingHelper.normalizeCycle('mjpau_09_2026'), equals('09/2026'));

      expect(GovernanceMeetingHelper.formatMeetingNumber('09/2026'), equals('Bil. 09/2026'));
      expect(GovernanceMeetingHelper.formatMeetingNumber('MJPAU Cycle 09/2026'), equals('Bil. 09/2026'));
      expect(GovernanceMeetingHelper.formatMeetingNumber('PGC Cycle 09/2026'), equals('Bil. 09/2026'));
    });

    test('9. Faculty Matching Equivalence across full names, codes, and acronyms', () {
      expect(OrbitFaculty.matches('Faculty of Education (FoE)', 'FoE'), isTrue);
      expect(OrbitFaculty.matches('FoE', 'Faculty of Education (FoE)'), isTrue);
      expect(OrbitFaculty.matches('Faculty of Business and Management (FBM)', 'FBM'), isTrue);
      expect(OrbitFaculty.matches('Faculty of Technology & Applied Sciences (FTAS)', 'FTAS'), isTrue);
      expect(OrbitFaculty.matches('Faculty of Social Sciences and Humanities (FSSH)', 'FSSH'), isTrue);
      expect(OrbitFaculty.matches('Faculty of Computing and Analytics (FCA)', 'FCA'), isTrue);
      expect(OrbitFaculty.matches('FoE', 'FBM'), isFalse);
    });

    test('10. Selected vs Eligible count semantics: Selecting case reduces eligible pool and increments selected pool', () {
      final testRepo = MockGovernanceRepository();
      final testVm = GovernanceViewModel(repository: testRepo);

      final initialEligible = testVm.getFacultyMjpauEligibleCases('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      expect(initialEligible, isNotEmpty);
      final caseToSelect = initialEligible.first;

      testVm.addCasesToFacultyMjpauMeeting([caseToSelect.id], 'Faculty of Education (FoE)', 'MJPAU Cycle 09/2026');

      final updatedEligible = testVm.getFacultyMjpauEligibleCases('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      final updatedInMeeting = testVm.getFacultyMjpauInMeetingCases('Faculty of Education (FoE)', 'MJPAU Cycle 09/2026');

      expect(updatedEligible.any((c) => c.id == caseToSelect.id), isFalse);
      expect(updatedInMeeting.any((c) => c.id == caseToSelect.id), isTrue);

      // PGC historical decision recorded visibility remains intact
      final pgcDecisionsRecorded = testVm.getFacultyCases('Faculty of Education (FoE)', subTab: 'Decision Recorded');
      expect(pgcDecisionsRecorded.any((c) => c.id == caseToSelect.id), isTrue);
    });

    test('11. Comprehensive PGC to MJPAU Eligibility Routing & Multi-Pass Reload: Nurul Huda (GOV-PGC-008)', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // 1. Locate Nurul Huda
      final huda = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-008');
      expect(huda.candidateName, equals('Nurul Huda binti Mansor'));

      // 2. Deliberate with 'Diperakukan'
      vm.recordPgcCaseDeliberation(
        caseId: huda.id,
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'Senior Governance Officer',
      );

      // 3. Check in active VM
      final pgcReadyCases = vm.getFacultyCases(OrbitFaculty.foe, subTab: 'Ready for MJPAU');
      expect(pgcReadyCases.any((c) => c.id == 'GOV-PGC-008'), isTrue);

      final mjpauEligibleCases = vm.getFacultyMjpauEligibleCases(OrbitFaculty.foe, cycleCode: 'MJPAU Cycle 09/2026');
      expect(mjpauEligibleCases.any((c) => c.id == 'GOV-PGC-008'), isTrue);

      final mjpauSummary = vm.getFacultyMjpauSummary(OrbitFaculty.foe, cycleCode: 'MJPAU Cycle 09/2026');
      expect(mjpauSummary.eligibleCasesCount, equals(mjpauEligibleCases.length));
      expect(mjpauSummary.eligibleCasesCount, isPositive);

      // 4. Simulate Browser Hard-Refresh / Repository Deserialization
      final reloadedRepo = MockGovernanceRepository();
      final reloadedVm = GovernanceViewModel(repository: reloadedRepo);

      final reloadedPgcReady = reloadedVm.getFacultyCases(OrbitFaculty.foe, subTab: 'Ready for MJPAU');
      expect(reloadedPgcReady.any((c) => c.id == 'GOV-PGC-008'), isTrue);

      final reloadedMjpauEligible = reloadedVm.getFacultyMjpauEligibleCases(OrbitFaculty.foe, cycleCode: 'MJPAU Cycle 09/2026');
      expect(reloadedMjpauEligible.any((c) => c.id == 'GOV-PGC-008'), isTrue);

      final reloadedSummary = reloadedVm.getFacultyMjpauSummary(OrbitFaculty.foe, cycleCode: 'MJPAU Cycle 09/2026');
      expect(reloadedSummary.eligibleCasesCount, equals(reloadedMjpauEligible.length));
      expect(reloadedSummary.eligibleCasesCount, isPositive);

      // 5. Verify Invariant: PGC Ready for MJPAU count equals MJPAU Eligible from PGC count for FoE
      expect(reloadedPgcReady.length, equals(reloadedMjpauEligible.length));
    });

    test('12. 5-Faculty Dual-Dimension Reconciliation Invariant: All Faculties Match Gateway Across PGC & MJPAU', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      const faculties = [
        OrbitFaculty.foe,
        OrbitFaculty.fbm,
        OrbitFaculty.fssh,
        OrbitFaculty.ftas,
        OrbitFaculty.fca,
      ];

      for (final fac in faculties) {
        final pgcReady = vm.getFacultyCases(fac, subTab: 'Ready for MJPAU');
        final mjpauEligible = vm.getFacultyMjpauEligibleCases(fac, cycleCode: 'MJPAU Cycle 09/2026');
        final mjpauSummary = vm.getFacultyMjpauSummary(fac, cycleCode: 'MJPAU Cycle 09/2026');

        expect(
          pgcReady.length,
          equals(mjpauEligible.length),
          reason: 'Mismatch for faculty $fac between PGC Ready for MJPAU and MJPAU Eligible cases',
        );
        expect(
          mjpauSummary.eligibleCasesCount,
          equals(mjpauEligible.length),
          reason: 'Mismatch for faculty $fac between summary eligibleCasesCount and getFacultyMjpauEligibleCases',
        );
      }
    });
  });
}
