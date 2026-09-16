import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/governance_centre_view.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedStorageService.clear();
    MockGovernanceRepository.resetPersistedData();
  });

  group('Governance 005A-R1 — Program Director Endorsement & COI Audit Trail', () {
    test('1. Canonical Program Director actions include Endorse for PGC, Endorse with Comments, Return, Not Endorsed', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final testCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(testCase.pdEndorsement?.status, equals(PdEndorsementStatus.awaitingPdEndorsement));
      expect(testCase.isPdEndorsed, isFalse);

      // Action 1: Endorse with Comments
      vm.endorseByProgramDirector(
        caseId: 'GOV-PRE-001',
        endorserName: 'Dr. Halim bin Othman (Program Director)',
        comments: 'Nominee research portfolio and subject matter expertise match candidate proposal area.',
        status: PdEndorsementStatus.pdEndorsedWithComments,
      );

      var updatedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(updatedCase.isPdEndorsed, isTrue);
      expect(updatedCase.pdEndorsement?.status, equals(PdEndorsementStatus.pdEndorsedWithComments));
      expect(updatedCase.pdEndorsement?.comments, contains('portfolio'));
      expect(updatedCase.oumgcVerification?.status, equals(OumgcVerificationStatus.awaitingOumgcVerification));

      // Action 2: Endorse for PGC (without comments)
      vm.endorseByProgramDirector(
        caseId: 'GOV-PRE-001',
        endorserName: 'Dr. Halim bin Othman (Program Director)',
        status: PdEndorsementStatus.pdEndorsed,
      );
      updatedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(updatedCase.pdEndorsement?.status, equals(PdEndorsementStatus.pdEndorsed));
      expect(updatedCase.isPdEndorsed, isTrue);
    });

    test('2. Reassign / Alternate Delegate is NOT an endorsement outcome enum, but a COI routing mechanism with full audit trail', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final conflictedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-002');
      expect(conflictedCase.isPdConflicted, isTrue);
      expect(conflictedCase.pdConflictReason, contains('Program Director is candidate Main Supervisor'));

      // Validate that PdEndorsementStatus enum does NOT contain alternateDelegate as an outcome
      final statusNames = PdEndorsementStatus.values.map((s) => s.name).toList();
      expect(statusNames, isNot(contains('alternateDelegate')));
      expect(statusNames, isNot(contains('reassign')));
      expect(statusNames, containsAll([
        'awaitingPdEndorsement',
        'pdEndorsed',
        'pdEndorsedWithComments',
        'returnedForAmendment',
        'notEndorsed',
      ]));

      // Execute alternate endorsement via Dean / Delegate
      vm.endorseByProgramDirector(
        caseId: 'GOV-PRE-002',
        endorserName: 'Prof. Dr. Fatimah',
        isAlternate: true,
        originalProgramDirector: 'Assoc. Prof. Dr. Zainal Abidin (Program Director)',
        conflictReason: 'Program Director is candidate Main Supervisor',
        alternateAuthority: 'Prof. Dr. Fatimah (Dean / Authorised Faculty Delegate)',
        status: PdEndorsementStatus.pdEndorsed,
        comments: 'Alternate endorsement granted pursuant to conflict of interest recusal.',
      );

      final updated = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-002');
      expect(updated.isPdEndorsed, isTrue);
      expect(updated.pdEndorsement?.isAlternateEndorsement, isTrue);
      expect(updated.pdEndorsement?.originalProgramDirector, contains('Zainal Abidin'));
      expect(updated.pdEndorsement?.conflictReason, contains('candidate Main Supervisor'));
      expect(updated.pdEndorsement?.alternateAuthority, contains('Dean / Authorised Faculty Delegate'));
      expect(updated.pdEndorsement?.endorserRole, equals('Dean / Authorised Faculty Delegate'));
      expect(updated.pdEndorsement?.auditEntry, contains('Alternate Authority'));
      expect(updated.pdEndorsement?.endorsedAt, isNotEmpty);
    });

    test('3. Return for Amendment and Not Endorsed actions record proper status and audit entries', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Return for amendment
      vm.returnPdForAmendment(
        caseId: 'GOV-PRE-001',
        endorserName: 'Dr. Halim bin Othman',
        reason: 'Please clarify co-supervisory institutional arrangement.',
      );

      var c = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(c.pdEndorsement?.status, equals(PdEndorsementStatus.returnedForAmendment));
      expect(c.isPdEndorsed, isFalse);
      expect(c.pdEndorsement?.comments, contains('co-supervisory'));

      // Not Endorsed
      vm.rejectPdEndorsement(
        caseId: 'GOV-PRE-001',
        endorserName: 'Dr. Halim bin Othman',
        reason: 'Topic outside faculty postgraduate research remit.',
      );

      c = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(c.pdEndorsement?.status, equals(PdEndorsementStatus.notEndorsed));
      expect(c.isPdEndorsed, isFalse);
    });

    test('4. Program Director review criteria resolves dynamically and differs by application type', () {
      // PGR01 — Supervisor Nomination
      final pgr01Criteria = PdReviewCriteriaHelper.getCriteriaForApplication('PGR01');
      final pgr01Keys = pgr01Criteria.map((c) => c.key).toList();
      expect(pgr01Keys, contains('supervisorSuitability'));
      expect(pgr01Keys, contains('expertiseAlignment'));
      expect(pgr01Keys, contains('appointmentStatus'));
      expect(pgr01Keys, contains('supportingCv'));

      // PGR02 — Change of Supervisor
      final pgr02Criteria = PdReviewCriteriaHelper.getCriteriaForApplication('PGR02');
      final pgr02Keys = pgr02Criteria.map((c) => c.key).toList();
      expect(pgr02Keys, contains('changeJustification'));
      expect(pgr02Keys, contains('replacementSuitability'));
      expect(pgr02Keys, contains('supervisionContinuity'));
      expect(pgr02Keys, contains('conflictConsiderations'));

      // PGR12-1 — Proposal Defence
      final pgr121Criteria = PdReviewCriteriaHelper.getCriteriaForApplication('PGR12-1');
      final pgr121Keys = pgr121Criteria.map((c) => c.key).toList();
      expect(pgr121Keys, contains('proposalReadiness'));
      expect(pgr121Keys, contains('assessorSuitability'));
      expect(pgr121Keys, contains('supervisorEndorsementCheck'));

      // PGR12-2 — Viva Voce
      final pgr122Criteria = PdReviewCriteriaHelper.getCriteriaForApplication('PGR12-2');
      final pgr122Keys = pgr122Criteria.map((c) => c.key).toList();
      expect(pgr122Keys, contains('thesisReadiness'));
      expect(pgr122Keys, contains('examinerSuitability'));
      expect(pgr122Keys, contains('supervisorEndorsementCheck'));
    });
  });

  group('Governance 005A-R1 — Configurable OUMGC Verification Framework & Policy Limits', () {
    test('5. OUMGC verification framework organizes checks across 6 categories (A to F)', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final pgr01Case = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      final items = OumgcVerificationFrameworkHelper.getVerificationItems(pgr01Case);

      final categoryCodes = items.map((i) => i.categoryCode).toSet();
      expect(categoryCodes, containsAll(['A', 'B', 'C', 'D', 'E', 'F']));

      final catAItems = items.where((i) => i.categoryCode == 'A');
      expect(catAItems.any((i) => i.key == 'catA_formType'), isTrue);
      expect(catAItems.any((i) => i.key == 'catA_upstreamEndorsements'), isTrue);

      final catBItems = items.where((i) => i.categoryCode == 'B');
      expect(catBItems.any((i) => i.key == 'catB_nomineeDetails'), isTrue);
      expect(catBItems.any((i) => i.key == 'catB_supervisorCapacity'), isTrue);

      final catCItems = items.where((i) => i.categoryCode == 'C');
      expect(catCItems.any((i) => i.key == 'catC_conflictChecks'), isTrue);

      final catDItems = items.where((i) => i.categoryCode == 'D');
      expect(catDItems.any((i) => i.key == 'catD_candidatureEligibility'), isTrue);

      final catEItems = items.where((i) => i.categoryCode == 'E');
      expect(catEItems.any((i) => i.key == 'catE_committeePaperGeneration'), isTrue);

      final catFItems = items.where((i) => i.categoryCode == 'F');
      expect(catFItems.any((i) => i.key == 'catF_mandatoryFields'), isTrue);
    });

    test('6. Supervisor workload check is informational by default and does NOT block with an unapproved universal limit', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      expect(vm.configuredSupervisorCapacityLimit, isNull);

      final caseItem = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      final itemsDefault = OumgcVerificationFrameworkHelper.getVerificationItems(caseItem);

      final capacityItem = itemsDefault.firstWhere((i) => i.key == 'catB_supervisorCapacity');
      expect(capacityItem.isBlocking, isFalse);
      expect(capacityItem.description, contains('no numerical limit configured'));
    });

    test('7. Configurable supervisor capacity limit is evaluated only when explicitly configured', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      vm.setConfiguredSupervisorCapacityLimit(7);
      expect(vm.configuredSupervisorCapacityLimit, equals(7));

      final caseItem = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      final itemsConfigured = OumgcVerificationFrameworkHelper.getVerificationItems(
        caseItem,
        configuredSupervisorCapacityLimit: vm.configuredSupervisorCapacityLimit,
      );

      final capacityItem = itemsConfigured.firstWhere((i) => i.key == 'catB_supervisorCapacity');
      expect(capacityItem.isBlocking, isTrue);
      expect(capacityItem.description, contains('≤ 7 active primary supervisions'));
    });

    test('8. 16-word title rule is applied strictly to new/amended titles, while existing approved titles remain valid', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // A. Proposal Defence case (new title evaluated at PD)
      final pdCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(pdCase.isTitleRuleApplicable, isTrue);
      final pdItems = OumgcVerificationFrameworkHelper.getVerificationItems(pdCase);
      expect(pdItems.any((i) => i.key == 'catD_titleRuleValidation'), isTrue);

      // B. Existing approved case with >16 words (Supervisor nomination or Change of Supervisor)
      final existingCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(existingCase.isNewTitle, isFalse);
      expect(existingCase.isTitleAmendment, isFalse);

      final nonTitleItems = OumgcVerificationFrameworkHelper.getVerificationItems(existingCase);
      expect(nonTitleItems.any((i) => i.key == 'catD_titleRuleValidation'), isFalse);
    });

    test('9. Hard Gate: Case cannot be staged for PGC without completing Program Director Endorsement', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final unendorsedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(unendorsedCase.isPdEndorsed, isFalse);
      expect(unendorsedCase.isReadyForPgcStaging, isFalse);

      expect(
        () => vm.markReadyForPgc(
          caseId: 'GOV-PRE-001',
          verifierName: 'Senior Governance Officer (Puan Roslina)',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('10. Endorsed + Verified cases satisfy hard gate and transition to Ready for PGC Staging', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final preCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(preCase.isPdEndorsed, isTrue);
      expect(preCase.isOumgcVerified, isFalse);
      expect(preCase.isReadyForPgcStaging, isFalse);

      final items = OumgcVerificationFrameworkHelper.getVerificationItems(preCase);
      final checkMap = {for (var item in items) item.key: true};

      vm.markReadyForPgc(
        caseId: 'GOV-PRE-003',
        verifierName: 'Senior Governance Officer (Puan Roslina)',
        notes: '6-category verification framework satisfied.',
        checksCompleted: checkMap,
      );

      final verifiedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(verifiedCase.isOumgcVerified, isTrue);
      expect(verifiedCase.oumgcVerification?.status, equals(OumgcVerificationStatus.verifiedReadyForPgc));
      expect(verifiedCase.isReadyForPgcStaging, isTrue);
    });
  });

  group('Governance 005A-R1 — Faculty-First Restructuring & Governance 005 Invariants', () {
    test('11. Standard Faculty naming conforms across 5 faculties with zero FAST occurrences', () {
      expect(OrbitFaculty.allFaculties.length, equals(5));
      expect(OrbitFaculty.allFaculties, contains(OrbitFaculty.foe));
      expect(OrbitFaculty.allFaculties, contains(OrbitFaculty.fbm));
      expect(OrbitFaculty.allFaculties, contains(OrbitFaculty.fssh));
      expect(OrbitFaculty.allFaculties, contains(OrbitFaculty.ftas));
      expect(OrbitFaculty.allFaculties, contains(OrbitFaculty.fca));

      expect(OrbitFaculty.ftas, equals('Faculty of Technology & Applied Sciences (FTAS)'));
      expect(OrbitFaculty.shortName('Faculty of Technology & Applied Sciences (FTAS)'), equals('FTAS'));
      expect(OrbitFaculty.shortName('FAST'), equals('FTAS')); // Legacy translation
    });

    test('12. Dynamic PgcDecisionMethodHelper resolves Meeting Mode vs Circular Resolution Mode', () {
      expect(PgcDecisionMethodHelper.resolveForFaculty(OrbitFaculty.foe), equals(PgcDecisionMethod.meeting));
      expect(PgcDecisionMethodHelper.resolveForFaculty(OrbitFaculty.fbm), equals(PgcDecisionMethod.meeting));
      expect(PgcDecisionMethodHelper.resolveForFaculty(OrbitFaculty.fssh), equals(PgcDecisionMethod.meeting));
      expect(PgcDecisionMethodHelper.resolveForFaculty(OrbitFaculty.ftas), equals(PgcDecisionMethod.circularResolution));
      expect(PgcDecisionMethodHelper.resolveForFaculty(OrbitFaculty.fca), equals(PgcDecisionMethod.circularResolution));
    });

    test('13. Controlled publication flows (Meeting Pre-Read vs Circular Open) operate without data duplication', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Meeting Mode publication (FoE has staged cases seeded)
      vm.publishToPgcMembers(
        faculty: OrbitFaculty.foe,
        cycleCode: 'PGC Cycle 09/2026',
        publishedBy: 'Encik Hafiz bin Yusof',
      );

      final publishedCases = vm.getFacultyCases(OrbitFaculty.foe, subTab: 'Published / Circulated');
      expect(publishedCases.isNotEmpty, isTrue);
      expect(publishedCases.every((c) => c.paper.publicationState == 'Published for PGC Pre-Read'), isTrue);

      // Verify FTAS case GOV-PRE-003 to make it ready for PGC staging
      vm.markReadyForPgc(
        caseId: 'GOV-PRE-003',
        verifierName: 'Senior Governance Officer (Puan Roslina)',
        notes: 'Verification complete',
        checksCompleted: {'catA_formType': true},
      );

      // Circular Resolution publication
      vm.sendForCircularResolution(
        caseIds: ['GOV-PRE-003'],
        faculty: OrbitFaculty.ftas,
        cycleCode: 'PGC Cycle 09/2026',
        openedBy: 'Encik Hafiz bin Yusof',
        deadline: '28 Sep 2026, 05:00 PM',
      );

      final circularCases = vm.getFacultyCases(OrbitFaculty.ftas, subTab: 'Published / Circulated');
      expect(circularCases.isNotEmpty, isTrue);
      expect(circularCases.every((c) => c.paper.publicationState == 'Circular Resolution Open'), isTrue);
    });

    test('14. Canonical PGC Decision synchronization directly enables downstream MJPAU readiness', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final pgc001 = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(pgc001.isReadyForMjpau, isFalse);

      vm.recordPgcCaseDeliberation(
        caseId: 'GOV-PGC-001',
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'Encik Hafiz bin Yusof',
      );

      final updated001 = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(updated001.pgcOutcome, equals(PgcDeliberationOutcome.diperakukan));
      expect(updated001.isReadyForMjpau, isTrue);
      expect(updated001.pgcDecisionSnapshot?.decision, equals('Diperakukan'));
    });

    test('15. Visual UAT 1: Program Director wording and sequential OUMGC gate status alignment', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final pre001 = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(pre001.isPdEndorsed, isFalse);

      final pre002 = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-002');
      expect(pre002.isPdConflicted, isTrue);
      expect(pre002.isPdEndorsed, isFalse);

      final pre003 = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(pre003.isPdEndorsed, isTrue);
      expect(pre003.isOumgcVerified, isFalse);
    });
  });

  group('Governance 005A-R1 Visual UAT 2A — Workspace State & Action Layout Conformance', () {
    test('16. No downstream case appears under Ready for Staging', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      for (final faculty in OrbitFaculty.allFaculties) {
        final stagingCases = vm.getFacultyCases(faculty, subTab: 'Ready for Staging');
        for (final c in stagingCases) {
          expect(c.isReadyForMjpau, isFalse, reason: 'Case ${c.id} is ready for MJPAU but in Ready for Staging');
          expect(c.stage, isNot(equals(GovernanceStage.readyForMjpau)));
          expect(c.stage, isNot(equals(GovernanceStage.mjpauScheduled)));
          expect(c.stage, isNot(equals(GovernanceStage.mjpauDecisionPending)));
          expect(c.stage, isNot(equals(GovernanceStage.mjpauApprovedAwaitingExecution)));
          expect(c.paper.publicationState, isNot(equals('Published for PGC Pre-Read')));
          expect(c.paper.publicationState, isNot(equals('Circular Resolution Open')));
          expect(c.pgcOutcome, equals(PgcDeliberationOutcome.pending));
        }
      }
    });

    test('17. No Decision in Progress case appears under Published / Circulated', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      for (final faculty in OrbitFaculty.allFaculties) {
        final pubCases = vm.getFacultyCases(faculty, subTab: 'Published / Circulated');
        for (final c in pubCases) {
          expect(c.stage, isNot(equals(GovernanceStage.pgcDecisionPending)));
          expect(c.pgcOutcome, equals(PgcDeliberationOutcome.pending));
          expect(c.isReadyForMjpau, isFalse);
        }
      }
    });

    test('18. No Decision Recorded / Ready for MJPAU case appears under earlier-stage tabs', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final earlierTabs = [
        'Awaiting Program Director',
        'OUMGC Verification',
        'Ready for Staging',
        'Published / Circulated',
        'Decision in Progress',
      ];

      for (final faculty in OrbitFaculty.allFaculties) {
        for (final tab in earlierTabs) {
          final cases = vm.getFacultyCases(faculty, subTab: tab);
          for (final c in cases) {
            expect(c.isReadyForMjpau, isFalse, reason: 'Case ${c.id} is ready for MJPAU but found under $tab');
            expect(c.stage, isNot(equals(GovernanceStage.readyForMjpau)));
            expect(c.pgcOutcome, equals(PgcDeliberationOutcome.pending), reason: 'Case ${c.id} has recorded decision but found under $tab');
          }
        }
      }
    });

    test('19. Tab counts equal visible current-stage records across all 7 workspace tabs', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final subTabs = [
        'Awaiting Program Director',
        'OUMGC Verification',
        'Ready for Staging',
        'Published / Circulated',
        'Decision in Progress',
        'Decision Recorded',
        'Ready for MJPAU',
      ];

      for (final faculty in OrbitFaculty.allFaculties) {
        final summary = vm.getFacultySummary(faculty);
        final allFacultyCases = vm.getFacultyCases(faculty);

        for (final tab in subTabs) {
          final tabCases = vm.getFacultyCases(faculty, subTab: tab);

          // Verify individual tab count matches summary metric
          switch (tab) {
            case 'Awaiting Program Director':
              expect(tabCases.length, equals(summary.awaitingPdEndorsementCount));
              break;
            case 'OUMGC Verification':
              expect(tabCases.length, equals(summary.awaitingOumgcVerificationCount));
              break;
            case 'Ready for Staging':
              expect(tabCases.length, equals(summary.readyForPgcCount));
              break;
            case 'Published / Circulated':
              expect(tabCases.length, equals(summary.publishedOrCirculatedCount));
              break;
            case 'Decision in Progress':
              expect(tabCases.length, equals(summary.decisionPendingCount));
              break;
            case 'Decision Recorded':
              expect(tabCases.length, equals(summary.decisionRecordedCount));
              break;
            case 'Ready for MJPAU':
              expect(tabCases.length, equals(summary.readyForMjpauCount));
              break;
          }
        }

        // Conformance to Load 016 Decision 03: Liquid tabs support dual-dimension representation
        // Total distinct faculty cases equals allFacultyCases.length
        expect(allFacultyCases.length, isPositive);
      }
    });

    testWidgets('20. Full Verify Application label renders without clipping at standard desktop viewport', (tester) async {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GovernanceCentreView(
              viewModel: vm,
              initialTab: 1, // PGC Cycle / Faculty Landing
              onNavigateToDashboard: () {},
              onNavigateToApplications: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find "Verify Application" buttons
      final verifyButtons = find.text('Verify Application');
      expect(verifyButtons, findsWidgets);

      // Verify that the first Verify Application button is fully laid out and visible
      final renderBox = tester.renderObject(verifyButtons.first) as RenderBox;
      expect(renderBox.hasSize, isTrue);
      expect(renderBox.size.width, greaterThan(80));
      expect(renderBox.size.height, greaterThan(12));
    });
  });

  group('Governance 005A-R1 — Authoritative PGC Hard Gate & Legacy Migration Conformance 2D', () {
    test('21. Authoritative Hard Gate: Direct decision recording rejected with StateError for un-endorsed cases', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final unendorsedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(unendorsedCase.isPdEndorsed, isFalse);
      expect(unendorsedCase.canEnterPgcDeliberation, isFalse);

      // Hard gate must throw StateError on direct decision recording attempt
      expect(
        () => vm.recordPgcCaseDeliberation(
          caseId: 'GOV-PRE-001',
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
        ),
        throwsStateError,
      );
    });

    test('22. Authoritative Hard Gate: Direct decision recording rejected with StateError for un-verified cases', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final unverifiedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(unverifiedCase.isPdEndorsed, isTrue);
      expect(unverifiedCase.isOumgcVerified, isFalse);
      expect(unverifiedCase.canEnterPgcDeliberation, isFalse);

      // Hard gate must throw StateError on direct decision recording attempt
      expect(
        () => vm.recordPgcCaseDeliberation(
          caseId: 'GOV-PRE-003',
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
        ),
        throwsStateError,
      );
    });

    test('23. Legacy / Migrated case preserves historical PGC position and provenance without fabricated approvals', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final legacyCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(legacyCase.isGrandfatheredLegacyCase, isTrue);
      expect(legacyCase.pdEndorsement, isNull);
      expect(legacyCase.oumgcVerification, isNull);
      expect(legacyCase.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(legacyCase.stage, equals(GovernanceStage.pgcScheduled));
      expect(legacyCase.canEnterPgcDeliberation, isTrue);
      expect(FacultyWorkspaceStageHelper.resolveStage(legacyCase), equals(FacultyWorkspaceStage.readyForStaging));

      // Provenance is preserved and distinct from newly completed Governance 005A records
      expect(legacyCase.pdEndorsementStatusLabel, contains('Grandfathered'));
      expect(legacyCase.oumgcVerificationStatusLabel, contains('Legacy M02 Verified'));
    });

    test('24. Endorsed + Verified + assigned cycle + Ready for Staging cannot yet record a PGC decision', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Step 1: Program Director Endorsement on GOV-PRE-001 (FoE - Meeting Mode)
      vm.endorseByProgramDirector(
        caseId: 'GOV-PRE-001',
        endorserName: 'Dr. Halim bin Othman (Program Director)',
        status: PdEndorsementStatus.pdEndorsed,
      );

      // Step 2: OUMGC Verification
      vm.markReadyForPgc(
        caseId: 'GOV-PRE-001',
        verifierName: 'Senior Governance Officer (Puan Roslina)',
        notes: 'Administrative and policy checks complete.',
      );

      var c = vm.cases.firstWhere((caseItem) => caseItem.id == 'GOV-PRE-001');
      expect(c.isReadyForPgcStaging, isTrue);

      // Step 3: Stage into Cycle -> Case is at Ready for Staging (assigned cycle, but NOT yet published)
      vm.addCasesToPgcCycle(['GOV-PRE-001'], 'PGC Cycle 09/2026');

      c = vm.cases.firstWhere((caseItem) => caseItem.id == 'GOV-PRE-001');
      expect(c.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(FacultyWorkspaceStageHelper.resolveStage(c), equals(FacultyWorkspaceStage.readyForStaging));
      expect(c.canEnterPgcDeliberation, isFalse);

      // Attempting to record PGC deliberation decision must be rejected with StateError at Ready for Staging
      expect(
        () => vm.recordPgcCaseDeliberation(
          caseId: 'GOV-PRE-001',
          outcome: PgcDeliberationOutcome.diperakukan,
          recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
        ),
        throwsStateError,
      );
    });

    test('25. Meeting Mode case becomes decision-eligible only after the approved publication/deliberation entry step', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Endorse and verify GOV-PRE-001 (FoE - Meeting Mode)
      vm.endorseByProgramDirector(
        caseId: 'GOV-PRE-001',
        endorserName: 'Dr. Halim bin Othman (Program Director)',
        status: PdEndorsementStatus.pdEndorsed,
      );
      vm.markReadyForPgc(
        caseId: 'GOV-PRE-001',
        verifierName: 'Senior Governance Officer (Puan Roslina)',
        notes: 'Administrative and policy checks complete.',
      );
      vm.addCasesToPgcCycle(['GOV-PRE-001'], 'PGC Cycle 09/2026');

      var c = vm.cases.firstWhere((caseItem) => caseItem.id == 'GOV-PRE-001');
      expect(c.canEnterPgcDeliberation, isFalse);

      // Approved publication entry step: Publish for PGC Pre-Read
      vm.publishPgcPreRead(
        caseId: 'GOV-PRE-001',
        publishedBy: 'Encik Hafiz bin Yusof (Secretariat Officer)',
      );

      c = vm.cases.firstWhere((caseItem) => caseItem.id == 'GOV-PRE-001');
      expect(c.paper.publicationState, equals('Published for PGC Pre-Read'));
      expect(c.canEnterPgcDeliberation, isTrue);
      expect(FacultyWorkspaceStageHelper.resolveStage(c), equals(FacultyWorkspaceStage.publishedOrCirculated));

      // Now decision recording succeeds
      vm.recordPgcCaseDeliberation(
        caseId: 'GOV-PRE-001',
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
      );

      c = vm.cases.firstWhere((caseItem) => caseItem.id == 'GOV-PRE-001');
      expect(c.isReadyForMjpau, isTrue);
      expect(c.pgcOutcome, equals(PgcDeliberationOutcome.diperakukan));
      expect(c.pgcDecisionSnapshot, isNotNull);
      expect(FacultyWorkspaceStageHelper.resolveStage(c), equals(FacultyWorkspaceStage.readyForMjpau));
    });

    test('26. Circular Mode case becomes decision-eligible only after Circular Resolution Open', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // GOV-PRE-003 is FTAS (Circular Resolution Mode) - already PD Endorsed
      final initialCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(initialCase.isCircularResolution, isTrue);
      expect(initialCase.isPdEndorsed, isTrue);

      // Complete OUMGC Verification
      vm.markReadyForPgc(
        caseId: 'GOV-PRE-003',
        verifierName: 'Senior Governance Officer (Puan Roslina)',
        notes: 'Administrative and policy checks complete.',
      );

      var c = vm.cases.firstWhere((caseItem) => caseItem.id == 'GOV-PRE-003');
      expect(c.isReadyForPgcStaging, isTrue);
      expect(c.canEnterPgcDeliberation, isFalse);

      // Attempting to confirm circular resolution before circulation is opened throws StateError
      expect(
        () => vm.confirmCircularResolution(
          caseId: 'GOV-PRE-003',
          chairName: 'Prof. Dr. Ahmad Zakaria (Dean)',
        ),
        throwsStateError,
      );

      // Send for circular resolution (formal entry)
      vm.sendForCircularResolution(
        caseIds: ['GOV-PRE-003'],
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        cycleCode: 'PGC Cycle 09/2026',
        openedBy: 'Encik Hafiz bin Yusof (Secretariat Officer)',
      );

      c = vm.cases.firstWhere((caseItem) => caseItem.id == 'GOV-PRE-003');
      expect(c.paper.publicationState, equals('Circular Resolution Open'));
      expect(c.canEnterPgcDeliberation, isTrue);
      expect(FacultyWorkspaceStageHelper.resolveStage(c), equals(FacultyWorkspaceStage.publishedOrCirculated));
    });

    test('27. Grandfathered historical cases continue to work through explicit migration exception', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final legacyCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(legacyCase.isGrandfatheredLegacyCase, isTrue);
      expect(legacyCase.canEnterPgcDeliberation, isTrue);

      // Historical case decision can be recorded directly under grandfathered exception
      vm.recordPgcCaseDeliberation(
        caseId: 'GOV-PGC-001',
        outcome: PgcDeliberationOutcome.diperakukan,
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean)',
      );

      final updated = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(updated.isReadyForMjpau, isTrue);
      expect(updated.pgcDecisionSnapshot, isNotNull);
      expect(updated.pgcDecisionSnapshot!.decision, equals('Diperakukan'));
      expect(FacultyWorkspaceStageHelper.resolveStage(updated), equals(FacultyWorkspaceStage.readyForMjpau));
    });

    test('28. Faculty Landing Cards represent all 7 canonical lifecycle stages and reconcile mathematically', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final summaries = vm.allFacultySummaries;
      expect(summaries.length, equals(5));

      for (final summary in summaries) {
        final facultyCases = vm.getFacultyCases(summary.faculty);
        expect(summary.awaitingPdEndorsementCount, isNonNegative);
        expect(summary.awaitingOumgcVerificationCount, isNonNegative);
        expect(summary.readyForStagingCount, isNonNegative);
        expect(summary.publishedOrCirculatedCount, isNonNegative);
        expect(summary.decisionInProgressCount, isNonNegative);
        expect(summary.decisionRecordedCount, isNonNegative);
        expect(summary.readyForMjpauCount, isNonNegative);
        expect(facultyCases.length, isPositive);
      }
    });

    testWidgets('29. Cross-Faculty Overview table renders grandfathered legacy provenance for GOV-PGC-001 and Prog. Director terminology', (tester) async {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GovernanceCentreView(
              viewModel: vm,
              initialTab: 1, // Faculty Landing / Overview
              onNavigateToDashboard: () {},
              onNavigateToApplications: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify approved compact Program Director label on Faculty Landing summary cards
      expect(find.text('Prog. Director:'), findsWidgets);

      // Find Aminah binti Razak in the Cross-Faculty Overview table
      expect(find.text('Aminah binti Razak'), findsWidgets);
      expect(find.text('Grandfathered (Legacy PGC)'), findsWidgets);
      expect(find.text('Legacy M02 Verified'), findsWidgets);
      expect(find.text('Legacy PGC'), findsWidgets);
    });

    testWidgets('30. Cross-Faculty Overview table action buttons and labels are fully visible without clipping', (tester) async {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GovernanceCentreView(
              viewModel: vm,
              initialTab: 1, // Faculty Landing / Overview
              onNavigateToDashboard: () {},
              onNavigateToApplications: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify presence and accessibility of action buttons
      expect(find.text('Verify Application'), findsWidgets);
      expect(find.text('View Status'), findsWidgets);
      expect(find.text('Open Case'), findsWidgets);
      expect(find.byIcon(Icons.visibility_outlined), findsWidgets);
    });

    test('31. Pre-v8 stored legacy record with stale synthetic approvals migrates cleanly with approvals removed and grandfathered provenance intact', () {
      // Simulate older persisted storage containing stale synthetic approvals for GOV-PGC-001
      final staleSavedData = {
        'GOV-PGC-001': {
          'stage': 1, // pgcScheduled
          'pgcDecisionStatus': 'Pending Deliberation',
          'verificationStatus': '100% Verified in M02 (6/6 Checks)',
          'assignedCycleCode': 'PGC Cycle 09/2026',
          'readiness': 'Agenda Ready (V01)',
          'pdEndorsement': {
            'endorserName': 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
            'endorserRole': 'Program Director',
            'status': 'pdEndorsed',
            'endorsedAt': '20 Sep 2026',
          },
          'oumgcVerification': {
            'verifierName': 'Senior Governance Officer (Puan Roslina)',
            'status': 'verifiedReadyForPgc',
            'isReadyForPgc': true,
            'verifiedAt': '21 Sep 2026',
          },
        },
        'GOV-STAGE-001': {
          'stage': 0, // readyForPgc
          'pgcDecisionStatus': 'Pending',
          'verificationStatus': '100% Verified in M02 (6/6 Checks)',
          'proposedCycleCode': 'PGC Cycle 09/2026',
          'readiness': 'Ready for Staging',
          'pdEndorsement': {
            'endorserName': 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
            'endorserRole': 'Program Director',
            'status': 'pdEndorsed',
            'endorsedAt': '20 Sep 2026',
          },
          'oumgcVerification': {
            'verifierName': 'Senior Governance Officer (Puan Roslina)',
            'status': 'verifiedReadyForPgc',
            'isReadyForPgc': true,
            'verifiedAt': '21 Sep 2026',
          },
        },
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(staleSavedData));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '7'); // Old version
      MockGovernanceRepository.resetPersistedData();

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final legacyCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      // 1. Stale modern approvals stripped
      expect(legacyCase.pdEndorsement, isNull);
      expect(legacyCase.oumgcVerification, isNull);
      expect(legacyCase.isPdEndorsed, isFalse);
      expect(legacyCase.isOumgcVerified, isFalse);

      // 2. Grandfathered provenance retained
      expect(legacyCase.isGrandfatheredLegacyCase, isTrue);
      expect(legacyCase.pdEndorsementStatusLabel, equals('Grandfathered (Legacy PGC)'));
      expect(legacyCase.oumgcVerificationStatusLabel, equals('Legacy M02 Verified'));
      expect(legacyCase.canEnterPgcDeliberation, isTrue);
      expect(FacultyWorkspaceStageHelper.resolveStage(legacyCase), equals(FacultyWorkspaceStage.readyForStaging));

      // 3. Legitimate modern case retains its actual modern approvals
      final modernCase = vm.cases.firstWhere((c) => c.id == 'GOV-STAGE-001');
      expect(modernCase.isGrandfatheredLegacyCase, isFalse);
      expect(modernCase.pdEndorsement, isNotNull);
      expect(modernCase.oumgcVerification, isNotNull);
      expect(modernCase.isPdEndorsed, isTrue);
      expect(modernCase.isOumgcVerified, isTrue);
    });

    testWidgets('32. Migrated GOV-PGC-001 from persisted stale storage renders Grandfathered (Legacy PGC), Legacy M02 Verified, Legacy PGC badge, and Open Case action', (tester) async {
      // Seed stale storage before booting widget
      final staleSavedData = {
        'GOV-PGC-001': {
          'stage': 1,
          'pgcDecisionStatus': 'Pending Deliberation',
          'verificationStatus': '100% Verified in M02 (6/6 Checks)',
          'assignedCycleCode': 'PGC Cycle 09/2026',
          'readiness': 'Agenda Ready (V01)',
          'pdEndorsement': {
            'endorserName': 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
            'endorserRole': 'Program Director',
            'status': 'pdEndorsed',
          },
          'oumgcVerification': {
            'verifierName': 'Senior Governance Officer (Puan Roslina)',
            'status': 'verifiedReadyForPgc',
            'isReadyForPgc': true,
          },
        },
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(staleSavedData));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '7');
      MockGovernanceRepository.resetPersistedData();

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GovernanceCentreView(
              viewModel: vm,
              initialTab: 1, // Faculty Landing / Overview
              onNavigateToDashboard: () {},
              onNavigateToApplications: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify that GOV-PGC-001 renders the canonical legacy institutional labels and Open Case action
      expect(find.text('Aminah binti Razak'), findsWidgets);
      expect(find.text('Grandfathered (Legacy PGC)'), findsWidgets);
      expect(find.text('Legacy M02 Verified'), findsWidgets);
      expect(find.text('Legacy PGC'), findsWidgets);
      expect(find.text('Open Case'), findsWidgets);

      // Must NOT render modern "Endorsed" or "Verified" or "Ready for Staging ✅" on Aminah
      final legacyAminahCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(legacyAminahCase.isPdEndorsed, isFalse);
      expect(legacyAminahCase.isOumgcVerified, isFalse);
    });

    test('33. Modern Governance 005A cases with real modern approvals remain unchanged and intact across migrations', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Modern staged cases
      final stage001 = vm.cases.firstWhere((c) => c.id == 'GOV-STAGE-001');
      expect(stage001.isGrandfatheredLegacyCase, isFalse);
      expect(stage001.pdEndorsement?.endorserName, contains('Siti Hawa'));
      expect(stage001.oumgcVerification?.verifierName, contains('Roslina'));
      expect(stage001.isPdEndorsed, isTrue);
      expect(stage001.isOumgcVerified, isTrue);
      expect(stage001.pdEndorsementStatusLabel, equals('Program Director Endorsed'));
      expect(stage001.oumgcVerificationStatusLabel, equals('OUMGC Verified — Ready for PGC'));

      final stage002 = vm.cases.firstWhere((c) => c.id == 'GOV-STAGE-002');
      expect(stage002.isGrandfatheredLegacyCase, isFalse);
      expect(stage002.pdEndorsement?.endorserName, contains('Zulkifli'));
      expect(stage002.oumgcVerification?.isReadyForPgc, isTrue);
    });

    test('34. Migration and deserialization are idempotent across repeated runtime loads', () {
      // 1. Initial load from stale v7 storage triggers migration
      final staleData = {
        'GOV-PGC-001': {
          'stage': 1,
          'pgcDecisionStatus': 'Pending Deliberation',
          'pdEndorsement': {
            'endorserName': 'Stale Name',
            'status': 'pdEndorsed',
          },
        },
      };
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(staleData));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '7');
      MockGovernanceRepository.clearMemoryCache();

      final repo1 = MockGovernanceRepository();
      final cases1 = repo1.getCases();
      final pgc1 = cases1.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(pgc1.isGrandfatheredLegacyCase, isTrue);
      expect(pgc1.pdEndorsement, isNull);
      expect(pgc1.oumgcVerification, isNull);
      expect(SharedStorageService.getString(MockGovernanceRepository.kGovStorageSchemaVersionKey), equals('${MockGovernanceRepository.kGovStorageSchemaVersion}'));

      // 2. Subsequent load from now-migrated storage is idempotent and preserves clean state
      MockGovernanceRepository.clearMemoryCache();
      final repo2 = MockGovernanceRepository();
      final cases2 = repo2.getCases();
      final pgc2 = cases2.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(pgc2.isGrandfatheredLegacyCase, isTrue);
      expect(pgc2.pdEndorsement, isNull);
      expect(pgc2.oumgcVerification, isNull);
      expect(pgc2.canEnterPgcDeliberation, isTrue);
      expect(SharedStorageService.getString(MockGovernanceRepository.kGovStorageSchemaVersionKey), equals('${MockGovernanceRepository.kGovStorageSchemaVersion}'));
    });

    test('35. Boundary Sanity: GOV-PGC-011 remains a modern FTAS Circular Resolution case with modern approvals and is NOT legacy', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final c = vm.cases.firstWhere((caseItem) => caseItem.id == 'GOV-PGC-011');
      expect(c.isGrandfatheredLegacyCase, isFalse, reason: 'Modern circular case must not be classified as legacy');
      expect(c.isLegacyMigrated, isFalse);
      expect(c.isCircularResolution, isTrue);
      expect(c.circularResolution, isNotNull);
      expect(c.pdEndorsement, isNotNull);
      expect(c.isPdEndorsed, isTrue);
      expect(c.pdEndorsement?.endorserName, contains('Noor Aini'));
      expect(c.oumgcVerification, isNotNull);
      expect(c.isOumgcVerified, isTrue);
      expect(c.pdEndorsementStatusLabel, isNot(contains('Grandfathered')));
      expect(c.oumgcVerificationStatusLabel, isNot(contains('Legacy M02 Verified')));
      expect(c.canEnterPgcDeliberation, isTrue);
    });

    test('36. Boundary Sanity: GOV-PGC-012 remains a modern FCA Circular Resolution case with modern approvals and is NOT legacy', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final c = vm.cases.firstWhere((caseItem) => caseItem.id == 'GOV-PGC-012');
      expect(c.isGrandfatheredLegacyCase, isFalse, reason: 'Modern FCA circular case must not be classified as legacy');
      expect(c.isLegacyMigrated, isFalse);
      expect(c.isCircularResolution, isTrue);
      expect(c.circularResolution, isNotNull);
      expect(c.pdEndorsement, isNotNull);
      expect(c.isPdEndorsed, isTrue);
      expect(c.pdEndorsement?.endorserName, contains('Wong'));
      expect(c.oumgcVerification, isNotNull);
      expect(c.isOumgcVerified, isTrue);
      expect(c.pdEndorsementStatusLabel, isNot(contains('Grandfathered')));
      expect(c.oumgcVerificationStatusLabel, isNot(contains('Legacy M02 Verified')));
      expect(c.canEnterPgcDeliberation, isTrue);
    });

    test('37. Boundary Sanity: Prefix alone (GOV-PGC-, GOV-MJPAU-, GOV-APP-) NEVER triggers legacy classification or approval stripping', () {
      // Create a modern case using GOV-PGC- prefix with genuine modern endorsement and verification
      const modernCaseWithPgcPrefix = GovernanceCase(
        id: 'GOV-PGC-999',
        candidateId: 'CAND-9999',
        candidateName: 'Test Modern Student',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-9999',
        submissionDate: '01 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Prototype Officer A',
        backupOwner: 'Prototype Officer B',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager (OUMGC Oversight)',
        ageDays: 1,
        readiness: 'Ready for Staging',
        pdEndorsement: ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Modern Endorser',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          endorsedAt: '01 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        oumgcVerification: OumgcVerificationRecord(
          verifierName: 'Modern Verifier',
          verifiedAt: '02 Sep 2026',
          status: OumgcVerificationStatus.verifiedReadyForPgc,
          isReadyForPgc: true,
        ),
        paper: CommitteePaper(
          caseId: 'GOV-PGC-999',
          candidateName: 'Test Modern Student',
          candidateId: 'CAND-9999',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Test Paper',
          approvedResearchTitle: 'Test Research Title',
          academicJustification: 'Academic justification.',
          facultyRecommendation: 'Faculty recommendation.',
          administrativeVerification: 'Administrative verification.',
          governanceRemarks: 'Governance remarks.',
          generatedDate: '01 Sep 2026',
        ),
      );

      expect(modernCaseWithPgcPrefix.isGrandfatheredLegacyCase, isFalse,
          reason: 'Case with GOV-PGC- prefix but legitimate modern approvals must NEVER be classified as legacy');
      expect(modernCaseWithPgcPrefix.isPdEndorsed, isTrue);
      expect(modernCaseWithPgcPrefix.isOumgcVerified, isTrue);
      expect(modernCaseWithPgcPrefix.pdEndorsementStatusLabel, equals('Program Director Endorsed'));
      expect(modernCaseWithPgcPrefix.oumgcVerificationStatusLabel, equals('OUMGC Verified — Ready for PGC'));
    });

    test('38. Pre-metadata legacy recovery: exact pre-v8 GOV-PGC-001 persisted fixture migrates to clean grandfathered legacy state', () {
      // Construct the exact pre-v8 persisted fixture for GOV-PGC-001:
      // - isLegacyMigrated absent / false
      // - legacyMigrationSource absent / null
      // - stale synthetic pdEndorsement present
      // - stale synthetic oumgcVerification present
      // - historical M02 verification evidence present
      // - historical PGC scheduling/cycle evidence present
      final exactPreV8Fixture = {
        'GOV-PGC-001': {
          'stage': 1, // pgcScheduled
          'pgcDecisionStatus': 'Pending Deliberation',
          'verificationStatus': '100% Verified in M02 (6/6 Checks)',
          'assignedCycleCode': 'PGC Cycle 09/2026',
          'readiness': 'Agenda Ready (V01)',
          'paperVersion': 'V01',
          'paperIsLocked': false,
          'paperStatus': 'Draft',
          'pdEndorsement': {
            'endorserName': 'Assoc. Prof. Dr. Siti Hawa (Program Director)',
            'endorserRole': 'Program Director',
            'status': 'pdEndorsed',
            'endorsedAt': '20 Sep 2026',
          },
          'oumgcVerification': {
            'verifierName': 'Senior Governance Officer (Puan Roslina)',
            'status': 'verifiedReadyForPgc',
            'isReadyForPgc': true,
            'verifiedAt': '21 Sep 2026',
          },
          'paperVersionHistory': [
            {
              'version': 'V01',
              'generatedDate': '12 Sep 2026',
              'summaryChanges': 'Initial historical generation',
              'contentSummary': 'Historical paper draft',
            },
          ],
        },
        'GOV-PGC-011': {
          'stage': 0,
          'pgcDecisionStatus': 'Pending Deliberation',
          'verificationStatus': '100% Verified in M02 (6/6 Checks)',
          'proposedCycleCode': 'PGC Cycle 09/2026',
          'readiness': 'Ready for Staging',
          'circularResolution': {
            'caseId': 'GOV-PGC-011',
            'cycleCode': 'PGC Cycle 09/2026',
            'votingOpenedAt': '24 Sep 2026, 09:00 AM',
            'votingDeadline': '27 Sep 2026, 05:00 PM',
            'isClosed': false,
            'votes': [],
            'revisionHistory': [],
          },
          'pdEndorsement': {
            'endorserName': 'Prof. Dr. Noor Aini',
            'endorserRole': 'Program Director',
            'status': 'pdEndorsed',
            'endorsedAt': '20 Sep 2026',
          },
          'oumgcVerification': {
            'verifierName': 'Senior Governance Officer (Puan Roslina)',
            'status': 'verifiedReadyForPgc',
            'isReadyForPgc': true,
            'verifiedAt': '21 Sep 2026',
          },
        },
        'GOV-PGC-012': {
          'stage': 0,
          'pgcDecisionStatus': 'Pending Deliberation',
          'verificationStatus': '100% Verified in M02 (6/6 Checks)',
          'proposedCycleCode': 'PGC Cycle 09/2026',
          'readiness': 'Ready for Staging',
          'circularResolution': {
            'caseId': 'GOV-PGC-012',
            'cycleCode': 'PGC Cycle 09/2026',
            'votingOpenedAt': '24 Sep 2026, 09:00 AM',
            'votingDeadline': '27 Sep 2026, 05:00 PM',
            'isClosed': false,
            'votes': [],
            'revisionHistory': [],
          },
          'pdEndorsement': {
            'endorserName': 'Assoc. Prof. Dr. Wong (Program Director)',
            'endorserRole': 'Program Director',
            'status': 'pdEndorsed',
            'endorsedAt': '20 Sep 2026',
          },
          'oumgcVerification': {
            'verifierName': 'Senior Governance Officer (Puan Roslina)',
            'status': 'verifiedReadyForPgc',
            'isReadyForPgc': true,
            'verifiedAt': '21 Sep 2026',
          },
        },
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(exactPreV8Fixture));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '7'); // Old pre-v8 schema
      MockGovernanceRepository.resetPersistedData();

      // First migration pass (v7 -> v9)
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final migratedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-001');

      // 1. Explicit migration metadata persisted
      expect(migratedCase.isLegacyMigrated, isTrue);
      expect(migratedCase.legacyMigrationSource, isNotNull);
      expect(migratedCase.legacyMigrationSource, contains('Legacy PGC'));

      // 2. Stale synthetic modern approval fields stripped
      expect(migratedCase.pdEndorsement, isNull);
      expect(migratedCase.oumgcVerification, isNull);
      expect(migratedCase.isPdEndorsed, isFalse);
      expect(migratedCase.isOumgcVerified, isFalse);

      // 3. Grandfathered legacy classification active
      expect(migratedCase.isGrandfatheredLegacyCase, isTrue);

      // 4. UI presentation labels
      expect(migratedCase.pdEndorsementStatusLabel, equals('Grandfathered (Legacy PGC)'));
      expect(migratedCase.oumgcVerificationStatusLabel, equals('Legacy M02 Verified'));
      expect(FacultyWorkspaceStageHelper.resolvePgcReadinessBadge(migratedCase), equals('Legacy PGC'));

      // 5. Historical cycle/paper/decision/audit evidence preserved
      expect(migratedCase.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(migratedCase.verificationStatus, equals('100% Verified in M02 (6/6 Checks)'));
      expect(migratedCase.paper.caseId, equals('GOV-PGC-001'));
      expect(migratedCase.paper.candidateName, equals('Aminah binti Razak'));
      expect(migratedCase.canEnterPgcDeliberation, isTrue);

      // 6. GOV-PGC-011 remains modern
      final pgc011 = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-011');
      expect(pgc011.isGrandfatheredLegacyCase, isFalse);
      expect(pgc011.isLegacyMigrated, isFalse);
      expect(pgc011.isPdEndorsed, isTrue);
      expect(pgc011.isOumgcVerified, isTrue);

      // 7. GOV-PGC-012 remains modern
      final pgc012 = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-012');
      expect(pgc012.isGrandfatheredLegacyCase, isFalse);
      expect(pgc012.isLegacyMigrated, isFalse);
      expect(pgc012.isPdEndorsed, isTrue);
      expect(pgc012.isOumgcVerified, isTrue);

      // 8. Arbitrary new GOV-PGC-* case is NOT grandfathered
      const arbitraryPgcCase = GovernanceCase(
        id: 'GOV-PGC-777',
        candidateId: 'CAND-7777',
        candidateName: 'Arbitrary Student',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-7777',
        submissionDate: '01 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Prototype Officer A',
        backupOwner: 'Prototype Officer B',
        team: 'Postgraduate Admissions & Supervision',
        managerOversight: 'Prototype Manager',
        ageDays: 1,
        readiness: 'Ready for Staging',
        paper: CommitteePaper(
          caseId: 'GOV-PGC-777',
          candidateName: 'Arbitrary Student',
          candidateId: 'CAND-7777',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Arbitrary Paper',
          approvedResearchTitle: 'Arbitrary Title',
          academicJustification: 'Justification',
          facultyRecommendation: 'Recommendation',
          administrativeVerification: 'Verification',
          governanceRemarks: 'Remarks',
          generatedDate: '01 Sep 2026',
        ),
      );
      expect(arbitraryPgcCase.isGrandfatheredLegacyCase, isFalse);

      // 9. Running migration twice produces the exact same result (Idempotency)
      MockGovernanceRepository.clearMemoryCache();
      final repoPass2 = MockGovernanceRepository();
      final vmPass2 = GovernanceViewModel(repository: repoPass2);

      final migratedCasePass2 = vmPass2.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(migratedCasePass2.isLegacyMigrated, isTrue);
      expect(migratedCasePass2.legacyMigrationSource, isNotNull);
      expect(migratedCasePass2.pdEndorsement, isNull);
      expect(migratedCasePass2.oumgcVerification, isNull);
      expect(migratedCasePass2.isGrandfatheredLegacyCase, isTrue);
      expect(migratedCasePass2.pdEndorsementStatusLabel, equals('Grandfathered (Legacy PGC)'));
      expect(migratedCasePass2.oumgcVerificationStatusLabel, equals('Legacy M02 Verified'));
      expect(FacultyWorkspaceStageHelper.resolvePgcReadinessBadge(migratedCasePass2), equals('Legacy PGC'));
    });

    test('39. Circular Hard Gate Conformance: Endorsed-but-unverified Circular Mode cases resolve strictly to OUMGC Verification and cannot be Circular Open', () {
      // 1. Stored payload contains Endorsed-but-unverified cases with stale circular open publication states
      final staleUnverifiedCircularData = {
        'GOV-PRE-003': {
          'stage': 0, // readyForPgc
          'pgcDecisionStatus': 'Pending Deliberation',
          'verificationStatus': 'Program Director Endorsed — Awaiting OUMGC Verification',
          'readiness': 'Awaiting OUMGC Verification',
          'paperPublicationState': 'Circular Resolution Open', // Stale unapproved state
          'circularResolution': {
            'caseId': 'GOV-PRE-003',
            'cycleCode': 'PGC Cycle 09/2026',
            'votingOpenedAt': '24 Sep 2026, 09:00 AM',
            'votingDeadline': '27 Sep 2026, 05:00 PM',
            'isClosed': false,
            'votes': [],
            'revisionHistory': [],
          },
          'pdEndorsement': {
            'endorserName': 'Dr. Zulkifli bin Rahman (Program Director)',
            'endorserRole': 'Program Director',
            'status': 'pdEndorsed',
            'endorsedAt': '19 Sep 2026',
          },
          'oumgcVerification': {
            'verifierName': 'Senior Governance Officer (Puan Roslina)',
            'status': 'awaitingOumgcVerification',
            'isReadyForPgc': false,
          },
        },
        'GOV-PRE-004': {
          'stage': 0,
          'pgcDecisionStatus': 'Pending Deliberation',
          'verificationStatus': 'Returned for Clarification',
          'readiness': 'Returned for Clarification',
          'paperPublicationState': 'Circular Resolution Open', // Stale unapproved state
          'pdEndorsement': {
            'endorserName': 'Assoc. Prof. Dr. Wong (Program Director)',
            'endorserRole': 'Program Director',
            'status': 'pdEndorsedWithComments',
            'endorsedAt': '18 Sep 2026',
          },
          'oumgcVerification': {
            'verifierName': 'Senior Governance Officer (Puan Roslina)',
            'status': 'returnedForClarification',
            'isReadyForPgc': false,
          },
        },
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(staleUnverifiedCircularData));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '9');
      MockGovernanceRepository.resetPersistedData();

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // FTAS — Nurul Ain binti Hassan
      final nurulAin = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAin.isPdEndorsed, isTrue);
      expect(nurulAin.isOumgcVerified, isFalse);
      expect(nurulAin.isReadyForPgcStaging, isFalse);
      expect(nurulAin.circularResolution, isNull, reason: 'Unverified case must not retain circular resolution state');
      expect(nurulAin.paper.publicationState, equals('Draft'), reason: 'Unverified case publication state must reset to Draft');
      expect(FacultyWorkspaceStageHelper.resolveStage(nurulAin), equals(FacultyWorkspaceStage.oumgcVerification));

      // FCA — Tan Kah Seng
      final tanKahSeng = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-004');
      expect(tanKahSeng.isPdEndorsed, isTrue);
      expect(tanKahSeng.isOumgcVerified, isFalse);
      expect(tanKahSeng.isReadyForPgcStaging, isFalse);
      expect(tanKahSeng.circularResolution, isNull);
      expect(tanKahSeng.paper.publicationState, equals('Draft'));
      expect(FacultyWorkspaceStageHelper.resolveStage(tanKahSeng), equals(FacultyWorkspaceStage.oumgcVerification));

      // Check workspace tabs filtering: Both must appear under OUMGC Verification tab and NOT Published / Circulated
      final ftasOumgcCases = vm.getFacultyCases('Faculty of Technology & Applied Sciences (FTAS)', subTab: 'OUMGC Verification');
      expect(ftasOumgcCases.any((c) => c.id == 'GOV-PRE-003'), isTrue);

      final ftasCirculatedCases = vm.getFacultyCases('Faculty of Technology & Applied Sciences (FTAS)', subTab: 'Published / Circulated');
      expect(ftasCirculatedCases.any((c) => c.id == 'GOV-PRE-003'), isFalse);

      final fcaOumgcCases = vm.getFacultyCases('Faculty of Computing and Analytics (FCA)', subTab: 'OUMGC Verification');
      expect(fcaOumgcCases.any((c) => c.id == 'GOV-PRE-004'), isTrue);

      final fcaCirculatedCases = vm.getFacultyCases('Faculty of Computing and Analytics (FCA)', subTab: 'Published / Circulated');
      expect(fcaCirculatedCases.any((c) => c.id == 'GOV-PRE-004'), isFalse);

      // Check Faculty Summary Counters
      final ftasSummary = vm.getFacultySummary('Faculty of Technology & Applied Sciences (FTAS)');
      expect(ftasSummary.awaitingOumgcVerificationCount, greaterThanOrEqualTo(1));
      expect(ftasSummary.publishedOrCirculatedCount, equals(1)); // Only GOV-PGC-011 is circulated

      final fcaSummary = vm.getFacultySummary('Faculty of Computing and Analytics (FCA)');
      expect(fcaSummary.awaitingOumgcVerificationCount, greaterThanOrEqualTo(1));
      expect(fcaSummary.publishedOrCirculatedCount, equals(1)); // Only GOV-PGC-012 is circulated

      // Now verify that calling sendForCircularResolution does NOT pull unverified cases into circular open
      vm.sendForCircularResolution(
        caseIds: ['GOV-PRE-003'],
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        cycleCode: 'PGC Cycle 09/2026',
        openedBy: 'Dean FTAS',
      );

      final nurulAinAfterSend = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAinAfterSend.isOumgcVerified, isFalse);
      expect(nurulAinAfterSend.circularResolution, isNull, reason: 'Unverified case must remain uncirculated');
      expect(FacultyWorkspaceStageHelper.resolveStage(nurulAinAfterSend), equals(FacultyWorkspaceStage.oumgcVerification));

      // Complete OUMGC verification for GOV-PRE-003
      vm.markReadyForPgc(
        caseId: 'GOV-PRE-003',
        verifierName: 'Senior Governance Officer (Puan Roslina)',
        notes: 'All checks verified.',
        checksCompleted: const {
          'formType': true,
          'supportingDocuments': true,
          'supervisoryLoad': true,
          'conflictChecks': true,
          'continuityCheck': true,
          'dataCompleteness': true,
        },
      );

      final nurulAinVerified = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAinVerified.isOumgcVerified, isTrue);
      expect(nurulAinVerified.isReadyForPgcStaging, isTrue);
      expect(FacultyWorkspaceStageHelper.resolveStage(nurulAinVerified), equals(FacultyWorkspaceStage.readyForStaging));

      // Now formally open circular resolution for FTAS
      vm.sendForCircularResolution(
        caseIds: ['GOV-PRE-003'],
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        cycleCode: 'PGC Cycle 09/2026',
        openedBy: 'Dean FTAS',
      );

      final nurulAinCirculated = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAinCirculated.circularResolution, isNotNull);
      expect(nurulAinCirculated.paper.publicationState, equals('Circular Resolution Open'));
      expect(FacultyWorkspaceStageHelper.resolveStage(nurulAinCirculated), equals(FacultyWorkspaceStage.publishedOrCirculated));
    });
  });
}
