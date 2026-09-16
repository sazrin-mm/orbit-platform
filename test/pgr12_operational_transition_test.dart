import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';

void main() {
  group('CORRECTION 08N-K — Phase 2B-2 Operational Transitions & Synchronization Tests', () {
    late GovernanceViewModel viewModel;
    late String pgr12CaseId;

    setUp(() {
      viewModel = GovernanceViewModel();

      // Find or setup a PGR12 case with 3 nominees and 2 supervisors
      final initialCase = viewModel.cases.firstWhere(
        (c) => c.applicationType.contains('PGR12') || c.applicationType.contains('PROPOSAL DEFENCE'),
        orElse: () => viewModel.cases.first,
      );
      pgr12CaseId = initialCase.id;

      final enrichedPaper = initialCase.paper.copyWith(
        examinerNominees: const [
          ExaminerNominee(
            id: 'NOM-INT-1',
            name: 'Assoc. Prof. Dr. Internal Assessor',
            role: 'Internal Assessor',
            institution: 'Open University Malaysia',
            isExternal: false,
          ),
          ExaminerNominee(
            id: 'NOM-EXT-1',
            name: 'Prof. Dr. External Assessor 1',
            role: 'External Assessor',
            institution: 'Universiti Malaya',
            isExternal: true,
          ),
          ExaminerNominee(
            id: 'NOM-EXT-2',
            name: 'Prof. Dr. External Assessor 2',
            role: 'External Assessor',
            institution: 'Universiti Kebangsaan Malaysia',
            isExternal: true,
          ),
        ],
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Main Supervisor',
            role: 'Main Supervisor',
            institutionName: 'Open University Malaysia (OUM)',
            email: 'main.supervisor@oum.edu.my',
          ),
          AcademicSupervisor(
            name: 'Dr. Co Supervisor',
            role: 'Co-Supervisor',
            institutionName: 'Open University Malaysia (OUM)',
            email: 'co.supervisor@oum.edu.my',
          ),
        ],
      );

      // Inject enriched case
      final testCases = viewModel.cases.map((c) {
        if (c.id == pgr12CaseId) {
          return c.copyWith(
            paper: enrichedPaper,
          );
        }
        return c;
      }).toList();
      MockGovernanceRepository.persistCases(testCases);
      viewModel = GovernanceViewModel();

      // Trigger handoff creation
      viewModel.confirmMjpauMinutes(
        caseId: pgr12CaseId,
        cycleCode: 'MJPAU Cycle 09/2026',
        minutesReference: 'MIN-MJPAU-09-2026/01',
        dateReceived: '18 Oct 2026',
        officialDecision: 'Diluluskan',
        confirmedBy: 'Secretariat Officer',
      );
    });

    // Helper to establish session date on the case
    void establishSessionDate({
      required String caseId,
      String date = '2026-11-15',
      String time = '10:00 AM',
      List<String> confirmedNomineeIds = const ['NOM-INT-1', 'NOM-EXT-1', 'NOM-EXT-2'],
    }) {
      final c = viewModel.cases.firstWhere((x) => x.id == caseId);
      final members = <PanelMemberAvailability>[];
      for (final nom in c.paper.examinerNominees) {
        if (!nom.isNotApplicable) {
          final id = nom.id ?? nom.name;
          final isConf = confirmedNomineeIds.contains(id) || confirmedNomineeIds.contains(nom.name);
          members.add(
            PanelMemberAvailability(
              nomineeId: id,
              displayName: nom.name,
              role: nom.role,
              isExternal: nom.isExternal,
              availabilityStatus: isConf ? 'Confirmed' : 'Pending',
              isConfirmed: isConf,
            ),
          );
        }
      }

      final sched = SessionSchedulingState(
        id: 'SCHED-$caseId',
        caseId: caseId,
        orbitCaseRef: c.orbitCaseRef,
        applicationType: c.applicationType,
        candidateId: c.candidateId,
        candidateName: c.candidateName,
        awardTier: DoctoralAwardTier.phd,
        scheduledDate: date,
        scheduledTime: time,
        deliveryMode: SessionDeliveryMode.online,
        candidateAvailable: true,
        chairpersonConfirmed: false,
        memberAvailabilities: members,
      );

      viewModel.updateSessionSchedulingState(caseId, sched);
    }

    // ------------------------------------------------------------------------
    // Test 1: Appointment release succeeds immediately after MJPAU approval in parallel DAG
    // ------------------------------------------------------------------------
    test('1. Appointment release succeeds immediately after MJPAU approval in parallel DAG', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final firstNomId = c.paper.examinerNominees.first.id ?? c.paper.examinerNominees.first.name;

      viewModel.releaseNomineeAppointment(
        caseId: pgr12CaseId,
        nomineeId: firstNomId,
        actor: 'Governance Officer',
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final tracking = updated.operationalHandoff!.panelTracking!;
      final member = tracking.getMember(firstNomId)!;
      expect(member.appointmentStatus, equals(NomineeAppointmentStatus.released));
    });

    // ------------------------------------------------------------------------
    // Test 2: Appointment release throws InvalidStateTransitionException for invalid nominee
    // ------------------------------------------------------------------------
    test('2. Appointment release throws InvalidStateTransitionException for invalid nominee', () {
      expect(
        () => viewModel.releaseNomineeAppointment(
          caseId: pgr12CaseId,
          nomineeId: 'NON_EXISTENT_NOMINEE',
          actor: 'Governance Officer',
        ),
        throwsA(isA<InvalidStateTransitionException>()),
      );
    });

    // ------------------------------------------------------------------------
    // Test 3: Appointment release succeeds when date + nominee availability are valid
    // ------------------------------------------------------------------------
    test('3. Appointment release succeeds when date + nominee availability are valid', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final firstNomId = c.paper.examinerNominees.first.id ?? c.paper.examinerNominees.first.name;

      // Establish session date and confirm availability for firstNomId
      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [firstNomId]);

      viewModel.releaseNomineeAppointment(
        caseId: pgr12CaseId,
        nomineeId: firstNomId,
        actor: 'Governance Officer',
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final tracking = updated.operationalHandoff!.panelTracking!;
      final member = tracking.getMember(firstNomId)!;
      expect(member.appointmentStatus, equals(NomineeAppointmentStatus.released));
      expect(member.appointmentReleasedAt, isNotNull);
    });

    // ------------------------------------------------------------------------
    // Test 4: Appointment acceptance and COI remain independent
    // ------------------------------------------------------------------------
    test('4. Appointment acceptance and COI remain independent facts', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final firstNomId = c.paper.examinerNominees.first.id ?? c.paper.examinerNominees.first.name;
      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [firstNomId]);

      viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: firstNomId, actor: 'Staff A');

      // Accept appointment without COI
      viewModel.recordNomineeAppointmentResponse(
        caseId: pgr12CaseId,
        nomineeId: firstNomId,
        isAccepted: true,
        actor: 'Assessor A',
      );

      var updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      var member = updated.operationalHandoff!.panelTracking!.getMember(firstNomId)!;
      expect(member.isAppointmentAccepted, isTrue);
      expect(member.isCoiClear, isFalse);
      expect(member.isClearedForDispatch, isFalse);

      // Now declare COI Clear
      viewModel.recordNomineeCoiDeclaration(
        caseId: pgr12CaseId,
        nomineeId: firstNomId,
        isClear: true,
        actor: 'Assessor A',
      );

      updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      member = updated.operationalHandoff!.panelTracking!.getMember(firstNomId)!;
      expect(member.isAppointmentAccepted, isTrue);
      expect(member.isCoiClear, isTrue);
      expect(member.isClearedForDispatch, isTrue);
    });

    // ------------------------------------------------------------------------
    // Test 5: Accepted + COI Clear enables INDIVIDUAL dispatch
    // ------------------------------------------------------------------------
    test('5. Accepted + COI Clear enables INDIVIDUAL dispatch', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final firstNomId = c.paper.examinerNominees.first.id ?? c.paper.examinerNominees.first.name;
      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [firstNomId]);

      viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: firstNomId, actor: 'Staff A');
      viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: firstNomId, isAccepted: true, actor: 'Assessor A');
      viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: firstNomId, isClear: true, actor: 'Assessor A');

      final dispatchDate = DateTime(2026, 10, 1);
      viewModel.recordDocumentDispatch(
        caseId: pgr12CaseId,
        nomineeId: firstNomId,
        dispatchDate: dispatchDate,
        dispatchReference: 'DISP-001',
        actor: 'Document Officer',
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final member = updated.operationalHandoff!.panelTracking!.getMember(firstNomId)!;
      expect(member.isDispatched, isTrue);
      expect(member.actualDispatchDate, equals('2026-10-01'));
      expect(member.readingDueDate, equals('2026-11-01'));
    });

    // ------------------------------------------------------------------------
    // Test 6: One cleared member may be dispatched while other panel members remain uncleared
    // ------------------------------------------------------------------------
    test('6. One cleared member may be dispatched while other panel members remain uncleared', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nominees = c.paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
      expect(nominees.length, greaterThanOrEqualTo(2));

      final nom1Id = nominees[0].id ?? nominees[0].name;
      final nom2Id = nominees[1].id ?? nominees[1].name;

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [nom1Id]);

      // Clear nom1 only
      viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: nom1Id, actor: 'Staff A');
      viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: nom1Id, isAccepted: true, actor: 'Staff A');
      viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: nom1Id, isClear: true, actor: 'Staff A');

      // Dispatch nom1 succeeds
      viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: nom1Id, actor: 'Staff A');

      // Dispatch nom2 fails because nom2 is not cleared
      expect(
        () => viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: nom2Id, actor: 'Staff A'),
        throwsA(isA<InvalidStateTransitionException>()),
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final tracking = updated.operationalHandoff!.panelTracking!;
      expect(tracking.getMember(nom1Id)!.isDispatched, isTrue);
      expect(tracking.getMember(nom2Id)!.isDispatched, isFalse);
    });

    // ------------------------------------------------------------------------
    // Test 7: TASK-03 remains incomplete until all required members are dispatched
    // ------------------------------------------------------------------------
    test('7. TASK-03 remains incomplete until all required members are dispatched', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nominees = c.paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
      expect(nominees.length, greaterThanOrEqualTo(2));
      final nom1Id = nominees[0].id ?? nominees[0].name;

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [nom1Id]);

      viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: nom1Id, actor: 'Staff A');
      viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: nom1Id, isAccepted: true, actor: 'Staff A');
      viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: nom1Id, isClear: true, actor: 'Staff A');
      viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: nom1Id, actor: 'Staff A');

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final task03 = updated.operationalHandoff!.tasks.firstWhere((t) => t.id.endsWith('-03'));
      expect(task03.isCompleted, isFalse, reason: 'TASK-03 must remain incomplete until all members are dispatched');
    });

    // ------------------------------------------------------------------------
    // Test 8: Individual dispatch starts individual +1 calendar month reading clock
    // ------------------------------------------------------------------------
    test('8. Individual dispatch starts individual +1 calendar month reading clock via CalendarMonthHelper', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nomId = c.paper.examinerNominees.first.id ?? c.paper.examinerNominees.first.name;

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [nomId]);
      viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: nomId, actor: 'Staff A');
      viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: nomId, isAccepted: true, actor: 'Staff A');
      viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: nomId, isClear: true, actor: 'Staff A');

      final dispatchDate = DateTime(2026, 8, 31); // Aug 31 -> Sep 30
      viewModel.recordDocumentDispatch(
        caseId: pgr12CaseId,
        nomineeId: nomId,
        dispatchDate: dispatchDate,
        actor: 'Staff A',
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final member = updated.operationalHandoff!.panelTracking!.getMember(nomId)!;
      expect(member.readingDueDate, equals('2026-09-30'));
    });

    // ------------------------------------------------------------------------
    // Test 9: Repeated dispatch does not reset reading clock
    // ------------------------------------------------------------------------
    test('9. Repeated dispatch does not reset reading clock (Idempotency)', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nomId = c.paper.examinerNominees.first.id ?? c.paper.examinerNominees.first.name;

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [nomId]);
      viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: nomId, actor: 'Staff A');
      viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: nomId, isAccepted: true, actor: 'Staff A');
      viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: nomId, isClear: true, actor: 'Staff A');

      final initialDispatch = DateTime(2026, 10, 1);
      viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: nomId, dispatchDate: initialDispatch, actor: 'Staff A');

      final eventsCountBefore = viewModel.timelineEvents.length;

      // Repeat dispatch without date change
      viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: nomId, dispatchDate: initialDispatch, actor: 'Staff A');

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final member = updated.operationalHandoff!.panelTracking!.getMember(nomId)!;
      expect(member.actualDispatchDate, equals('2026-10-01'));
      expect(member.readingDueDate, equals('2026-11-01'));
      expect(viewModel.timelineEvents.length, equals(eventsCountBefore), reason: 'Duplicate audit event prohibited');
    });

    // ------------------------------------------------------------------------
    // Test 10: Report receipt before dispatch is prohibited
    // ------------------------------------------------------------------------
    test('10. Report receipt before dispatch is prohibited', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nomId = c.paper.examinerNominees.first.id ?? c.paper.examinerNominees.first.name;

      expect(
        () => viewModel.recordReportReceipt(
          caseId: pgr12CaseId,
          nomineeId: nomId,
          documentReference: 'REP-001',
          actor: 'Examiner A',
        ),
        throwsA(isA<InvalidStateTransitionException>()),
      );
    });

    // ------------------------------------------------------------------------
    // Test 11: Individual report may be recorded while other reports remain pending
    // ------------------------------------------------------------------------
    test('11. Individual report may be recorded while other reports remain pending', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nominees = c.paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
      final nom1Id = nominees[0].id ?? nominees[0].name;
      final nom2Id = nominees[1].id ?? nominees[1].name;

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [nom1Id, nom2Id]);

      // Clear & dispatch both
      for (final id in [nom1Id, nom2Id]) {
        viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: id, actor: 'Staff A');
        viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: id, isAccepted: true, actor: 'Staff A');
        viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: id, isClear: true, actor: 'Staff A');
        viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: id, dispatchDate: DateTime(2026, 10, 1), actor: 'Staff A');
      }

      // Record report for nom1 only
      viewModel.recordReportReceipt(
        caseId: pgr12CaseId,
        nomineeId: nom1Id,
        documentReference: 'DOC-REP-NOM1',
        receivedDate: DateTime(2026, 10, 25),
        actor: 'Staff A',
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final tracking = updated.operationalHandoff!.panelTracking!;
      expect(tracking.getMember(nom1Id)!.isReportReceived, isTrue);
      expect(tracking.getMember(nom2Id)!.isReportReceived, isFalse);
    });

    // ------------------------------------------------------------------------
    // Test 12: TASK-04 remains incomplete until all required reports are received
    // ------------------------------------------------------------------------
    test('12. TASK-04 remains incomplete until all required reports are received', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nominees = c.paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
      final nom1Id = nominees[0].id ?? nominees[0].name;
      final nom2Id = nominees[1].id ?? nominees[1].name;

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [nom1Id, nom2Id]);

      for (final id in [nom1Id, nom2Id]) {
        viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: id, actor: 'Staff A');
        viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: id, isAccepted: true, actor: 'Staff A');
        viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: id, isClear: true, actor: 'Staff A');
        viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: id, dispatchDate: DateTime(2026, 10, 1), actor: 'Staff A');
      }

      viewModel.recordReportReceipt(
        caseId: pgr12CaseId,
        nomineeId: nom1Id,
        documentReference: 'DOC-REP-NOM1',
        receivedDate: DateTime(2026, 10, 25),
        actor: 'Staff A',
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final task04 = updated.operationalHandoff!.tasks.firstWhere((t) => t.id.endsWith('-04'));
      expect(task04.isCompleted, isFalse);
    });

    // ------------------------------------------------------------------------
    // Test 13: On-time / late / overdue report state derives correctly
    // ------------------------------------------------------------------------
    test('13. On-time / late report status derives correctly from receipt date vs reading due date', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nominees = c.paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
      final nom1Id = nominees[0].id ?? nominees[0].name;
      final nom2Id = nominees[1].id ?? nominees[1].name;

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [nom1Id, nom2Id]);

      for (final id in [nom1Id, nom2Id]) {
        viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: id, actor: 'Staff A');
        viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: id, isAccepted: true, actor: 'Staff A');
        viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: id, isClear: true, actor: 'Staff A');
        viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: id, dispatchDate: DateTime(2026, 10, 1), actor: 'Staff A');
      }

      // Nom1 submits on 2026-10-30 (due 2026-11-01) -> On Time
      viewModel.recordReportReceipt(
        caseId: pgr12CaseId,
        nomineeId: nom1Id,
        documentReference: 'REP-ONTIME',
        receivedDate: DateTime(2026, 10, 30),
        actor: 'Staff A',
      );

      // Nom2 submits on 2026-11-05 (due 2026-11-01) -> Late
      viewModel.recordReportReceipt(
        caseId: pgr12CaseId,
        nomineeId: nom2Id,
        documentReference: 'REP-LATE',
        receivedDate: DateTime(2026, 11, 5),
        actor: 'Staff A',
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final tracking = updated.operationalHandoff!.panelTracking!;
      expect(tracking.getMember(nom1Id)!.reportStatus, equals(ReportReceiptStatus.submittedOnTime));
      expect(tracking.getMember(nom2Id)!.reportStatus, equals(ReportReceiptStatus.submittedLate));
    });

    // ------------------------------------------------------------------------
    // Tests 14, 15, 16, 17, 18, 19: Rescheduling preservation & reconfirmation
    // ------------------------------------------------------------------------
    test('14-19. Rescheduling strictly PRESERVES appointment, COI, dispatch, and reports, while REQUIRING reconfirmation of availabilities', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nomId = c.paper.examinerNominees.first.id ?? c.paper.examinerNominees.first.name;

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [nomId]);

      viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: nomId, actor: 'Staff A');
      viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: nomId, isAccepted: true, actor: 'Staff A');
      viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: nomId, isClear: true, actor: 'Staff A');
      viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: nomId, dispatchDate: DateTime(2026, 10, 1), actor: 'Staff A');
      viewModel.recordReportReceipt(caseId: pgr12CaseId, nomineeId: nomId, documentReference: 'REP-001', receivedDate: DateTime(2026, 10, 20), actor: 'Staff A');
      viewModel.confirmChairperson(
        caseId: pgr12CaseId,
        chairpersonPersonId: 'CHAIR-EXT-99',
        chairpersonName: 'Prof. Dr. Independent Chair',
        isAvailableForSession: true,
        actor: 'Staff A',
      );

      // Now RESCHEDULE session date
      viewModel.rescheduleSessionDate(
        caseId: pgr12CaseId,
        newDate: '2026-12-01',
        newTime: '02:30 PM',
        actor: 'Secretariat',
        reason: 'Candidate medical leave',
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final tracking = updated.operationalHandoff!.panelTracking!;
      final member = tracking.getMember(nomId)!;
      final sched = updated.sessionScheduling!;

      // 14. Appointment acceptance survives
      expect(member.appointmentStatus, equals(NomineeAppointmentStatus.accepted));

      // 15. COI survives
      expect(member.coiStatus, equals(NomineeCoiStatus.declaredClear));

      // 16. Dispatch and reading clock survive
      expect(member.actualDispatchDate, equals('2026-10-01'));
      expect(member.readingDueDate, equals('2026-11-01'));

      // 17. Reports survive
      expect(member.reportStatus, equals(ReportReceiptStatus.submittedOnTime));
      expect(member.reportDocumentRef, equals('REP-001'));

      // 18. Member availability reset to Pending
      final memberAvail = sched.memberAvailabilities.firstWhere((m) => m.nomineeId == nomId);
      expect(memberAvail.isConfirmed, isFalse);
      expect(memberAvail.availabilityStatus, equals('Pending'));

      // 19. Chairperson availability requires reconfirmation
      expect(sched.chairpersonConfirmed, isFalse);
      expect(tracking.chairperson!.isConfirmed, isFalse);
    });

    // ------------------------------------------------------------------------
    // Test 20 & 21: Chairperson role clash detection
    // ------------------------------------------------------------------------
    test('20 & 21. Chairperson role clash with Supervisors and Assessors/Examiners is strictly PROHIBITED', () {
      establishSessionDate(caseId: pgr12CaseId);

      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final supervisorName = c.paper.supervisors.first.name;
      final examinerName = c.paper.examinerNominees.first.name;

      // 20. Clash with Supervisor
      expect(
        () => viewModel.confirmChairperson(
          caseId: pgr12CaseId,
          chairpersonPersonId: 'CHAIR-CLASH-SUP',
          chairpersonName: supervisorName,
          isAvailableForSession: true,
          actor: 'Staff A',
        ),
        throwsA(isA<InvalidStateTransitionException>()),
      );

      // 21. Clash with Examiner
      expect(
        () => viewModel.confirmChairperson(
          caseId: pgr12CaseId,
          chairpersonPersonId: 'CHAIR-CLASH-EXAM',
          chairpersonName: examinerName,
          isAvailableForSession: true,
          actor: 'Staff A',
        ),
        throwsA(isA<InvalidStateTransitionException>()),
      );
    });

    // ------------------------------------------------------------------------
    // Test 22: Chairperson without current-date availability cannot be confirmed
    // ------------------------------------------------------------------------
    test('22. Chairperson without current-date availability cannot be confirmed', () {
      establishSessionDate(caseId: pgr12CaseId);

      expect(
        () => viewModel.confirmChairperson(
          caseId: pgr12CaseId,
          chairpersonPersonId: 'CHAIR-VALID-01',
          chairpersonName: 'Prof. Dr. Independent Person',
          isAvailableForSession: false,
          actor: 'Staff A',
        ),
        throwsA(isA<InvalidStateTransitionException>()),
      );
    });

    // ------------------------------------------------------------------------
    // Tests 23, 24, 25, 26, 27: Parent TASK completion derivation
    // ------------------------------------------------------------------------
    test('23-27. Derived completion for TASK-01, TASK-02, TASK-03, TASK-04, TASK-05, and TASK-06', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nominees = c.paper.examinerNominees.where((n) => !n.isNotApplicable).toList();
      final nomIds = nominees.map((n) => n.id ?? n.name).toList();

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: nomIds);
      viewModel.syncOperationalTasks(pgr12CaseId);

      var updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      var tasks = updated.operationalHandoff!.tasks;

      // 23A. Initially TASK-01 and TASK-02 are incomplete before nominee release
      expect(tasks.firstWhere((t) => t.id.endsWith('-01')).isCompleted, isFalse);
      expect(tasks.firstWhere((t) => t.id.endsWith('-02')).isCompleted, isFalse);

      // Release all nominee appointments -> TASK-01 completes
      for (final id in nomIds) {
        viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: id, actor: 'Staff A');
      }
      updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      tasks = updated.operationalHandoff!.tasks;
      expect(tasks.firstWhere((t) => t.id.endsWith('-01')).isCompleted, isTrue);
      expect(tasks.firstWhere((t) => t.id.endsWith('-02')).isCompleted, isFalse);

      // 23B. Complete all acceptances and COIs -> TASK-02 completes
      for (final id in nomIds) {
        viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: id, isAccepted: true, actor: 'Staff A');
        viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: id, isClear: true, actor: 'Staff A');
      }

      updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      tasks = updated.operationalHandoff!.tasks;
      expect(tasks.firstWhere((t) => t.id.endsWith('-02')).isCompleted, isTrue);
      expect(tasks.firstWhere((t) => t.id.endsWith('-03')).isCompleted, isFalse);

      // 24. Dispatch all -> TASK-03 completes
      for (final id in nomIds) {
        viewModel.recordDocumentDispatch(caseId: pgr12CaseId, nomineeId: id, dispatchDate: DateTime(2026, 10, 1), actor: 'Staff A');
      }

      updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      tasks = updated.operationalHandoff!.tasks;
      expect(tasks.firstWhere((t) => t.id.endsWith('-03')).isCompleted, isTrue);
      expect(tasks.firstWhere((t) => t.id.endsWith('-04')).isCompleted, isFalse);

      // 25. Submit all reports -> TASK-04 completes
      for (final id in nomIds) {
        viewModel.recordReportReceipt(
          caseId: pgr12CaseId,
          nomineeId: id,
          documentReference: 'DOC-REP-$id',
          receivedDate: DateTime(2026, 10, 20),
          actor: 'Staff A',
        );
      }

      updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      tasks = updated.operationalHandoff!.tasks;
      expect(tasks.firstWhere((t) => t.id.endsWith('-04')).isCompleted, isTrue);

      // 26. Confirm Chairperson -> TASK-05 completes
      viewModel.confirmChairperson(
        caseId: pgr12CaseId,
        chairpersonPersonId: 'CHAIR-DEAN-01',
        chairpersonName: 'Prof. Dr. Independent Dean',
        isAvailableForSession: true,
        actor: 'Staff A',
      );

      updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      tasks = updated.operationalHandoff!.tasks;
      expect(tasks.firstWhere((t) => t.id.endsWith('-05')).isCompleted, isTrue);

      // 27. Update Session Logistics -> TASK-06 completes
      viewModel.updateSessionLogistics(
        caseId: pgr12CaseId,
        logistics: const SessionLogisticsRecord(
          deliveryMode: SessionDeliveryMode.online,
          meetingPlatform: 'Google Meet',
          meetingUrl: 'https://meet.google.com/abc-defg-hij',
          isNoticeIssued: true,
          isCalendarInviteSent: true,
        ),
        actor: 'Logistics Officer',
      );

      updated = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      tasks = updated.operationalHandoff!.tasks;
      expect(tasks.firstWhere((t) => t.id.endsWith('-06')).isCompleted, isTrue);
      expect(updated.operationalHandoff!.executionStatus, equals('Final Session Ready'));
    });

    // ------------------------------------------------------------------------
    // Test 28: Idempotent repeated transitions do not duplicate audit events
    // ------------------------------------------------------------------------
    test('28. Idempotent repeated transitions do not duplicate audit events', () {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12CaseId);
      final nomId = c.paper.examinerNominees.first.id ?? c.paper.examinerNominees.first.name;

      establishSessionDate(caseId: pgr12CaseId, confirmedNomineeIds: [nomId]);

      viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: nomId, actor: 'Staff A');
      final eventsAfterRelease = viewModel.timelineEvents.length;

      // Repeat release
      viewModel.releaseNomineeAppointment(caseId: pgr12CaseId, nomineeId: nomId, actor: 'Staff A');
      expect(viewModel.timelineEvents.length, equals(eventsAfterRelease));

      // Accept
      viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: nomId, isAccepted: true, actor: 'Staff A');
      final eventsAfterAccept = viewModel.timelineEvents.length;

      // Repeat accept
      viewModel.recordNomineeAppointmentResponse(caseId: pgr12CaseId, nomineeId: nomId, isAccepted: true, actor: 'Staff A');
      expect(viewModel.timelineEvents.length, equals(eventsAfterAccept));

      // Clear COI
      viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: nomId, isClear: true, actor: 'Staff A');
      final eventsAfterCoi = viewModel.timelineEvents.length;

      // Repeat Clear COI
      viewModel.recordNomineeCoiDeclaration(caseId: pgr12CaseId, nomineeId: nomId, isClear: true, actor: 'Staff A');
      expect(viewModel.timelineEvents.length, equals(eventsAfterCoi));
    });

    // ------------------------------------------------------------------------
    // Test 29: Historical cases remain backward compatible
    // ------------------------------------------------------------------------
    test('29. Historical cases remain backward compatible without session logistics or panelTracking', () {
      final legacyJson = {
        'id': 'HANDOFF-LEGACY-PGR12',
        'caseId': 'GOV-LEGACY-002',
        'candidateName': 'Legacy Candidate',
        'candidateId': 'CAND-LEGACY',
        'applicationType': 'PGR12-1 Proposal Defence',
        'approvalDate': '28 Sep 2026',
        'pgcCycle': 'PGC Cycle 09/2026',
        'finalGovernanceStatus': 'Diluluskan',
        'primaryOwner': 'Staff A',
        'backupOwner': 'Staff B',
        'operationalTeam': 'Postgraduate Unit',
        'nextRequiredAction': 'Coordinate session date',
        'handoffDate': '29 Sep 2026',
        'tasks': <dynamic>[],
      };

      final c = viewModel.cases.first;
      final deserialized = MockGovernanceRepository.deserializeOperationalHandoffForTesting(legacyJson, c);

      expect(deserialized.id, equals('HANDOFF-LEGACY-PGR12'));
      expect(deserialized.panelTracking, isNull);
      expect(deserialized.sessionLogistics, isNull);
    });
  });
}
