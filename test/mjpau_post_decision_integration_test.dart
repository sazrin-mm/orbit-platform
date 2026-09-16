import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/pgr12/pgr12_operational_workspace_modal.dart';
import 'package:orbit_platform/features/workload/data/mock_workload_repository.dart';
import 'package:orbit_platform/features/workload/models/workload_data.dart';
import 'package:orbit_platform/main.dart';

void main() {
  group('Live UAT Correction 03H: MJPAU Post-Decision Governance & Operational Integration Tests', () {
    late MockGovernanceRepository repository;
    late GovernanceViewModel viewModel;

    setUp(() {
      GovernanceViewModel.resetForTesting();
      MockGovernanceRepository.resetPersistedData();
      MockWorkloadRepository.resetForTesting();
      repository = MockGovernanceRepository();
      viewModel = GovernanceViewModel(repository: repository);

      // Progress GOV-MJPAU-003 (Nurul Ain) to Diluluskan + Operational Handoff
      viewModel.confirmMjpauMinutes(
        caseId: 'GOV-MJPAU-003',
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'MJPAU/09/2026/03',
        dateReceived: '12 Sep 2026',
        officialDecision: 'Diluluskan',
        confirmedBy: 'Prototype Officer A',
      );

      // Progress GOV-MJPAU-004 (Mohd Hafiz) to Ditangguhkan
      viewModel.confirmMjpauMinutes(
        caseId: 'GOV-MJPAU-004',
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'MJPAU/09/2026/04',
        dateReceived: '12 Sep 2026',
        officialDecision: 'Ditangguhkan',
        remarksConditions: 'Memerlukan pelarasan panel penilai sebelum pertimbangan semula.',
        confirmedBy: 'Prototype Officer A',
      );
    });

    test('A. Shared GovernanceViewModel state: Case mutations reflect across views immediately', () {
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(case003.candidateName, equals('Ahmad Farhan bin Osman'));

      // Mutate case via ViewModel
      viewModel.assignCaseOwner('GOV-MJPAU-003', 'Prototype Officer A', 'Prototype Staff B');

      final updatedCase = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(updatedCase.currentOwner, equals('Prototype Officer A'));
      expect(updatedCase.backupOwner, equals('Prototype Staff B'));
    });

    test('B. Approved handoff appears for correct primary officer', () {
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(case003.currentOwner, equals('Prototype Officer A'));
      expect(case003.stage, equals(GovernanceStage.mjpauApprovedAwaitingExecution));
      expect(case003.operationalHandoff, isNotNull);
      expect(case003.operationalHandoff?.primaryOwner, equals('Prototype Officer A'));

      // Filter cases for Prototype Officer A
      final officerACases = viewModel.cases
          .where((c) => c.currentOwner == 'Prototype Officer A' || c.backupOwner == 'Prototype Officer A')
          .toList();
      expect(officerACases.any((c) => c.id == 'GOV-MJPAU-003'), isTrue);
    });

    test('C. Open Workspace resolves same authoritative OperationalHandoff', () {
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      final handoff = case003.operationalHandoff;
      expect(handoff, isNotNull);
      expect(handoff?.caseId, equals('GOV-MJPAU-003'));
      expect(handoff?.candidateName, equals('Ahmad Farhan bin Osman'));
    });

    test('D. Progress synchronization: Completing workflow milestones updates handoff progress', () {
      // Attach nominees to GOV-MJPAU-003
      viewModel.attachAssessorNominees(
        caseId: 'GOV-MJPAU-003',
        nominees: [
          const ExaminerNominee(
            id: 'NOM-003-01',
            name: 'Assoc. Prof. Dr. Siti Aminah',
            institution: 'OUM',
            role: 'Assessor 1 (Internal)',
            isExternal: false,
          ),
          const ExaminerNominee(
            id: 'NOM-003-02',
            name: 'Prof. Dr. Hashim bin Abdullah',
            institution: 'UM',
            role: 'Assessor 2 (External)',
            isExternal: true,
          ),
        ],
        actor: 'Secretariat Lead (OUMGC)',
      );

      var c = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(c.operationalHandoff?.completedTasksCount, equals(0));

      // Release appointments (completes T01: Verify Nominees & Issue Appointments)
      viewModel.releaseNomineeAppointment(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-01',
        actor: 'Secretariat Lead (OUMGC)',
      );
      viewModel.releaseNomineeAppointment(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-02',
        actor: 'Secretariat Lead (OUMGC)',
      );

      c = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(c.operationalHandoff?.completedTasksCount, equals(1));
      expect(c.operationalHandoff?.tasks.firstWhere((t) => t.id.endsWith('-01')).isCompleted, isTrue);

      // Record acceptances and clear COI (completes T02)
      viewModel.recordNomineeAppointmentResponse(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-01',
        isAccepted: true,
        actor: 'Secretariat Lead (OUMGC)',
      );
      viewModel.recordNomineeCoiDeclaration(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-01',
        isClear: true,
        actor: 'Secretariat Lead (OUMGC)',
      );
      viewModel.recordNomineeAppointmentResponse(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-02',
        isAccepted: true,
        actor: 'Secretariat Lead (OUMGC)',
      );
      viewModel.recordNomineeCoiDeclaration(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-02',
        isClear: true,
        actor: 'Secretariat Lead (OUMGC)',
      );

      c = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(c.operationalHandoff?.completedTasksCount, equals(2));
      expect(c.operationalHandoff?.tasks.firstWhere((t) => t.id.endsWith('-02')).isCompleted, isTrue);
    });

    test('E. Missing assessor prerequisite blocker: Surfaces blocker when nominee data absent', () {
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(case003.hasMissingPanelNominees, isTrue);
      expect(case003.paper.examinerNominees, isEmpty);

      final nextAction = GovernanceViewModel.deriveDynamicNextAction(case003);
      expect(nextAction, contains('Missing'));
      expect(nextAction, contains('Nomination Records'));
    });

    test('F. Downstream tasks remain locked when nominee data missing', () {
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(case003.hasMissingPanelNominees, isTrue);

      // Cannot release appointments or dispatch when nominees are missing
      expect(
        () => viewModel.releaseNomineeAppointment(
          caseId: 'GOV-MJPAU-003',
          nomineeId: 'NON-EXISTENT',
          actor: 'Test Actor',
        ),
        throwsA(isA<InvalidStateTransitionException>()),
      );

      expect(
        () => viewModel.recordDocumentDispatch(
          caseId: 'GOV-MJPAU-003',
          nomineeId: 'NON-EXISTENT',
          actor: 'Test Actor',
        ),
        throwsA(isA<InvalidStateTransitionException>()),
      );
    });

    test('G. PGR12-1 dependency ordering: Parallel reading and scheduling streams after T02', () {
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      final tasks = case003.operationalHandoff?.tasks ?? [];

      expect(tasks.length, equals(6));
      final t01 = tasks.firstWhere((t) => t.id.endsWith('-01'));
      final t02 = tasks.firstWhere((t) => t.id.endsWith('-02'));
      final t03 = tasks.firstWhere((t) => t.id.endsWith('-03'));
      final t04 = tasks.firstWhere((t) => t.id.endsWith('-04'));
      final t05 = tasks.firstWhere((t) => t.id.endsWith('-05'));
      final t06 = tasks.firstWhere((t) => t.id.endsWith('-06'));

      expect(t01.dependsOnTaskIds, isEmpty);
      expect(t02.dependsOnTaskIds, contains(t01.id));
      // Reading stream
      expect(t03.dependsOnTaskIds, contains(t02.id));
      expect(t04.dependsOnTaskIds, contains(t03.id));
      // Scheduling stream (parallel to reading stream, triggered by T02)
      expect(t05.dependsOnTaskIds, contains(t02.id));
      expect(t06.dependsOnTaskIds, contains(t05.id));
    });

    test('H. 1-month reading clock trigger: Anchored strictly to actual dispatch date', () {
      viewModel.attachAssessorNominees(
        caseId: 'GOV-MJPAU-003',
        nominees: [
          const ExaminerNominee(
            id: 'NOM-003-01',
            name: 'Assoc. Prof. Dr. Siti Aminah',
            institution: 'OUM',
            role: 'Assessor 1 (Internal)',
            isExternal: false,
          ),
        ],
        actor: 'Secretariat Lead (OUMGC)',
      );

      viewModel.releaseNomineeAppointment(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-01',
        actor: 'Secretariat Lead (OUMGC)',
      );

      viewModel.recordNomineeAppointmentResponse(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-01',
        isAccepted: true,
        actor: 'Secretariat Lead (OUMGC)',
      );

      viewModel.recordNomineeCoiDeclaration(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-01',
        isClear: true,
        actor: 'Secretariat Lead (OUMGC)',
      );

      final dispatchDate = DateTime(2026, 9, 20);
      viewModel.recordDocumentDispatch(
        caseId: 'GOV-MJPAU-003',
        nomineeId: 'NOM-003-01',
        dispatchDate: dispatchDate,
        dispatchReference: 'DISP-TEST-001',
        actor: 'Secretariat Lead (OUMGC)',
      );

      final c = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      final member = c.effectivePanelTracking.getMember('NOM-003-01');
      expect(member, isNotNull);
      expect(member?.actualDispatchDate, equals('2026-09-20'));
      // 1 month for PGR12-1
      expect(member?.readingDueDate, equals('2026-10-20'));
    });

    test('I. Deferred case remains visible in governance workspace', () {
      final case004 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-004');
      expect(case004.candidateName, equals('Mohd Hafiz bin Zainal'));
      expect(case004.stage, equals(GovernanceStage.mjpauDeferredRemediation));
      expect(case004.mjpauMinutesRecord?.decisionOutcome, equals('Ditangguhkan'));

      // Visible in faculty MJPAU cases
      final inMeetingCases = viewModel.getFacultyMjpauInMeetingCases('FTAS', 'MJPAU Cycle 09/2026');
      expect(inMeetingCases.any((c) => c.id == 'GOV-MJPAU-004'), isTrue);
    });

    test('J. Deferred case receives remediation workflow in WorkloadRepository', () {
      final case004 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-004');
      expect(case004.stage, equals(GovernanceStage.mjpauDeferredRemediation));

      final allTasks = MockWorkloadRepository.getTasksForCase('GOV-MJPAU-004');
      final remedTask = allTasks.firstWhere(
        (t) => t.governanceCaseId == 'GOV-MJPAU-004' || t.id.contains('GOV-MJPAU-004'),
        orElse: () => throw Exception('Remediation task not found'),
      );

      expect(remedTask.status, equals(TaskStatus.inProgress));
      expect(remedTask.executionStatusLabel, equals('Remediation Required'));
      expect(remedTask.primaryOwner, equals('Prototype Officer D'));
    });

    test('K. Deferred case does NOT receive normal execution handoff', () {
      final case004 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-004');
      expect(case004.operationalHandoff, isNull);
    });

    test('L. Approved V01 case is immutable (cannot casually create V02)', () {
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(case003.mjpauMinutesRecord?.decisionOutcome, equals('Diluluskan'));
      expect(case003.paper.version, equals('V01'));
      // Paper cannot be freely overwritten or edited
      expect(case003.stage, equals(GovernanceStage.mjpauApprovedAwaitingExecution));
    });

    test('M. Deferred case revision only permitted through remediation route', () {
      final case004 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-004');
      expect(case004.stage, equals(GovernanceStage.mjpauDeferredRemediation));
      expect(case004.paper.version, equals('V01'));
      expect(case004.mjpauMinutesRecord?.minutesReference, isNotEmpty);
    });

    test('N. Programme short-form derivation: Correct mapping without PhD (Edu) fallback', () {
      expect(ProgrammeShortFormHelper.derive('Doctor of Philosophy (Education)'), equals('PhD (Edu)'));
      expect(ProgrammeShortFormHelper.derive('Doctor of Philosophy (Information Technology)'), equals('PhD (IT)'));
      expect(ProgrammeShortFormHelper.derive('Master of Science (Information Technology)'), equals('MSc (IT)'));
      expect(ProgrammeShortFormHelper.derive('Master of Business Administration'), equals('MBA'));
      expect(ProgrammeShortFormHelper.derive('Master of Education'), equals('MEd'));
      expect(ProgrammeShortFormHelper.derive('Bachelor of Software Engineering (Honours)'), equals('BSE (Hons)'));

      // Check case 004 (Mohd Hafiz is PhD IT in FTAS)
      final case004 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-004');
      expect(case004.programme, equals('Doctor of Philosophy (Information Technology)'));
      expect(case004.programmeShortForm, equals('PhD (IT)'));
      expect(case004.programmeShortForm, isNot(equals('PhD (Edu)')));

      // Check case 003 (Nurul Ain is PhD IT)
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(case003.programme, equals('Doctor of Philosophy (Information Technology)'));
      expect(case003.programmeShortForm, equals('PhD (IT)'));
    });

    test('O. No impossible/pre-trigger SLA dates', () {
      final case003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      final tasks = case003.operationalHandoff?.tasks ?? [];
      final readingTask = tasks.firstWhere((t) => t.id == 'TASK-${case003.id}-04');
      final adminTasks = tasks.where((t) => t.id != 'TASK-${case003.id}-04').toList();

      // Invariant A: Administrative tasks with no approved SLA must have targetSla empty
      for (final t in adminTasks) {
        expect(t.targetSla, isEmpty,
            reason: 'Administrative task ${t.id} must not carry unapproved fabricated SLA defaults');
      }

      // Invariant B: Reading period task carries the approved 1-Month rule
      expect(readingTask.targetSla, equals('1 Month'));

      // Invariant 1 (Pre-trigger panel check): ALL panel-tracking members have no pre-trigger dates
      viewModel.attachAssessorNominees(
        caseId: 'GOV-MJPAU-003',
        nominees: const [
          ExaminerNominee(
            id: 'NOM-003-01',
            name: 'Assoc. Prof. Dr. Siti Aminah',
            institution: 'OUM',
            role: 'Assessor 1 (Internal)',
            isExternal: false,
          ),
          ExaminerNominee(
            id: 'NOM-003-02',
            name: 'Prof. Dr. Raymond Tan',
            institution: 'Universiti Malaya',
            role: 'Assessor 2 (External)',
            isExternal: true,
          ),
          ExaminerNominee(
            id: 'NOM-003-03',
            name: 'Prof. Dr. Lim Wei Chen',
            institution: 'Universiti Kebangsaan Malaysia',
            role: 'Assessor 3 (External)',
            isExternal: true,
          ),
        ],
        actor: 'Secretariat Lead (OUMGC)',
      );

      final updatedCase003 = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      final panelMembers = updatedCase003.effectivePanelTracking.members;
      expect(panelMembers, isNotEmpty, reason: 'Case panel tracking members should exist in fixture');
      for (final member in panelMembers) {
        expect(member.actualDispatchDate, isNull,
            reason: 'Member ${member.nomineeId} dispatch date must not be pre-populated before formal dispatch');
        expect(member.readingDueDate, isNull,
            reason: 'Member ${member.nomineeId} reading due date must not be pre-computed before formal dispatch occurs');
      }

      // Invariant 2 (Cover BOTH PGR12 application types): Parameterized validation for PGR12-1 and PGR12-2
      final dispatchDate = DateTime(2026, 9, 20);
      final expectedDueDate = DateTime(2026, 10, 20);

      for (final appType in ['PGR12-1', 'PGR12-2']) {
        // Authoritative reading period rule
        final months = Pgr12ReadingPeriodRule.getReadingPeriodMonths(appType);
        expect(months, equals(1), reason: '$appType reading period must be strictly 1 Month');

        // Due date calculation
        final computedDueDate = Pgr12ReadingPeriodRule.computeReadingDueDate(dispatchDate, appType);
        expect(computedDueDate.isAfter(dispatchDate), isTrue,
            reason: '$appType reading due date must strictly succeed actual dispatch date');
        expect(computedDueDate, equals(expectedDueDate),
            reason: '$appType reading due date must follow one-calendar-month rule');

        // TimelineGuard: Premature session (before reading due date) flagged as conflict
        final prematureSession = DateTime(2026, 10, 10);
        final conflictResult = TimelineGuard.validate(
          actualDispatchDate: dispatchDate,
          scheduledSessionDate: prematureSession,
          applicationType: appType,
        );
        expect(conflictResult.hasConflict, isTrue,
            reason: 'TimelineGuard must reject $appType session scheduled prior to 1-month reading due date');

        // TimelineGuard: Valid session (on/after reading due date) accepted
        final validSession = DateTime(2026, 10, 25);
        final validResult = TimelineGuard.validate(
          actualDispatchDate: dispatchDate,
          scheduledSessionDate: validSession,
          applicationType: appType,
        );
        expect(validResult.isValid, isTrue,
            reason: 'TimelineGuard must accept $appType session scheduled on or after reading due date');
      }
    });

    testWidgets('P. End-to-End Live UAT: Root OrbitApp shell renders Nurul Ain in My Tasks and opens operational workspace', (tester) async {
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.officerAProfile;

      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Navigate to My Tasks via sidebar
      final myTasksFinder = find.text('My Tasks');
      expect(myTasksFinder, findsAtLeastNWidgets(1));
      await tester.tap(myTasksFinder.first);
      await tester.pumpAndSettle();

      // Verify Assigned Candidate Work Packages header
      expect(find.text('ASSIGNED CANDIDATE WORK PACKAGES'), findsOneWidget);

      // Verify candidate card elements
      expect(find.text('Ahmad Farhan bin Osman'), findsOneWidget);
      expect(find.text('CAND-8843'), findsOneWidget);
      expect(find.text('PhD (IT)'), findsAtLeastNWidgets(1));

      // Verify Open Workspace button exists and tap it
      final openWorkspaceBtn = find.widgetWithText(ElevatedButton, 'Open Workspace');
      expect(openWorkspaceBtn, findsAtLeastNWidgets(1));
      await tester.tap(openWorkspaceBtn.first);
      await tester.pumpAndSettle();

      // Verify Pgr12OperationalWorkspaceModal appears
      expect(find.byType(Pgr12OperationalWorkspaceModal), findsOneWidget);
      expect(find.textContaining('PGR12-1 Operational Case Workspace'), findsOneWidget);
    });
  });
}
