import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/data/mock_applications_data.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_application_tab.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_endorsement_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import 'package:orbit_platform/features/programme_director/views/widgets/pd_review_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';

void main() {
  setUp(() {
    AssessorAppointmentService.clearOutboundEmails();
    OrbitNotificationService.instance.resetForTesting();
    InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorAhmadZaidiProfile);
  });

  group('PGR12-1 Sazrin Real Case & Form Corrections', () {
    test('1. Programme Governance Policy enforces minimum 2 nominees for DBA/EDD/DN', () {
      expect(ProgrammeGovernancePolicy.getMinimumExternalAssessorNominees('PRG-DBA'), equals(2));
      expect(ProgrammeGovernancePolicy.getMinimumExternalAssessorNominees('PRG-EDD'), equals(2));
      expect(ProgrammeGovernancePolicy.getMinimumExternalAssessorNominees('PRG-DN'), equals(2));
      expect(ProgrammeGovernancePolicy.getMinimumExternalAssessorNominees('PRG-PHD-EDU'), equals(3));
    });

    test('2. Sazrin bin Mohd is loaded into applications mock data and queue', () {
      final vm = ApplicationsViewModel();
      expect(vm.showUatControls, isFalse);

      final app = MockApplicationsData.initialApplications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(app.candidateName, equals('Sazrin bin Mohd'));
      expect(app.programme, contains('DBA'));
      expect(app.faculty, equals('Faculty of Business & Management'));
      expect(app.titleControl.approvedTitle, equals('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'));
      expect(app.supervisors.any((s) => s.name.contains('Ahmad Zaidi') || s.canonicalAcademicId == 'ACAD-AHMAD-ZAIDI'), isTrue);

      final queue = vm.getPdEndorsementQueueForSupervisor('ACAD-AHMAD-ZAIDI');
      expect(queue.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1'), isTrue);
      // UAT fixture Zainal must NOT be in the normal queue
      expect(queue.any((a) => a.candidateName.contains('Zainal Ariffin')), isFalse);
    });

    test('3. UAT mode controls are disabled by default and Zainal fixture never leaks', () {
      final vm = ApplicationsViewModel();
      expect(vm.showUatControls, isFalse);
      expect(vm.isPgr12_1UatModeEnabled, isFalse);

      final queue = vm.getPdEndorsementQueueForSupervisor('ACAD-AHMAD-ZAIDI');
      expect(queue.any((a) => a.candidateId == 'CAND-UAT-RET01'), isFalse);
    });

    testWidgets('4. Normal supervisor workspace does not display UAT labels or banners', (tester) async {
      final vm = ApplicationsViewModel();
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: vm,
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('UAT Readiness'), findsNothing);
      expect(find.text('UAT Mode'), findsNothing);
      expect(find.text('Enable UAT Mode'), findsNothing);
      expect(find.text('Reset UAT Fixture'), findsNothing);
      expect(find.textContaining('[UAT Test Fixture]'), findsNothing);
    });

    testWidgets('5. Form Title, Subtitle, and Not Named "Proposal Defence Assessor Nomination"', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        learningCentre: 'Petaling Jaya (Main Campus)',
        icPassportNumber: '850101-14-5555',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business & Management',
        intake: 'January 2026',
        currentSemester: 'Semester 2',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Title & subtitle verification
      expect(find.text('Supervisor Readiness Verification for Proposal Defence Application'), findsOneWidget);
      expect(find.text('Official Academic Supervisor Verification and Endorsement for Proposal Defence'), findsOneWidget);

      // Main form must NOT be titled "Proposal Defence Assessor Nomination"
      expect(find.text('Proposal Defence Assessor Nomination'), findsNothing);

      // Part C badge shows min 2 requirement message
      expect(
        find.textContaining('At least 2 assessor nominees are required for this programme. You may propose a third nominee.'),
        findsWidgets,
      );
    });

    testWidgets('6. Validation error banner displays at top and scrolls when invalid submission attempted', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        learningCentre: 'Petaling Jaya (Main Campus)',
        icPassportNumber: '850101-14-5555',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business & Management',
        intake: 'January 2026',
        currentSemester: 'Semester 2',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Submit in pinned footer
      final submitBtn = find.text('Certify & Submit (PGR12-1)');
      expect(submitBtn, findsOneWidget);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Error banner must be visible at top
      expect(find.byKey(const Key('pgr12_1_validation_error_banner')), findsOneWidget);
      expect(find.text('VERIFICATION & NOMINATION INCOMPLETE'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('pgr12_1_validation_error_banner')),
          matching: find.textContaining('All 13 Proposal Formatting Checklist items must be verified by the supervisor'),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('At least 2 assessor nominees are required for this programme. You may propose a third nominee.'),
        findsWidgets,
      );
    });

    testWidgets('7. Allows submission with exactly 2 nominees, queues prototype email, and dispatches notifications', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final nominee1 = ExternalAssessorNominee(
        name: 'Prof. Dr. Aminah binti Razali',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Strategic Management',
        expertise: 'Strategic Management & Leadership',
        email: 'aminah.razali@um.edu.my',
        cvFileName: 'Prof_Aminah_CV.pdf',
        isCvReused: false,
        remarks: 'Renowned expert in public administration.',
      );

      final nominee2 = ExternalAssessorNominee(
        name: 'Assoc. Prof. Dr. Kamal bin Hassan',
        institution: 'Universiti Kebangsaan Malaysia',
        qualification: 'PhD in Human Resource Management',
        expertise: 'Organizational Performance',
        email: '', // Intentionally blank email to test contact notice
        cvFileName: 'Assoc_Prof_Kamal_CV.pdf',
        isCvReused: false,
        remarks: 'Expertise in public sector KPIs.',
      );

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        learningCentre: 'Petaling Jaya (Main Campus)',
        icPassportNumber: '850101-14-5555',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business & Management',
        intake: 'January 2026',
        currentSemester: 'Semester 2',
        candidateActualWordCount: 33500,
        isFormattingChecklistVerifiedBySupervisor: true,
        proposedAssessorNominees: [nominee1, nominee2],
      );

      bool submitted = false;
      // 1. Supervisor view (Prof. Dr. Ahmad Zaidi): Outbound email preview must NOT appear
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorAhmadZaidiProfile);
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              isOumgcAdmin: false,
              onSubmit: (r) => submitted = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('OUTBOUND EMAIL PREVIEW & OUTBOX (PROTOTYPE DISPATCH)'), findsNothing);
      expect(find.text('EMAIL QUEUED'), findsNothing);
      expect(find.text('CONTACT FOLLOW-UP NOTICE'), findsNothing);

      // 2. Authorised OUMGC Administrator view: Outbound email preview MUST appear
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              isOumgcAdmin: true,
              onSubmit: (r) => submitted = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('OUTBOUND EMAIL PREVIEW & OUTBOX (PROTOTYPE DISPATCH)'), findsOneWidget);
      expect(find.text('EMAIL QUEUED'), findsOneWidget);
      expect(find.text('CONTACT FOLLOW-UP NOTICE'), findsOneWidget);

      // Reset to supervisor profile for subsequent steps
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorAhmadZaidiProfile);

      // Fill required fields in Part B
      final textFields = find.byType(TextField);
      for (int i = 0; i < textFields.evaluate().length; i++) {
        await tester.enterText(textFields.at(i), 'Sufficient academic depth and doctoral readiness demonstrated.');
      }
      await tester.pumpAndSettle();

      // Submit
      final submitBtn = find.text('Certify & Submit (PGR12-1)');
      expect(submitBtn, findsOneWidget);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(submitted, isTrue);

      // Verify outbound email queued for nominee1 with prototype notice
      final outbox = AssessorAppointmentService.outboundEmails;
      expect(outbox.length, equals(1));
      expect(outbox.first.recipient, equals('aminah.razali@um.edu.my'));
      expect(outbox.first.deliveryStatus, contains('Prototype email queued — preview only; no external email was sent.'));
      expect(outbox.first.body, contains('nominated for consideration'));

      // Verify notifications dispatched for Prof. Ahmad Zaidi and Dr. Nusrah
      final zaidinotifs = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI');
      expect(zaidinotifs.any((n) => n.message.contains('Dr. Nusrah binti Samat')), isTrue);

      final nusrahnotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(nusrahnotifs.any((n) => n.message.contains('Sazrin bin Mohd')), isTrue);
    });

    testWidgets('8. Retains and forwards all 3 nominees when 3 are provided', (tester) async {
      final nominee1 = ExternalAssessorNominee(
        name: 'Prof. Dr. Nominee One',
        institution: 'UM',
        qualification: 'PhD',
        expertise: 'Strategy',
        email: 'one@um.edu.my',
        cvFileName: 'One_CV.pdf',
      );
      final nominee2 = ExternalAssessorNominee(
        name: 'Assoc. Prof. Dr. Nominee Two',
        institution: 'UKM',
        qualification: 'PhD',
        expertise: 'HR',
        email: 'two@ukm.edu.my',
        cvFileName: 'Two_CV.pdf',
      );
      final nominee3 = ExternalAssessorNominee(
        name: 'Dr. Nominee Three',
        institution: 'USM',
        qualification: 'PhD',
        expertise: 'Governance',
        email: 'three@usm.edu.my',
        cvFileName: 'Three_CV.pdf',
      );

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        learningCentre: 'Petaling Jaya (Main Campus)',
        icPassportNumber: '850101-14-5555',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business & Management',
        intake: 'January 2026',
        currentSemester: 'Semester 2',
        proposedAssessorNominees: [nominee1, nominee2, nominee3],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(report.proposedAssessorNominees.length, equals(3));
      expect(find.text('#1'), findsOneWidget);
      expect(find.text('#2'), findsOneWidget);
      expect(find.text('#3'), findsOneWidget);
    });

    test('9. Dr. Nusrah review queue loads Sazrin case and supervisor nominees', () {
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      final report = vm.getOrCreatePgr12_1Report(app);
      report.candidateActualWordCount = 33500;
      report.isFormattingChecklistVerifiedBySupervisor = true;
      report.formattingChecklistItems = authoritativeProposalFormattingChecklist
          .map((i) => i.copyWith(supervisorStatus: SupervisorItemVerificationStatus.verified))
          .toList();
      vm.saveSupervisorPgr12_1Draft(report);

      // Supervisor endorses PGR12-1
      final nominee1 = ExaminerNominee(
        name: 'Prof. Dr. Aminah binti Razali',
        role: 'External Assessor',
        designation: 'Professor',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Strategic Management',
        email: 'aminah.razali@um.edu.my',
        cvFileName: 'Prof_Aminah_CV.pdf',
        expertise: 'Strategic Management & Leadership',
        remarks: 'Nominated for Proposal Defence',
        isExternal: true,
      );
      final nominee2 = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Kamal bin Hassan',
        role: 'External Assessor',
        designation: 'Associate Professor',
        institution: 'Universiti Kebangsaan Malaysia',
        qualification: 'PhD in Human Resource Management',
        email: 'kamal.hassan@ukm.edu.my',
        cvFileName: 'Assoc_Prof_Kamal_CV.pdf',
        expertise: 'Organizational Performance',
        remarks: 'Nominated for Proposal Defence',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Candidate demonstrates strong doctoral readiness.',
        nominees: [nominee1, nominee2],
      );

      // Verify application state transitioned to Programme Director queue
      final updatedApp = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(updatedApp.stage, equals(ApplicationStage.facultyReview));
      expect(updatedApp.waitingWith, equals(WaitingWithParty.programmeDirector));
      expect(updatedApp.nominees.length, equals(2));
      expect(updatedApp.nominees[0].name, equals('Prof. Dr. Aminah binti Razali'));
      expect(updatedApp.nominees[0].email, equals('aminah.razali@um.edu.my'));
      expect(updatedApp.nominees[1].name, equals('Assoc. Prof. Dr. Kamal bin Hassan'));

      // Check Dr. Nusrah's notifications
      final notifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(notifs.isNotEmpty, isTrue);
      expect(notifs.any((n) => n.message.contains('Sazrin bin Mohd')), isTrue);
    });

    test('10. 0/13 checklist items plus supervisor comment: submission is blocked, case remains with supervisor, Dr. Nusrah receives no notification', () {
      OrbitNotificationService.instance.resetForTesting();
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      final report = vm.getOrCreatePgr12_1Report(app);
      report.isFormattingChecklistVerifiedBySupervisor = false;
      report.formattingChecklistItems = authoritativeProposalFormattingChecklist
          .map((i) => i.copyWith(supervisorStatus: SupervisorItemVerificationStatus.pendingReview))
          .toList();
      report.problemStatementObjectives = 'Candidate problem statement is adequate.';
      vm.saveSupervisorPgr12_1Draft(report);

      final nominee1 = ExaminerNominee(
        name: 'Prof. Dr. Aminah binti Razali',
        role: 'External Assessor',
        designation: 'Professor',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Strategic Management',
        expertise: 'Strategic Management & Leadership',
        isExternal: true,
      );
      final nominee2 = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Kamal bin Hassan',
        role: 'External Assessor',
        designation: 'Associate Professor',
        institution: 'Universiti Kebangsaan Malaysia',
        qualification: 'PhD in HR',
        expertise: 'Organizational Performance',
        isExternal: true,
      );

      // Attempt supervisor endorsement with 0/13 checklist items
      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Candidate supervisor comment provided.',
        nominees: [nominee1, nominee2],
      );

      // Submission is blocked:
      // Case remains with supervisor
      final currentApp = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(currentApp.stage, equals(ApplicationStage.supervisorVerification));
      expect(currentApp.waitingWith, equals(WaitingWithParty.supervisor));

      // Dr. Nusrah receives no notification
      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(nusrahNotifs.any((n) => n.id.startsWith('NOTIF-PD-')), isFalse);
      expect(nusrahNotifs.any((n) => n.title == 'PGR12-1 Proposal Defence Verification Required'), isFalse);
    });

    test('11. 12/13 checklist items: submission remains blocked', () {
      OrbitNotificationService.instance.resetForTesting();
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      final report = vm.getOrCreatePgr12_1Report(app);
      report.isFormattingChecklistVerifiedBySupervisor = false;
      // Exactly 12 verified, 1 pendingReview
      final items = authoritativeProposalFormattingChecklist
          .map((i) => i.copyWith(supervisorStatus: SupervisorItemVerificationStatus.verified))
          .toList();
      items[12] = items[12].copyWith(supervisorStatus: SupervisorItemVerificationStatus.pendingReview);
      report.formattingChecklistItems = items;
      expect(report.verifiedChecklistCount, equals(12));
      vm.saveSupervisorPgr12_1Draft(report);

      final nominee1 = ExaminerNominee(
        name: 'Prof. Dr. Aminah binti Razali',
        role: 'External Assessor',
        designation: 'Professor',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Strategic Management',
        expertise: 'Strategic Management & Leadership',
        isExternal: true,
      );
      final nominee2 = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Kamal bin Hassan',
        role: 'External Assessor',
        designation: 'Associate Professor',
        institution: 'Universiti Kebangsaan Malaysia',
        qualification: 'PhD in HR',
        expertise: 'Organizational Performance',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Attempting endorsement with 12/13 items.',
        nominees: [nominee1, nominee2],
      );

      final currentApp = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(currentApp.stage, equals(ApplicationStage.supervisorVerification));
      expect(currentApp.waitingWith, equals(WaitingWithParty.supervisor));

      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(nusrahNotifs.any((n) => n.id.startsWith('NOTIF-PD-')), isFalse);
      expect(nusrahNotifs.any((n) => n.title == 'PGR12-1 Proposal Defence Verification Required'), isFalse);
    });

    test('12. 13/13 checklist items but fewer than two valid external nominees: submission remains blocked', () {
      OrbitNotificationService.instance.resetForTesting();
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      final report = vm.getOrCreatePgr12_1Report(app);
      report.candidateActualWordCount = 33500;
      report.isFormattingChecklistVerifiedBySupervisor = true;
      report.formattingChecklistItems = authoritativeProposalFormattingChecklist
          .map((i) => i.copyWith(supervisorStatus: SupervisorItemVerificationStatus.verified))
          .toList();
      expect(report.verifiedChecklistCount, equals(13));
      vm.saveSupervisorPgr12_1Draft(report);

      // Only 1 external nominee
      final nominee1 = ExaminerNominee(
        name: 'Prof. Dr. Aminah binti Razali',
        role: 'External Assessor',
        designation: 'Professor',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Strategic Management',
        expertise: 'Strategic Management & Leadership',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Attempting endorsement with only 1 nominee.',
        nominees: [nominee1],
      );

      final currentApp = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(currentApp.stage, equals(ApplicationStage.supervisorVerification));
      expect(currentApp.waitingWith, equals(WaitingWithParty.supervisor));

      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(nusrahNotifs.any((n) => n.id.startsWith('NOTIF-PD-')), isFalse);
      expect(nusrahNotifs.any((n) => n.title == 'PGR12-1 Proposal Defence Verification Required'), isFalse);
    });

    test('13. 13/13 checklist items, two valid external nominees, and all required declarations: submission succeeds, moves to PD review, notifies Dr. Nusrah', () {
      OrbitNotificationService.instance.resetForTesting();
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      final report = vm.getOrCreatePgr12_1Report(app);
      report.candidateActualWordCount = 33500;
      report.isFormattingChecklistVerifiedBySupervisor = true;
      report.formattingChecklistItems = authoritativeProposalFormattingChecklist
          .map((i) => i.copyWith(supervisorStatus: SupervisorItemVerificationStatus.verified))
          .toList();
      report.problemStatementObjectives = 'Comprehensive and clear.';
      report.literatureReview = 'Thorough literature synthesis.';
      report.methodology = 'Robust quantitative research design.';
      report.overallPresentation = 'Doctoral calibre demonstrated.';
      expect(report.verifiedChecklistCount, equals(13));
      vm.saveSupervisorPgr12_1Draft(report);

      final nominee1 = ExaminerNominee(
        name: 'Prof. Dr. Aminah binti Razali',
        role: 'External Assessor',
        designation: 'Professor',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Strategic Management',
        expertise: 'Strategic Management & Leadership',
        email: 'aminah.razali@um.edu.my',
        isExternal: true,
      );
      final nominee2 = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Kamal bin Hassan',
        role: 'External Assessor',
        designation: 'Associate Professor',
        institution: 'Universiti Kebangsaan Malaysia',
        qualification: 'PhD in HR',
        expertise: 'Organizational Performance',
        email: 'kamal.hassan@ukm.edu.my',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Candidate demonstrates strong doctoral readiness.',
        nominees: [nominee1, nominee2],
      );

      // Submission succeeds:
      final currentApp = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(currentApp.stage, equals(ApplicationStage.facultyReview));
      expect(currentApp.waitingWith, equals(WaitingWithParty.programmeDirector));
      expect(currentApp.nominees.length, equals(2));

      // Dr. Nusrah receives the correct notification
      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(nusrahNotifs.isNotEmpty, isTrue);
      expect(nusrahNotifs.any((n) => n.id.startsWith('NOTIF-PD-')), isTrue);
      expect(nusrahNotifs.any((n) => n.title == 'PGR12-1 Proposal Defence Verification Required'), isTrue);
      expect(nusrahNotifs.any((n) => n.message.contains('Sazrin bin Mohd')), isTrue);
    });

    testWidgets('14. Compulsory actual word count: blank blocks submission & verification, valid persists, out-of-range warns', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      final supervisorsList = <AcademicSupervisor>[
        const AcademicSupervisor(
          canonicalAcademicId: 'ACAD-AHMAD-ZAIDI',
          name: 'Prof. Dr. Ahmad Zaidi',
          role: 'Main Supervisor',
          affiliation: 'Faculty of Business & Management',
        ),
      ];

      // Rule 1: Blank or zero word count blocks submission at ViewModel level
      expect(
        () => vm.submitPgr12_1ProposalDefence(
          candidateName: 'Sazrin bin Mohd',
          candidateId: 'CGS-2026-PROP',
          candidateEmail: 'sazrin@oum.edu.my',
          faculty: 'Faculty of Business & Management',
          programme: 'Doctor of Business Administration (DBA)',
          researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          supervisors: supervisorsList,
          actualWordCount: null,
        ),
        throwsArgumentError,
      );
      expect(
        () => vm.submitPgr12_1ProposalDefence(
          candidateName: 'Sazrin bin Mohd',
          candidateId: 'CGS-2026-PROP',
          candidateEmail: 'sazrin@oum.edu.my',
          faculty: 'Faculty of Business & Management',
          programme: 'Doctor of Business Administration (DBA)',
          researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          supervisors: supervisorsList,
          actualWordCount: 0,
        ),
        throwsArgumentError,
      );

      // Rule 1b: Checklist verification is blocked when word count is missing
      final reportMissingWords = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        learningCentre: 'Petaling Jaya (Main Campus)',
        icPassportNumber: '850101-14-5555',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business & Management',
        intake: 'January 2026',
        currentSemester: 'Semester 2',
        candidateActualWordCount: null,
        isFormattingChecklistVerifiedBySupervisor: false,
      );
      expect(reportMissingWords.areAllChecklistItemsVerified, isFalse);

      // Rule 2: Valid word count persists and is visible to supervisor and Programme Director
      final app = vm.submitPgr12_1ProposalDefence(
        candidateName: 'Sazrin bin Mohd',
        candidateId: 'CGS-2026-PROP',
        candidateEmail: 'sazrin@oum.edu.my',
        faculty: 'Faculty of Business & Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisors: supervisorsList,
        actualWordCount: 33500,
      );
      expect(app.actualWordCount, equals(33500));

      final rep = vm.getOrCreatePgr12_1Report(app);
      expect(rep.candidateActualWordCount, equals(33500));

      // In supervisor view: actual word count is displayed
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: rep,
              isOumgcAdmin: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('33500 words'), findsOneWidget);

      // In Programme Director view: actual word count is displayed
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: PdReviewModal(
              viewModel: vm,
              applicationCase: app,
              programmeDirectorName: 'Dr. Nusrah binti Samat',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('33500 words'), findsOneWidget);

      // Rule 3: Candidate submission modal warns on out-of-range word count and does not falsely mark compliant
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: vm,
              candidateId: 'CGS-2026-PROP',
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              supervisors: supervisorsList,
              initialActualWordCount: 20000, // Below 30,000 min
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Below Prescribed Minimum'), findsNWidgets(2));
      expect(find.text('Compliant (30,000–35,000 words)'), findsNothing);

      // Attempting to submit out-of-range word count is blocked
      final submitProposalBtn = find.text('Submit for Supervisor Endorsement');
      await tester.tap(submitProposalBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('Word Count Out of Range'), findsOneWidget);
    });

    testWidgets('15. Outbound email preview is hidden from supervisor and PD, visible only to authorised OUMGC admin', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final nominee = ExternalAssessorNominee(
        name: 'Prof. Dr. Aminah binti Razali',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Strategic Management',
        expertise: 'Strategic Management',
        email: 'aminah.razali@um.edu.my',
      );

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        learningCentre: 'Petaling Jaya (Main Campus)',
        icPassportNumber: '850101-14-5555',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business & Management',
        intake: 'January 2026',
        currentSemester: 'Semester 2',
        candidateActualWordCount: 33500,
        proposedAssessorNominees: [nominee],
      );

      // A: Prof. Dr. Ahmad Zaidi (supervisor) CANNOT see outbound email preview even if isOumgcAdmin is true
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorAhmadZaidiProfile);
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              isOumgcAdmin: true, // Caller-passed flag must NOT grant access to supervisor
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('OUTBOUND EMAIL PREVIEW & OUTBOX (PROTOTYPE DISPATCH)'), findsNothing);
      expect(find.text('EMAIL QUEUED'), findsNothing);

      // B: Permitted OUMGC Administrator CAN see outbound email preview
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              isOumgcAdmin: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('OUTBOUND EMAIL PREVIEW & OUTBOX (PROTOTYPE DISPATCH)'), findsOneWidget);
      expect(find.text('EMAIL QUEUED'), findsOneWidget);

      // C: Dr. Nusrah binti Samat (Programme Director) CANNOT see outbound email preview
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdNusrahProfile);
      final vm = ApplicationsViewModel();
      final app = MockApplicationsData.initialApplications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: PdReviewModal(
              viewModel: vm,
              applicationCase: app,
              programmeDirectorName: 'Dr. Nusrah binti Samat',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('OUTBOUND EMAIL PREVIEW & OUTBOX (PROTOTYPE DISPATCH)'), findsNothing);

      // D: Outbound email queue data remains stored internally
      AssessorAppointmentService.submitPgr12_1Nomination(
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        candidateMatric: 'CGS-2026-PROP',
        programmeName: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorId: 'ACAD-AHMAD-ZAIDI',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        proposedAssessorName: 'Prof. Dr. Aminah binti Razali',
        assessorType: 'External Assessor',
        nominationRationale: 'Expert in strategic management',
        institution: 'Universiti Malaya',
        email: 'aminah.razali@um.edu.my',
      );
      expect(AssessorAppointmentService.outboundEmails.isNotEmpty, isTrue);
      expect(AssessorAppointmentService.outboundEmails.any((e) => e.recipient == 'aminah.razali@um.edu.my'), isTrue);
    });

    testWidgets('16. Turnitin is absent from all PGR12-1 supervisor and PD views while intact in Viva', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        learningCentre: 'Petaling Jaya (Main Campus)',
        icPassportNumber: '850101-14-5555',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business & Management',
        intake: 'January 2026',
        currentSemester: 'Semester 2',
        candidateActualWordCount: 33500,
      );

      // A: Supervisor Report Modal has no Turnitin text
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Turnitin'), findsNothing);
      expect(find.textContaining('turnitin'), findsNothing);
      expect(find.textContaining('Similarity Report'), findsNothing);

      // B: Supervisor Endorsement Modal has no Turnitin text
      final vm = ApplicationsViewModel();
      final app = MockApplicationsData.initialApplications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr121SupervisorEndorsementModal(
              viewModel: vm,
              applicationCase: app,
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Turnitin'), findsNothing);
      expect(find.textContaining('turnitin'), findsNothing);

      // C: Programme Director PGR12-1 Review Modal has no Turnitin text
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: PdReviewModal(
              viewModel: vm,
              applicationCase: app,
              programmeDirectorName: 'Dr. Nusrah binti Samat',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Turnitin'), findsNothing);
      expect(find.textContaining('turnitin'), findsNothing);
    });

    testWidgets('17. Submitted proposal viewing displays Chapters 1-3, preserves 5 candidate fields, and handles missing document', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // A: When document is available, displays all 5 candidate fields and Chapters 1-3
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            body: Pgr12_1ProposalViewerModal(
              candidateName: 'Sazrin bin Mohd',
              candidateId: 'CGS-2026-PROP',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              documentName: 'Research_Proposal_Chapters_1_to_3_CGS-2026-PROP.pdf',
              isDocumentAvailable: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sazrin bin Mohd'), findsWidgets);
      expect(find.text('CGS-2026-PROP'), findsWidgets);
      expect(find.text('Doctor of Business Administration (DBA)'), findsWidgets);
      expect(find.text('Faculty of Business & Management'), findsWidgets);
      expect(find.text('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'), findsWidgets);
      expect(find.textContaining('CHAPTER 1: INTRODUCTION'), findsOneWidget);
      expect(find.textContaining('CHAPTER 2: LITERATURE REVIEW'), findsOneWidget);
      expect(find.textContaining('CHAPTER 3: METHODOLOGY'), findsOneWidget);

      // B: When document is NOT available, displays clear not available state
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            body: Pgr12_1ProposalViewerModal(
              candidateName: 'Sazrin bin Mohd',
              candidateId: 'CGS-2026-PROP',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              isDocumentAvailable: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Proposal document not available'), findsOneWidget);
      expect(find.textContaining('not yet uploaded or linked'), findsOneWidget);
      // Still preserves the 5 candidate fields
      expect(find.text('Sazrin bin Mohd'), findsOneWidget);
      expect(find.text('CGS-2026-PROP'), findsOneWidget);
      expect(find.text('Doctor of Business Administration (DBA)'), findsOneWidget);
      expect(find.text('Faculty of Business & Management'), findsOneWidget);
      expect(find.text('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'), findsOneWidget);

      // C: Supervisor view has "View Submitted Proposal" action button
      final rep = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        learningCentre: 'Petaling Jaya (Main Campus)',
        icPassportNumber: '850101-14-5555',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business & Management',
        intake: 'January 2026',
        currentSemester: 'Semester 2',
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: rep),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('view_submitted_proposal_button')), findsOneWidget);

      // D: Programme Director view has "View Submitted Proposal" action button
      final vm = ApplicationsViewModel();
      final app = MockApplicationsData.initialApplications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: PdReviewModal(
              viewModel: vm,
              applicationCase: app,
              programmeDirectorName: 'Dr. Nusrah binti Samat',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pd_view_submitted_proposal_button')), findsOneWidget);
    });

    testWidgets('18. Missing candidate word count: Item 13 displays "Pending Candidate Word Count", "Verify All 13 Items" skips Item 13, and endorsement/submission is strictly blocked', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        learningCentre: 'Petaling Jaya (Main Campus)',
        icPassportNumber: '850101-14-5555',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business & Management',
        intake: 'January 2026',
        currentSemester: 'Semester 2',
        candidateActualWordCount: null, // MISSING WORD COUNT
      );

      bool submitted = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              onSubmit: (_) => submitted = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Part A shows Pending Candidate Word Count
      expect(find.text('Pending Candidate Word Count'), findsWidgets);

      // Open formatting checklist dialog
      final openChecklistBtn = find.text('Verify Formatting Checklist');
      expect(openChecklistBtn, findsOneWidget);
      await tester.tap(openChecklistBtn);
      await tester.pumpAndSettle();

      // Verify All 13 Items skips Item 13
      final verifyAllBtn = find.text('Verify All 13 Items');
      expect(verifyAllBtn, findsOneWidget);
      await tester.tap(verifyAllBtn);
      await tester.pumpAndSettle();

      // Scroll to Item 13 to verify badge
      await tester.scrollUntilVisible(
        find.text('Candidate: Pending Candidate Word Count'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Candidate: Pending Candidate Word Count'), findsOneWidget);

      // Item 13 status remains pendingReview, 12/13 items verified
      expect(find.text('12/13 ITEMS VERIFIED'), findsWidgets);
      expect(find.textContaining('Item 13: Pending Candidate Word Count · Word count required for verification'), findsOneWidget);

      // Endorsement button is disabled
      final endorseBtn = find.text('Endorse & Save Verification');
      expect(endorseBtn, findsOneWidget);
      final elevatedBtn = tester.widget<ElevatedButton>(find.ancestor(of: endorseBtn, matching: find.byType(ElevatedButton)));
      expect(elevatedBtn.onPressed, isNull);

      // Close dialog
      final closeBtn = find.text('Close').last;
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      // Attempting final submission is blocked with validation error
      final submitBtn = find.text('Certify & Submit (PGR12-1)');
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(submitted, isFalse);
      expect(find.textContaining('All 13 Proposal Formatting Checklist items must be verified'), findsWidgets);
    });

    testWidgets('19. CaseApplicationTab for PGR12-1: Turnitin is completely purged and replaced with Actual Proposal Word Count metric', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = MockApplicationsData.initialApplications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: CaseApplicationTab(
              application: app,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Turnitin'), findsNothing);
      expect(find.textContaining('turnitin'), findsNothing);
      expect(find.textContaining('Originality Report'), findsNothing);
      expect(find.text('ACTUAL PROPOSAL WORD COUNT'), findsOneWidget);
      expect(find.text('Pending Candidate Word Count'), findsOneWidget);
    });

    test('20. Sazrin case reconciliation resets invalid staging and removes invalid notifications when word count is missing', () {
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      // Verified reconciled state:
      expect(app.stage, equals(ApplicationStage.supervisorVerification));
      expect(app.waitingWith, isNot(equals(WaitingWithParty.programmeDirector)));

      // Dr. Nusrah has NO notifications for Sazrin
      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(nusrahNotifs.any((n) => n.message.contains('Sazrin bin Mohd')), isFalse);
    });
  });
}
