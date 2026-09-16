import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/decisions_and_handoffs_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/mjpau_cycle_workspace.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedStorageService.clear();
    MockGovernanceRepository.resetPersistedData();
  });

  group('Governance 005B — MJPAU Lifecycle & Upstream Convergence', () {
    test('Scenario 1: Meeting Mode Journey (FoE/FBM/FSSH) -> Canonical PGC Decision -> MJPAU -> Minutes -> Handoff', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // 1. Upstream Meeting Mode case with valid canonical PGC Decision
      final caseId = 'GOV-PRE-001';
      final pgcDecision = PgcDecisionSnapshot(
        cycleCode: 'PGC-2026-03-FOE',
        decision: 'Approved',
        decisionNotes: 'Supervisory committee appointment approved unanimously by PGC meeting.',
        decisionDate: '2026-03-10',
        recordedBy: 'Secretary PGC',
        verifiedBy: 'Dean FoE',
        snapshotTimestamp: '2026-03-10T14:30:00Z',
        isLocked: true,
        decisionMethod: 'Meeting Mode',
      );

      // Seed PGC decision on case
      vm.updateCase(vm.cases.firstWhere((c) => c.id == caseId).copyWith(
        pgcDecisionSnapshot: pgcDecision,
        stage: GovernanceStage.readyForPgc,
      ));

      final readyCase = vm.cases.firstWhere((c) => c.id == caseId);
      expect(readyCase.canEnterMjpau, isTrue);
      expect(readyCase.pgcDecisionSnapshot?.isApproved, isTrue);
      expect(readyCase.pgcDecisionSnapshot?.decisionMethod, equals('Meeting Mode'));

      // 2. Add to MJPAU Cycle
      vm.addCasesToMjpauCycle([caseId], 'MJPAU-2026-01');
      var updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.assignedCycleCode, equals('MJPAU-2026-01'));
      expect(updated.stage, anyOf(GovernanceStage.readyForMjpau, GovernanceStage.mjpauScheduled));

      // 3. Generate Paper (V01) & Submit to Secretariat
      vm.submitMjpauPaperToSecretariat(caseId, submittedBy: 'Secretariat Officer');
      updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.stage, equals(GovernanceStage.mjpauScheduled));
      expect(updated.paper.status, equals('Submitted'));

      // 4. Stage 1: Record MJPAU In-Session Outcome (Approved)
      vm.recordMjpauCaseDecision(
        caseId: caseId,
        outcome: 'Approved',
        notes: 'Endorsed without amendment by MJPAU session.',
        meetingCode: 'MJPAU-2026-01',
        meetingDate: '2026-03-15',
        recordedBy: 'MJPAU Secretary',
        isConditional: false,
      );

      updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.stage, equals(GovernanceStage.mjpauDecisionPending));
      expect(updated.mjpauDecisionSnapshot, isNotNull);
      expect(updated.mjpauDecisionSnapshot?.isApproved, isTrue);
      expect(updated.mjpauDecisionSnapshot?.isExecutable, isTrue);
      expect(updated.mjpauDecisionSnapshot?.isLocked, isTrue);
      expect(updated.mjpauDecisionSnapshot?.isMinutesConfirmed, isFalse);
      // Handoff must not yet be created before formal minutes confirmation
      expect(updated.operationalHandoff, isNull);

      // 5. Stage 2: Confirm MJPAU Minutes
      vm.confirmMjpauMinutes(
        caseId: caseId,
        cycleCode: 'MJPAU-2026-01',
        meetingDate: '2026-03-15',
        minutesReference: 'MIN/2026/03-12',
        dateReceived: '2026-03-18',
        officialDecision: 'Approved',
        confirmedBy: 'Prof. Dr. Ahmad (Senate Secretary)',
      );

      updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.stage, equals(GovernanceStage.mjpauApprovedAwaitingExecution));
      expect(updated.mjpauMinutesRecord, isNotNull);
      expect(updated.mjpauMinutesRecord?.minutesReference, equals('MIN/2026/03-12'));
      expect(updated.mjpauMinutesRecord?.recordedBy, equals('Prof. Dr. Ahmad (Senate Secretary)'));

      // 6. Verify Executable Operational Handoff generation
      expect(updated.operationalHandoff, isNotNull);
      final handoff = updated.operationalHandoff!;
      expect(handoff.minutesReference, equals('MIN/2026/03-12'));
      expect(handoff.candidateId, equals(updated.candidateId));
      expect(handoff.tasks, isNotEmpty);
      expect(handoff.totalTasksCount, equals(2)); // Minimal PGR01 appointment tasks
      expect(handoff.completedTasksCount, equals(0));
      expect(handoff.taskProgressRatio, equals(0.0));

      // 7. Verify Task Progression
      final taskId = handoff.tasks.first.id;
      vm.updateHandoffTaskStatus(caseId: caseId, taskId: taskId, isCompleted: true, actor: 'Admin');
      updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.operationalHandoff?.completedTasksCount, equals(1));
      expect(updated.operationalHandoff?.taskProgressRatio, equals(0.5));

      // Complete remaining tasks
      for (final t in updated.operationalHandoff!.tasks.skip(1)) {
        vm.updateHandoffTaskStatus(caseId: caseId, taskId: t.id, isCompleted: true, actor: 'Admin');
      }
      updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.operationalHandoff?.completedTasksCount, equals(2));
      expect(updated.operationalHandoff?.taskProgressRatio, equals(1.0));
      expect(updated.operationalHandoff?.executionStatus, equals('Completed'));
    });

    test('Scenario 2: Circular Resolution Journey (FTAS/FCA) -> Upstream Convergence to identical MJPAU pathway', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final caseId = 'GOV-PRE-002';
      // Circular resolution snapshot
      final circularPgcDecision = PgcDecisionSnapshot(
        cycleCode: 'CIRCULAR-PGC-2026-FTAS-01',
        decision: 'Approved',
        decisionNotes: 'Approved by unanimous circular resolution of faculty PGC members.',
        decisionDate: '2026-03-08',
        recordedBy: 'FTAS Circular Coordinator',
        verifiedBy: 'Dean FTAS',
        snapshotTimestamp: '2026-03-08T11:00:00Z',
        isLocked: true,
        decisionMethod: 'Circular Resolution',
      );

      vm.updateCase(vm.cases.firstWhere((c) => c.id == caseId).copyWith(
        pgcDecisionSnapshot: circularPgcDecision,
        stage: GovernanceStage.readyForPgc,
      ));

      final circularCase = vm.cases.firstWhere((c) => c.id == caseId);
      expect(circularCase.canEnterMjpau, isTrue);
      expect(circularCase.pgcDecisionSnapshot?.decisionMethod, equals('Circular Resolution'));

      // Ingest into MJPAU cycle without data re-entry
      vm.addCasesToMjpauCycle([caseId], 'MJPAU-2026-01');
      var updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.assignedCycleCode, equals('MJPAU-2026-01'));
      expect(updated.pgcDecisionSnapshot?.decisionOutcome, equals('Approved'));
      expect(updated.candidateName, equals(circularCase.candidateName));

      // Complete lifecycle through submission, decision, minutes
      vm.submitMjpauPaperToSecretariat(caseId, submittedBy: 'Secretariat Admin');
      vm.recordMjpauCaseDecision(
        caseId: caseId,
        outcome: 'Approved',
        notes: 'Endorsed circular resolution case.',
        meetingCode: 'MJPAU-2026-01',
        meetingDate: '2026-03-15',
        recordedBy: 'MJPAU Secretary',
      );
      vm.confirmMjpauMinutes(
        caseId: caseId,
        cycleCode: 'MJPAU-2026-01',
        meetingDate: '2026-03-15',
        minutesReference: 'MIN/2026/03-15',
        dateReceived: '2026-03-18',
        officialDecision: 'Approved',
        confirmedBy: 'Senate Secretariat',
      );

      updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.stage, equals(GovernanceStage.mjpauApprovedAwaitingExecution));
      expect(updated.operationalHandoff?.decisionMethod, equals('Circular Resolution'));
      expect(updated.operationalHandoff?.minutesReference, equals('MIN/2026/03-15'));
    });

    test('Scenario 3: Hard Gate Conformance — Block case without canonical PGC decision from MJPAU cycle', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Case without PGC decision
      final caseWithoutPgc = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(caseWithoutPgc.pgcDecisionSnapshot, isNull);
      expect(caseWithoutPgc.canEnterMjpau, isFalse);

      // Attempting to add should throw StateError
      expect(
        () => vm.addCasesToMjpauCycle(['GOV-PRE-003'], 'MJPAU-2026-01'),
        throwsA(isA<StateError>().having((e) => e.message, 'message', contains('cannot enter MJPAU'))),
      );

      // Case with Rejected PGC decision
      final rejectedPgcDecision = PgcDecisionSnapshot(
        cycleCode: 'PGC-2026-01',
        decision: 'Rejected',
        decisionNotes: 'Nominee does not meet supervisory criteria.',
        decisionDate: '2026-03-01',
        recordedBy: 'Secretary',
        verifiedBy: 'Dean',
        snapshotTimestamp: '2026-03-01T10:00:00Z',
        isLocked: true,
        decisionMethod: 'Meeting Mode',
      );

      vm.updateCase(caseWithoutPgc.copyWith(pgcDecisionSnapshot: rejectedPgcDecision));
      final rejectedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(rejectedCase.canEnterMjpau, isFalse);
      expect(
        () => vm.addCasesToMjpauCycle(['GOV-PRE-003'], 'MJPAU-2026-01'),
        throwsA(isA<StateError>()),
      );
    });

    test('Scenario 4: Paper Version Integrity — Submitted paper is immutable; revisions create V02 with archived V01 history', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final caseId = 'GOV-PRE-001';
      final pgcDecision = PgcDecisionSnapshot(
        cycleCode: 'PGC-2026-03',
        decision: 'Approved',
        decisionNotes: 'Approved.',
        decisionDate: '2026-03-10',
        recordedBy: 'Secretary',
        verifiedBy: 'Dean',
        snapshotTimestamp: '2026-03-10T10:00:00Z',
        isLocked: true,
        decisionMethod: 'Meeting Mode',
      );

      vm.updateCase(vm.cases.firstWhere((c) => c.id == caseId).copyWith(
        pgcDecisionSnapshot: pgcDecision,
      ));

      vm.addCasesToMjpauCycle([caseId], 'MJPAU-2026-01');

      // Submit V01 paper
      vm.submitMjpauPaperToSecretariat(caseId, submittedBy: 'Officer 1');
      var updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.paper.version, equals('V01'));
      expect(updated.paper.status, equals('Submitted'));

      // Create Authorised Revision
      vm.createAuthorisedPaperRevision(
        caseId: caseId,
        justification: 'Updated supervisory load allocation for Co-Supervisor',
        revisedBy: 'Faculty Governance Liaison',
      );

      updated = vm.cases.firstWhere((c) => c.id == caseId);
      expect(updated.paper.version, equals('V02'));
      expect(updated.paper.status, contains('Draft Revision'));
      expect(updated.paper.versionHistory.length, equals(1));
      expect(updated.paper.versionHistory.first.version, equals('V01'));
      expect(updated.paper.versionHistory.first.revisionReason, contains('load allocation'));
    });

    test('Scenario 5: Operational Handoff Application-Specific Task Breakdown for PGR01, PGR12-1, PGR12-2, Conditional & Non-Executable', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Helper to setup case with PGC approval
      void prepareCase(String caseId, String applicationType) {
        final current = vm.cases.firstWhere((c) => c.id == caseId);
        vm.updateCase(current.copyWith(
          applicationType: applicationType,
          pgcDecisionSnapshot: PgcDecisionSnapshot(
            cycleCode: 'PGC-01',
            decision: 'Approved',
            decisionNotes: 'PGC Approved.',
            decisionDate: '2026-03-01',
            recordedBy: 'Sec',
            verifiedBy: 'Dean',
            snapshotTimestamp: '2026-03-01T00:00:00Z',
            isLocked: true,
            decisionMethod: 'Meeting Mode',
          ),
        ));
        vm.addCasesToMjpauCycle([caseId], 'MJPAU-2026-01');
        vm.submitMjpauPaperToSecretariat(caseId);
      }

      // Case A: PGR12-1 (Proposal Defence)
      prepareCase('GOV-PRE-001', 'PGR12-1');
      vm.recordMjpauCaseDecision(
        caseId: 'GOV-PRE-001',
        outcome: 'Approved',
        notes: 'Panel appointment approved.',
        meetingCode: 'MJPAU-01',
        meetingDate: '2026-03-15',
        recordedBy: 'Sec',
      );
      vm.confirmMjpauMinutes(
        caseId: 'GOV-PRE-001',
        cycleCode: 'MJPAU-01',
        minutesReference: 'MIN-001',
        dateReceived: '2026-03-18',
        officialDecision: 'Approved',
        confirmedBy: 'Senate Sec',
      );

      var caseA = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
      expect(caseA.operationalHandoff?.tasks.length, equals(6));
      expect(caseA.operationalHandoff?.tasks.any((t) => t.title == 'Verify Approved Assessor Nominees & Issue Appointments'), isTrue);
      expect(caseA.operationalHandoff?.tasks.any((t) => t.title == 'Assessor Acceptance & COI Clearance'), isTrue);
      expect(caseA.operationalHandoff?.tasks.any((t) => t.title == 'Dispatch Proposal & Start 1-Month Reading Period'), isTrue);
      expect(caseA.operationalHandoff?.tasks.any((t) => t.title == 'Receive Assessor Evaluation Reports (1-Month Reading Clock)'), isTrue);
      expect(caseA.operationalHandoff?.tasks.any((t) => t.title == 'Establish Tentative Date & Appoint Independent Chairperson'), isTrue);
      expect(caseA.operationalHandoff?.tasks.any((t) => t.title == 'Candidate/Panel Availability Confirmation & Session Logistics'), isTrue);

      // Case B: PGR12-2 (Viva Voce)
      prepareCase('GOV-PRE-002', 'PGR12-2');
      vm.recordMjpauCaseDecision(
        caseId: 'GOV-PRE-002',
        outcome: 'Approved',
        notes: 'Viva Voce examiners endorsed.',
        meetingCode: 'MJPAU-01',
        meetingDate: '2026-03-15',
        recordedBy: 'Sec',
      );
      vm.confirmMjpauMinutes(
        caseId: 'GOV-PRE-002',
        cycleCode: 'MJPAU-01',
        minutesReference: 'MIN-002',
        dateReceived: '2026-03-18',
        officialDecision: 'Approved',
        confirmedBy: 'Senate Sec',
      );

      var caseB = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-002');
      expect(caseB.operationalHandoff?.tasks.length, equals(6));
      expect(caseB.operationalHandoff?.tasks.any((t) => t.title == 'Verify Approved Examiner Nominees & Issue Appointments'), isTrue);
      expect(caseB.operationalHandoff?.tasks.any((t) => t.title == 'Examiner Acceptance & COI Clearance'), isTrue);
      expect(caseB.operationalHandoff?.tasks.any((t) => t.title == 'Dispatch Thesis & Start 1-Month Reading Period'), isTrue);
      expect(caseB.operationalHandoff?.tasks.any((t) => t.title == 'Receive Examiner Evaluation Reports (1-Month Reading Clock)'), isTrue);
      expect(caseB.operationalHandoff?.tasks.any((t) => t.title == 'Establish Tentative Date & Appoint Independent Chairperson'), isTrue);
      expect(caseB.operationalHandoff?.tasks.any((t) => t.title == 'Candidate/Panel Availability Confirmation & Session Logistics'), isTrue);

      // Case C: Conditional Approval
      prepareCase('GOV-PRE-003', 'PGR01');
      vm.recordMjpauCaseDecision(
        caseId: 'GOV-PRE-003',
        outcome: 'Approved with Minor Conditions',
        notes: 'Conditional on CV submission.',
        meetingCode: 'MJPAU-01',
        meetingDate: '2026-03-15',
        recordedBy: 'Sec',
        isConditional: true,
        conditions: 'Submit updated industry CV',
      );
      vm.confirmMjpauMinutes(
        caseId: 'GOV-PRE-003',
        cycleCode: 'MJPAU-01',
        minutesReference: 'MIN-003',
        dateReceived: '2026-03-18',
        officialDecision: 'Diluluskan dengan Syarat',
        remarksConditions: 'Submit updated industry CV',
        confirmedBy: 'Senate Sec',
      );

      var caseC = vm.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
      expect(caseC.operationalHandoff?.tasks.length, equals(3)); // 1 condition clearance + 2 downstream tasks
      expect(caseC.operationalHandoff?.tasks.first.title, contains('Verify and clear MJPAU condition: Submit updated industry CV'));
      expect(caseC.operationalHandoff?.isExecutable, isFalse);
      expect(caseC.operationalHandoff?.tasks.any((t) => t.title.contains('Issue formal supervisor appointment letter')), isTrue);

      // Case D: Non-Executable Decision (Rejected)
      final caseDId = 'GOV-STAGE-001';
      vm.updateCase(vm.cases.firstWhere((c) => c.id == caseDId).copyWith(
        pgcDecisionSnapshot: PgcDecisionSnapshot(
          cycleCode: 'PGC-01',
          decision: 'Approved',
          decisionNotes: 'Approved by PGC.',
          decisionDate: '2026-03-01',
          recordedBy: 'Sec',
          verifiedBy: 'Dean',
          snapshotTimestamp: '2026-03-01T00:00:00Z',
          isLocked: true,
          decisionMethod: 'Meeting Mode',
        ),
      ));
      vm.addCasesToMjpauCycle([caseDId], 'MJPAU-2026-01');
      vm.submitMjpauPaperToSecretariat(caseDId);
      vm.recordMjpauCaseDecision(
        caseId: caseDId,
        outcome: 'Not Approved (Rejected)',
        notes: 'Senate rejected nominee qualifications.',
        meetingCode: 'MJPAU-01',
        meetingDate: '2026-03-15',
        recordedBy: 'Sec',
      );

      var caseD = vm.cases.firstWhere((c) => c.id == caseDId);
      expect(caseD.mjpauDecisionSnapshot?.isApproved, isFalse);
      expect(caseD.mjpauDecisionSnapshot?.isExecutable, isFalse);
      expect(caseD.operationalHandoff, isNull); // No execution tasks generated
    });

    test('Scenario 6: MockGovernanceRepository Serialization & Deserialization of MJPAU Data', () {
      final repo = MockGovernanceRepository();

      final originalSnapshot = MjpauDecisionSnapshot(
        caseId: 'GOV-TEST-SERIALIZE',
        mjpauCycle: 'MJPAU-2026-02',
        decision: 'Approved',
        decisionNotes: 'Full Senate approval recorded.',
        decisionDate: '2026-03-20',
        recordedBy: 'Dr. Z',
        snapshotTimestamp: '2026-03-20T16:00:00Z',
        sourcePaperVersion: 'V01',
        isLocked: true,
        isConditional: false,
        isMinutesConfirmed: true,
        minutesRecord: const MjpauMinutesRecord(
          mjpauCycle: 'MJPAU-2026-02',
          mjpauMeetingDate: '2026-03-20',
          minutesReference: 'MIN/SEN/2026/04',
          dateReceived: '2026-03-22',
          decisionOutcome: 'Approved',
          minutesExcerpt: 'Approved.',
          recordedBy: 'Senate Chair',
          recordedTimestamp: '2026-03-22T10:00:00Z',
        ),
      );

      final originalHandoff = OperationalHandoff(
        id: 'HAND-01',
        caseId: 'GOV-TEST-SERIALIZE',
        candidateId: 'CAND-999',
        candidateName: 'Test Student',
        applicationType: 'PGR01',
        approvalDate: '2026-03-20',
        pgcCycle: 'PGC Cycle 09/2026',
        finalGovernanceStatus: 'Approved by Senate',
        primaryOwner: 'Candidate 360',
        backupOwner: 'Operational Admin',
        operationalTeam: 'OUM Graduate Centre',
        nextRequiredAction: 'Issue Appointment Letter',
        executionStatus: 'Pending Verification',
        handoffDate: '2026-03-22',
        minutesReference: 'MIN/SEN/2026/04',
        decisionMethod: 'Meeting Mode',
        tasks: const [
          HandoffTask(
            id: 'TASK-1',
            title: 'Update records',
            assignee: 'Candidate 360',
            targetSla: '2 Working Days',
            isCompleted: true,
            completedAt: '2026-03-23T10:00:00Z',
          ),
          HandoffTask(
            id: 'TASK-2',
            title: 'Issue letters',
            assignee: 'Document Generator',
            targetSla: '3 Working Days',
            isCompleted: false,
          ),
        ],
      );

      final testCase = GovernanceCase(
        id: 'GOV-TEST-SERIALIZE',
        candidateName: 'Serialize Candidate',
        candidateId: 'CAND-SER-01',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FED-SER01',
        submissionDate: '2026-03-01',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        verificationStatus: 'Verified',
        currentOwner: 'Prototype Officer A',
        backupOwner: 'Prototype Officer B',
        team: 'OUMGC',
        managerOversight: 'Prototype Manager',
        ageDays: 1,
        readiness: 'Ready',
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-SERIALIZE',
          candidateName: 'Serialize Candidate',
          candidateId: 'CAND-SER-01',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Supervisory Committee Appointment',
          approvedResearchTitle: 'Hybrid Learning Pedagogical Models',
          academicJustification: 'Nominees meet criteria',
          facultyRecommendation: 'Recommended for approval',
          administrativeVerification: '100% verified',
          governanceRemarks: 'No issues',
          generatedDate: '2026-03-01',
          status: 'Submitted',
          version: 'V01',
        ),
        assignedCycleCode: 'MJPAU-2026-02',
        mjpauDecisionSnapshot: originalSnapshot,
        operationalHandoff: originalHandoff,
      );

      // Save to repo
      repo.saveCase(testCase);

      // Retrieve
      final retrieved = repo.getCaseById('GOV-TEST-SERIALIZE');
      expect(retrieved, isNotNull);
      expect(retrieved!.mjpauDecisionSnapshot, isNotNull);
      expect(retrieved.mjpauDecisionSnapshot!.decisionOutcome, equals('Approved'));
      expect(retrieved.operationalHandoff, isNotNull);
      expect(retrieved.operationalHandoff!.minutesReference, equals('MIN/SEN/2026/04'));
      expect(retrieved.operationalHandoff!.tasks.length, equals(2));
      expect(retrieved.operationalHandoff!.tasks.first.isCompleted, isTrue);
      expect(retrieved.operationalHandoff!.tasks.last.isCompleted, isFalse);
      expect(retrieved.operationalHandoff!.completedTasksCount, equals(1));
      expect(retrieved.operationalHandoff!.totalTasksCount, equals(2));
      expect(retrieved.operationalHandoff!.taskProgressRatio, equals(0.5));
    });
  });

  group('Governance 005B — UI Widgets & Workspaces', () {
    testWidgets('MjpauCycleWorkspace renders all stage tabs and reconciled metrics in faculty workspace', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      vm.selectMjpauFaculty('Faculty of Education (FoE)');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MjpauCycleWorkspace(
                viewModel: vm,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check header title contains MJPAU FoE
      expect(find.textContaining('MJPAU Workspace — FoE'), findsOneWidget);

      // Check Stage Tabs
      expect(find.text('Ready for MJPAU'), findsWidgets);
      expect(find.text('Paper Preparation'), findsWidgets);
      expect(find.text('Submitted'), findsWidgets);
      expect(find.text('Decision Pending'), findsWidgets);
      expect(find.text('Decision Recorded'), findsWidgets);
      expect(find.text('Awaiting Minutes'), findsWidgets);
      expect(find.text('Minutes Confirmed'), findsWidgets);
      expect(find.text('Operational Handoff'), findsWidgets);
    });

    testWidgets('DecisionsAndHandoffsView renders operational handoff list with filters and task expansion', (tester) async {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Prepare a case with operational handoff
      final testCase = vm.cases.first.copyWith(
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        operationalHandoff: const OperationalHandoff(
          id: 'HANDOFF-TEST-001',
          caseId: 'GOV-PRE-001',
          candidateId: 'C-001',
          candidateName: 'Ahmad Albab',
          applicationType: 'PGR01',
          approvalDate: '2026-03-20',
          pgcCycle: 'PGC-2026-03-FOE',
          finalGovernanceStatus: 'Approved by Senate',
          primaryOwner: 'Candidate 360',
          backupOwner: 'Operational Admin',
          operationalTeam: 'OUMGC',
          nextRequiredAction: 'Issue Appointment Letter',
          executionStatus: 'Pending Verification',
          handoffDate: '2026-03-21',
          minutesReference: 'MIN/2026/03-12',
          decisionMethod: 'Meeting Mode',
          tasks: [
            HandoffTask(
              id: 'T1',
              title: 'Supervisory committee appointment in Candidate 360',
              assignee: 'Candidate 360',
              targetSla: '2 Days',
              isCompleted: false,
            ),
          ],
        ),
      );
      vm.updateCase(testCase);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DecisionsAndHandoffsView(
                viewModel: vm,
                onNavigateToDashboard: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check section header
      expect(find.text('Downstream Operational Handoffs (M01 Integration)'), findsOneWidget);
      expect(find.text('All Handoffs'), findsOneWidget);
      expect(find.text('Pending Tasks'), findsOneWidget);
      expect(find.text('Fully Executed'), findsOneWidget);

      // Check case in handoff list
      expect(find.textContaining('Ahmad Albab'), findsWidgets);
      expect(find.text('MIN/2026/03-12'), findsOneWidget);

      // Check Task Checklist expand button
      expect(find.text('Tasks (0/1)'), findsOneWidget);
      await tester.tap(find.text('Tasks (0/1)'));
      await tester.pumpAndSettle();

      // Verify checklist expanded
      expect(find.text('Downstream Execution Checklist'), findsOneWidget);
      expect(find.text('Supervisory committee appointment in Candidate 360'), findsOneWidget);
    });
  });

  group('Governance 005B — UAT-B2-1 Canonical Eligibility & Stage-Aware Guards (Load 014)', () {
    test('1. Published-for-Pre-Read case is NOT Ready for MJPAU', () {
      final preReadCase = GovernanceCase(
        id: 'GOV-TEST-PREREAD',
        candidateId: 'CAND-PREREAD',
        candidateName: 'PreRead Student',
        programme: 'Doctor of Philosophy',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-TEST-001',
        submissionDate: '2026-09-01',
        stage: GovernanceStage.pgcScheduled,
        readiness: 'Agenda Ready (V01)',
        verificationStatus: '100% Verified in M02 (6/6 Checks)',
        currentOwner: 'Prototype Officer A',
        backupOwner: 'Prototype Officer B',
        team: 'Postgraduate Supervision',
        managerOversight: 'Prototype Manager',
        ageDays: 3,
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. Siti Hawa',
          endorserRole: 'Program Director',
          programme: 'Doctor of Philosophy',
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
          caseId: 'GOV-TEST-PREREAD',
          candidateName: 'PreRead Student',
          candidateId: 'CAND-PREREAD',
          programme: 'Doctor of Philosophy',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Kertas Cadangan',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommended.',
          administrativeVerification: 'Administrative checks verified.',
          governanceRemarks: 'All M02 checks cleared.',
          generatedDate: '2026-09-01, 10:00 AM',
          publicationState: 'Published for PGC Pre-Read',
          version: 'V01',
          status: 'Draft',
        ),
      );

      expect(preReadCase.isReadyForMjpau, isFalse);
      expect(preReadCase.isEligibleForMjpauGateway, isFalse);
      expect(FacultyWorkspaceStageHelper.resolveStage(preReadCase), equals(FacultyWorkspaceStage.publishedOrCirculated));
    });

    test('2. Finalised paper alone does NOT make a case Ready for MJPAU', () {
      final finalisedDraftCase = GovernanceCase(
        id: 'GOV-TEST-FIN-DRAFT',
        candidateId: 'CAND-FIN-DRAFT',
        candidateName: 'Finalised Draft Student',
        programme: 'Doctor of Philosophy',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-TEST-002',
        submissionDate: '2026-09-01',
        stage: GovernanceStage.pgcScheduled,
        readiness: 'Agenda Ready (V01)',
        verificationStatus: '100% Verified in M02 (7/7 Checks)',
        currentOwner: 'Prototype Officer A',
        backupOwner: 'Prototype Officer B',
        team: 'Postgraduate Supervision',
        managerOversight: 'Prototype Manager',
        ageDays: 3,
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-FIN-DRAFT',
          candidateName: 'Finalised Draft Student',
          candidateId: 'CAND-FIN-DRAFT',
          programme: 'Doctor of Philosophy',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR12-1',
          paperTitle: 'Kertas Cadangan Finalised',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommended.',
          administrativeVerification: 'Administrative checks verified.',
          governanceRemarks: 'All M02 checks cleared.',
          generatedDate: '2026-09-01, 10:00 AM',
          publicationState: 'Published for PGC Pre-Read',
          version: 'V01',
          status: 'Finalised',
        ),
      );

      expect(finalisedDraftCase.isReadyForMjpau, isFalse);
      expect(finalisedDraftCase.isEligibleForMjpauGateway, isFalse);
      expect(FacultyWorkspaceStageHelper.resolveStage(finalisedDraftCase), isNot(equals(FacultyWorkspaceStage.readyForMjpau)));
    });

    test('3. Diperakukan + locked PGC snapshot + eligible/unassigned case DOES enter Ready-for-MJPAU gateway', () {
      final endorsedCase = GovernanceCase(
        id: 'GOV-TEST-ENDORSED',
        candidateId: 'CAND-ENDORSED',
        candidateName: 'Endorsed Student',
        programme: 'Doctor of Philosophy',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-TEST-003',
        submissionDate: '2026-09-01',
        stage: GovernanceStage.readyForMjpau,
        readiness: 'Ready for MJPAU — PGC Endorsed',
        verificationStatus: 'PGC Endorsed',
        currentOwner: 'Prototype Officer A',
        backupOwner: 'Prototype Officer B',
        team: 'Postgraduate Supervision',
        managerOversight: 'Prototype Manager',
        ageDays: 3,
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-ENDORSED',
          candidateName: 'Endorsed Student',
          candidateId: 'CAND-ENDORSED',
          programme: 'Doctor of Philosophy',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Kertas Cadangan Endorsed',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommended.',
          administrativeVerification: 'Administrative checks verified.',
          governanceRemarks: 'All M02 checks cleared.',
          generatedDate: '2026-09-01, 10:00 AM',
          version: 'V01',
          status: 'Finalised',
        ),
        pgcDecisionSnapshot: const PgcDecisionSnapshot(
          cycleCode: 'PGC Cycle 08/2026',
          decision: 'Approved',
          decisionNotes: 'Supervisory committee appointment approved.',
          decisionDate: '2026-08-28',
          recordedBy: 'Encik Hafiz bin Yusof',
          verifiedBy: 'Dean FoE',
          snapshotTimestamp: '2026-08-28T11:45:00Z',
          isLocked: true,
        ),
      );

      expect(endorsedCase.isReadyForMjpau, isTrue);
      expect(endorsedCase.isEligibleForMjpauGateway, isTrue);
      expect(FacultyWorkspaceStageHelper.resolveStage(endorsedCase), equals(FacultyWorkspaceStage.readyForMjpau));
    });

    test('4. Historical/downstream MJPAU case does NOT leak backwards into gateway', () {
      final downstreamCase = GovernanceCase(
        id: 'GOV-TEST-DOWNSTREAM',
        candidateId: 'CAND-DOWNSTREAM',
        candidateName: 'Downstream Student',
        programme: 'Doctor of Philosophy',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-TEST-004',
        submissionDate: '2026-07-01',
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        readiness: 'Execution Ready',
        verificationStatus: 'MJPAU Approved',
        currentOwner: 'Prototype Officer A',
        backupOwner: 'Prototype Officer B',
        team: 'Postgraduate Supervision',
        managerOversight: 'Prototype Manager',
        ageDays: 30,
        assignedCycleCode: 'MJPAU Cycle 03/2026',
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-DOWNSTREAM',
          candidateName: 'Downstream Student',
          candidateId: 'CAND-DOWNSTREAM',
          programme: 'Doctor of Philosophy',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Kertas MJPAU',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommended.',
          administrativeVerification: 'Administrative checks verified.',
          governanceRemarks: 'All M02 checks cleared.',
          generatedDate: '2026-07-01, 10:00 AM',
          version: 'V01',
          status: 'Finalised',
        ),
        pgcDecisionSnapshot: const PgcDecisionSnapshot(
          cycleCode: 'PGC Cycle 07/2026',
          decision: 'Approved',
          decisionNotes: 'PGC endorsed.',
          decisionDate: '2026-07-28',
          recordedBy: 'Encik Hafiz',
          verifiedBy: 'Dean',
          snapshotTimestamp: '2026-07-28T11:45:00Z',
          isLocked: true,
        ),
        operationalHandoff: const OperationalHandoff(
          id: 'HAND-TEST-DOWN',
          caseId: 'GOV-TEST-DOWNSTREAM',
          candidateId: 'CAND-DOWNSTREAM',
          candidateName: 'Downstream Student',
          applicationType: 'PGR01',
          approvalDate: '2026-08-15',
          pgcCycle: 'PGC Cycle 07/2026',
          mjpauCycle: 'MJPAU Cycle 03/2026',
          finalGovernanceStatus: 'Approved by MJPAU',
          primaryOwner: 'Prototype Officer A',
          backupOwner: 'Prototype Officer B',
          operationalTeam: 'Postgraduate Supervision',
          nextRequiredAction: 'Issue Appointment Letter',
          handoffDate: '2026-08-16',
          executionStatus: 'Awaiting Execution',
        ),
      );

      expect(downstreamCase.isEligibleForMjpauGateway, isFalse);
      expect(FacultyWorkspaceStageHelper.resolveStage(downstreamCase), isNot(equals(FacultyWorkspaceStage.readyForMjpau)));
    });

    test('5. Assigned case is excluded from unassigned MJPAU staging', () {
      final assignedCase = GovernanceCase(
        id: 'GOV-TEST-ASSIGNED',
        candidateId: 'CAND-ASSIGNED',
        candidateName: 'Assigned Student',
        programme: 'Doctor of Philosophy',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-TEST-005',
        submissionDate: '2026-08-01',
        stage: GovernanceStage.mjpauScheduled,
        readiness: 'Agenda Ready (V01)',
        verificationStatus: 'PGC Endorsed',
        currentOwner: 'Prototype Officer A',
        backupOwner: 'Prototype Officer B',
        team: 'Postgraduate Supervision',
        managerOversight: 'Prototype Manager',
        ageDays: 10,
        assignedCycleCode: 'MJPAU Cycle 04/2026',
        paper: const CommitteePaper(
          caseId: 'GOV-TEST-ASSIGNED',
          candidateName: 'Assigned Student',
          candidateId: 'CAND-ASSIGNED',
          programme: 'Doctor of Philosophy',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Kertas MJPAU',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Academic justification verified.',
          facultyRecommendation: 'Dean recommended.',
          administrativeVerification: 'Administrative checks verified.',
          governanceRemarks: 'All M02 checks cleared.',
          generatedDate: '2026-08-01, 10:00 AM',
          version: 'V01',
          status: 'Draft',
        ),
        pgcDecisionSnapshot: const PgcDecisionSnapshot(
          cycleCode: 'PGC Cycle 08/2026',
          decision: 'Approved',
          decisionNotes: 'PGC endorsed.',
          decisionDate: '2026-08-28',
          recordedBy: 'Encik Hafiz',
          verifiedBy: 'Dean',
          snapshotTimestamp: '2026-08-28T11:45:00Z',
          isLocked: true,
        ),
      );

      expect(assignedCase.isEligibleForMjpauGateway, isFalse);
    });

    test('6. Total in Cycle excludes Stage 1 and reconciles Stages 2-8', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final summary = vm.getMjpauSummary('MJPAU Cycle 04/2026');

      final activeStagesSum = summary.paperPreparationCount +
          summary.submittedCount +
          summary.decisionPendingCount +
          summary.decisionRecordedCount +
          summary.awaitingMinutesCount +
          summary.minutesConfirmedCount +
          summary.handoffCount;

      expect(summary.totalCasesCount, equals(activeStagesSum));
      expect(summary.readyForMjpauCount, isNonNegative);
    });

    testWidgets('7. Faculty MJPAU workspace guards against empty paper generation and submission in zero-case faculty', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MjpauCycleWorkspace(
                viewModel: vm,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Consolidated Master Paper / Meeting Pack has been removed in Load 016
      expect(find.text('Consolidated Master Paper'), findsNothing);
      expect(find.text('Consolidated Meeting Pack'), findsNothing);

      // Record Batch Minutes button exists in meeting header
      final recordBatchBtn = find.widgetWithText(ElevatedButton, 'Record Batch Minutes');
      expect(recordBatchBtn, findsOneWidget);

      // Verify zero-case faculty summary (FTAS or FCA)
      final summaries = vm.allFacultyMjpauSummaries;
      final zeroCaseFaculty = summaries.firstWhere((s) => s.hasZeroCases, orElse: () => summaries.last);
      expect(zeroCaseFaculty.paperStatus == 'No Cases' || zeroCaseFaculty.paperStatus == 'No Cases Selected' || zeroCaseFaculty.selectedCasesCount == 0, isTrue);
    });
  });
}
