import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/workload/models/workload_data.dart';

void main() {
  group('CORRECTION 08N-I — Phase 2B-1 PGR12 Operational Data & DAG Foundation Tests', () {
    late GovernanceViewModel viewModel;

    setUp(() {
      viewModel = GovernanceViewModel();
    });

    // ------------------------------------------------------------------------
    // Test A: PGR12-1 generates correct 6-task DAG
    // ------------------------------------------------------------------------
    test('A. PGR12-1 generates exact 6-task DAG with correct titles and sequence', () {
      final pgr12Case = viewModel.cases.firstWhere(
        (c) => c.applicationType.contains('PGR12-1') || c.applicationType.contains('PROPOSAL DEFENCE'),
        orElse: () => viewModel.cases.first.copyWith(
          id: 'TEST-PGR12-1',
          applicationType: 'PGR12-1 Proposal Defence',
        ),
      );

      // Trigger handoff creation via confirmMjpauMinutes
      viewModel.confirmMjpauMinutes(
        caseId: pgr12Case.id,
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'MIN-MJPAU-09-2026/01',
        dateReceived: '18 Oct 2026',
        officialDecision: 'Diluluskan',
        confirmedBy: 'Secretariat Officer',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == pgr12Case.id);
      expect(updated.operationalHandoff, isNotNull);
      final tasks = updated.operationalHandoff!.tasks;

      expect(tasks.length, equals(6));
      expect(tasks[0].title, equals('Verify Approved Assessor Nominees & Issue Appointments'));
      expect(tasks[1].title, equals('Assessor Acceptance & COI Clearance'));
      expect(tasks[2].title, equals('Dispatch Proposal & Start 1-Month Reading Period'));
      expect(tasks[3].title, equals('Receive Assessor Evaluation Reports (1-Month Reading Clock)'));
      expect(tasks[4].title, equals('Establish Tentative Date & Appoint Independent Chairperson'));
      expect(tasks[5].title, equals('Candidate/Panel Availability Confirmation & Session Logistics'));
    });

    // ------------------------------------------------------------------------
    // Test B: PGR12-2 generates correct 6-task DAG
    // ------------------------------------------------------------------------
    test('B. PGR12-2 generates exact 6-task DAG with correct titles and sequence', () {
      final pgr12Case = viewModel.cases.firstWhere(
        (c) => c.applicationType.contains('PGR12-2') || c.applicationType.contains('VIVA'),
        orElse: () => viewModel.cases.first.copyWith(
          id: 'TEST-PGR12-2',
          applicationType: 'PGR12-2 Viva Voce',
        ),
      );

      viewModel.confirmMjpauMinutes(
        caseId: pgr12Case.id,
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'MIN-MJPAU-09-2026/02',
        dateReceived: '18 Oct 2026',
        officialDecision: 'Diluluskan',
        confirmedBy: 'Secretariat Officer',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == pgr12Case.id);
      expect(updated.operationalHandoff, isNotNull);
      final tasks = updated.operationalHandoff!.tasks;

      expect(tasks.length, equals(6));
      expect(tasks[0].title, equals('Verify Approved Examiner Nominees & Issue Appointments'));
      expect(tasks[1].title, equals('Examiner Acceptance & COI Clearance'));
      expect(tasks[2].title, equals('Dispatch Thesis & Start 2-Month Reading Period'));
      expect(tasks[3].title, equals('Receive Examiner Evaluation Reports (2-Month Reading Clock)'));
      expect(tasks[4].title, equals('Establish Tentative Date & Appoint Independent Chairperson'));
      expect(tasks[5].title, equals('Candidate/Panel Availability Confirmation & Session Logistics'));
    });

    // ------------------------------------------------------------------------
    // Test C: TASK-01 gates both parallel branches
    // ------------------------------------------------------------------------
    test('C. TASK-01 gates both Branch A (TASK-02) and Branch B (TASK-05)', () {
      final t01 = HandoffTask(
        id: 'TASK-01',
        title: 'Coordinate & Confirm Session Date',
        assignee: 'Staff A',
        targetSla: '5 Working Days',
        isCompleted: false,
        dependsOnTaskIds: const [],
      );
      final t02 = HandoffTask(
        id: 'TASK-02',
        title: 'Manage Panel Appointment & Clearance',
        assignee: 'Staff A',
        targetSla: '5 Working Days',
        isCompleted: false,
        dependsOnTaskIds: const ['TASK-01'],
      );
      final t05 = HandoffTask(
        id: 'TASK-05',
        title: 'Manage Chairperson',
        assignee: 'Staff A',
        targetSla: '5 Working Days',
        isCompleted: false,
        dependsOnTaskIds: const ['TASK-01'],
      );

      final allTasks = [t01, t02, t05];

      // Initially TASK-01 is incomplete -> TASK-02 and TASK-05 are blocked
      expect(t01.isBlockedByDependencies(allTasks), isFalse);
      expect(t01.isActionable(allTasks), isTrue);

      expect(t02.isBlockedByDependencies(allTasks), isTrue);
      expect(t02.isActionable(allTasks), isFalse);

      expect(t05.isBlockedByDependencies(allTasks), isTrue);
      expect(t05.isActionable(allTasks), isFalse);

      // Complete TASK-01
      final completedT01 = t01.copyWith(isCompleted: true);
      final updatedTasks = [completedT01, t02, t05];

      // Now both Branch A (TASK-02) and Branch B (TASK-05) become unblocked
      expect(t02.isBlockedByDependencies(updatedTasks), isFalse);
      expect(t02.isActionable(updatedTasks), isTrue);

      expect(t05.isBlockedByDependencies(updatedTasks), isFalse);
      expect(t05.isActionable(updatedTasks), isTrue);
    });

    // ------------------------------------------------------------------------
    // Test D: TASK-02 -> TASK-03 -> TASK-04 dependency chain
    // ------------------------------------------------------------------------
    test('D. Branch A enforces strict sequential dependency: TASK-02 -> TASK-03 -> TASK-04', () {
      var t01 = const HandoffTask(id: 'T01', title: 'Task 01', assignee: 'A', targetSla: '5d', isCompleted: true);
      var t02 = const HandoffTask(id: 'T02', title: 'Task 02', assignee: 'A', targetSla: '5d', dependsOnTaskIds: ['T01']);
      var t03 = const HandoffTask(id: 'T03', title: 'Task 03', assignee: 'A', targetSla: '3d', dependsOnTaskIds: ['T02']);
      var t04 = const HandoffTask(id: 'T04', title: 'Task 04', assignee: 'A', targetSla: '1m', dependsOnTaskIds: ['T03']);

      var all = [t01, t02, t03, t04];
      expect(t02.isActionable(all), isTrue);
      expect(t03.isActionable(all), isFalse);
      expect(t04.isActionable(all), isFalse);

      // Complete T02
      t02 = t02.copyWith(isCompleted: true);
      all = [t01, t02, t03, t04];
      expect(t03.isActionable(all), isTrue);
      expect(t04.isActionable(all), isFalse);

      // Complete T03
      t03 = t03.copyWith(isCompleted: true);
      all = [t01, t02, t03, t04];
      expect(t04.isActionable(all), isTrue);
    });

    // ------------------------------------------------------------------------
    // Test E: TASK-05 -> TASK-06 independent parallel branch
    // ------------------------------------------------------------------------
    test('E. Branch B runs independently of Branch A and enforces TASK-05 -> TASK-06', () {
      var t01 = const HandoffTask(id: 'T01', title: 'Task 01', assignee: 'A', targetSla: '5d', isCompleted: true);
      var t02 = const HandoffTask(id: 'T02', title: 'Task 02', assignee: 'A', targetSla: '5d', dependsOnTaskIds: ['T01']);
      var t05 = const HandoffTask(id: 'T05', title: 'Task 05', assignee: 'A', targetSla: '5d', dependsOnTaskIds: ['T01']);
      var t06 = const HandoffTask(id: 'T06', title: 'Task 06', assignee: 'A', targetSla: '5d', dependsOnTaskIds: ['T05']);

      var all = [t01, t02, t05, t06];
      // Both branch entry points (T02 and T05) are actionable in parallel
      expect(t02.isActionable(all), isTrue);
      expect(t05.isActionable(all), isTrue);
      expect(t06.isActionable(all), isFalse);

      // Complete T05 while T02 is still incomplete
      t05 = t05.copyWith(isCompleted: true);
      all = [t01, t02, t05, t06];
      expect(t06.isActionable(all), isTrue);
      expect(t02.isCompleted, isFalse);
    });

    // ------------------------------------------------------------------------
    // Test F & G: No reading-period or conduct session TeamTask generated
    // ------------------------------------------------------------------------
    test('F & G. Reading clock and session sitting are not generated as TeamTasks', () {
      final pgr12Case = viewModel.cases.firstWhere(
        (c) => c.applicationType.contains('PGR12') || c.applicationType.contains('PROPOSAL DEFENCE') || c.applicationType.contains('VIVA'),
      );

      viewModel.confirmMjpauMinutes(
        caseId: pgr12Case.id,
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'MIN-MJPAU-09-2026/03',
        dateReceived: '18 Oct 2026',
        officialDecision: 'Diluluskan',
        confirmedBy: 'Secretariat Officer',
      );

      final updated = viewModel.cases.firstWhere((c) => c.id == pgr12Case.id);
      final tasks = updated.operationalHandoff!.tasks;

      // Ensure no passive timer task exists for reading period passage
      final passiveWaitingTasks = tasks.where((t) =>
          t.title.toLowerCase().contains('wait for 1 month') ||
          t.title.toLowerCase().contains('wait for 2 month') ||
          t.title.toLowerCase().contains('passive timer') ||
          t.title.toLowerCase().contains('14-day') ||
          t.title.toLowerCase().contains('30-day'));
      expect(passiveWaitingTasks, isEmpty, reason: 'Reading clock must be system-derived, not a TeamTask');

      // Ensure no task exists for conducting examination session
      final sessionTasks = tasks.where((t) =>
          t.title.toLowerCase().contains('conduct') ||
          t.title.toLowerCase().contains('hold viva') ||
          t.title.toLowerCase().contains('hold examination') ||
          t.title.toLowerCase().contains('chair session'));
      expect(sessionTasks, isEmpty, reason: 'Examination session is a scheduled event, not a TeamTask');
    });

    // ------------------------------------------------------------------------
    // Test H: Parent member tracking supports multi-member structured states
    // ------------------------------------------------------------------------
    test('H. MemberExecutionRecord and PanelExecutionTracking maintain structured per-member state', () {
      final member1 = const MemberExecutionRecord(
        nomineeId: 'NOM-001',
        displayName: 'Assoc. Prof. Dr. Internal',
        role: 'Internal Assessor',
        isExternal: false,
        appointmentStatus: NomineeAppointmentStatus.accepted,
        coiStatus: NomineeCoiStatus.declaredClear,
        actualDispatchDate: '2026-10-01',
        readingDueDate: '2026-11-01',
        reportStatus: ReportReceiptStatus.submittedOnTime,
      );

      final member2 = const MemberExecutionRecord(
        nomineeId: 'NOM-002',
        displayName: 'Prof. Dr. External',
        role: 'External Assessor',
        isExternal: true,
        appointmentStatus: NomineeAppointmentStatus.accepted,
        coiStatus: NomineeCoiStatus.declaredClear,
        actualDispatchDate: '2026-10-03',
        readingDueDate: '2026-11-03',
        reportStatus: ReportReceiptStatus.pending,
      );

      final tracking = PanelExecutionTracking(
        members: [member1, member2],
        chairperson: const ChairpersonExecutionRecord(
          nomineeId: 'CHAIR-001',
          displayName: 'Prof. Dr. Dean Chairperson',
          isConfirmed: true,
        ),
      );

      expect(tracking.areAllAcceptancesComplete, isTrue);
      expect(tracking.areAllCoiClear, isTrue);
      expect(tracking.areAllDispatchesComplete, isTrue);
      expect(tracking.areAllReportsReceived, isFalse, reason: 'member2 report is still pending');
      expect(tracking.isChairpersonReady, isTrue);

      // Now member2 submits report
      final member2Submitted = member2.copyWith(
        reportStatus: ReportReceiptStatus.submittedOnTime,
        reportReceivedAt: '2026-11-02',
      );
      final completeTracking = tracking.copyWith(members: [member1, member2Submitted]);

      expect(completeTracking.areAllReportsReceived, isTrue);
    });

    // ------------------------------------------------------------------------
    // Test I: Accepted + COI Conflict does NOT permit dispatch
    // ------------------------------------------------------------------------
    test('I. isClearedForDispatch requires BOTH Appointment Accepted AND COI Clear', () {
      // 1. Accepted + COI Clear -> Cleared
      const clearedMember = MemberExecutionRecord(
        nomineeId: 'N1',
        displayName: 'Dr. Clear',
        role: 'Assessor',
        appointmentStatus: NomineeAppointmentStatus.accepted,
        coiStatus: NomineeCoiStatus.declaredClear,
      );
      expect(clearedMember.isClearedForDispatch, isTrue);

      // 2. Accepted + COI Conflict -> NOT Cleared
      const conflictedMember = MemberExecutionRecord(
        nomineeId: 'N2',
        displayName: 'Dr. Conflicted',
        role: 'Assessor',
        appointmentStatus: NomineeAppointmentStatus.accepted,
        coiStatus: NomineeCoiStatus.conflictIdentified,
      );
      expect(conflictedMember.isClearedForDispatch, isFalse);

      // 3. Not Yet Accepted + COI Clear -> NOT Cleared
      const pendingApptMember = MemberExecutionRecord(
        nomineeId: 'N3',
        displayName: 'Dr. Pending Appt',
        role: 'Assessor',
        appointmentStatus: NomineeAppointmentStatus.released,
        coiStatus: NomineeCoiStatus.declaredClear,
      );
      expect(pendingApptMember.isClearedForDispatch, isFalse);
    });

    // ------------------------------------------------------------------------
    // Test J: Individual dispatch dates produce individual +1-calendar-month reading due dates
    // ------------------------------------------------------------------------
    test('J. Individual dispatch dates produce individual +1-calendar-month reading due dates via CalendarMonthHelper', () {
      final dispatch1 = DateTime(2026, 10, 1);
      final due1 = CalendarMonthHelper.addOneCalendarMonth(dispatch1);
      expect(due1, equals(DateTime(2026, 11, 1)));

      final dispatch2 = DateTime(2026, 10, 15);
      final due2 = CalendarMonthHelper.addOneCalendarMonth(dispatch2);
      expect(due2, equals(DateTime(2026, 11, 15)));

      final dispatchJan31 = DateTime(2026, 1, 31);
      final dueFeb = CalendarMonthHelper.addOneCalendarMonth(dispatchJan31);
      // Non-leap year 2026: Feb has 28 days
      expect(dueFeb, equals(DateTime(2026, 2, 28)));
    });

    // ------------------------------------------------------------------------
    // Test K: Chairperson role clash detects Supervisor and Examiner conflicts
    // ------------------------------------------------------------------------
    test('K. ChairpersonRoleClashDetector detects clash with Supervisors and Assessors/Examiners', () {
      final supervisors = [
        const AcademicSupervisor(
          name: 'Prof. Dr. Siti Main Supervisor',
          role: 'Main Supervisor',
          institutionName: 'Open University Malaysia (OUM)',
        ),
        const AcademicSupervisor(
          name: 'Dr. Ahmad Co-Supervisor',
          role: 'Co-Supervisor',
          institutionName: 'Open University Malaysia (OUM)',
        ),
      ];

      final examinerNominees = [
        const ExaminerNominee(
          id: 'EXAM-001',
          name: 'Prof. Dr. Internal Assessor',
          role: 'Internal Assessor',
          institution: 'OUM',
        ),
        const ExaminerNominee(
          id: 'EXAM-002',
          name: 'Prof. Dr. External Assessor',
          role: 'External Assessor',
          institution: 'UM',
        ),
      ];

      // 1. Clash with Main Supervisor
      expect(
        ChairpersonRoleClashDetector.hasRoleClash(
          chairpersonPersonIdOrName: 'Prof. Dr. Siti Main Supervisor',
          supervisors: supervisors,
          examinerNominees: examinerNominees,
        ),
        isTrue,
      );

      // 2. Clash with Co-Supervisor
      expect(
        ChairpersonRoleClashDetector.hasRoleClash(
          chairpersonPersonIdOrName: 'dr. ahmad co-supervisor',
          supervisors: supervisors,
          examinerNominees: examinerNominees,
        ),
        isTrue,
      );

      // 3. Clash with Examiner (by name or ID)
      expect(
        ChairpersonRoleClashDetector.hasRoleClash(
          chairpersonPersonIdOrName: 'EXAM-001',
          supervisors: supervisors,
          examinerNominees: examinerNominees,
        ),
        isTrue,
      );
      expect(
        ChairpersonRoleClashDetector.hasRoleClash(
          chairpersonPersonIdOrName: 'Prof. Dr. External Assessor',
          supervisors: supervisors,
          examinerNominees: examinerNominees,
        ),
        isTrue,
      );

      // 4. Clear Chairperson (no clash)
      expect(
        ChairpersonRoleClashDetector.hasRoleClash(
          chairpersonPersonIdOrName: 'Prof. Dr. Independent Dean',
          supervisors: supervisors,
          examinerNominees: examinerNominees,
        ),
        isFalse,
      );
    });

    // ------------------------------------------------------------------------
    // Test L: Historical cases without Phase 2B tracking remain compatible
    // ------------------------------------------------------------------------
    test('L. Serialization and deserialization maintain backward compatibility without panelTracking', () {
      final jsonWithoutPanelTracking = {
        'id': 'HANDOFF-LEGACY-001',
        'caseId': 'GOV-LEGACY-001',
        'candidateName': 'Legacy Student',
        'candidateId': 'C-LEGACY',
        'applicationType': 'PGR01',
        'approvalDate': '28 Sep 2026',
        'pgcCycle': 'PGC Cycle 09/2026',
        'finalGovernanceStatus': 'Diluluskan',
        'primaryOwner': 'Staff A',
        'backupOwner': 'Staff B',
        'operationalTeam': 'Team 1',
        'nextRequiredAction': 'Issue letter',
        'handoffDate': '29 Sep 2026',
        'tasks': <dynamic>[],
      };

      final c = viewModel.cases.first;
      final deserialized = MockGovernanceRepository.deserializeOperationalHandoffForTesting(jsonWithoutPanelTracking, c);

      expect(deserialized.id, equals('HANDOFF-LEGACY-001'));
      expect(deserialized.panelTracking, isNull);
    });

    // ------------------------------------------------------------------------
    // Test M: Existing Correction 08N-C multi-dependency behavior remains valid
    // ------------------------------------------------------------------------
    test('M. Correction 08N-C generic multi-dependency task behavior remains valid', () {
      final t1 = const HandoffTask(id: 'T1', title: 'Task 1', assignee: 'A', targetSla: '1d', isCompleted: true);
      final t2 = const HandoffTask(id: 'T2', title: 'Task 2', assignee: 'A', targetSla: '1d', isCompleted: true);
      final t3 = const HandoffTask(id: 'T3', title: 'Task 3', assignee: 'A', targetSla: '1d', dependsOnTaskIds: ['T1', 'T2']);

      expect(t3.isActionable([t1, t2, t3]), isTrue);

      final incompleteT2 = t2.copyWith(isCompleted: false);
      expect(t3.isActionable([t1, incompleteT2, t3]), isFalse);
    });

    // ------------------------------------------------------------------------
    // Test N: Existing Correction 08N-F scheduling/readiness foundation remains valid
    // ------------------------------------------------------------------------
    test('N. Correction 08N-F doctoral composition and appointment release gates remain valid', () {
      final comp = DoctoralPanelCompositionResolver.resolve(
        awardTier: DoctoralAwardTier.phd,
        isStaffCandidate: false,
      );
      expect(comp.requiredInternalCount, equals(1));
      expect(comp.requiredExternalCount, equals(2));

      const schedWithoutChair = SessionSchedulingState(
        id: 'SCHED-TEST-001',
        caseId: 'CASE-001',
        orbitCaseRef: 'ORB-2026-FED-0001',
        applicationType: 'PGR12-1',
        candidateId: 'CAND-001',
        candidateName: 'Test Candidate',
        awardTier: DoctoralAwardTier.phd,
        scheduledDate: '2026-11-15',
        scheduledTime: '10:00 AM',
        deliveryMode: SessionDeliveryMode.online,
        candidateAvailable: true,
        chairpersonConfirmed: false,
        memberAvailabilities: [
          PanelMemberAvailability(
            nomineeId: 'NOM-INT-1',
            displayName: 'Internal 1',
            role: 'Internal Assessor',
            isExternal: false,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-1',
            displayName: 'External 1',
            role: 'External Assessor 1',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
          PanelMemberAvailability(
            nomineeId: 'NOM-EXT-2',
            displayName: 'External 2',
            role: 'External Assessor 2',
            isExternal: true,
            availabilityStatus: 'Confirmed',
            isConfirmed: true,
          ),
        ],
      );

      // Appointment release readiness does NOT require Chairperson
      final releaseReadiness = AppointmentReleaseReadiness.evaluate(schedWithoutChair, composition: comp);
      expect(releaseReadiness.isReady, isTrue);

      // Final session readiness DOES require Chairperson
      final finalReadinessWithoutChair = FinalSessionReadiness.evaluate(
        schedWithoutChair,
        composition: comp,
        actualDispatchDate: DateTime(2026, 10, 1),
      );
      expect(finalReadinessWithoutChair.isReady, isFalse);

      final schedWithChair = schedWithoutChair.copyWith(chairpersonConfirmed: true);
      final finalReadinessWithChair = FinalSessionReadiness.evaluate(
        schedWithChair,
        composition: comp,
        actualDispatchDate: DateTime(2026, 10, 1),
      );
      expect(finalReadinessWithChair.isReady, isTrue);
    });
  });
}
