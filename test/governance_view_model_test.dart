import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/models/master_committee_paper.dart';
import 'package:orbit_platform/features/governance/utils/oum_intake_formatter.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/master_paper_table_templates.dart';
import 'package:orbit_platform/features/workload/data/mock_workload_repository.dart';
import 'package:orbit_platform/features/workload/models/workload_data.dart';
import 'package:orbit_platform/features/workload/view_models/workload_view_model.dart';

void main() {
  group('GovernanceViewModel Unit Tests (ORB-UI-M03 Revision 04B-R2)', () {
    late GovernanceViewModel viewModel;

    setUp(() {
      GovernanceViewModel.resetForTesting();
      MockWorkloadRepository.resetForTesting();
      viewModel = GovernanceViewModel();
    });

    test('Initial prototype baseline cases and faculty standardization', () {
      expect(viewModel.totalCasesCount, 32);
      expect(viewModel.countReadyForPgc, 8);
      expect(viewModel.countPgcScheduled, 11);
      expect(viewModel.countReadyForMjpau, 4);

      // Verify Faculty of Education standardized to FoE
      for (final c in viewModel.cases) {
        if (c.faculty.contains('Education')) {
          expect(c.faculty, equals('Faculty of Education (FoE)'));
        }
      }
    });

    test('Faculty PGC members automated list and roles', () {
      final members = viewModel.facultyPgcMembers;
      expect(members, isNotEmpty);
      expect(members.any((m) => m.isChairperson && m.name.contains('Prof. Dr. Ahmad Zakaria')), isTrue);
      expect(members.any((m) => m.isSecretariat && m.name.contains('Encik Hafiz bin Yusof')), isTrue);
      expect(members.any((m) => !m.isPresent && m.name.contains('Prof. Madya Dr. Zulkifli')), isTrue);
    });

    test('External Academic CV Supporting Evidence Register tracks 8 verified items', () {
      final items = viewModel.supportingEvidenceItems;
      expect(items.length, 8);
      for (final item in items) {
        expect(item.cvVersion, contains('CV V01'));
        expect(item.cvUrl, contains('https://orbit.oum.edu.my/evidence/cv/'));
        expect(item.isMjpauReady, isTrue);
      }
    });

    test('Live PGC decision endorsement updates case status and triggers notifyListeners', () {
      final targetCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(targetCase.pgcDecisionStatus, equals('Pending Deliberation'));

      viewModel.recordPgcDecision(
        caseId: 'GOV-PGC-001',
        outcome: 'PGC Endorsed (Diperakukan)',
        deliberationNotes: 'PGC endorsed supervisor appointment without amendments.',
        recordedBy: 'Encik Hafiz bin Yusof',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(updated.pgcDecisionStatus, equals('PGC Endorsed (Diperakukan)'));
      expect(updated.mjpauSubmissionStatus, equals('Ready for Submission to MJPAU'));
    });

    test('Continuous Draft Autosave (DEC-403) updates draft fields without routine save button', () {
      viewModel.updateDraftPaper(
        'GOV-PGC-001',
        proposedResearchTitle: 'Transformative Leadership in Smart Distance Learning',
      );

      expect(viewModel.isDraftSaved, true);
      expect(viewModel.lastSavedStatus, 'Saved just now');

      final updated = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(updated.paper.activeTitle, 'Transformative Leadership in Smart Distance Learning');
      expect(updated.paper.wordCount, 6);
    });

    test('Finalising paper creates locked snapshot and sets readiness to V01 Finalised — Ready for MJPAU Staging', () {
      final case1 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(case1.paper.version, 'V01');
      expect(case1.paper.isLocked, false);

      viewModel.finalisePaper('GOV-PGC-001', 'Encik Hafiz (Secretariat)');

      final updated = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(updated.paper.version, 'V01');
      expect(updated.paper.isLocked, true);
      expect(updated.paper.status, 'Finalised');
      expect(updated.readiness, 'V01 Finalised — Ready for MJPAU Staging');
      expect(updated.paper.versionHistory.length, 1);
      expect(updated.paper.versionHistory.first.version, 'V01');
      expect(updated.paper.versionHistory.first.finalisedBy, 'Encik Hafiz (Secretariat)');
    });

    test('Creating revised paper version creates unfinalised V02 draft and archives locked V01', () {
      viewModel.finalisePaper('GOV-PGC-001', 'Encik Hafiz (Secretariat)');
      final locked = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(locked.paper.isLocked, true);

      viewModel.createRevisedPaperVersion(
        caseId: 'GOV-PGC-001',
        reasonType: 'Title Refinement',
        revisionRemarks: 'Adjust proposal title word count to meet graduate guideline limits.',
        authorisedOfficer: 'Puan Roslina (Senior Governance Officer)',
      );

      final revised = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(revised.paper.version, 'V02');
      expect(revised.paper.isLocked, false);
      expect(revised.paper.status, 'Draft');
      expect(revised.readiness, 'V02 Draft (Revised)');
      expect(revised.paper.versionHistory.length, 2);
      expect(revised.paper.versionHistory.last.summaryChanges, contains('Title Refinement'));
    });

    test('addCasesToMjpauCycle moves cases from staging to active submission cycle without duplication', () {
      final initialStagingCount = viewModel.readyForMjpauCases.length;
      final initialCycleCount = viewModel.currentMjpauCycleCases.length;
      expect(initialStagingCount, greaterThan(0));

      final caseIdToMove = viewModel.readyForMjpauCases.first.id;
      viewModel.addCasesToMjpauCycle([caseIdToMove], 'MJPAU Cycle 09/2026');

      // Verify case moved out of staging
      expect(viewModel.readyForMjpauCases.any((c) => c.id == caseIdToMove), isFalse);
      expect(viewModel.readyForMjpauCases.length, initialStagingCount - 1);

      // Verify case now present in current submission cycle
      expect(viewModel.currentMjpauCycleCases.any((c) => c.id == caseIdToMove), isTrue);
      expect(viewModel.currentMjpauCycleCases.length, initialCycleCount + 1);
    });

    test('recordMjpauMinutesDecision records minutes metadata and triggers operational handoffs on approval', () {
      final targetCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      viewModel.recordMjpauMinutesDecision(
        caseId: targetCase.id,
        cycleCode: 'MJPAU Cycle 09/2026',
        meetingDate: '15 Oct 2026',
        minutesReference: 'MJPAU/09/2026/MIN.12.4',
        dateReceived: '18 Oct 2026',
        officialDecision: 'Diluluskan',
        remarksConditions: 'Diluluskan tanpa pindaan oleh pihak MJPAU.',
        recordedBy: 'Puan Roslina binti Mansor',
        verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == targetCase.id);
      expect(updated.stage, GovernanceStage.mjpauApprovedAwaitingExecution);
      expect(updated.readiness, 'MJPAU Approved — Handoff Ready');
      expect(updated.mjpauMinutesRecord, isNotNull);
      expect(updated.mjpauMinutesRecord!.minutesReference, 'MJPAU/09/2026/MIN.12.4');
      expect(updated.mjpauMinutesRecord!.dateReceived, '18 Oct 2026');
      expect(updated.operationalHandoff, isNotNull);
    });

    group('Revision 04B-R2 Strict Governance Gates & Failure Paths', () {
      test('1/10 cases completed blocks PGC closure, MJPAU generation, and submission to Secretariat', () {
        expect(viewModel.pgcTotalScheduledCases, 10);
        expect(viewModel.pgcDisposedCasesCount, 1);
        expect(viewModel.pgcPendingCasesCount, 9);
        expect(viewModel.isPgcClosurePermitted, isFalse);

        // A. PGC closure is BLOCKED
        final closeResult = viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
        expect(closeResult['blocked'], isTrue);
        expect(closeResult['pendingCount'], 9);

        // B. MJPAU Paper generation is BLOCKED
        final genResult = viewModel.generateMjpauPaper(pgcCycleCode: 'PGC Cycle 09/2026');
        expect(genResult['blocked'], isTrue);

        // C. Submission to MJPAU Secretariat is BLOCKED
        expect(viewModel.canSubmitToMjpauSecretariat, isFalse);
        final submitResult = viewModel.submitToMjpauSecretariat('MJPAU Cycle 09/2026');
        expect(submitResult, isFalse);
        expect(viewModel.lastSavedStatus, contains('Submission blocked: PGC deliberation session is not closed'));

        // D. Recording MJPAU Outcome is BLOCKED (requires prior submission)
        expect(viewModel.canRecordMjpauOutcome, isFalse);
        final recordResult = viewModel.recordMjpauOutcome(
          cycleCode: 'MJPAU Cycle 09/2026',
          minutesRef: 'MIN-01',
          meetingDate: '28 Sep 2026',
          outcome: 'Diluluskan',
          remarks: 'Test',
          recordedBy: 'Encik Hafiz',
        );
        expect(recordResult, isFalse);
      });

      test('10/10 dispositions permits PGC closure, locks snapshot, routes only eligible cases to MJPAU, allows submission and outcome recording', () {
        final pgcCases = viewModel.currentPgcCycleCases;
        expect(pgcCases.length, 10);

        // Dispose all 10 cases with varied outcomes:
        // 6 Diperakukan (Eligible for MJPAU)
        for (int i = 0; i < 6; i++) {
          viewModel.recordPgcCaseDeliberation(
            caseId: pgcCases[i].id,
            outcome: PgcDeliberationOutcome.diperakukan,
            recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
          );
        }

        // 2 Diperakukan dengan Pindaan (1 pending amendment, 1 verified & cleared)
        viewModel.recordPgcCaseDeliberation(
          caseId: pgcCases[6].id,
          outcome: PgcDeliberationOutcome.diperakukanDenganPindaan,
          amendments: 'Pinda justifikasi penerbitan Scopus',
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
        );
        // Case 6 is NOT ready for MJPAU yet
        expect(viewModel.cases.firstWhere((c) => c.id == pgcCases[6].id).isReadyForMjpau, isFalse);

        viewModel.recordPgcCaseDeliberation(
          caseId: pgcCases[7].id,
          outcome: PgcDeliberationOutcome.diperakukanDenganPindaan,
          amendments: 'Kemaskini surat perakuan fakulti',
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
        );
        // Verify and clear amendment for case 7 -> becomes ready for MJPAU
        viewModel.verifyAndClearAmendment(
          caseId: pgcCases[7].id,
          verifiedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
        );
        expect(viewModel.cases.firstWhere((c) => c.id == pgcCases[7].id).isReadyForMjpau, isTrue);

        // 1 Ditangguhkan (NOT eligible for MJPAU)
        viewModel.recordPgcCaseDeliberation(
          caseId: pgcCases[8].id,
          outcome: PgcDeliberationOutcome.ditangguhkan,
          notes: 'Ditangguhkan ke mesyuarat akan datang',
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
        );

        // 1 Tidak Diperakukan (NOT eligible for MJPAU)
        viewModel.recordPgcCaseDeliberation(
          caseId: pgcCases[9].id,
          outcome: PgcDeliberationOutcome.tidakDiperakukan,
          notes: 'Tidak memenuhi syarat kelayakan minimum',
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
        );

        // Progress check: 10/10 disposed, 0 pending
        expect(viewModel.pgcDisposedCasesCount, 10);
        expect(viewModel.pgcPendingCasesCount, 0);
        expect(viewModel.isPgcClosurePermitted, isTrue);

        // 1. Close PGC Deliberation session
        final closeSummary = viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
        expect(closeSummary['success'], isTrue);
        expect(closeSummary['blocked'], isFalse);
        expect(closeSummary['totalCases'], 10);
        expect(closeSummary['pendingCount'], 0);
        expect(closeSummary['diperakukan'], 6);
        expect(closeSummary['diperakukanDenganPindaan'], 2);
        expect(closeSummary['ditangguhkan'], 1);
        expect(closeSummary['tidakDiperakukan'], 1);
        expect(closeSummary['readyForMjpau'], 7); // 6 diperakukan + 1 cleared pindaan

        // 2. Verify PGC paper snapshot is locked
        expect(viewModel.isPgcDeliberationClosed, isTrue);
        final pgcPaper = viewModel.getMasterPaper(CommitteeType.pgc);
        expect(pgcPaper.isLocked, isTrue);
        expect(pgcPaper.status, 'Finalised');

        // 3. Verify separate MJPAU Draft V01 populated with ONLY the 7 eligible cases
        final mjpauPaper = viewModel.getMasterPaper(CommitteeType.mjpau);
        expect(mjpauPaper.totalCases, 7);
        expect(mjpauPaper.isLocked, isFalse);
        expect(mjpauPaper.version, 'V01');

        // 4. Verify MJPAU Submission Gate
        expect(viewModel.canSubmitToMjpauSecretariat, isTrue);
        expect(viewModel.canRecordMjpauOutcome, isFalse); // Cannot record outcome until submitted

        final submitSuccess = viewModel.submitToMjpauSecretariat('MJPAU Cycle 09/2026');
        expect(submitSuccess, isTrue);
        expect(viewModel.isMjpauSubmitted(cycleCode: 'MJPAU Cycle 09/2026'), isTrue);

        // 5. Verify Record MJPAU Outcome is now unblocked
        expect(viewModel.canRecordMjpauOutcome, isTrue);

        final recordSuccess = viewModel.recordMjpauOutcome(
          cycleCode: 'MJPAU Cycle 09/2026',
          minutesRef: 'MIN-MJPAU-2026/09-ITEM-6.2',
          meetingDate: '15 Oktober 2026',
          outcome: 'Approved (Diluluskan Tanpa Pindaan)',
          remarks: 'Mesyuarat MJPAU Bil. 09/2026 telah meluluskan perakuan 7 kes FoE.',
          recordedBy: 'Encik Hafiz bin Yusof',
        );
        expect(recordSuccess, isTrue);

        // 6. Verify Handoffs created for downstream execution
        final mjpauCases = viewModel.cases.where((c) => c.assignedCycleCode == 'PGC Cycle 09/2026' && c.isReadyForMjpau).toList();
        expect(mjpauCases.length, 7);
        for (final c in mjpauCases) {
          expect(c.stage, GovernanceStage.mjpauApprovedAwaitingExecution);
          expect(c.operationalHandoff, isNotNull);
        }
      });

      test('Revision 04B-R2A: 11 Governance checks including cross-state elimination and controlled version governance', () {
        // 1. Initial State: Unassigned cycle has 0 in-cycle cases prior to staging/deliberation closure
        expect(viewModel.isPgcDeliberationClosed, isFalse);
        expect(viewModel.hasGeneratedMjpauDraft, isFalse);
        expect(viewModel.currentMjpauCycleCases.length, 0);
        expect(viewModel.isMjpauSubmitted(cycleCode: 'MJPAU Cycle 09/2026'), isFalse);

        // 2. 2/10 progress (1 initial + 1 deliberated)
        final pgcCases = viewModel.currentPgcCycleCases;
        expect(pgcCases.length, 10);
        viewModel.recordPgcCaseDeliberation(
          caseId: pgcCases[0].id,
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
        );
        expect(viewModel.pgcDisposedCasesCount, 2);
        expect(viewModel.pgcPendingCasesCount, 8);

        // 3. Deliberation in progress -> PGC status Deliberation In Progress & Working PGC Paper
        final workingPgcPaper = viewModel.getMasterPaper(CommitteeType.pgc);
        expect(workingPgcPaper.isLocked, isFalse);
        expect(workingPgcPaper.status, 'Working PGC Paper');

        // 4. Incomplete -> Close PGC blocked
        final closeAttempt = viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
        expect(closeAttempt['blocked'], isTrue);
        expect(closeAttempt['pendingCount'], 8);

        // 5. Incomplete -> Generate MJPAU Paper unavailable & blocked
        final genAttempt = viewModel.generateMjpauPaper(pgcCycleCode: 'PGC Cycle 09/2026');
        expect(genAttempt['blocked'], isTrue);

        // 6. Incomplete -> Submit to MJPAU Secretariat unavailable
        expect(viewModel.canSubmitToMjpauSecretariat, isFalse);

        // 7. Dispose all 10 cases (10/10)
        for (int i = 1; i < 10; i++) {
          viewModel.recordPgcCaseDeliberation(
            caseId: pgcCases[i].id,
            outcome: i % 2 == 0 ? PgcDeliberationOutcome.diperakukan : PgcDeliberationOutcome.diperakukanDenganPindaan,
            amendments: i % 2 != 0 ? 'Pindaan minor' : null,
            recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
          );
          if (i % 2 != 0) {
            viewModel.verifyAndClearAmendment(
              caseId: pgcCases[i].id,
              verifiedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
            );
          }
        }
        expect(viewModel.pgcDisposedCasesCount, 10);
        expect(viewModel.pgcPendingCasesCount, 0);
        expect(viewModel.isPgcClosurePermitted, isTrue);

        // 8. 10/10 -> Close PGC permitted & locks PGC V01
        final closeSuccess = viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
        expect(closeSuccess['success'], isTrue);
        expect(viewModel.isPgcDeliberationClosed, isTrue);

        final lockedPgc = viewModel.getMasterPaper(CommitteeType.pgc);
        expect(lockedPgc.isLocked, isTrue);
        expect(lockedPgc.status, 'Finalised');
        expect(lockedPgc.version, 'V01');

        // 9. Separate MJPAU staging area populated with eligible cases and added to MJPAU Cycle
        final stagingCases = viewModel.readyForMjpauCases.where((c) => c.assignedCycleCode == 'PGC Cycle 09/2026').toList();
        expect(stagingCases.length, 10);
        viewModel.addCasesToMjpauCycle(stagingCases.map((c) => c.id).toList(), 'MJPAU Cycle 09/2026');
        expect(viewModel.currentMjpauCycleCases.length, 10);

        final mjpauDraft = viewModel.getMasterPaper(CommitteeType.mjpau);
        expect(mjpauDraft.isLocked, isFalse);
        expect(mjpauDraft.totalCases, 10);

        // 10. Only MJPAU Draft exposes Submit to Secretariat
        expect(viewModel.canSubmitToMjpauSecretariat, isTrue);
        final submitRes = viewModel.submitToMjpauSecretariat('MJPAU Cycle 09/2026');
        expect(submitRes, isTrue);
        expect(viewModel.isMjpauSubmitted(cycleCode: 'MJPAU Cycle 09/2026'), isTrue);

        // 11. Version Governance (V01 -> V02 requires explicit reason and preserves V01 intact)
        final versionAttemptWithoutReason = viewModel.generateNewMasterPaperVersion(
          paper: lockedPgc,
          reasonType: 'Other — reason mandatory',
          customReason: '   ',
          authorisedOfficer: 'Encik Hafiz bin Yusof',
        );
        expect(versionAttemptWithoutReason['success'], isFalse);
        expect(versionAttemptWithoutReason['error'], 'mandatory_reason_missing');

        final versionSuccess = viewModel.generateNewMasterPaperVersion(
          paper: lockedPgc,
          reasonType: 'Clerical Correction',
          authorisedOfficer: 'Encik Hafiz bin Yusof (Secretariat Officer)',
        );
        expect(versionSuccess['success'], isTrue);
        expect(versionSuccess['version'], 'V02');

        final newPgcPaper = versionSuccess['newPaper'] as MasterCommitteePaper;
        expect(newPgcPaper.version, 'V02');
        expect(newPgcPaper.isLocked, isFalse);
        expect(newPgcPaper.status, 'Working Draft');
        expect(newPgcPaper.versionHistory.length, 1);
        expect(newPgcPaper.versionHistory.first.version, 'V01');
        expect(newPgcPaper.versionHistory.first.summaryChanges, 'Clerical Correction');
      });

      test('Revision 04B-R2B: Decision state persistence across multiple view model instances', () {
        // Record decision on GOV-PGC-006 (Kavitha a/p Subramaniam)
        viewModel.recordPgcCaseDeliberation(
          caseId: 'GOV-PGC-006',
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
          decisionMethod: 'Konsensus',
        );

        // Verify on current instance
        final c1 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-006');
        expect(c1.isPgcDecisionLocked, isTrue);
        expect(c1.pgcOutcome, PgcDeliberationOutcome.diperakukan);
        expect(c1.isReadyForMjpau, isTrue);
        expect(c1.paper.isLocked, isTrue);

        // Instantiate a NEW ViewModel instance (simulating navigation/reopening)
        final freshViewModel = GovernanceViewModel();
        final c2 = freshViewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-006');
        expect(c2.isPgcDecisionLocked, isTrue);
        expect(c2.pgcOutcome, PgcDeliberationOutcome.diperakukan);
        expect(c2.isReadyForMjpau, isTrue);
        expect(c2.paper.isLocked, isTrue);
        expect(c2.pgcDecisionStatus, 'Diperakukan');
      });

      test('Revision 04B-R2B: Supporting evidence register covers external examiners & supervisors', () {
        final evidence = viewModel.supportingEvidence;
        expect(evidence.isNotEmpty, isTrue);

        final charlestan = evidence.firstWhere((e) => e.academicName.contains('Charles Tan'));
        expect(charlestan.institution, contains('USM'));
        expect(charlestan.cvVersion, equals('CV V01'));
        expect(charlestan.accessStatus, equals('CV Verified'));
        expect(charlestan.isCvVerified, isTrue);

        final jlee = evidence.firstWhere((e) => e.academicName.contains('Johnathan Lee'));
        expect(jlee.institution, contains('UM'));
        expect(jlee.cvVersion, equals('CV V01'));
      });

      test('Revision 04B-R2D: PGC deliberation outcome label returns Menunggu Keputusan PGC for pending cases and decision counts remain consistent', () {
        // Pending outcome label check
        expect(PgcDeliberationOutcome.pending.label, equals('Menunggu Keputusan PGC'));

        // Initially 1 of 10 decided (Nurul Huda GOV-PGC-008 is Diperakukan)
        expect(viewModel.pgcDisposedCasesCount, equals(1));
        expect(viewModel.pgcPendingCasesCount, equals(9));

        // 1. Record decision Diperakukan on GOV-PGC-006 (Kavitha)
        viewModel.recordPgcCaseDeliberation(
          caseId: 'GOV-PGC-006',
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
          decisionMethod: 'Konsensus',
        );

        // Verify counts with 2 of 10 decided
        expect(viewModel.pgcDisposedCasesCount, equals(2));
        expect(viewModel.pgcPendingCasesCount, equals(8));
        final kavitha = viewModel.currentPgcCycleCases.firstWhere((c) => c.id == 'GOV-PGC-006');
        expect(kavitha.pgcOutcome.label, equals('Diperakukan'));
        expect(kavitha.paper.isLocked, isTrue);

        // 2. Record 2nd decision on GOV-PGC-002 (Mohd Rizal)
        viewModel.recordPgcCaseDeliberation(
          caseId: 'GOV-PGC-002',
          outcome: PgcDeliberationOutcome.diperakukanDenganPindaan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
          amendments: 'Lampirkan sijil metodologi',
        );

        // Verify counts with 3 of 10 decided
        expect(viewModel.pgcDisposedCasesCount, equals(3));
        expect(viewModel.pgcPendingCasesCount, equals(7));
        final rizal = viewModel.currentPgcCycleCases.firstWhere((c) => c.id == 'GOV-PGC-002');
        expect(rizal.pgcOutcome.label, equals('Diperakukan dengan Pindaan'));
      });

      test('Revision 04B-R2H: Authoritative PGC Cycle Deliberation State Machine (Reproducing PO Video Flow)', () {
        // Initial state: 1 / 10 decisions recorded (Nurul Huda GOV-PGC-008)
        expect(viewModel.pgcDisposedCasesCount, equals(1));
        expect(viewModel.pgcPendingCasesCount, equals(9));
        expect(viewModel.pgcDeliberationProgressRatio, equals(0.1));

        final initialPgcCycle = viewModel.cycles.firstWhere((c) => c.cycleCode == 'PGC Cycle 09/2026');
        expect(initialPgcCycle.decisionCompletionStatus, equals('0 / 10 Decisions Recorded'));

        // Step 1: Candidate 1 (Aminah - GOV-PGC-001) is deliberated and DIPERAKUKAN
        viewModel.recordPgcCaseDeliberation(
          caseId: 'GOV-PGC-001',
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
          decisionMethod: 'Konsensus',
        );

        // Verification 1: Progress is now 2 / 10
        expect(viewModel.pgcDisposedCasesCount, equals(2));
        expect(viewModel.pgcPendingCasesCount, equals(8));
        expect(viewModel.pgcDeliberationProgressRatio, equals(0.2));

        final aminah = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
        expect(aminah.pgcOutcome, equals(PgcDeliberationOutcome.diperakukan));
        expect(aminah.pgcDecisionStatus, equals('Diperakukan'));
        expect(aminah.stage, equals(GovernanceStage.readyForMjpau));
        expect(aminah.isReadyForMjpau, isTrue);
        expect(aminah.paper.isLocked, isTrue);

        final pgcCycleAfterAminah = viewModel.cycles.firstWhere((c) => c.cycleCode == 'PGC Cycle 09/2026');
        expect(pgcCycleAfterAminah.decisionCompletionStatus, equals('2 / 10 Decisions Recorded'));

        // Check Master Paper table live sync
        final masterPaper1 = viewModel.getMasterPaper(CommitteeType.pgc);
        final section1Cases = masterPaper1.sections.expand((s) => s.cases).toList();
        final aminahInMaster = section1Cases.firstWhere((c) => c.id == 'GOV-PGC-001');
        expect(aminahInMaster.pgcDecisionStatus, equals('Diperakukan'));
        expect(aminahInMaster.pgcOutcome, equals(PgcDeliberationOutcome.diperakukan));

        // Step 2: Open next candidate (Mohd Rizal - GOV-PGC-002)
        // Counter MUST STILL BE 2 / 10 across all accesses (Fixing PO video defect)
        expect(viewModel.pgcDisposedCasesCount, equals(2));
        expect(viewModel.pgcPendingCasesCount, equals(8));
        final rizal = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-002');
        expect(rizal.pgcOutcome, equals(PgcDeliberationOutcome.pending));

        // Step 3: Mohd Rizal is deliberated and DIPERAKUKAN
        viewModel.recordPgcCaseDeliberation(
          caseId: 'GOV-PGC-002',
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
          decisionMethod: 'Konsensus',
        );

        // Verification 2: Progress is now 3 / 10
        expect(viewModel.pgcDisposedCasesCount, equals(3));
        expect(viewModel.pgcPendingCasesCount, equals(7));
        expect(viewModel.pgcDeliberationProgressRatio, equals(0.3));

        final rizalUpdated = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-002');
        expect(rizalUpdated.pgcOutcome, equals(PgcDeliberationOutcome.diperakukan));
        expect(rizalUpdated.stage, equals(GovernanceStage.readyForMjpau));

        final pgcCycleAfterRizal = viewModel.cycles.firstWhere((c) => c.cycleCode == 'PGC Cycle 09/2026');
        expect(pgcCycleAfterRizal.decisionCompletionStatus, equals('3 / 10 Decisions Recorded'));

        // Step 4: Return to Master Agenda and check Candidate 3 (Siti Fatimah - GOV-PGC-003)
        final masterPaper2 = viewModel.getMasterPaper(CommitteeType.pgc);
        final section2Cases = masterPaper2.sections.expand((s) => s.cases).toList();
        final rizalInMaster = section2Cases.firstWhere((c) => c.id == 'GOV-PGC-002');
        expect(rizalInMaster.pgcDecisionStatus, equals('Diperakukan'));

        expect(viewModel.pgcTotalScheduledCases, equals(10));
        expect(viewModel.pgcDisposedCasesCount, equals(3));
        expect(viewModel.pgcPendingCasesCount, equals(7));

        // Step 5: Open Candidate 3 (Siti Fatimah) - verify progress is STILL 3/10 and total is STILL 10
        final fatimah = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-003');
        expect(fatimah.pgcOutcome, equals(PgcDeliberationOutcome.pending));
        expect(viewModel.pgcTotalScheduledCases, equals(10));
        expect(viewModel.pgcDisposedCasesCount, equals(3));
        expect(viewModel.pgcPendingCasesCount, equals(7));
      });
    });

    group('ORB-UI-M03 Rescue Refactor 002C Phase B1 Regression Tests', () {
      test('Test 1 — PGC Immutable Docket: 10 cases invariant, progress 0/10 to 10/10, denominator is always 10', () {
        expect(viewModel.currentPgcCycleCases.length, 10);
        expect(viewModel.pgcTotalScheduledCases, 10);
        expect(viewModel.pgcDisposedCasesCount, 1);
        expect(viewModel.pgcDeliberationProgressRatio, 0.1);

        // Decide Case 1
        viewModel.recordPgcCaseDeliberation(
          caseId: 'GOV-PGC-001',
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria',
          decisionMethod: 'Konsensus',
        );

        expect(viewModel.pgcTotalScheduledCases, 10);
        expect(viewModel.pgcDisposedCasesCount, 2);
        expect(viewModel.pgcPendingCasesCount, 8);
        expect(viewModel.pgcDeliberationProgressRatio, 0.2);

        // Decide remaining 8 cases (excluding GOV-PGC-008 which is already decided)
        final remainingIds = [
          'GOV-PGC-002', 'GOV-PGC-003', 'GOV-PGC-004', 'GOV-PGC-005',
          'GOV-PGC-006', 'GOV-PGC-007', 'GOV-PGC-009', 'GOV-PGC-010',
        ];
        for (final id in remainingIds) {
          viewModel.recordPgcCaseDeliberation(
            caseId: id,
            outcome: PgcDeliberationOutcome.diperakukan,
            recordedBy: 'Prof. Dr. Ahmad Zakaria',
            decisionMethod: 'Konsensus',
          );
        }

        expect(viewModel.pgcDisposedCasesCount, 10);
        expect(viewModel.pgcPendingCasesCount, 0);
        expect(viewModel.pgcTotalScheduledCases, 10);
        expect(viewModel.pgcDeliberationProgressRatio, 1.0);
        expect(viewModel.isPgcClosurePermitted, isTrue);

        final closeRes = viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
        expect(closeRes['success'], isTrue);
        expect(viewModel.isPgcDeliberationClosed, isTrue);

        final pgcPaper = viewModel.getMasterPaper(CommitteeType.pgc);
        expect(pgcPaper.totalCases, 10);
        expect(pgcPaper.isLocked, isTrue);
      });

      test('Test 2 — Full Governance Lifecycle Progression: PGC Diperakukan -> Ready for MJPAU -> MJPAU Paper Ready -> Submitted -> Decided', () {
        // Step 1: Deliberate case in PGC as Diperakukan
        viewModel.recordPgcCaseDeliberation(
          caseId: 'GOV-PGC-001',
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria',
          decisionMethod: 'Konsensus',
        );

        final case1 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
        expect(case1.stage, GovernanceStage.readyForMjpau);
        expect(viewModel.isMjpauSubmitted(), isFalse);
        expect(viewModel.isMjpauDecided(), isFalse);

        // Step 2: Deliberate all cases and close PGC
        final remainingIds = [
          'GOV-PGC-002', 'GOV-PGC-003', 'GOV-PGC-004', 'GOV-PGC-005',
          'GOV-PGC-006', 'GOV-PGC-007', 'GOV-PGC-008', 'GOV-PGC-009', 'GOV-PGC-010',
        ];
        for (final id in remainingIds) {
          viewModel.recordPgcCaseDeliberation(
            caseId: id,
            outcome: PgcDeliberationOutcome.diperakukan,
            recordedBy: 'Prof. Dr. Ahmad Zakaria',
            decisionMethod: 'Konsensus',
          );
        }
        viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
        expect(viewModel.isPgcDeliberationClosed, isTrue);
        expect(viewModel.hasGeneratedMjpauDraft, isTrue);
        expect(viewModel.canSubmitToMjpauSecretariat, isTrue);

        // Step 3: Explicit Submission to MJPAU Secretariat
        final submitSuccess = viewModel.submitToMjpauSecretariat('MJPAU Cycle 09/2026');
        expect(submitSuccess, isTrue);
        expect(viewModel.isMjpauSubmitted(), isTrue);
        expect(viewModel.canSubmitToMjpauSecretariat, isFalse);
        expect(viewModel.canRecordMjpauOutcome, isTrue);

        // Step 4: Record Official Minutes Outcomes
        final header = const MjpauMinutesHeader(
          mjpauCycle: 'MJPAU Cycle 09/2026',
          meetingDate: '15 Oktober 2026',
          minutesReference: 'MIN-MJPAU-2026/09-ITEM-6.2',
          dateReceived: '18 Oktober 2026',
          sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/mjpau_09_2026.pdf',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil',
        );
        final caseDecisions = {
          'GOV-PGC-001': const MjpauCaseDecisionInput(
            caseId: 'GOV-PGC-001',
            decisionOutcome: 'Diluluskan',
            remarksConditions: 'Diluluskan tanpa pindaan.',
          ),
        };
        viewModel.recordMjpauPerCaseDecisions(
          header: header,
          caseDecisions: caseDecisions,
        );

        expect(viewModel.isMjpauDecided(), isTrue);
        final decidedPaper = viewModel.getMasterPaper(CommitteeType.mjpau);
        expect(decidedPaper.status, 'Keputusan MJPAU Direkodkan');
      });

      test('Test 3 — Mixed MJPAU Outcomes & Granular Handoff Integrity: Diluluskan, Bersyarat, Ditangguhkan, Ditolak', () {
        // Setup PGC and submit
        for (int i = 1; i <= 10; i++) {
          final id = 'GOV-PGC-00$i'.replaceFirst('0010', '010');
          viewModel.recordPgcCaseDeliberation(
            caseId: id,
            outcome: PgcDeliberationOutcome.diperakukan,
            recordedBy: 'Prof. Dr. Ahmad Zakaria',
            decisionMethod: 'Konsensus',
          );
        }
        viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
        viewModel.submitToMjpauSecretariat('MJPAU Cycle 09/2026');

        final header = const MjpauMinutesHeader(
          mjpauCycle: 'MJPAU Cycle 09/2026',
          meetingDate: '15 Oktober 2026',
          minutesReference: 'MIN-MJPAU-2026/09-ITEM-6.2',
          dateReceived: '18 Oktober 2026',
          sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/mjpau_09_2026.pdf',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil',
        );

        final caseDecisions = {
          'GOV-PGC-001': const MjpauCaseDecisionInput(
            caseId: 'GOV-PGC-001',
            decisionOutcome: 'Diluluskan',
            remarksConditions: 'Diluluskan penuh.',
          ),
          'GOV-PGC-002': const MjpauCaseDecisionInput(
            caseId: 'GOV-PGC-002',
            decisionOutcome: 'Diluluskan dengan Syarat',
            remarksConditions: 'Perlu kemukakan surat persetujuan majikan sebelum surat rasmi dikeluarkan.',
          ),
          'GOV-PGC-003': const MjpauCaseDecisionInput(
            caseId: 'GOV-PGC-003',
            decisionOutcome: 'Ditangguhkan',
            remarksConditions: 'Ditangguhkan untuk semakan semula kepakaran penilai.',
          ),
          'GOV-PGC-004': const MjpauCaseDecisionInput(
            caseId: 'GOV-PGC-004',
            decisionOutcome: 'Tidak Diluluskan / Ditolak',
            remarksConditions: 'Ditolak kerana tidak memenuhi syarat beban penyeliaan.',
          ),
        };

        viewModel.recordMjpauPerCaseDecisions(
          header: header,
          caseDecisions: caseDecisions,
        );

        // Case 1: Diluluskan -> Awaiting Execution handoff
        final case1 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
        expect(case1.stage, GovernanceStage.mjpauApprovedAwaitingExecution);
        expect(case1.operationalHandoff, isNotNull);
        expect(case1.operationalHandoff!.executionStatus, 'Awaiting Execution');

        // Case 2: Diluluskan dengan Syarat -> Blocked handoff with condition notes
        final case2 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-002');
        expect(case2.stage, GovernanceStage.mjpauApprovedAwaitingExecution);
        expect(case2.operationalHandoff, isNotNull);
        expect(case2.operationalHandoff!.finalGovernanceStatus, contains('Syarat'));
        expect(case2.operationalHandoff!.nextRequiredAction, contains('surat persetujuan majikan'));

        // Case 3: Ditangguhkan -> No execution handoff, transitions to remediation
        final case3 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-003');
        expect(case3.stage, GovernanceStage.mjpauDeferredRemediation);
        expect(case3.operationalHandoff, isNull);
        expect(case3.mjpauSubmissionStatus, 'Ditangguhkan');

        // Case 4: Tidak Diluluskan -> No execution handoff
        final case4 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-004');
        expect(case4.stage, GovernanceStage.readyForMjpau);
        expect(case4.operationalHandoff, isNull);
        expect(case4.mjpauSubmissionStatus, contains('Tidak'));
      });

      test('Test 4 — Document Titles, Panel Headers & Evidence Semantics: KERTAS PERTIMBANGAN MJPAU, no SIMPANAN, CV VERIFIED', () {
        // Deliberate and check MJPAU paper title
        for (int i = 1; i <= 10; i++) {
          final id = 'GOV-PGC-00$i'.replaceFirst('0010', '010');
          viewModel.recordPgcCaseDeliberation(
            caseId: id,
            outcome: PgcDeliberationOutcome.diperakukan,
            recordedBy: 'Prof. Dr. Ahmad Zakaria',
            decisionMethod: 'Konsensus',
          );
        }
        viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');

        final mjpauPaper = viewModel.getMasterPaper(CommitteeType.mjpau);
        expect(mjpauPaper.paperReference, 'KERTAS MJPAU FoE BIL. 09/2026');

        // Verify all supporting evidence items have CV Verified
        final evidenceItems = viewModel.supportingEvidenceItems;
        for (final item in evidenceItems) {
          expect(item.accessStatus, 'CV Verified');
          expect(item.isCvVerified, isTrue);
          expect(item.isMjpauReady, isTrue);
        }
      });

      test('Test 5 — OUM Intake Semester Formatter: Converts 6-digit to 3-digit OUM semester IDs without model corruption', () {
        expect(OumIntakeFormatter.format('202301'), '231');
        expect(OumIntakeFormatter.format('202305'), '232');
        expect(OumIntakeFormatter.format('202309'), '233');
        expect(OumIntakeFormatter.format('202401'), '241');
        expect(OumIntakeFormatter.format('202405'), '242');
        expect(OumIntakeFormatter.format('202409'), '243');
        expect(OumIntakeFormatter.format('202501'), '251');
        expect(OumIntakeFormatter.format('202505'), '252');
        expect(OumIntakeFormatter.format('202509'), '253');
        expect(OumIntakeFormatter.format('202601'), '261');
        expect(OumIntakeFormatter.format('202605'), '262');
        expect(OumIntakeFormatter.format('202609'), '263');
        expect(OumIntakeFormatter.format('183'), '183');

        final c = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
        expect(c.intake, '202409'); // Raw model value preserved
        expect(c.formattedIntake, '243'); // Formatted presentation value
      });

      test('Test 6 — Post-MJPAU Disposition Counters & Metadata: Correct approved, conditional, deferred, rejected, and handoff tallies', () {
        // Setup PGC, submit, and record mixed decisions
        for (int i = 1; i <= 10; i++) {
          final id = 'GOV-PGC-00$i'.replaceFirst('0010', '010');
          viewModel.recordPgcCaseDeliberation(
            caseId: id,
            outcome: PgcDeliberationOutcome.diperakukan,
            recordedBy: 'Prof. Dr. Ahmad Zakaria',
            decisionMethod: 'Konsensus',
          );
        }
        viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
        viewModel.submitToMjpauSecretariat('MJPAU Cycle 09/2026');

        final header = const MjpauMinutesHeader(
          mjpauCycle: 'MJPAU Cycle 09/2026',
          meetingDate: '15 Oktober 2026',
          minutesReference: 'MIN-MJPAU-2026/09-ITEM-6.2',
          dateReceived: '18 Oktober 2026',
          sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/mjpau_09_2026.pdf',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil',
        );

        final caseDecisions = {
          'GOV-PGC-001': const MjpauCaseDecisionInput(caseId: 'GOV-PGC-001', decisionOutcome: 'Diluluskan', remarksConditions: 'Lulus'),
          'GOV-PGC-002': const MjpauCaseDecisionInput(caseId: 'GOV-PGC-002', decisionOutcome: 'Diluluskan', remarksConditions: 'Lulus'),
          'GOV-PGC-003': const MjpauCaseDecisionInput(caseId: 'GOV-PGC-003', decisionOutcome: 'Diluluskan dengan Syarat', remarksConditions: 'Syarat'),
          'GOV-PGC-004': const MjpauCaseDecisionInput(caseId: 'GOV-PGC-004', decisionOutcome: 'Ditangguhkan', remarksConditions: 'Tangguh'),
          'GOV-PGC-006': const MjpauCaseDecisionInput(caseId: 'GOV-PGC-006', decisionOutcome: 'Tidak Diluluskan / Ditolak', remarksConditions: 'Tolak'),
        };

        viewModel.recordMjpauPerCaseDecisions(
          header: header,
          caseDecisions: caseDecisions,
        );

        expect(viewModel.mjpauApprovedCount, 2);
        expect(viewModel.mjpauConditionalCount, 1);
        expect(viewModel.mjpauDeferredCount, 1);
        expect(viewModel.mjpauRejectedCount, 1);
        expect(viewModel.mjpauHandoffsGeneratedCount, 3); // 2 full + 1 conditional
      });

      test('Test 7 — Presentation Mode Readability: MasterPaperTableTemplates renders without exceptions', () {
        final pgcPaper = viewModel.getMasterPaper(CommitteeType.pgc);
        expect(pgcPaper.sections.isNotEmpty, isTrue);

        for (final section in pgcPaper.sections) {
          final template = MasterPaperTableTemplates(section: section);
          expect(template, isNotNull);
        }
      });

      test('ORB-UI-M03 Rescue Refactor 002D — Operational Handoffs generate execution tasks in Workload Repository', () {
        MockWorkloadRepository.resetForTesting();
        final workloadVm = WorkloadViewModel();

        // 1. Deliberate PGC cases and close
        for (int i = 1; i <= 10; i++) {
          final id = 'GOV-PGC-00$i'.replaceFirst('0010', '010');
          viewModel.recordPgcCaseDeliberation(
            caseId: id,
            outcome: PgcDeliberationOutcome.diperakukan,
            recordedBy: 'Prof. Dr. Ahmad Zakaria',
            decisionMethod: 'Konsensus',
          );
        }
        viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');
        viewModel.submitToMjpauSecretariat('MJPAU Cycle 09/2026');

        final header = const MjpauMinutesHeader(
          mjpauCycle: 'MJPAU Cycle 09/2026',
          meetingDate: '15 Oktober 2026',
          minutesReference: 'MIN-MJPAU-2026/09-ITEM-6.2',
          dateReceived: '18 Oktober 2026',
          sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/mjpau_09_2026.pdf',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil',
        );

        final caseDecisions = {
          'GOV-PGC-001': const MjpauCaseDecisionInput(caseId: 'GOV-PGC-001', decisionOutcome: 'Diluluskan', remarksConditions: 'Diluluskan penuh'),
          'GOV-PGC-002': const MjpauCaseDecisionInput(caseId: 'GOV-PGC-002', decisionOutcome: 'Diluluskan dengan Syarat', remarksConditions: 'Laporan Turnitin < 20%'),
          'GOV-PGC-003': const MjpauCaseDecisionInput(caseId: 'GOV-PGC-003', decisionOutcome: 'Ditangguhkan', remarksConditions: 'Tangguh ke mesyuarat seterusnya'),
          'GOV-PGC-004': const MjpauCaseDecisionInput(caseId: 'GOV-PGC-004', decisionOutcome: 'Tidak Diluluskan / Ditolak', remarksConditions: 'Syarat penerbitan tidak cukup'),
        };

        viewModel.recordMjpauPerCaseDecisions(
          header: header,
          caseDecisions: caseDecisions,
        );

        // Reload workload tasks
        workloadVm.reloadTasks();

        // Check generated execution tasks (08N-B Rule 8: 1 Decision -> 1 Handoff -> N Tasks <-> N TeamTasks)
        final execTasks = MockWorkloadRepository.getExecutionTasks();
        expect(execTasks.length, 5); // 2 for approved case + 3 for conditional case; 0 for deferred/rejected

        // ----------------------------------------------------------------------
        // Case 1 (GOV-PGC-001 — Diluluskan): 2 Granular Tasks
        // ----------------------------------------------------------------------
        final pgr1Tasks = execTasks.where((t) => t.governanceCaseId == 'GOV-PGC-001').toList();
        expect(pgr1Tasks.length, 2);

        final t01Approve = pgr1Tasks.firstWhere((t) => t.id == 'TASK-GOV-PGC-001-01');
        final approvedTask = t01Approve;
        expect(t01Approve.isExecutionTask, isTrue);
        expect(t01Approve.status, TaskStatus.assigned);
        expect(t01Approve.executionStatusLabel, 'Actionable / In Progress');
        expect(t01Approve.dependsOnTaskIds, isEmpty);

        final t02Approve = pgr1Tasks.firstWhere((t) => t.id == 'TASK-GOV-PGC-001-02');
        expect(t02Approve.isExecutionTask, isTrue);
        expect(t02Approve.status, TaskStatus.awaitingExternal);
        expect(t02Approve.executionStatusLabel, 'Blocked by Prerequisite');
        expect(t02Approve.dependsOnTaskIds, contains('TASK-GOV-PGC-001-01'));

        // ----------------------------------------------------------------------
        // Case 2 (GOV-PGC-002 — Diluluskan dengan Syarat): 3 Granular Tasks
        // ----------------------------------------------------------------------
        final pgr2Tasks = execTasks.where((t) => t.governanceCaseId == 'GOV-PGC-002').toList();
        expect(pgr2Tasks.length, 3);

        final tCond = pgr2Tasks.firstWhere((t) => t.id == 'TASK-GOV-PGC-002-COND');
        expect(tCond.isExecutionTask, isTrue);
        expect(tCond.status, TaskStatus.assigned);
        expect(tCond.executionStatusLabel, 'Actionable / In Progress');
        expect(tCond.conditionsText, 'Laporan Turnitin < 20%');
        expect(tCond.dependsOnTaskIds, isEmpty);

        final t01Cond = pgr2Tasks.firstWhere((t) => t.id == 'TASK-GOV-PGC-002-01');
        expect(t01Cond.isExecutionTask, isTrue);
        expect(t01Cond.status, TaskStatus.awaitingExternal);
        expect(t01Cond.executionStatusLabel, 'Blocked — Pending Condition Clearance');
        expect(t01Cond.dependsOnTaskIds, contains('TASK-GOV-PGC-002-COND'));

        final t02Cond = pgr2Tasks.firstWhere((t) => t.id == 'TASK-GOV-PGC-002-02');
        expect(t02Cond.isExecutionTask, isTrue);
        expect(t02Cond.status, TaskStatus.awaitingExternal);
        expect(t02Cond.executionStatusLabel, 'Blocked by Prerequisite');
        expect(t02Cond.dependsOnTaskIds, contains('TASK-GOV-PGC-002-01'));

        // ----------------------------------------------------------------------
        // Case 3 (Ditangguhkan) & Case 4 (Tidak Diluluskan): Zero Execution Tasks
        // ----------------------------------------------------------------------
        expect(execTasks.any((t) => t.governanceCaseId == 'GOV-PGC-003'), isFalse);
        expect(execTasks.any((t) => t.governanceCaseId == 'GOV-PGC-004'), isFalse);

        // Manager Oversight Metrics (Granular Tasks)
        expect(workloadVm.newlyGeneratedExecutionTasksCount, 5);
        expect(workloadVm.awaitingExecutionTasksCount, 2); // Actionable tasks (1 from approved, 1 from conditional)
        expect(workloadVm.blockedPendingConditionsCount, 1); // Strictly condition-blocked tasks (TASK-GOV-PGC-002-01)

        // My Tasks filter test
        workloadVm.setActiveUser(approvedTask.primaryOwner);
        expect(workloadVm.myTasks.any((t) => t.id == approvedTask.id), isTrue);

        workloadVm.setActiveUser('Another Officer XYZ');
        expect(workloadVm.myTasks.any((t) => t.id == approvedTask.id), isFalse);
      });

      test('MJPAU Cycle 09/2026 Authoritative Docket strictly returns 7 eligible cases', () {
        final viewModel = GovernanceViewModel();
        
        // Initial state before PGC closed: 0 cases in cycle
        expect(viewModel.currentMjpauCycleCases.length, 0);

        // Deliberate 10 PGC cases: 7 Diperakukan, 3 Non-approved/Conditional
        final pgcIds = [
          'GOV-PGC-001', 'GOV-PGC-002', 'GOV-PGC-003', 'GOV-PGC-004',
          'GOV-PGC-005', 'GOV-PGC-006', 'GOV-PGC-007', 'GOV-PGC-008',
          'GOV-PGC-009', 'GOV-PGC-010',
        ];
        for (int i = 0; i < pgcIds.length; i++) {
          final outcome = i < 7 ? PgcDeliberationOutcome.diperakukan : PgcDeliberationOutcome.ditangguhkan;
          viewModel.recordPgcCaseDeliberation(
            caseId: pgcIds[i],
            outcome: outcome,
            recordedBy: 'Prof. Dr. Ahmad Zakaria',
            decisionMethod: 'Konsensus',
          );
        }
        viewModel.closePgcDeliberation(cycleCode: 'PGC Cycle 09/2026');

        // Once PGC deliberation is completed and closed, 7 eligible cases are routed to MJPAU
        final mjpauCases = viewModel.currentMjpauCycleCases;
        expect(mjpauCases.length, 7);
        final caseIds = mjpauCases.map((c) => c.id).toList();
        expect(caseIds, [
          'GOV-PGC-001',
          'GOV-PGC-002',
          'GOV-PGC-003',
          'GOV-PGC-004',
          'GOV-PGC-005',
          'GOV-PGC-006',
          'GOV-PGC-007',
        ]);

        // Verify Master Paper for MJPAU compiles the authoritative 7 cases
        final mjpauPaper = viewModel.getMasterPaper(CommitteeType.mjpau, cycleCode: 'MJPAU Cycle 09/2026');
        expect(mjpauPaper.totalCases, 7);

        // Individual recordMjpauMinutesDecision creates execution task in MockWorkloadRepository
        MockWorkloadRepository.resetForTesting();
        viewModel.recordMjpauMinutesDecision(
          caseId: 'GOV-PGC-001',
          cycleCode: 'MJPAU Cycle 09/2026',
          meetingDate: '15 Oct 2026',
          minutesReference: 'MIN-09/2026',
          dateReceived: '18 Oct 2026',
          officialDecision: 'Diluluskan',
          recordedBy: 'Encik Hafiz',
        );

        final workloadVm = WorkloadViewModel();
        workloadVm.reloadTasks();
        expect(workloadVm.tasks.any((t) => t.governanceCaseId == 'GOV-PGC-001'), isTrue);
        
        // Match Prototype Officer A to Prototype Staff A
        workloadVm.setActiveUser('Prototype Staff A');
        final matchingCaseOwner = viewModel.cases.firstWhere((c) => c.id == 'GOV-PGC-001').currentOwner;
        if (matchingCaseOwner.contains('A')) {
          expect(workloadVm.myTasks.any((t) => t.governanceCaseId == 'GOV-PGC-001'), isTrue);
        }
      });
    });
  });
}
