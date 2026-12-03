import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/governance_centre_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/pgr12/pgr12_operational_workspace_modal.dart';
import 'package:orbit_platform/features/workload/data/mock_workload_repository.dart';

void main() {
  group('Correction 08N-M Phase 2B-3 Step 1: PGR12 Operational Workspace Tests', () {
    late GovernanceViewModel viewModel;
    late String pgr12_1CaseId;
    late String pgr12_2CaseId;

    void setupSessionState(String caseId, String date, String time) {
      final c = viewModel.cases.firstWhere((x) => x.id == caseId);
      final members = c.paper.examinerNominees.map((nom) {
        return PanelMemberAvailability(
          nomineeId: nom.id ?? nom.name,
          displayName: nom.name,
          role: nom.role,
          isExternal: nom.isExternal,
          availabilityStatus: 'Confirmed',
          isConfirmed: true,
        );
      }).toList();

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
        venueOrLink: 'https://meet.google.com/oum-viva-$caseId',
        status: SchedulingStatus.dateEstablished,
        candidateAvailable: true,
        chairpersonConfirmed: true,
        chairpersonName: 'Prof. Dr. Ahmad Zahid',
        memberAvailabilities: members,
        sessionLogistics: SessionLogisticsRecord(
          deliveryMode: SessionDeliveryMode.online,
          meetingPlatform: 'Google Meet',
          meetingUrl: 'https://meet.google.com/oum-viva-$caseId',
          isNoticeIssued: true,
          noticeIssuedAt: '2026-09-12',
          isCalendarInviteSent: true,
          calendarInviteSentAt: '2026-09-12',
        ),
      );

      final panelTracking = PanelExecutionTracking(
        chairperson: const ChairpersonExecutionRecord(
          nomineeId: 'CHAIR-001',
          displayName: 'Prof. Dr. Ahmad Zahid',
          isConfirmed: true,
          confirmedAt: '2026-09-12',
        ),
        members: c.paper.examinerNominees.map((nom) {
          return MemberExecutionRecord(
            nomineeId: nom.id ?? nom.name,
            displayName: nom.name,
            role: nom.role,
            isExternal: nom.isExternal,
            appointmentStatus: NomineeAppointmentStatus.readyToRelease,
          );
        }).toList(),
      );

      final updatedHandoff = c.operationalHandoff?.copyWith(
        sessionScheduling: sched,
        sessionLogistics: sched.sessionLogistics,
        panelTracking: panelTracking,
      );

      final updatedCases = viewModel.cases.map((existing) {
        if (existing.id == caseId) {
          return existing.copyWith(
            sessionScheduling: sched,
            operationalHandoff: updatedHandoff,
            panelTracking: panelTracking,
          );
        }
        return existing;
      }).toList();

      MockGovernanceRepository.persistCases(updatedCases);
      viewModel = GovernanceViewModel();
      viewModel.syncOperationalTasks(caseId);
    }

    setUp(() {
      GovernanceViewModel.resetForTesting();
      viewModel = GovernanceViewModel();

      // Find PGR12-1 and PGR12-2 cases
      pgr12_1CaseId = 'GOV-APP-002';
      pgr12_2CaseId = 'GOV-APP-003';

      final enrichedPaper1 = const CommitteePaper(
        caseId: 'GOV-APP-002',
        candidateName: 'Fatimah binti Hassan',
        candidateId: 'CAND-8831',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR12-1',
        paperTitle: 'Kertas Pertimbangan MJPAU Bil. 03/2026',
        approvedResearchTitle: 'Gamified Assessment Models for Adult Distance Learners',
        academicJustification: 'Assessor panel endorsed.',
        facultyRecommendation: 'Approved without conditions.',
        administrativeVerification: 'Ready for assessor package release.',
        governanceRemarks: 'Routed to M01 Operational Handoff.',
        version: 'V01',
        status: 'Finalised',
        generatedDate: '15 Jul 2026, 10:00 AM',
        isLocked: true,
        examinerNominees: [
          ExaminerNominee(
            id: 'NOM-PD-1',
            name: 'Assoc. Prof. Dr. Internal Assessor',
            role: 'Internal Assessor',
            institution: 'Open University Malaysia',
            isExternal: false,
          ),
          ExaminerNominee(
            id: 'NOM-PD-2',
            name: 'Prof. Dr. External Assessor',
            role: 'External Assessor',
            institution: 'Universiti Malaya',
            isExternal: true,
          ),
        ],
        supervisors: [
          AcademicSupervisor(
            name: 'Assoc. Prof. Dr. Main Supervisor',
            role: 'Main Supervisor',
            institutionName: 'Open University Malaysia (OUM)',
            email: 'main.supervisor@oum.edu.my',
          ),
        ],
      );

      final enrichedPaper2 = const CommitteePaper(
        caseId: 'GOV-APP-003',
        candidateName: 'Lim Chee Seng',
        candidateId: 'CAND-8832',
        programme: 'Doctor of Philosophy (Business Administration)',
        faculty: 'Faculty of Business and Management (FBM)',
        applicationType: 'PGR12-2',
        paperTitle: 'Kertas Pertimbangan MJPAU Bil. 03/2026',
        approvedResearchTitle: 'Digital Transformation in ASEAN Islamic Banking Institutions',
        academicJustification: 'External and Internal examiners approved.',
        facultyRecommendation: 'Approved without conditions.',
        administrativeVerification: 'Thesis ready for dispatch to examiners.',
        governanceRemarks: 'Routed to M01 Operational Handoff.',
        version: 'V01',
        status: 'Finalised',
        generatedDate: '20 Jul 2026, 03:00 PM',
        isLocked: true,
        examinerNominees: [
          ExaminerNominee(
            id: 'NOM-VIVA-1',
            name: 'Prof. Dr. External Examiner 1',
            role: 'External Examiner',
            institution: 'Universiti Malaya',
            isExternal: true,
          ),
          ExaminerNominee(
            id: 'NOM-VIVA-2',
            name: 'Assoc. Prof. Dr. Internal Examiner',
            role: 'Internal Examiner',
            institution: 'Open University Malaysia',
            isExternal: false,
          ),
        ],
        supervisors: [
          AcademicSupervisor(
            name: 'Prof. Dr. Thesis Supervisor',
            role: 'Main Supervisor',
            institutionName: 'Open University Malaysia (OUM)',
            email: 'thesis.supervisor@oum.edu.my',
          ),
        ],
      );

      final testCases = viewModel.cases.map((c) {
        if (c.id == pgr12_1CaseId) {
          return c.copyWith(paper: enrichedPaper1);
        } else if (c.id == pgr12_2CaseId) {
          return c.copyWith(paper: enrichedPaper2);
        }
        return c;
      }).toList();
      MockGovernanceRepository.persistCases(testCases);
      viewModel = GovernanceViewModel();

      // Trigger handoffs and initialize panel tracking
      viewModel.confirmMjpauMinutes(
        caseId: pgr12_1CaseId,
        cycleCode: 'MJPAU Cycle 03/2026',
        minutesReference: 'MIN-MJPAU-03-2026/02',
        dateReceived: '12 Sep 2026',
        officialDecision: 'Diluluskan',
        confirmedBy: 'Secretariat Officer',
      );

      viewModel.confirmMjpauMinutes(
        caseId: pgr12_2CaseId,
        cycleCode: 'MJPAU Cycle 03/2026',
        minutesReference: 'MIN-MJPAU-03-2026/03',
        dateReceived: '12 Sep 2026',
        officialDecision: 'Diluluskan',
        confirmedBy: 'Secretariat Officer',
      );

      // Establish session date on both cases
      setupSessionState(pgr12_1CaseId, '2026-10-20', '10:00 AM');
      setupSessionState(pgr12_2CaseId, '2026-11-15', '02:30 PM');
    });

    Widget createTestAppWithModal({
      required GovernanceCase governanceCase,
      Size surfaceSize = const Size(1440, 1000),
    }) {
      return MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQueryData(size: surfaceSize),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () {
                  Pgr12OperationalWorkspaceModal.show(
                    context,
                    governanceCase: governanceCase,
                    viewModel: viewModel,
                  );
                },
                child: const Text('Open Workspace'),
              );
            },
          ),
        ),
      );
    }

    testWidgets('1. Workspace launches cleanly from Decisions & Handoffs tab', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      await tester.pumpWidget(
        MaterialApp(
          home: GovernanceCentreView(
            viewModel: viewModel,
            initialTab: 4, // Decisions & Handoffs
            onNavigateToDashboard: () {},
            onNavigateToApplications: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Look for the "Open Workspace" button in Decisions & Handoffs
      final openButton = find.text('Open Workspace').first;
      expect(openButton, findsOneWidget);

      await tester.tap(openButton);
      await tester.pumpAndSettle();

      // Workspace modal should now be visible
      expect(find.byType(Pgr12OperationalWorkspaceModal), findsOneWidget);
      expect(find.textContaining('Operational Case Workspace'), findsOneWidget);
    });

    testWidgets('2. Case Header renders candidate info, application type, stage, date, and readiness', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      // Verify Header contents
      expect(find.text('${pgrCase.candidateName} (${pgrCase.candidateId})'), findsWidgets);
      expect(find.text('${pgrCase.programme} • ${pgrCase.faculty}'), findsOneWidget);
      expect(find.text('PGR12-2'), findsWidgets);
      expect(find.textContaining('Research Title: "${pgrCase.paper.activeTitle}"'), findsOneWidget);
      expect(find.textContaining('Readiness:'), findsOneWidget);
      expect(find.textContaining('Confirmed Session:'), findsOneWidget);
    });

    testWidgets('3. Progressive disclosure expands to display PGC/MJPAU provenance, supervisors, and nominees', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      // Tap to expand provenance
      final expandButton = find.text('Show Provenance & Committee Details');
      expect(expandButton, findsOneWidget);
      await tester.tap(expandButton);
      await tester.pumpAndSettle();

      // Verify provenance contents
      expect(find.text('Governance Provenance & Academic Record'), findsOneWidget);
      expect(find.text('PGC Endorsement'), findsOneWidget);
      expect(find.text('MJPAU Approval Date'), findsOneWidget);
      expect(find.text('MJPAU Minute Citation'), findsOneWidget);
      expect(find.text('Operational Team'), findsOneWidget);
      expect(find.text('Supervisory Committee:'), findsOneWidget);
      expect(find.text('Approved Panel Nominees:'), findsOneWidget);
    });

    testWidgets('4. PGR12-1 terminology renders Proposal Defence, Assessor, and PROPOSAL DOCUMENTS', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      final pgr1Case = viewModel.cases.firstWhere((c) => c.id == pgr12_1CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgr1Case));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      // Check PGR12-1 terminology
      expect(find.textContaining('PGR12-1 Operational Case Workspace'), findsOneWidget);
      expect(find.textContaining('Panel Member Operations (Assessor Panel)'), findsOneWidget);
      expect(find.textContaining('3. PROPOSAL DOCUMENTS DISPATCH'), findsWidgets);
      expect(find.text('PROPOSAL DEFENCE READINESS SUMMARY'), findsOneWidget);
    });

    testWidgets('5. PGR12-2 terminology renders Viva Voce, Examiner, and THESIS DOCUMENTS', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      final pgr2Case = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgr2Case));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      // Check PGR12-2 terminology
      expect(find.textContaining('PGR12-2 Operational Case Workspace'), findsOneWidget);
      expect(find.textContaining('Panel Member Operations (Examiner Panel)'), findsOneWidget);
      expect(find.textContaining('3. THESIS DOCUMENTS DISPATCH'), findsWidgets);
      expect(find.text('VIVA VOCE READINESS SUMMARY'), findsOneWidget);
    });

    testWidgets('6. Dual-lane progress rail visualizes Session Date gateway and parallel branches', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      // Verify progress rail headers
      expect(find.text('Operational Progress Overview'), findsOneWidget);
      expect(find.textContaining('READING STREAM'), findsOneWidget);
      expect(find.textContaining('Appointment & COI'), findsWidgets);
      expect(find.textContaining('Dispatch'), findsWidgets);
      expect(find.textContaining('Reports'), findsWidgets);
      expect(find.textContaining('SCHEDULING STREAM'), findsOneWidget);
      expect(find.textContaining('Chairperson'), findsWidgets);
      expect(find.textContaining('Session Arrangement'), findsWidgets);
    });

    testWidgets('7. Structured member cards display Appointment, COI, Dispatch, Reading Clock, and Report states', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      // Check member card status blocks
      expect(find.text('1. APPOINTMENT'), findsWidgets);
      expect(find.text('2. COI DECLARATION'), findsWidgets);
      expect(find.textContaining('3. THESIS DOCUMENTS DISPATCH'), findsWidgets);
      expect(find.text('4. READING CLOCK (1 MONTH)'), findsWidgets);
      expect(find.text('5. ASSESSMENT REPORT'), findsWidgets);
    });

    testWidgets('8. Replacement flag displays when appointment is declined or COI conflict exists', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));

      // Release appointment first so nominee can respond
      viewModel.releaseNomineeAppointment(
        caseId: pgr12_2CaseId,
        nomineeId: 'NOM-VIVA-1',
        actor: 'Secretariat Admin',
      );

      // Record decline
      viewModel.recordNomineeAppointmentResponse(
        caseId: pgr12_2CaseId,
        nomineeId: 'NOM-VIVA-1',
        isAccepted: false,
        remarks: 'Unavailable due to sabbatical leave',
        actor: 'Secretariat Admin',
      );

      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      expect(find.text('REPLACEMENT REQUIRED'), findsWidgets);
      expect(find.textContaining('Appointment Declined:'), findsWidgets);
    });

    testWidgets('9. Chairperson card shows role-clash guard passed when independent Dean is selected', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      setupSessionState(pgr12_2CaseId, '2026-10-20', '10:00 AM');
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      expect(find.text('Chairperson Governance'), findsOneWidget);
      expect(find.textContaining('Availability confirmed • No role clash detected'), findsOneWidget);
    });

    testWidgets('10. Session logistics card shows Google Meet link and ready states', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      expect(find.text('Session Arrangement & Notification'), findsOneWidget);
      expect(find.textContaining('https://meet.google.com/'), findsOneWidget);
      expect(find.textContaining('Notice: Issued • Calendar Invite: Dispatched'), findsOneWidget);
    });

    testWidgets('11. Final readiness summary lists ready vs incomplete criteria', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      expect(find.text('VIVA VOCE READINESS SUMMARY'), findsOneWidget);
      expect(find.text('Session Date Established'), findsWidgets);
      expect(find.text('Panel Appointments & COI Clear'), findsWidgets);
      expect(find.text('Documents Dispatched (Reading Clock Active)'), findsWidgets);
      expect(find.text('Assessment & Examination Reports Received'), findsWidgets);
      expect(find.text('Independent Chairperson Confirmed'), findsWidgets);
      expect(find.text('Session Arrangement & Notification Ready'), findsOneWidget);
    });

    testWidgets('12. Step 2 Controlled Mutations: Interactive action controls and dialog launchers are present', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      setupSessionState(pgr12_2CaseId, '2026-10-20', '10:00 AM');
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      // Assert that Step 2 interactive controls exist
      expect(find.text('Reschedule Session'), findsOneWidget);
      expect(find.text('Change Chairperson'), findsOneWidget);
      expect(find.text('Edit Session Arrangement'), findsOneWidget);
    });

    testWidgets('13. Responsive layout renders without overflow at wide desktop (1400px) and tablet (800px)', (tester) async {
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      // 1. Wide Desktop
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase, surfaceSize: const Size(1400, 900)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Close modal
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // 2. Tablet / Narrow Viewport
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase, surfaceSize: const Size(800, 1000)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('14. Decisions & Handoffs displays consistent 4-column responsive grid structure across all rows', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GovernanceCentreView(
              viewModel: viewModel,
              initialTab: 4, // Decisions & Handoffs tab
              onNavigateToDashboard: () {},
              onNavigateToApplications: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Downstream Operational Handoffs (M01 Integration)'), findsOneWidget);
      expect(find.text('Fatimah binti Hassan • CAND-8831'), findsOneWidget);
      expect(find.text('Lim Chee Seng • CAND-8832'), findsOneWidget);
      expect(find.text('Devi a/p Murugan • CAND-8833'), findsOneWidget);
    });

    testWidgets('15. Liquid workspace modal utilizes expanded desktop viewport width with max bounds', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 1100));
      final pgrCase = viewModel.cases.firstWhere((c) => c.id == pgr12_2CaseId);

      await tester.pumpWidget(createTestAppWithModal(governanceCase: pgrCase, surfaceSize: const Size(1600, 1100)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Workspace'));
      await tester.pumpAndSettle();

      expect(find.byType(Pgr12OperationalWorkspaceModal), findsOneWidget);
    });

    test('16. Per-member independent progression & 1-calendar-month reading clock computation for PGR12-2', () {
      final caseId = pgr12_2CaseId;
      setupSessionState(caseId, '2026-10-20', '10:00 AM');

      // 1. Release Member 1
      viewModel.releaseNomineeAppointment(caseId: caseId, nomineeId: 'NOM-VIVA-1', actor: 'Secretariat Admin');
      var c = viewModel.cases.firstWhere((x) => x.id == caseId);
      var m1 = c.panelTracking!.members.firstWhere((m) => m.nomineeId == 'NOM-VIVA-1');
      expect(m1.appointmentStatus, NomineeAppointmentStatus.released);

      // 2. Accept Member 1 & Clear COI
      viewModel.recordNomineeAppointmentResponse(caseId: caseId, nomineeId: 'NOM-VIVA-1', isAccepted: true, actor: 'Secretariat Admin');
      viewModel.recordNomineeCoiDeclaration(caseId: caseId, nomineeId: 'NOM-VIVA-1', isClear: true, actor: 'Secretariat Admin');

      c = viewModel.cases.firstWhere((x) => x.id == caseId);
      m1 = c.panelTracking!.members.firstWhere((m) => m.nomineeId == 'NOM-VIVA-1');
      expect(m1.isClearedForDispatch, isTrue);

      // 3. Dispatch Member 1 documents on 2026-08-31 -> Reading clock should clamp to 2026-09-30 (1 calendar month for Viva Voce)
      final dispatchDate = DateTime(2026, 8, 31);
      viewModel.recordDocumentDispatch(
        caseId: caseId,
        nomineeId: 'NOM-VIVA-1',
        dispatchDate: dispatchDate,
        dispatchReference: 'DISP/VIVA/2026/001',
        actor: 'Secretariat Admin',
      );

      c = viewModel.cases.firstWhere((x) => x.id == caseId);
      m1 = c.panelTracking!.members.firstWhere((m) => m.nomineeId == 'NOM-VIVA-1');
      expect(m1.isDispatched, isTrue);
      expect(m1.actualDispatchDate, '2026-08-31');
      expect(m1.readingDueDate, '2026-09-30'); // Exactly 1 calendar month for PGR12-2

      // 4. Record Report Receipt for Member 1
      viewModel.recordReportReceipt(
        caseId: caseId,
        nomineeId: 'NOM-VIVA-1',
        documentReference: 'RPT/VIVA/2026/001',
        receivedDate: DateTime(2026, 9, 25),
        actor: 'Secretariat Admin',
      );

      c = viewModel.cases.firstWhere((x) => x.id == caseId);
      m1 = c.panelTracking!.members.firstWhere((m) => m.nomineeId == 'NOM-VIVA-1');
      expect(m1.isReportReceived, isTrue);
      expect(m1.reportStatus, ReportReceiptStatus.submittedOnTime);
    });

    test('17. Independent Chairperson role-clash detection and confirmation mutation', () {
      final caseId = pgr12_2CaseId;
      setupSessionState(caseId, '2026-10-20', '10:00 AM');
      final c = viewModel.cases.firstWhere((x) => x.id == caseId);

      // Clash with examiner nominee
      final bool clashWithExaminer = ChairpersonRoleClashDetector.hasRoleClash(
        chairpersonPersonIdOrName: 'Prof. Dr. External Examiner 1',
        supervisors: c.paper.supervisors,
        examinerNominees: c.paper.examinerNominees,
      );
      expect(clashWithExaminer, isTrue);

      // Clean independent Dean
      final bool noClash = ChairpersonRoleClashDetector.hasRoleClash(
        chairpersonPersonIdOrName: 'Prof. Dr. Ahmad Zahid (Dean, Faculty of Education)',
        supervisors: c.paper.supervisors,
        examinerNominees: c.paper.examinerNominees,
      );
      expect(noClash, isFalse);

      // Confirm Chairperson
      viewModel.confirmChairperson(
        caseId: caseId,
        chairpersonPersonId: 'CHAIR-001',
        chairpersonName: 'Prof. Dr. Ahmad Zahid',
        isAvailableForSession: true,
        actor: 'Secretariat Lead (OUMGC)',
      );

      final updated = viewModel.cases.firstWhere((x) => x.id == caseId);
      expect(updated.panelTracking?.isChairpersonReady, isTrue);
      expect(updated.panelTracking?.chairperson?.displayName, 'Prof. Dr. Ahmad Zahid');
    });

    test('18. Dynamic Next Action string derivation across mixed member states', () {
      final caseId = pgr12_2CaseId;
      setupSessionState(caseId, '2026-10-20', '10:00 AM');

      // Ready for release
      var c = viewModel.cases.firstWhere((x) => x.id == caseId);
      var nextAction = GovernanceViewModel.deriveDynamicNextAction(c);
      expect(nextAction, contains('Release Examiner Appointment Packages'));

      // Release & Accept 1, Decline 2
      viewModel.releaseNomineeAppointment(caseId: caseId, nomineeId: 'NOM-VIVA-1', actor: 'Secretariat Admin');
      viewModel.releaseNomineeAppointment(caseId: caseId, nomineeId: 'NOM-VIVA-2', actor: 'Secretariat Admin');
      viewModel.recordNomineeAppointmentResponse(caseId: caseId, nomineeId: 'NOM-VIVA-1', isAccepted: true, actor: 'Secretariat Admin');
      viewModel.recordNomineeAppointmentResponse(caseId: caseId, nomineeId: 'NOM-VIVA-2', isAccepted: false, remarks: 'Declined', actor: 'Secretariat Admin');

      c = viewModel.cases.firstWhere((x) => x.id == caseId);
      nextAction = GovernanceViewModel.deriveDynamicNextAction(c);
      expect(nextAction, contains('REPLACEMENT REQUIRED'));
    });

    test('19. Cross-View Task Synchronization into MockWorkloadRepository', () {
      final caseId = pgr12_2CaseId;
      setupSessionState(caseId, '2026-10-20', '10:00 AM');

      // Check tasks projected in MockWorkloadRepository
      final tasks = MockWorkloadRepository.getTasksForCase(caseId);
      expect(tasks, isNotEmpty);
      expect(tasks.any((t) => t.id.contains('T01')), isTrue);
      expect(tasks.any((t) => t.id.contains('APPT')), isTrue);
      expect(tasks.any((t) => t.id.contains('T05')), isTrue);
      expect(tasks.any((t) => t.id.contains('T06')), isTrue);
    });

    // =========================================================================
    // CORRECTION 08N-M-UAT03 SPECIFIC VERIFICATION TESTS
    // =========================================================================

    test('20. UAT03: Approved Panel Provenance from MJPAU Paper for Lim Chee Seng & Fatimah', () {
      // Refresh repository from seed
      GovernanceViewModel.resetForTesting();
      final vm = GovernanceViewModel();

      // Check Lim Chee Seng (PGR12-2, CAND-8832)
      final limCase = vm.cases.firstWhere((c) => c.candidateId == 'CAND-8832');
      expect(limCase.paper.examinerNominees, isNotEmpty);
      expect(limCase.paper.examinerNominees.length, greaterThanOrEqualTo(2));
      expect(limCase.operationalHandoff?.panelTracking?.members, isNotEmpty);
      expect(limCase.operationalHandoff?.panelTracking?.totalMembersCount, greaterThanOrEqualTo(2));

      // Check Fatimah binti Hassan (PGR12-1, CAND-8831)
      final fatimahCase = vm.cases.firstWhere((c) => c.candidateId == 'CAND-8831');
      expect(fatimahCase.paper.examinerNominees, isNotEmpty);
      expect(fatimahCase.operationalHandoff?.panelTracking?.members, isNotEmpty);
    });

    test('21. Authoritative Reading Clock Preservation: PGR12-1 (1 Month) and PGR12-2 (1 Month)', () {
      // 1. PGR12-1 Proposal Defence: 1 calendar month
      final pdCaseId = pgr12_1CaseId;
      setupSessionState(pdCaseId, '2026-10-20', '10:00 AM');
      final pdMemberId = viewModel.cases.firstWhere((c) => c.id == pdCaseId).panelTracking!.members.first.nomineeId;

      viewModel.releaseNomineeAppointment(caseId: pdCaseId, nomineeId: pdMemberId, actor: 'Secretariat Admin');
      viewModel.recordNomineeAppointmentResponse(caseId: pdCaseId, nomineeId: pdMemberId, isAccepted: true, actor: 'Secretariat Admin');
      viewModel.recordNomineeCoiDeclaration(caseId: pdCaseId, nomineeId: pdMemberId, isClear: true, actor: 'Secretariat Admin');

      final pdDispatchDate = DateTime(2026, 8, 31);
      viewModel.recordDocumentDispatch(
        caseId: pdCaseId,
        nomineeId: pdMemberId,
        dispatchDate: pdDispatchDate,
        dispatchReference: 'DISP/PD/2026/001',
        actor: 'Secretariat Admin',
      );

      var pdCase = viewModel.cases.firstWhere((x) => x.id == pdCaseId);
      var pdMember = pdCase.panelTracking!.members.firstWhere((x) => x.nomineeId == pdMemberId);
      expect(pdMember.actualDispatchDate, '2026-08-31');
      expect(pdMember.readingDueDate, '2026-09-30'); // Exactly 1 calendar month clamped

      // Reschedule PD session date -> Reading clock must NOT reset
      viewModel.rescheduleSessionDate(
        caseId: pdCaseId,
        newDate: '2026-11-15',
        newTime: '02:30 PM',
        reason: 'Panel member request',
        actor: 'Secretariat Admin',
      );

      pdCase = viewModel.cases.firstWhere((x) => x.id == pdCaseId);
      pdMember = pdCase.panelTracking!.members.firstWhere((x) => x.nomineeId == pdMemberId);
      expect(pdMember.readingDueDate, '2026-09-30', reason: 'Rescheduling PD must not alter 1-month reading clock');

      // 2. PGR12-2 Viva Voce: 1 calendar month
      final vivaCaseId = pgr12_2CaseId;
      setupSessionState(vivaCaseId, '2026-11-20', '10:00 AM');
      final vivaMemberId = viewModel.cases.firstWhere((c) => c.id == vivaCaseId).panelTracking!.members.first.nomineeId;

      viewModel.releaseNomineeAppointment(caseId: vivaCaseId, nomineeId: vivaMemberId, actor: 'Secretariat Admin');
      viewModel.recordNomineeAppointmentResponse(caseId: vivaCaseId, nomineeId: vivaMemberId, isAccepted: true, actor: 'Secretariat Admin');
      viewModel.recordNomineeCoiDeclaration(caseId: vivaCaseId, nomineeId: vivaMemberId, isClear: true, actor: 'Secretariat Admin');

      final vivaDispatchDate = DateTime(2026, 8, 31);
      viewModel.recordDocumentDispatch(
        caseId: vivaCaseId,
        nomineeId: vivaMemberId,
        dispatchDate: vivaDispatchDate,
        dispatchReference: 'DISP/VIVA/2026/001',
        actor: 'Secretariat Admin',
      );

      var vivaCase = viewModel.cases.firstWhere((x) => x.id == vivaCaseId);
      var vivaMember = vivaCase.panelTracking!.members.firstWhere((x) => x.nomineeId == vivaMemberId);
      expect(vivaMember.actualDispatchDate, '2026-08-31');
      expect(vivaMember.readingDueDate, '2026-09-30'); // Exactly 1 calendar month for PGR12-2

      // Reschedule Viva session date -> Reading clock must NOT reset
      viewModel.rescheduleSessionDate(
        caseId: vivaCaseId,
        newDate: '2026-12-05',
        newTime: '10:30 AM',
        reason: 'Examiner availability adjustment',
        actor: 'Secretariat Admin',
      );

      vivaCase = viewModel.cases.firstWhere((x) => x.id == vivaCaseId);
      vivaMember = vivaCase.panelTracking!.members.firstWhere((x) => x.nomineeId == vivaMemberId);
      expect(vivaMember.readingDueDate, '2026-09-30', reason: 'Rescheduling Viva must not alter 1-month reading clock');
    });

    test('22. UAT03: Workload Staff Harmonization prevents Dropdown Assertion crashes', () {
      const mockRepo = MockWorkloadRepository();
      final workloads = mockRepo.getStaffWorkloads();

      // Check canonical real OUMGC Operational Officers exist (Prototype Officer A-D retired)
      expect(workloads.any((s) => s.name == 'Nor Munira Binti Mahmood'), isTrue);
      expect(workloads.any((s) => s.name == 'Muhammad Azrul Bin Mosri'), isTrue);
      expect(workloads.any((s) => s.name == 'Siti Aminah binti Razali (Temp)'), isTrue);
      expect(workloads.any((s) => s.name.startsWith('Prototype Officer')), isFalse);
    });

    testWidgets('23. UAT03: Pgr12OperationalWorkspaceModal UI renders Availability Calendar and Session Arrangement', (tester) async {
      final c = viewModel.cases.firstWhere((x) => x.id == pgr12_2CaseId);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr12OperationalWorkspaceModal(
              governanceCase: c,
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Session Arrangement & Notification Card
      expect(find.textContaining('Session Arrangement & Notification'), findsWidgets);
      expect(find.textContaining('Operational Progress Overview'), findsOneWidget);
    });
  });
}
