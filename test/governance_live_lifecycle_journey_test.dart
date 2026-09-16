// ignore_for_file: avoid_print
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  group('ORB-UI-M03 PHASE B2 — LOAD 016 CORRECTION 08F: Real Startup/Hydration & Live Lifecycle Suite', () {
    setUp(() {
      SharedStorageService.clear();
      MockGovernanceRepository.clearMemoryCache();
    });

    test('1. Fresh Clean Application Startup & Hydration: Nurul Huda (GOV-PGC-008) is in canonical waiting state across all three consumers', () {
      const targetCaseId = 'GOV-PGC-008';
      const targetFaculty = OrbitFaculty.foe;
      const targetMjpauCycle = 'MJPAU Cycle 09/2026';
      const targetPgcCycle = 'PGC Cycle 09/2026';

      // -----------------------------------------------------------------------
      // STEP 1: Fresh repository & ViewModel construction (Clean Startup)
      // -----------------------------------------------------------------------
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final c = vm.cases.firstWhere((c) => c.id == targetCaseId);
      expect(c.candidateName, equals('Nurul Huda binti Mansor'));
      expect(c.candidateId, equals('CAND-8809'));
      expect(c.orbitCaseRef, equals('ORB-2026-FED-0158'));
      expect(c.faculty, equals(targetFaculty));
      expect(c.stage, equals(GovernanceStage.readyForMjpau));
      expect(c.pgcDecisionStatus, equals('Diperakukan'));
      expect(c.assignedCycleCode, equals(targetPgcCycle));
      expect(c.proposedCycleCode, equals(targetMjpauCycle));
      expect(c.pgcMeetingRef, equals('Bil. 09/2026'));
      expect(c.mjpauMeetingRef, equals('Bil. 09/2026'));
      expect(c.isEligibleForMjpauGateway, isTrue);

      print('\n[Step 1 - Fresh Startup] Case: ${c.candidateName} (${c.id})');
      print('  Stage: ${c.stage.name}');
      print('  Assigned Cycle: ${c.assignedCycleCode}');
      print('  Proposed Cycle: ${c.proposedCycleCode}');
      print('  Gateway Eligibility: ${c.isEligibleForMjpauGateway}');

      // -----------------------------------------------------------------------
      // STEP 2: Assert Consumer 1 — PGC FoE Summary & Ready for MJPAU subtab
      // -----------------------------------------------------------------------
      final pgcSummary = vm.allFacultySummaries.firstWhere((s) => OrbitFaculty.matches(s.faculty, targetFaculty));
      expect(pgcSummary.readyForMjpauCount, equals(1),
          reason: 'PGC FoE Faculty Overview must display Ready for MJPAU = 1');

      final pgcReadyCases = vm.getFacultyCases(targetFaculty, subTab: 'Ready for MJPAU');
      expect(pgcReadyCases.length, equals(1));
      expect(pgcReadyCases.first.id, equals(targetCaseId));
      expect(pgcReadyCases.first.candidateName, equals('Nurul Huda binti Mansor'));

      // -----------------------------------------------------------------------
      // STEP 3: Assert Consumer 2 — MJPAU Landing FoE Card Metrics
      // -----------------------------------------------------------------------
      final mjpauSummary = vm.getFacultyMjpauSummary(targetFaculty, cycleCode: targetMjpauCycle);
      expect(mjpauSummary.eligibleCasesCount, equals(1),
          reason: 'MJPAU FoE Card must display Eligible from PGC = 1');
      expect(mjpauSummary.selectedCasesCount, equals(0),
          reason: 'MJPAU FoE Card must display Selected for MJPAU = 0');

      // -----------------------------------------------------------------------
      // STEP 4: Assert Consumer 3 — MJPAU FoE Workspace -> Ready for MJPAU
      // -----------------------------------------------------------------------
      final mjpauWorkspaceReadyCases =
          vm.getFacultyMjpauInMeetingCases(targetFaculty, targetMjpauCycle, stageTab: 'Ready for MJPAU');
      expect(mjpauWorkspaceReadyCases.length, equals(1));
      expect(mjpauWorkspaceReadyCases.first.id, equals(targetCaseId));
      expect(mjpauWorkspaceReadyCases.first.candidateName, equals('Nurul Huda binti Mansor'));

      print('\n[Step 2-4] Fresh Startup Three-Screen Parity Confirmed:');
      print('  PGC Ready for MJPAU Tab count: ${pgcReadyCases.length}');
      print('  MJPAU Landing Eligible Count: ${mjpauSummary.eligibleCasesCount}');
      print('  MJPAU FoE Workspace Ready Tab count: ${mjpauWorkspaceReadyCases.length}');
    });

    test('2. Stale Browser localStorage Startup & Auto-Migration: Normalizes legacy GOV-PGC-008 into canonical waiting state', () {
      const targetCaseId = 'GOV-PGC-008';
      const targetFaculty = OrbitFaculty.foe;
      const targetMjpauCycle = 'MJPAU Cycle 09/2026';

      // -----------------------------------------------------------------------
      // Simulate stale browser localStorage from a prior broken session
      // where assignedCycleCode was corrupted to 'MJPAU Cycle 09/2026' or stage was pgcScheduled
      // -----------------------------------------------------------------------
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '12');
      SharedStorageService.setString(
        MockGovernanceRepository.kGovStorageCasesKey,
        jsonEncode({
          'GOV-PGC-008': {
            'stage': GovernanceStage.readyForMjpau.index,
            'assignedCycleCode': 'MJPAU Cycle 09/2026', // Stale un-migrated assignedCycle
            'proposedCycleCode': 'MJPAU Cycle 09/2026',
            'pgcDecisionStatus': 'Diperakukan',
          },
        }),
      );

      // Repository & ViewModel construction from stale storage
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final migratedCase = vm.cases.firstWhere((c) => c.id == targetCaseId);
      expect(migratedCase.stage, equals(GovernanceStage.readyForMjpau));
      expect(migratedCase.pgcDecisionStatus, equals('Diperakukan'));
      expect(migratedCase.assignedCycleCode, equals('PGC Cycle 09/2026')); // Provenance restored
      expect(migratedCase.proposedCycleCode, equals(targetMjpauCycle));
      expect(migratedCase.isEligibleForMjpauGateway, isTrue);

      // Assert all three consumers after stale startup
      final pgcReady = vm.getFacultyCases(targetFaculty, subTab: 'Ready for MJPAU');
      final mjpauSummary = vm.getFacultyMjpauSummary(targetFaculty, cycleCode: targetMjpauCycle);
      final mjpauReady =
          vm.getFacultyMjpauInMeetingCases(targetFaculty, targetMjpauCycle, stageTab: 'Ready for MJPAU');

      expect(pgcReady.any((c) => c.id == targetCaseId), isTrue);
      expect(mjpauSummary.eligibleCasesCount, equals(1));
      expect(mjpauReady.any((c) => c.id == targetCaseId), isTrue);

      print('\n[Test 2] Stale storage auto-migration confirmed:');
      print('  Migrated Assigned Cycle: ${migratedCase.assignedCycleCode}');
      print('  Gateway Eligibility: ${migratedCase.isEligibleForMjpauGateway}');
      print('  PGC Ready Tab count: ${pgcReady.length}');
      print('  MJPAU Landing Eligible Count: ${mjpauSummary.eligibleCasesCount}');
    });

    test('3. Full Lifecycle: Intake selection into Faculty MJPAU Meeting transitions state and updates all consumers', () {
      const targetCaseId = 'GOV-PGC-008';
      const targetFaculty = OrbitFaculty.foe;
      const targetMjpauCycle = 'MJPAU Cycle 09/2026';

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Verify initially present in Ready for MJPAU
      expect(vm.getFacultyMjpauSummary(targetFaculty, cycleCode: targetMjpauCycle).eligibleCasesCount, equals(1));
      expect(vm.getFacultyMjpauInMeetingCases(targetFaculty, targetMjpauCycle, stageTab: 'Ready for MJPAU').length, equals(1));

      // Select Nurul into MJPAU Meeting
      vm.addCasesToFacultyMjpauMeeting([targetCaseId], targetFaculty, targetMjpauCycle);

      final selectedCase = vm.cases.firstWhere((c) => c.id == targetCaseId);
      expect(selectedCase.stage, equals(GovernanceStage.mjpauScheduled));
      expect(selectedCase.assignedCycleCode, equals(targetMjpauCycle));
      expect(selectedCase.isEligibleForMjpauGateway, isFalse);

      // Verify removed from Ready for MJPAU
      final postSelectPgcReady = vm.getFacultyCases(targetFaculty, subTab: 'Ready for MJPAU');
      final postSelectMjpauReady =
          vm.getFacultyMjpauInMeetingCases(targetFaculty, targetMjpauCycle, stageTab: 'Ready for MJPAU');
      expect(postSelectPgcReady.any((c) => c.id == targetCaseId), isFalse);
      expect(postSelectMjpauReady.any((c) => c.id == targetCaseId), isFalse);

      // Verify added to Paper Preparation / Selected
      final postSelectPaperPrep =
          vm.getFacultyMjpauInMeetingCases(targetFaculty, targetMjpauCycle, stageTab: 'Paper Preparation');
      expect(postSelectPaperPrep.any((c) => c.id == targetCaseId), isTrue);

      // Verify MJPAU Summary reflects 0 Eligible, 1 Selected
      final postSelectSummary = vm.getFacultyMjpauSummary(targetFaculty, cycleCode: targetMjpauCycle);
      expect(postSelectSummary.eligibleCasesCount, equals(0));
      expect(postSelectSummary.selectedCasesCount, equals(1));

      // Simulate Browser Refresh after selection
      MockGovernanceRepository.clearMemoryCache();
      final reloadedRepo = MockGovernanceRepository();
      final reloadedVm = GovernanceViewModel(repository: reloadedRepo);

      final reloadedCase = reloadedVm.cases.firstWhere((c) => c.id == targetCaseId);
      expect(reloadedCase.stage, equals(GovernanceStage.mjpauScheduled));
      expect(reloadedCase.assignedCycleCode, equals(targetMjpauCycle));
      expect(reloadedCase.isEligibleForMjpauGateway, isFalse);

      final reloadedPaperPrep =
          reloadedVm.getFacultyMjpauInMeetingCases(targetFaculty, targetMjpauCycle, stageTab: 'Paper Preparation');
      expect(reloadedPaperPrep.any((c) => c.id == targetCaseId), isTrue);
    });
  });
}
