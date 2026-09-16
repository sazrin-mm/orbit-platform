import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    MockGovernanceRepository.resetPersistedData();
  });

  group('Option E / Correction 08M-A: Schema v16 -> v17 Migration & Lifecycle Invariants', () {
    test('1. v16 -> v17 migration restores canonical fixture GOV-PGC-008 to Ready for MJPAU with Diperakukan state and valid PGC cycle', () {
      // Simulate stale v16 persisted state where GOV-PGC-008 had contradictory MJPAU cycle and pgcScheduled stage
      final v16Map = <String, dynamic>{
        'GOV-PGC-008': {
          'stage': GovernanceStage.pgcScheduled.index,
          'pgcDecisionStatus': 'Pending Deliberation',
          'assignedCycleCode': 'MJPAU Cycle 09/2026',
          'proposedCycleCode': 'MJPAU Cycle 09/2026',
          'paperVersion': 'V01',
          'paperStatus': 'Draft',
          'paperIsLocked': false,
          'supervisors': [],
        }
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(v16Map));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '16');

      final repo = MockGovernanceRepository();
      final cases = repo.getCases();
      final nurulHuda = cases.firstWhere((c) => c.id == 'GOV-PGC-008');

      // Canonical fixture provenance restored
      expect(nurulHuda.stage, equals(GovernanceStage.readyForMjpau));
      expect(nurulHuda.pgcDecisionStatus, equals('Diperakukan'));
      expect(nurulHuda.pgcDecisionSnapshot, isNotNull);
      expect(nurulHuda.pgcDecisionSnapshot!.decision, equals('Approved'));
      expect(nurulHuda.pgcDecisionSnapshot!.cycleCode, equals('PGC Cycle 09/2026'));
      expect(nurulHuda.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(nurulHuda.proposedCycleCode, equals('MJPAU Cycle 09/2026'));
      expect(nurulHuda.isEligibleForMjpauGateway, isTrue);
      expect(nurulHuda.paper.isLocked, isTrue);
      expect(nurulHuda.paper.status, equals('Diperakukan'));
    });

    test('2. Legitimate user-recorded decisions are strictly preserved during migration without being overwritten', () {
      // User formally rejected a case or approved with specific notes during a previous session
      final v16Map = <String, dynamic>{
        'GOV-PGC-005': {
          'stage': GovernanceStage.readyForPgc.index,
          'pgcDecisionStatus': 'Tidak Diperakukan',
          'assignedCycleCode': 'PGC Cycle 09/2026',
          'pgcDecisionSnapshot': {
            'cycleCode': 'PGC Cycle 09/2026',
            'decision': 'Rejected',
            'decisionNotes': 'Tajuk penyelidikan tidak memenuhi skop fakulti.',
            'decisionDate': '08 Sep 2026',
            'recordedBy': 'Dr. Halim',
            'verifiedBy': 'Dean FoE',
            'snapshotTimestamp': '2026-09-08T10:00:00Z',
            'isLocked': true,
          },
          'paperVersion': 'V01',
          'paperStatus': 'Tidak Diperakukan',
          'paperIsLocked': true,
          'supervisors': [],
        }
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(v16Map));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '16');

      final repo = MockGovernanceRepository();
      final cases = repo.getCases();
      final pgc005 = cases.firstWhere((c) => c.id == 'GOV-PGC-005');

      // User's explicit decision and snapshot are preserved
      expect(pgc005.pgcDecisionStatus, equals('Tidak Diperakukan'));
      expect(pgc005.pgcDecisionSnapshot, isNotNull);
      expect(pgc005.pgcDecisionSnapshot!.decision, equals('Rejected'));
      expect(pgc005.pgcDecisionSnapshot!.decisionNotes, equals('Tajuk penyelidikan tidak memenuhi skop fakulti.'));
      expect(pgc005.isEligibleForMjpauGateway, isFalse);
    });

    test('3. Staged / genuinely pending case GOV-STAGE-001 (Chong Mei Ling) preserves pending state without fabricating Diperakukan', () {
      final v16Map = <String, dynamic>{
        'GOV-STAGE-001': {
          'stage': GovernanceStage.pgcScheduled.index,
          'pgcDecisionStatus': '',
          'assignedCycleCode': 'PGC Cycle 09/2026',
          'proposedCycleCode': 'PGC Cycle 09/2026',
          'paperVersion': 'V01',
          'paperStatus': 'Draft',
          'paperPublicationState': 'Published for PGC Pre-Read',
          'paperIsLocked': true,
          'supervisors': [],
        }
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(v16Map));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '16');

      final repo = MockGovernanceRepository();
      final cases = repo.getCases();
      final stage001 = cases.firstWhere((c) => c.id == 'GOV-STAGE-001');

      // Must remain in PGC scheduled/published state, no fabricated decision snapshot
      expect(stage001.candidateName, equals('Chong Mei Ling'));
      expect(stage001.stage, equals(GovernanceStage.pgcScheduled));
      expect(stage001.pgcDecisionSnapshot, isNull);
      expect(stage001.isEligibleForMjpauGateway, isFalse);
      expect(stage001.paper.publicationState, equals('Published for PGC Pre-Read'));
    });

    test('4. Ambiguous legacy case with NO derivable cycle: migration does NOT fabricate a September 2026 assignment', () {
      final ambiguousCase = const GovernanceCase(
        id: 'GOV-CUSTOM-999',
        candidateId: 'CAND-CUSTOM-999',
        candidateName: 'Ambiguous Candidate',
        programme: 'Doctor of Philosophy',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-9999',
        submissionDate: '01 Jan 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Pending',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Postgraduate',
        managerOversight: 'Manager',
        ageDays: 1,
        readiness: 'Pending',
        paper: CommitteePaper(
          caseId: 'GOV-CUSTOM-999',
          candidateName: 'Ambiguous Candidate',
          candidateId: 'CAND-CUSTOM-999',
          programme: 'Doctor of Philosophy',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Ambiguous Paper',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Academic Justification',
          facultyRecommendation: 'Faculty Recommendation',
          administrativeVerification: 'Administrative Verification',
          governanceRemarks: 'Governance Remarks',
          generatedDate: '01 Jan 2026',
          version: 'V01',
          status: 'Draft',
        ),
      );

      final v16Map = <String, dynamic>{
        'GOV-CUSTOM-999': {
          'id': 'GOV-CUSTOM-999',
          'stage': GovernanceStage.readyForPgc.index,
          'assignedCycleCode': null,
          'proposedCycleCode': null,
          'pgcDecisionStatus': '',
          'supervisors': [],
        }
      };

      // Test deriveOriginatingPgcCycle & deriveTargetMjpauCycle directly on ambiguous case
      final derivedPgc = MockGovernanceRepository.deriveOriginatingPgcCycle(
        initialCase: ambiguousCase,
        saved: v16Map['GOV-CUSTOM-999'],
      );
      final derivedMjpau = MockGovernanceRepository.deriveTargetMjpauCycle(
        initialCase: ambiguousCase,
        saved: v16Map['GOV-CUSTOM-999'],
      );

      expect(derivedPgc, isNull, reason: 'Must not fabricate September 2026 PGC cycle');
      expect(derivedMjpau, isNull, reason: 'Must not fabricate September 2026 MJPAU cycle');
    });

    test('5. Lifecycle Invariant: Before MJPAU docketing vs After MJPAU docketing', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // BEFORE MJPAU DOCKETING:
      final preDocket = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-008');
      expect(preDocket.stage, equals(GovernanceStage.readyForMjpau));
      expect(preDocket.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(preDocket.proposedCycleCode, equals('MJPAU Cycle 09/2026'));
      expect(preDocket.isEligibleForMjpauGateway, isTrue);

      // ACTION: Add case to MJPAU Cycle
      vm.addCasesToMjpauCycle(['GOV-PGC-008'], 'MJPAU Cycle 09/2026');

      // AFTER MJPAU DOCKETING:
      final postDocket = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-008');
      expect(postDocket.stage, anyOf(GovernanceStage.readyForMjpau, GovernanceStage.mjpauScheduled));
      expect(postDocket.assignedCycleCode, equals('MJPAU Cycle 09/2026'));
    });

    test('6. Reload persistence after migration: v17 serialized state survives restart and re-initialization', () {
      // 1. Initial load from v16 migrates and re-persists as v17
      final v16Map = <String, dynamic>{
        'GOV-PGC-008': {
          'stage': GovernanceStage.pgcScheduled.index,
          'pgcDecisionStatus': 'Pending Deliberation',
          'assignedCycleCode': 'MJPAU Cycle 09/2026',
          'proposedCycleCode': 'MJPAU Cycle 09/2026',
          'paperVersion': 'V01',
          'paperStatus': 'Draft',
          'supervisors': [],
        }
      };
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(v16Map));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '16');

      final repo1 = MockGovernanceRepository();
      final cases1 = repo1.getCases();
      final c1 = cases1.firstWhere((c) => c.id == 'GOV-PGC-008');
      expect(c1.stage, equals(GovernanceStage.readyForMjpau));

      // Check stored version was bumped to current schema version
      final storedVersion = SharedStorageService.getString(MockGovernanceRepository.kGovStorageSchemaVersionKey);
      expect(storedVersion, equals('${MockGovernanceRepository.kGovStorageSchemaVersion}'));

      // 2. Clear in-memory cache to simulate full page refresh (F5)
      MockGovernanceRepository.clearMemoryCache();
      final repo2 = MockGovernanceRepository();
      final cases2 = repo2.getCases();
      final c2 = cases2.firstWhere((c) => c.id == 'GOV-PGC-008');

      expect(c2.stage, equals(GovernanceStage.readyForMjpau));
      expect(c2.pgcDecisionStatus, equals('Diperakukan'));
      expect(c2.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(c2.proposedCycleCode, equals('MJPAU Cycle 09/2026'));
      expect(c2.isEligibleForMjpauGateway, isTrue);
    });

    test('7. Faculty overview and summary counters match the expected UI state after migration', () {
      final v16Map = <String, dynamic>{
        'GOV-PGC-008': {
          'stage': GovernanceStage.pgcScheduled.index,
          'pgcDecisionStatus': 'Pending Deliberation',
          'assignedCycleCode': 'MJPAU Cycle 09/2026',
          'proposedCycleCode': 'MJPAU Cycle 09/2026',
          'supervisors': [],
        },
        'GOV-STAGE-001': {
          'stage': GovernanceStage.pgcScheduled.index,
          'pgcDecisionStatus': '',
          'assignedCycleCode': 'PGC Cycle 09/2026',
          'paperPublicationState': 'Published for PGC Pre-Read',
          'supervisors': [],
        }
      };
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(v16Map));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '16');

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final pgcSummary = vm.getFacultySummary('Faculty of Education (FoE)', cycleCode: 'PGC Cycle 09/2026');
      final mjpauSummary = vm.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(pgcSummary.readyForMjpauCount, equals(1), reason: 'Nurul Huda (GOV-PGC-008) must be Ready for MJPAU');
      expect(mjpauSummary.eligibleCasesCount, equals(1), reason: 'FoE must have 1 eligible case from PGC');

      final readyForMjpauCases = vm.getFacultyCases('Faculty of Education (FoE)', subTab: 'Ready for MJPAU');
      expect(readyForMjpauCases.any((c) => c.id == 'GOV-PGC-008' && c.candidateName == 'Nurul Huda binti Mansor'), isTrue);

      final publishedCases = vm.getFacultyCases('Faculty of Education (FoE)', subTab: 'Published / Circulated');
      expect(publishedCases.any((c) => c.id == 'GOV-STAGE-001' && c.candidateName == 'Chong Mei Ling'), isTrue);
    });

    test('8. Legitimate MJPAU Scheduled Before Meeting: case with genuine docketing evidence remains mjpauScheduled without minutes or snapshot', () {
      // Simulate a case that was legitimately submitted/docketed into MJPAU before meeting deliberation:
      // Has mjpauSubmissionStatus == 'Submitted to Secretariat', paperStatus == 'Submitted', stage == mjpauScheduled,
      // but NO mjpauDecisionSnapshot, NO minutes, NO handoff.
      final v16Map = <String, dynamic>{
        'GOV-PGC-008': {
          'stage': GovernanceStage.mjpauScheduled.index,
          'pgcDecisionStatus': 'Diperakukan',
          'mjpauSubmissionStatus': 'Submitted to Secretariat',
          'assignedCycleCode': 'MJPAU Cycle 09/2026',
          'proposedCycleCode': 'MJPAU Cycle 09/2026',
          'paperVersion': 'V01',
          'paperStatus': 'Submitted',
          'paperIsLocked': true,
          'supervisors': [],
        }
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(v16Map));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '16');

      final repo = MockGovernanceRepository();
      final cases = repo.getCases();
      final nurulHuda = cases.firstWhere((c) => c.id == 'GOV-PGC-008');

      // Genuine downstream scheduled state is preserved
      expect(nurulHuda.stage, equals(GovernanceStage.mjpauScheduled));
      expect(nurulHuda.assignedCycleCode, equals('MJPAU Cycle 09/2026'));
      expect(nurulHuda.mjpauSubmissionStatus, equals('Submitted to Secretariat'));
      expect(nurulHuda.paper.status, equals('Submitted'));
      expect(nurulHuda.mjpauDecisionSnapshot, isNull);
      expect(nurulHuda.mjpauMinutesRecord, isNull);
      expect(nurulHuda.operationalHandoff, isNull);
    });
  });
}
