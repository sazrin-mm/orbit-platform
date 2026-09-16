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
    MockGovernanceRepository.clearMemoryCache();
    MockGovernanceRepository.resetPersistedData();
  });

  group('Product Owner Live UAT 04A-R1 Verification & Runtime State Integrity', () {
    test('1. Fresh Runtime Initial Counts & Fixtures for FTAS / PGC Cycle 09/2026', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      const faculty = 'Faculty of Technology & Applied Sciences (FTAS)';
      const cycleCode = 'PGC Cycle 09/2026';

      // Verify OUMGC Verification Queue for FTAS
      final verificationCases = vm.cases
          .where((c) =>
              c.faculty == faculty &&
              c.stage == GovernanceStage.readyForPgc &&
              !c.isReadyForPgcStaging)
          .toList();
      expect(verificationCases.length, equals(2), reason: 'FTAS must have exactly 2 cases awaiting OUMGC verification');

      final nurulAin = verificationCases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAin.candidateName, equals('Nurul Ain binti Hassan'));
      expect(nurulAin.candidateId, equals('CAND-8837'));
      expect(nurulAin.applicationType, equals('PGR12-1'));
      expect(nurulAin.stage, equals(GovernanceStage.readyForPgc));
      expect(nurulAin.isPdEndorsed, isTrue);
      expect(nurulAin.oumgcVerification?.isReadyForPgc, isFalse);
      expect(nurulAin.isReadyForPgcStaging, isFalse);

      final mohdHafiz = verificationCases.firstWhere((c) => c.id == 'GOV-PRE-007');
      expect(mohdHafiz.candidateName, equals('Mohd Hafiz bin Yusof'));
      expect(mohdHafiz.candidateId, equals('CAND-8839'));
      expect(mohdHafiz.applicationType, equals('PGR12-1'));
      expect(mohdHafiz.stage, equals(GovernanceStage.readyForPgc));
      expect(mohdHafiz.isPdEndorsed, isTrue);
      expect(mohdHafiz.oumgcVerification?.isReadyForPgc, isFalse);
      expect(mohdHafiz.isReadyForPgcStaging, isFalse);

      // Verify Staged Cases for FTAS
      final stagedCases = vm.cases
          .where((c) =>
              c.faculty == faculty &&
              c.stage == GovernanceStage.readyForPgc &&
              c.isReadyForPgcStaging)
          .toList();
      expect(stagedCases.length, equals(1), reason: 'FTAS must have 1 initial staged case (GOV-STAGE-002)');
      expect(stagedCases.first.id, equals('GOV-STAGE-002'));

      // Verify Uncirculated Staged Cases for FTAS
      final uncirculated = vm.getUncirculatedStagedCases(faculty, cycleCode: cycleCode);
      expect(uncirculated.length, equals(1), reason: 'FTAS has 1 uncirculated staged case');
      expect(uncirculated.first.id, equals('GOV-STAGE-002'));
    });

    test('2. Negative Case (Mohd Hafiz / GOV-PRE-007) is strictly blocked by GovernanceGatekeeper', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final mohdHafiz = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-007');

      // Check completeness validation
      final completeness = GovernanceGatekeeper.validateApplicationCompleteness(mohdHafiz);
      expect(completeness.isComplete, isFalse);
      expect(completeness.blockers, contains('Supervisory record not linked'));
      expect(completeness.blockers, contains('Proposed assessor panel not recorded'));

      // Check transition gate for OUMGC verification
      final gateResult = GovernanceGatekeeper.canVerifyApplication(mohdHafiz);
      expect(gateResult.isAllowed, isFalse);
      expect(gateResult.reason, contains('APPLICATION INCOMPLETE'));

      // Verify that attempting to verify throws
      expect(
        () => vm.markReadyForPgc(
          caseId: 'GOV-PRE-007',
          verifierName: 'Senior Governance Officer (Puan Roslina)',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('3. Positive Case (Nurul Ain / GOV-PRE-003) passes completeness and progresses through full lifecycle', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      const faculty = 'Faculty of Technology & Applied Sciences (FTAS)';
      const pgcCycle = 'PGC Cycle 09/2026';
      const mjpauCycle = 'MJPAU Cycle 09/2026';

      var nurulAin = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');

      // 1. Initial State: Awaiting OUMGC Verification
      expect(nurulAin.stage, equals(GovernanceStage.readyForPgc));
      expect(nurulAin.isReadyForPgcStaging, isFalse);
      final completeness = GovernanceGatekeeper.validateApplicationCompleteness(nurulAin);
      expect(completeness.isComplete, isTrue);
      expect(GovernanceGatekeeper.canVerifyApplication(nurulAin).isAllowed, isTrue);

      // 2. Perform OUMGC Verification
      vm.markReadyForPgc(
        caseId: 'GOV-PRE-003',
        verifierName: 'Senior Governance Officer (Puan Roslina)',
      );
      nurulAin = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAin.oumgcVerification?.isReadyForPgc, isTrue);
      expect(nurulAin.isReadyForPgcStaging, isTrue);

      // 3. Send for Circular Resolution
      expect(vm.getUncirculatedStagedCases(faculty, cycleCode: pgcCycle).any((c) => c.id == 'GOV-PRE-003'), isTrue);
      vm.sendForCircularResolution(
        caseIds: ['GOV-PRE-003'],
        faculty: faculty,
        cycleCode: pgcCycle,
        openedBy: 'Secretariat Officer (Encik Hafiz bin Yusof)',
      );
      nurulAin = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAin.circularResolution, isNotNull);
      final remainingStaged = vm.getUncirculatedStagedCases(faculty, cycleCode: pgcCycle);
      expect(remainingStaged.any((c) => c.id == 'GOV-PRE-003'), isFalse);
      expect(remainingStaged.any((c) => c.id == 'GOV-STAGE-002'), isTrue);
      expect(remainingStaged.length, equals(1));
      final harunStage002 = vm.cases.firstWhere((c) => c.id == 'GOV-STAGE-002');
      expect(harunStage002.circularResolution, isNull);
      expect(harunStage002.isReadyForPgcStaging, isTrue);

      // 4. Circular Resolution Voting & Confirmation
      final memberVotes = [
        CircularVoteRecord(
          memberId: 'MEM-001',
          memberName: 'Prof. Dr. Ahmad Zakaria',
          memberRole: 'Dean / Chairperson',
          voteOption: CircularVoteOption.agree,
          timestamp: '24 Sep 2026, 10:00 AM',
        ),
        CircularVoteRecord(
          memberId: 'MEM-002',
          memberName: 'Assoc. Prof. Dr. Siti Aminah',
          memberRole: 'Deputy Dean (Academic)',
          voteOption: CircularVoteOption.agree,
          timestamp: '24 Sep 2026, 10:15 AM',
        ),
        CircularVoteRecord(
          memberId: 'MEM-003',
          memberName: 'Dr. Zulkifli bin Rahman',
          memberRole: 'Program Director',
          voteOption: CircularVoteOption.agree,
          timestamp: '24 Sep 2026, 10:30 AM',
        ),
      ];

      for (final vote in memberVotes) {
        vm.submitCircularVote(
          caseId: 'GOV-PRE-003',
          memberId: vote.memberId,
          memberName: vote.memberName,
          memberRole: vote.memberRole,
          voteOption: vote.voteOption!,
          comment: 'Approved as recommended.',
        );
      }

      vm.confirmCircularResolution(
        caseId: 'GOV-PRE-003',
        chairNotes: 'Circular resolution confirmed by Dean.',
        chairName: 'Prof. Dr. Ahmad Zakaria (Dean)',
      );

      nurulAin = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAin.stage, equals(GovernanceStage.readyForMjpau));
      expect(nurulAin.pgcDecisionStatus, equals('Diperakukan'));
      expect(nurulAin.isEligibleForMjpauGateway, isTrue);

      // 5. MJPAU Paper Preparation & Submission
      vm.addCasesToFacultyMjpauMeeting(['GOV-PRE-003'], faculty, mjpauCycle);
      vm.submitFacultyMjpauPaperToSecretariat(faculty, mjpauCycle);

      nurulAin = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAin.stage, equals(GovernanceStage.mjpauDecisionPending));

      // 6. Confirm MJPAU Minutes (Direct to Minutes Confirmed)
      // GATE CHECK: Operational handoff MUST be impossible before Minutes Confirmed
      expect(nurulAin.operationalHandoff, isNull);
      expect(
        GovernanceGatekeeper.canTransition(
          nurulAin,
          GovernanceStage.mjpauApprovedAwaitingExecution,
          context: {'mjpauOutcome': 'Diluluskan', 'hasMinutes': false},
        ).isAllowed,
        isFalse,
      );

      // 7. Confirm MJPAU Minutes
      vm.confirmMjpauMinutes(
        caseId: 'GOV-PRE-003',
        cycleCode: mjpauCycle,
        minutesReference: 'MJPAU/09/2026/FTAS-02',
        dateReceived: '28 Sep 2026',
        officialDecision: 'Diluluskan',
        confirmedBy: 'Senior Governance Officer (Puan Roslina)',
      );

      nurulAin = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAin.stage, equals(GovernanceStage.mjpauApprovedAwaitingExecution));
      expect(nurulAin.mjpauMinutesRecord, isNotNull);
      expect(nurulAin.operationalHandoff, isNotNull);
      expect(nurulAin.operationalHandoff!.tasks.isNotEmpty, isTrue);
    });

    test('4. Migration from stale storage resets GOV-PRE and GOV-STAGE cases to canonical starting state', () {
      // Stale storage where GOV-PRE-003, GOV-PRE-007, and GOV-STAGE-002 were all previously mutated
      final staleMap = <String, dynamic>{
        'GOV-PRE-003': {
          'stage': GovernanceStage.mjpauApprovedAwaitingExecution.index,
          'pgcDecisionStatus': 'Diperakukan',
          'mjpauSubmissionStatus': 'Diluluskan',
          'paperVersion': 'V02',
          'paperStatus': 'Diluluskan',
          'paperPublicationState': 'Circulated',
        },
        'GOV-PRE-007': {
          'stage': GovernanceStage.readyForMjpau.index,
          'pgcDecisionStatus': 'Diperakukan',
        },
        'GOV-STAGE-002': {
          'stage': GovernanceStage.mjpauApprovedAwaitingExecution.index,
          'pgcDecisionStatus': 'Diperakukan',
          'mjpauSubmissionStatus': 'Diluluskan',
          'paperPublicationState': 'Circulated',
        },
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(staleMap));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '18');

      final repo = MockGovernanceRepository();
      final cases = repo.getCases();

      final nurulAin = cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(nurulAin.stage, equals(GovernanceStage.readyForPgc));
      expect(nurulAin.oumgcVerification?.isReadyForPgc, isFalse);
      expect(nurulAin.circularResolution, isNull);

      final mohdHafiz = cases.firstWhere((c) => c.id == 'GOV-PRE-007');
      expect(mohdHafiz.stage, equals(GovernanceStage.readyForPgc));
      expect(mohdHafiz.oumgcVerification?.isReadyForPgc, isFalse);
      expect(mohdHafiz.paper.supervisors.isEmpty, isTrue);
      expect(mohdHafiz.paper.examinerNominees.isEmpty, isTrue);

      final harun = cases.firstWhere((c) => c.id == 'GOV-STAGE-002');
      expect(harun.stage, equals(GovernanceStage.readyForPgc));
      expect(harun.isReadyForPgcStaging, isTrue);
      expect(harun.paper.publicationState, equals('Draft'));
      expect(harun.circularResolution, isNull);
    });
  });
}
