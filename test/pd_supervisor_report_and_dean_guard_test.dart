import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/programme_director/views/widgets/pd_review_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/models/supervision_capacity_policy.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_2_supervisor_report_modal.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/canonical/registries/organisational_assignment_resolver.dart';
import 'package:orbit_platform/canonical/registries/programme_registry.dart';
import 'package:orbit_platform/features/candidate/data/academic_directory_repository.dart';
import 'package:orbit_platform/canonical/models/supervision_models.dart';
import 'package:orbit_platform/canonical/services/supervision_resolver.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/shared/shell/orbit_sidebar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PO Correction: Programme Director Dossier, Supervisor Reports, and Dean Routing', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdProfile);
      viewModel = ApplicationsViewModel();
    });

    tearDown(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdProfile);
      viewModel.dispose();
    });

    // =========================================================================
    // 1. CONFIRM APPLICATION IDENTIFIERS & SUPERVISOR BINDING
    // =========================================================================
    test('1. Application identifiers trace accurately: APP-2026-0109 mapped to ORB-PGR12-2026-098 with Prof. Dr. Tan Chong Hin as Main Supervisor', () {
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0109');

      // Internal Record ID
      expect(app.id, equals('APP-2026-0109'));
      // Displayed Application Reference
      expect(app.orbitCaseRef, equals('ORB-PGR12-2026-098'));
      // Candidate particulars
      expect(app.candidateName, equals('Lee Mei Ling'));
      expect(app.candidateId, equals('STAFF-2020-044'));
      expect(app.programme, equals('PhD in Information Technology'));
      expect(app.faculty, equals('Faculty of Technology & Applied Sciences'));
      expect(app.isStaffCandidate, isTrue);
      // PO Correction 2 & 3: Staff status alone must not trigger Dean routing
      // Missing supervisor report leaves case with supervisor
      expect(app.stage, equals(ApplicationStage.supervisorVerification));
      expect(app.waitingWith, equals(WaitingWithParty.supervisor));
      expect(app.readiness, equals(ReadinessStatus.actionRequired));

      // PO Correction 1: Bound supervisory appointment
      expect(app.supervisors, isNotEmpty);
      final mainSup = app.supervisors.firstWhere((s) => s.role.toLowerCase().contains('main'));
      expect(mainSup.name, equals('Prof. Dr. Tan Chong Hin'));
      expect(mainSup.role, equals('Main Supervisor'));
      // Distinguish supervisor from proposed external assessor
      expect(app.nominees, isNotEmpty);
      final assessor = app.nominees.first;
      expect(assessor.name, equals('Prof. Dr. Vikram Nair'));
      expect(assessor.name, isNot(equals(mainSup.name)));
    });

    // =========================================================================
    // 2. ENFORCE COMPLETED-APPLICATION ENTRY TO PD ACTION CENTRE
    // =========================================================================
    test('2. Incomplete upstream application (Lee Mei Ling) is excluded from all PD Action Centre lists and decision actions are blocked', () {
      final assignedProgrammes = [
        'Doctor of Philosophy (Education)',
        'PhD in Education',
        'PhD in Information Technology',
      ];

      // Excluded from all PD Programme Cases list
      final pdProgrammeApps = viewModel.getApplicationsForProgrammeDirector(assignedProgrammes);
      expect(
        pdProgrammeApps.any((a) => a.id == 'APP-2026-0109'),
        isFalse,
        reason: 'Incomplete upstream case missing supervisor report must be excluded from All Programme Cases.',
      );

      // Excluded from pending actionable queue
      final pendingApps = viewModel.getPendingPdActions(assignedProgrammes);
      expect(
        pendingApps.any((a) => a.id == 'APP-2026-0109'),
        isFalse,
        reason: 'Incomplete upstream case missing supervisor report must be excluded from Pending My Decision.',
      );

      // Eligibility predicate directly returns false
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0109');
      expect(
        viewModel.isApplicationEligibleForPdActionCentre(app, pdAssignedProgrammes: assignedProgrammes),
        isFalse,
      );

      final originalStage = app.stage;
      final originalWaitingWith = app.waitingWith;
      final originalReadiness = app.readiness;
      final originalTimelineCount = app.timeline.length;

      // Attempt PD endorsement -> must return false and make zero mutations
      final endorseResult = viewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Assoc. Prof. Dr. David Wong',
        comments: 'Attempting PD endorsement on incomplete upstream case',
      );
      expect(endorseResult, isFalse);

      // Attempt PD return -> must make zero mutations
      viewModel.returnByProgrammeDirector(
        app.id,
        endorserName: 'Assoc. Prof. Dr. David Wong',
        reason: 'Attempting PD return on incomplete upstream case',
      );

      // Attempt PD reject -> must make zero mutations
      viewModel.rejectByProgrammeDirector(
        app.id,
        endorserName: 'Assoc. Prof. Dr. David Wong',
        reason: 'Attempting PD rejection on incomplete upstream case',
      );

      final checkApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0109');
      expect(checkApp.stage, equals(originalStage));
      expect(checkApp.waitingWith, equals(originalWaitingWith));
      expect(checkApp.readiness, equals(originalReadiness));
      expect(checkApp.timeline.length, equals(originalTimelineCount));
    });

    // =========================================================================
    // 3. UI RENDERS INCOMPLETE UPSTREAM BANNER, APPOINTMENTS & LOCKS ACTIONS
    // =========================================================================
    testWidgets('3. UI renders Incomplete Upstream banner, appointed supervisors, and locks PD review modal actions', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0109');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdReviewModal(
              viewModel: viewModel,
              applicationCase: app,
              programmeDirectorName: 'Prof. Dr. David Wong',
              programmeDirectorProgramme: 'PhD in Information Technology',
              authorizedProgrammes: const ['PhD in Information Technology'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Incomplete Upstream Application banner is rendered
      expect(find.text('Incomplete Upstream Application'), findsOneWidget);
      expect(find.text('Action Locked'), findsOneWidget);

      // Verify appointed supervisory committee displays Prof. Dr. Tan Chong Hin
      expect(find.text('APPOINTED SUPERVISORY COMMITTEE'), findsOneWidget);
      expect(find.text('Prof. Dr. Tan Chong Hin'), findsWidgets);
      expect(find.text('Main Supervisor'), findsWidgets);
      // Active persona is not substituted as supervisor
      expect(find.text('Prof. Dr. David Wong (Main Supervisor)'), findsNothing);

      // Verify action buttons are present and disabled/locked
      final endorseButtonFinder = find.widgetWithText(ElevatedButton, 'Incomplete Upstream Prerequisites');
      expect(endorseButtonFinder, findsOneWidget);
      final endorseButton = tester.widget<ElevatedButton>(endorseButtonFinder);
      expect(endorseButton.onPressed, isNull, reason: 'Endorsement must be disabled when upstream incomplete');

      final returnButtonFinder = find.widgetWithText(OutlinedButton, 'Return for Clarification');
      expect(returnButtonFinder, findsOneWidget);
      final returnButton = tester.widget<OutlinedButton>(returnButtonFinder);
      expect(returnButton.onPressed, isNull, reason: 'Return must be disabled when upstream incomplete');

      final notApproveButtonFinder = find.widgetWithText(OutlinedButton, 'Not Approve');
      expect(notApproveButtonFinder, findsOneWidget);
      final notApproveButton = tester.widget<OutlinedButton>(notApproveButtonFinder);
      expect(notApproveButton.onPressed, isNull, reason: 'Not Approve must be disabled when upstream incomplete');
    });

    testWidgets('3b. Genuinely conflicted case (APP-2026-0108) preserves Faculty Dean routing and action locking', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // APP-2026-0108: Faridah Binti Ali, where Prof. Dr. David Wong is Main Supervisor
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0108');
      expect(app.waitingWith, equals(WaitingWithParty.facultyDean));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdReviewModal(
              viewModel: viewModel,
              applicationCase: app,
              programmeDirectorName: 'Prof. Dr. David Wong',
              programmeDirectorProgramme: 'Doctor of Philosophy (Science)',
              authorizedProgrammes: const ['Doctor of Philosophy (Science)'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Awaiting Faculty Dean Review'), findsWidgets);
      expect(find.text('Dean Authority Active'), findsOneWidget);
    });

    // =========================================================================
    // 4. SUPERVISOR REPORT BINDING & PROGRAMME SCOPING (VIEW-MODEL LAYER)
    // =========================================================================
    test('4. Supervisor reports bind to exact application and enforce programme authority scoping', () {
      final authorizedProgrammes = ['Doctor of Philosophy (Education)', 'PhD in Education'];

      // Create and save submitted PGR12-1 report for an authorized application
      final pgr12_1Report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST-01',
        applicationId: 'APP-2026-0103',
        candidateId: 'CGS-2021-4412',
        candidateName: 'Siti Sarah Binti Mansor',
        programme: 'PhD in Education',
        learningCentre: 'Petaling Jaya',
        icPassportNumber: '890101-14-5566',
        intake: 'May 2021',
        currentSemester: 'Semester 6',
        researchTitle: 'Developing a Hybrid Microlearning Pedagogical Framework',
        supervisorName: 'Prof. Dr. Rosli Mohamad',
        supervisorAffiliation: 'Faculty of Education',
        overallAssessment: 'Exceptional proposal readiness and sound research design.',
        problemStatementObjectives: 'Problem statement is well articulated with distinct research questions.',
        literatureReview: 'Comprehensive synthesis of relevant Malaysian TVET literature.',
        methodology: 'Robust sequential explanatory mixed-methods methodology.',
        overallPresentation: 'Meets formatting standards with high academic quality.',
        otherComments: 'Recommended without reservation.',
        certification: Pgr12_1ReadinessCertification.satisfactoryReady,
        resubmissionVersion: 1,
        isDraft: false,
        submittedAt: DateTime(2026, 8, 8, 14, 30),
        digitalSignature: 'Verified by Prof. Dr. Rosli Mohamad (Faculty of Education)',
      );

      viewModel.saveSupervisorPgr12_1Draft(pgr12_1Report);

      // Access by authorized PD -> returns complete submitted report
      final fetchedForPd = viewModel.getSubmittedPgr12_1ReportForPd(
        caseId: 'APP-2026-0103',
        pdAssignedProgrammes: authorizedProgrammes,
      );
      expect(fetchedForPd, isNotNull);
      expect(fetchedForPd!.applicationId, equals('APP-2026-0103'));
      expect(fetchedForPd.candidateName, equals('Siti Sarah Binti Mansor'));
      expect(fetchedForPd.overallAssessment, equals('Exceptional proposal readiness and sound research design.'));
      expect(fetchedForPd.isDraft, isFalse);
      expect(fetchedForPd.submittedAt, isNotNull);
      expect(fetchedForPd.resubmissionVersion, equals(1));

      // Access by unauthorized PD (programme mismatch) -> returns null
      final unauthorizedFetch = viewModel.getSubmittedPgr12_1ReportForPd(
        caseId: 'APP-2026-0103',
        pdAssignedProgrammes: ['Master of Business Administration'],
      );
      expect(unauthorizedFetch, isNull, reason: 'Out-of-scope PD must not be granted access');

      // Draft report must not be accessible as submitted report
      final draftReport = Pgr12_1SupervisorReport(
        id: 'PGR12-1-DRAFT-01',
        applicationId: 'APP-2026-0104',
        candidateId: 'CGS-2023-1109',
        candidateName: 'Grace Wong Ling',
        programme: 'PhD in Education',
        learningCentre: 'Petaling Jaya',
        icPassportNumber: '920304-10-5544',
        intake: 'January 2023',
        currentSemester: 'Semester 3',
        researchTitle: 'Telehealth Clinical Outcomes',
        supervisorName: 'Assoc. Prof. Dr. Faridah Yusof',
        supervisorAffiliation: 'Faculty of Technology & Applied Sciences',
        isDraft: true, // draft
      );
      viewModel.saveSupervisorPgr12_1Draft(draftReport);

      final draftFetch = viewModel.getSubmittedPgr12_1ReportForPd(
        caseId: 'APP-2026-0104',
        pdAssignedProgrammes: authorizedProgrammes,
      );
      expect(draftFetch, isNull, reason: 'Draft supervisor reports must not be accessible to PD as submitted reports');
    });

    test('5. Supervisor PGR12-2 Viva recommendations bind to exact application and support scoping', () {
      final authorizedProgrammes = ['PhD in Business Administration'];

      final pgr12_2Report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-TEST-01',
        applicationId: 'APP-2026-0106',
        candidateId: 'CGS-2020-3321',
        candidateName: 'Kavitha A/P Subramaniam',
        programme: 'PhD in Business Administration',
        researchTitle: 'Cognitive Load and Digital Textbook Design in Secondary STEM',
        supervisorName: 'Assoc. Prof. Dr. David Wong',
        supervisorAffiliation: 'Faculty of Business & Management',
        overallAssessment: 'Dissertation represents substantial original contribution.',
        certification: Pgr12_2ReadinessCertification.satisfactoryReady,
        isDraft: false,
        submittedAt: DateTime(2026, 8, 12, 10, 0),
        digitalSignature: 'Verified by Assoc. Prof. Dr. David Wong',
        resubmissionVersion: 1,
      );

      viewModel.saveSupervisorPgr12_2Draft(pgr12_2Report);

      final fetched = viewModel.getSubmittedPgr12_2ReportForPd(
        caseId: 'APP-2026-0106',
        pdAssignedProgrammes: authorizedProgrammes,
      );
      expect(fetched, isNotNull);
      expect(fetched!.applicationId, equals('APP-2026-0106'));
      expect(fetched.candidateName, equals('Kavitha A/P Subramaniam'));
      expect(fetched.overallAssessment, equals('Dissertation represents substantial original contribution.'));
      expect(fetched.certification, equals(Pgr12_2ReadinessCertification.satisfactoryReady));

      // Unauthorized scoping
      final outOfScope = viewModel.getSubmittedPgr12_2ReportForPd(
        caseId: 'APP-2026-0106',
        pdAssignedProgrammes: ['PhD in Information Technology'],
      );
      expect(outOfScope, isNull);
    });

    // =========================================================================
    // 5. READ-ONLY VIEWER AND EMPTY STATE IN PD ACTION CENTRE (WIDGET LAYER)
    // =========================================================================
    testWidgets('6. Unsubmitted report shows accurate "Supervisor report not yet submitted" state', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // APP-2026-0109 has no supervisor report submitted
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0109');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdReviewModal(
              viewModel: viewModel,
              applicationCase: app,
              programmeDirectorName: 'Assoc. Prof. Dr. David Wong',
              programmeDirectorProgramme: 'PhD in Information Technology',
              authorizedProgrammes: const ['PhD in Information Technology'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the button "View Supervisor’s PGR12-1 Report"
      final buttonFinder = find.widgetWithText(OutlinedButton, 'View Supervisor’s PGR12-1 Report');
      expect(buttonFinder, findsOneWidget);

      await tester.ensureVisible(buttonFinder);
      await tester.pumpAndSettle();
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      // Verify that the accurate "Supervisor report not yet submitted" modal is presented
      expect(find.text('Supervisor report not yet submitted'), findsWidgets);
      expect(
        find.textContaining('No completed and certified PGR12-1 Proposal Defence Supervisor Report has been submitted'),
        findsOneWidget,
      );
      expect(find.textContaining('Lee Mei Ling'), findsWidgets);
      expect(find.textContaining('ORB-PGR12-2026-098'), findsWidgets);
    });

    testWidgets('7. Submitted PGR12-1 report opens in scrollable read-only viewer for Programme Director', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0103');

      // Seed a completed submitted report
      final submittedReport = Pgr12_1SupervisorReport(
        id: 'PGR12-1-0103',
        applicationId: 'APP-2026-0103',
        candidateId: app.candidateId,
        candidateName: app.candidateName,
        programme: app.programme,
        learningCentre: 'Petaling Jaya',
        icPassportNumber: '890101-14-5566',
        intake: 'May 2021',
        currentSemester: 'Semester 6',
        researchTitle: app.titleControl.activeTitle,
        supervisorName: 'Prof. Dr. Rosli Mohamad',
        supervisorAffiliation: 'Faculty of Education',
        overallAssessment: 'Fully ready for Proposal Defence.',
        problemStatementObjectives: 'Sound and rigorous objectives.',
        literatureReview: 'Exhaustive literature review.',
        methodology: 'Solid empirical methodology.',
        overallPresentation: 'Excellent formatting adherence.',
        otherComments: 'Full endorsement.',
        certification: Pgr12_1ReadinessCertification.satisfactoryReady,
        isDraft: false,
        submittedAt: DateTime(2026, 8, 8, 14, 30),
        digitalSignature: 'Verified by Prof. Dr. Rosli Mohamad',
      );
      viewModel.saveSupervisorPgr12_1Draft(submittedReport);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdReviewModal(
              viewModel: viewModel,
              applicationCase: app,
              programmeDirectorName: 'Assoc. Prof. Dr. David Wong',
              programmeDirectorProgramme: 'PhD in Education',
              authorizedProgrammes: const ['Doctor of Philosophy (Education)', 'PhD in Education'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final buttonFinder = find.widgetWithText(OutlinedButton, 'View Supervisor’s PGR12-1 Report');
      expect(buttonFinder, findsOneWidget);

      await tester.ensureVisible(buttonFinder);
      await tester.pumpAndSettle();
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      // Expect Pgr12_1SupervisorReportModal opened in read-only mode
      expect(find.byType(Pgr12_1SupervisorReportModal), findsOneWidget);
      expect(find.text('Fully ready for Proposal Defence.'), findsOneWidget);
      expect(find.text('Sound and rigorous objectives.'), findsOneWidget);
      expect(find.text('Prof. Dr. Rosli Mohamad'), findsWidgets);

      // Verify no Submit button is available in read-only mode
      expect(find.text('Certify & Submit PGR12-1'), findsNothing);
      expect(find.text('Save Draft'), findsNothing);
    });

    testWidgets('8. Submitted PGR12-2 recommendation opens in scrollable read-only viewer for Programme Director', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0106');

      // Seed a completed submitted PGR12-2 recommendation
      final submittedReport = Pgr12_2SupervisorReport(
        id: 'PGR12-2-0106',
        applicationId: 'APP-2026-0106',
        candidateId: app.candidateId,
        candidateName: app.candidateName,
        programme: app.programme,
        researchTitle: app.titleControl.activeTitle,
        supervisorName: 'Assoc. Prof. Dr. David Wong',
        supervisorAffiliation: 'Faculty of Business & Management',
        overallAssessment: 'Exceptional dissertation quality suitable for Viva Voce.',
        problemStatementObjectives: 'Flawless problem framing.',
        literatureReview: 'Outstanding synthesis of literature.',
        methodology: 'Empirically sound methodology.',
        findingsAndDiscussion: 'Compelling findings and discussion.',
        overallPresentation: 'Strict APA 7th edition formatting.',
        otherComments: 'Recommended without reservations.',
        certification: Pgr12_2ReadinessCertification.satisfactoryReady,
        isDraft: false,
        submittedAt: DateTime(2026, 8, 12, 11, 0),
        digitalSignature: 'Verified by Assoc. Prof. Dr. David Wong',
      );
      viewModel.saveSupervisorPgr12_2Draft(submittedReport);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdReviewModal(
              viewModel: viewModel,
              applicationCase: app,
              programmeDirectorName: 'Assoc. Prof. Dr. David Wong',
              programmeDirectorProgramme: 'PhD in Business Administration',
              authorizedProgrammes: const ['PhD in Business Administration'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final buttonFinder = find.widgetWithText(OutlinedButton, 'View Supervisor’s PGR12-2 Recommendation');
      expect(buttonFinder, findsOneWidget);

      await tester.ensureVisible(buttonFinder);
      await tester.pumpAndSettle();
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      // Expect Pgr12_2SupervisorReportModal opened in read-only mode
      expect(find.byType(Pgr12_2SupervisorReportModal), findsOneWidget);
      expect(find.text('Exceptional dissertation quality suitable for Viva Voce.'), findsOneWidget);
      expect(find.text('Flawless problem framing.'), findsOneWidget);

      // Verify no Submit button is available in read-only mode
      expect(find.text('Certify & Submit PGR12-2'), findsNothing);
      expect(find.text('Save Draft'), findsNothing);
    });

    // =========================================================================
    // 6. EXACT SUBMISSION-CYCLE BINDING & PERSISTENCE IMMUTABILITY
    // =========================================================================
    test('9. Exact cycle/version binding prevents previous-cycle or mismatched reports from appearing as current', () {
      final authorizedProgrammes = ['PhD in Education'];

      // App APP-2026-0103 has resubmissionVersion = 1 by default
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0103');
      expect(app.resubmissionVersion, equals(1));

      // 9a. Save a previous cycle report (version 0 or version 99)
      final previousCycleReport = Pgr12_1SupervisorReport(
        id: 'PGR12-1-CYCLE-OLD',
        applicationId: 'APP-2026-0103',
        candidateId: app.candidateId,
        candidateName: app.candidateName,
        programme: app.programme,
        learningCentre: 'Main Campus',
        icPassportNumber: '890101-14-5566',
        intake: 'May 2021',
        currentSemester: 'Semester 6',
        researchTitle: app.titleControl.approvedTitle,
        supervisorName: 'Prof. Dr. Previous Supervisor',
        supervisorAffiliation: 'Faculty of Education',
        certification: Pgr12_1ReadinessCertification.satisfactoryReady,
        isDraft: false,
        resubmissionVersion: 0, // Old cycle
      );
      viewModel.saveSupervisorPgr12_1Draft(previousCycleReport);

      // Retrieval for current cycle (version 1) must NOT return the previous cycle's report
      final oldReportFetch = viewModel.getSubmittedPgr12_1ReportForPd(
        caseId: 'APP-2026-0103',
        pdAssignedProgrammes: authorizedProgrammes,
      );
      expect(oldReportFetch, isNull, reason: 'Previous-cycle report must not be returned for current cycle');

      // 9b. Same for PGR12-2: verify previous-cycle version mismatch rejection
      final appViva = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0106');
      final oldVivaReport = Pgr12_2SupervisorReport(
        id: 'PGR12-2-CYCLE-OLD',
        applicationId: 'APP-2026-0106',
        candidateId: appViva.candidateId,
        candidateName: appViva.candidateName,
        programme: appViva.programme,
        researchTitle: appViva.titleControl.approvedTitle,
        supervisorName: 'Assoc. Prof. Dr. David Wong',
        supervisorAffiliation: 'Faculty of Technology & Applied Sciences',
        certification: Pgr12_2ReadinessCertification.satisfactoryReady,
        isDraft: false,
        resubmissionVersion: 0, // Mismatched cycle
      );
      viewModel.saveSupervisorPgr12_2Draft(oldVivaReport);

      final oldVivaFetch = viewModel.getSubmittedPgr12_2ReportForPd(
        caseId: 'APP-2026-0106',
        pdAssignedProgrammes: const ['PhD in Business Administration'],
      );
      expect(oldVivaFetch, isNull, reason: 'Previous-cycle Viva report must not be returned for current cycle');

      // 9c. Another application's report cannot appear
      final mismatchedAppReport = Pgr12_2SupervisorReport(
        id: 'PGR12-2-WRONG-APP',
        applicationId: 'APP-2026-9999', // Different ID
        candidateId: 'CGS-OTHER',
        candidateName: 'Other Student',
        programme: appViva.programme,
        researchTitle: 'Unrelated Title',
        supervisorName: 'Dr. Other',
        supervisorAffiliation: 'External',
        certification: Pgr12_2ReadinessCertification.satisfactoryReady,
        isDraft: false,
        resubmissionVersion: 1,
      );
      viewModel.saveSupervisorPgr12_2Draft(mismatchedAppReport);

      final wrongAppFetch = viewModel.getSubmittedPgr12_2ReportForPd(
        caseId: 'APP-2026-0106',
        pdAssignedProgrammes: const ['PhD in Business Administration'],
      );
      expect(wrongAppFetch, isNull, reason: 'Another application report must never be returned');
    });

    testWidgets('10. PGR12-2 modal displays all submitted comments, certifications, identity, version and guarantees read-only immutability', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final submittedReport = Pgr12_2SupervisorReport(
        id: 'PGR12-2-FULL-DISPLAY',
        applicationId: 'APP-2026-0106',
        candidateId: 'CGS-2020-3321',
        candidateName: 'Kavitha A/P Subramaniam',
        programme: 'PhD in Business Administration',
        learningCentre: 'Petaling Jaya Learning Centre',
        icPassportNumber: '920815-10-5544',
        intake: 'January 2020',
        currentSemester: 'Semester 8',
        researchTitle: 'Cognitive Load and Digital Textbook Design in Secondary STEM',
        supervisorName: 'Assoc. Prof. Dr. David Wong',
        supervisorAffiliation: 'Faculty of Technology & Applied Sciences',
        overallAssessment: 'SECTION 1: Rigorous doctoral contribution.',
        problemStatementObjectives: 'SECTION 2: Problem statement precisely aligned.',
        literatureReview: 'SECTION 3: Exhaustive critical synthesis.',
        methodology: 'SECTION 4: Explanatory mixed-methods design.',
        findingsAndDiscussion: 'SECTION 5: Significant practical and policy implications.',
        overallPresentation: 'SECTION 6: Flawless adherence to OUM formatting guidelines.',
        otherComments: 'SECTION 7: High independence and scholarly maturity.',
        certification: Pgr12_2ReadinessCertification.satisfactoryReady,
        isDraft: false,
        submittedAt: DateTime(2026, 9, 15, 14, 30),
        digitalSignature: 'Verified by Assoc. Prof. Dr. David Wong (FTAS)',
        resubmissionVersion: 2,
      );

      bool saveCalled = false;
      bool submitCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(
              report: submittedReport,
              isReadOnly: true,
              onSaveDraft: (_) => saveCalled = true,
              onSubmit: (_) => submitCalled = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Part A Candidate Information and Version
      expect(find.text('Kavitha A/P Subramaniam'), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. David Wong'), findsOneWidget);
      expect(find.text('Version 2'), findsAtLeastNWidgets(1));

      // Verify all 7 Part B Sections
      expect(find.text('SECTION 1: Rigorous doctoral contribution.'), findsOneWidget);
      expect(find.text('SECTION 2: Problem statement precisely aligned.'), findsOneWidget);
      expect(find.text('SECTION 3: Exhaustive critical synthesis.'), findsOneWidget);
      expect(find.text('SECTION 4: Explanatory mixed-methods design.'), findsOneWidget);
      expect(find.text('SECTION 5: Significant practical and policy implications.'), findsOneWidget);
      expect(find.text('SECTION 6: Flawless adherence to OUM formatting guidelines.'), findsOneWidget);
      expect(find.text('SECTION 7: High independence and scholarly maturity.'), findsOneWidget);

      // Verify certification Option 1
      expect(find.textContaining('[Option 1]', skipOffstage: false), findsOneWidget);

      // Verify buttons: Save Draft and Submit are NOT rendered
      expect(find.text('Save Draft'), findsNothing);
      expect(find.text('Certify & Submit PGR12-2'), findsNothing);

      // Tap Close button
      final closeFinder = find.widgetWithText(TextButton, 'Close');
      expect(closeFinder, findsOneWidget);
      await tester.tap(closeFinder);
      await tester.pumpAndSettle();

      // Verify no saves or mutations took place
      expect(saveCalled, isFalse);
      expect(submitCalled, isFalse);
      expect(submittedReport.overallAssessment, equals('SECTION 1: Rigorous doctoral contribution.'));
      expect(submittedReport.resubmissionVersion, equals(2));
    });

    testWidgets('11. PdReviewModal handles Dean-held case (APP-2026-0108) gracefully without unhandled exception and leaves state untouched', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Case APP-2026-0108 waiting with Faculty Dean due to conflict of interest
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0108');
      final originalStage = app.stage;
      final originalWaitingWith = app.waitingWith;
      final originalTimelineCount = app.timeline.length;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdReviewModal(
              viewModel: viewModel,
              applicationCase: app,
              programmeDirectorName: 'Prof. Dr. David Wong',
              programmeDirectorProgramme: 'Doctor of Philosophy (Science)',
              authorizedProgrammes: const ['Doctor of Philosophy (Science)'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // UI verifies Dean banner and disabled actions
      expect(find.textContaining('Awaiting Faculty Dean Review'), findsAtLeastNWidgets(1));

      final endorseButtonFinder = find.widgetWithText(ElevatedButton, 'Awaiting Faculty Dean Review');
      expect(endorseButtonFinder, findsOneWidget);
      final endorseButton = tester.widget<ElevatedButton>(endorseButtonFinder);
      expect(endorseButton.onPressed, isNull);

      // Verification that direct viewModel call safely rejects without throwing or mutating
      final result = viewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Prof. Dr. David Wong',
        comments: 'Direct test invocation',
      );
      expect(result, isFalse);

      final afterApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0108');
      expect(afterApp.stage, equals(originalStage));
      expect(afterApp.waitingWith, equals(originalWaitingWith));
      expect(afterApp.timeline.length, equals(originalTimelineCount));
    });

    // =========================================================================
    // 7. INTERNAL ACADEMIC PROFILE ACCESS, NOMINATION DISCOVERY & PRIVACY
    // =========================================================================
    test('12. Programme Director has accessible My Profile navigation and canonical academic profile', () {
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdFtasProfile);
      final sidebarItems = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.pdFtasProfile);

      final pdGroup = sidebarItems.firstWhere((g) => g.title == 'PROGRAMME DIRECTOR');
      final hasProfileItem = pdGroup.items.any((item) => item.id == 'academic_profile' && item.label == 'My Profile');
      expect(hasProfileItem, isTrue, reason: 'Programme Director must have an accessible My Profile entry in sidebar');

      // Canonical profile retrieval
      final davidProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. David Wong');
      expect(davidProfile.fullName, equals('David Wong'));
      expect(davidProfile.academicCategory, equals(AcademicCategory.regularInternalOum));
      expect(davidProfile.academicCategory.isInternal, isTrue);
      // Suppresses honorarium bank registration
      expect(davidProfile.academicCategory.requiresOrbitBankRegistration, isFalse);
      expect(davidProfile.academicCategory.paymentTreatment, equals(PaymentTreatment.salariedInternalDuty));
    });

    test('13. Nomination discovery view enforces privacy: strips IC, mobile, banking while exposing academic credentials', () {
      final davidProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. David Wong');
      expect(davidProfile.icPassportNumber, isNotEmpty);
      expect(davidProfile.mobilePhone, isNotEmpty);

      // Candidate discovery view (used for supervisor search, nomination discovery, review)
      final discoveryView = davidProfile.toCandidateDiscoveryView();

      // Restricted personal fields stripped
      expect(discoveryView.icPassportNumber, isEmpty, reason: 'IC/Passport must not be exposed in discovery');
      expect(discoveryView.mobilePhone, isEmpty, reason: 'Mobile phone must not be exposed in discovery');
      expect(discoveryView.officeAddress, isEmpty);
      expect(discoveryView.emergencyContactName, isEmpty);
      expect(discoveryView.paymentAccount, isNull, reason: 'Payment/bank details must not be exposed');
      expect(discoveryView.bankAccountHistory, isEmpty);
      expect(discoveryView.isMasked, isTrue);

      // Public academic credentials exposed
      expect(discoveryView.fullName, equals('David Wong'));
      expect(discoveryView.personalTitle, equals('Prof. Dr.'));
      expect(discoveryView.faculty, equals('Faculty of Technology & Applied Sciences'));
      expect(discoveryView.academicRank, equals('Professor'));
      expect(discoveryView.phdQualification, isNotNull);
      expect(discoveryView.researchInterests, isNotEmpty);
      expect(discoveryView.expertiseKeywords, isNotEmpty);
      expect(discoveryView.doctoralSupervisionCompleted, equals(9));
      expect(discoveryView.doctoralSupervisionOngoing, equals(0), reason: 'Reconciled to 0 active supervisees under PO clarification');
    });

    test('14. Supervision capacity policy enforces approved rank-capacity ratios', () {
      expect(AcademicRank.professor.maxActiveSupervision, equals(50));
      expect(AcademicRank.associateProfessor.maxActiveSupervision, equals(45));
      expect(AcademicRank.seniorLecturer.maxActiveSupervision, equals(40));
      expect(AcademicRank.lecturer.maxActiveSupervision, equals(20));

      // Reliable parsing without inventing numeric defaults
      expect(AcademicRank.tryParse('Professor')?.maxActiveSupervision, equals(50));
      expect(AcademicRank.tryParse('Assoc. Prof. Dr.')?.maxActiveSupervision, equals(45));
      expect(AcademicRank.tryParse('Senior Lecturer (Dr.)')?.maxActiveSupervision, equals(40));
      expect(AcademicRank.tryParse('Lecturer (Dr.)')?.maxActiveSupervision, equals(20));
      expect(AcademicRank.tryParse('Unknown Rank'), isNull);
    });

    test('15. Canonical programme authority resolution, candidate discovery & role eligibility filtering', () {
      // 15a. Candidate directory search finds David Wong
      final dirResults = AcademicDirectoryRepository.search(query: 'David Wong');
      expect(dirResults, isNotEmpty);
      final staffWong = dirResults.first;
      expect(staffWong.name, equals('Prof. Dr. David Wong'));
      expect(staffWong.academicRank, equals('Professor'));
      expect(staffWong.faculty, equals('Faculty of Technology & Applied Sciences'));
      expect(staffWong.isAvailable, isTrue);

      // 15b. Role-eligibility filtering: David Wong is internal OUM academic
      final davidProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. David Wong');
      expect(davidProfile.academicCategory.isInternal, isTrue);
      // External assessor nominee searches filter out internal academics
      expect(davidProfile.academicCategory.relationship == InstitutionalRelationship.external, isFalse);

      // 15c. Canonical Programme Authority & Alias Resolution
      final itProg = ProgrammeRegistry.resolveProgramme('PhD in Information Technology');
      expect(itProg, isNotNull);
      expect(itProg!.programmeId, equals('PRG-PHD-IT'));
      expect(itProg.owningFacultyId, equals('FAC-FCA'));

      // In canonical registry, PRG-PHD-IT PD is Dr. Hazalina Hashim (FAC-FCA), not David Wong
      final itPdId = OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-IT');
      expect(itPdId, equals(AcademicRegistry.drHazalinaHashim.academicId));
      expect(itPdId, isNot(equals('pd_david_wong')));

      // Unverified programmes (e.g. Engineering) return null and cannot grant authority
      final engProg = ProgrammeRegistry.resolveProgramme('Doctor of Philosophy (Engineering)');
      expect(engProg, isNull, reason: 'Unverified programme absent from canonical registry must resolve to null');

      // 15d. Personal supervisory appointments remain separate
      final app0108 = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0108');
      expect(app0108.supervisors, isNotEmpty);
    });

    // =========================================================================
    // 8. CONCRETE PROGRAMME AUTHORITY VERIFICATION: HAZALINA VS DAVID WONG
    // =========================================================================
    test('16. Concrete Programme Authority Verification: Dr. Hazalina (canonical PD) vs David Wong (supervisor) across complete/incomplete cases', () {
      final hazalinaId = AcademicRegistry.drHazalinaHashim.academicId;
      final davidId = 'pd_david_wong';
      final itProgrammes = ['Doctor of Philosophy (Information Technology)', 'PhD in Information Technology'];

      // -----------------------------------------------------------------------
      // Outcome 1: Complete PRG-PHD-IT application is accessible to Dr. Hazalina Hashim
      // -----------------------------------------------------------------------
      final completeItCase = ApplicationCase(
        id: 'APP-TEST-PHD-IT-COMPLETE',
        orbitCaseRef: 'ORB-PGR12-2026-IT99',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        candidateId: 'CGS-2024-IT99',
        candidateName: 'Tan Siew Ling',
        candidateEmail: 'siewling.tan@oum.edu.my',
        faculty: 'Faculty of Technology & Applied Sciences',
        programme: 'PhD in Information Technology',
        stage: ApplicationStage.facultyReview,
        readiness: ReadinessStatus.actionRequired,
        waitingWith: WaitingWithParty.programmeDirector,
        ownership: const CaseOwnership(
          team: 'OUMGC Academic Governance',
          primaryOwner: 'Prototype Staff A',
          backupOwner: 'Prototype Staff B',
        ),
        titleControl: const TitleControlData(
          approvedTitle: 'Scalable Cloud Architectures in Distributed Systems',
        ),
        ageDays: 5,
        submittedDate: '01 Oct 2026',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Tan Chong Hin',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
          ),
        ],
        nominees: const [
          ExaminerNominee(
            name: 'Prof. Dr. Vikram Nair',
            role: 'External Assessor',
            institution: 'Universiti Malaya',
            designation: 'Professor of Computer Science',
            qualification: 'PhD in Computer Science',
            expertise: 'Distributed Systems & Cloud Computing',
          ),
        ],
      );

      final itReport = Pgr12_1SupervisorReport(
        id: 'PGR12-1-IT-COMPLETE-REP',
        applicationId: completeItCase.id,
        candidateId: completeItCase.candidateId,
        candidateName: completeItCase.candidateName,
        programme: completeItCase.programme,
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'January 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Scalable Cloud Architectures in Distributed Systems',
        supervisorName: 'Prof. Dr. Tan Chong Hin',
        supervisorAffiliation: 'Faculty of Technology & Applied Sciences',
        overallAssessment: 'Exceptional proposal readiness and sound design.',
        certification: Pgr12_1ReadinessCertification.satisfactoryReady,
        isDraft: false,
        submittedAt: DateTime(2026, 10, 1, 10, 0),
        digitalSignature: 'Verified by Prof. Dr. Tan Chong Hin',
      );

      final isolatedVm = ApplicationsViewModel(
        initialData: [...viewModel.applications, completeItCase],
      );
      isolatedVm.saveSupervisorPgr12_1Draft(itReport);

      // Accessible to Dr. Hazalina Hashim
      final hazalinaList = isolatedVm.getApplicationsForProgrammeDirector(
        itProgrammes,
        academicName: 'Dr. Hazalina Hashim',
        academicId: hazalinaId,
      );
      expect(hazalinaList.any((a) => a.id == completeItCase.id), isTrue);

      final hazalinaPending = isolatedVm.getPendingPdActions(
        itProgrammes,
        academicName: 'Dr. Hazalina Hashim',
        academicId: hazalinaId,
      );
      expect(hazalinaPending.any((a) => a.id == completeItCase.id), isTrue);

      final hazalinaReport = isolatedVm.getSubmittedPgr12_1ReportForPd(
        caseId: completeItCase.id,
        pdAssignedProgrammes: itProgrammes,
        academicName: 'Dr. Hazalina Hashim',
        academicId: hazalinaId,
      );
      expect(hazalinaReport, isNotNull);
      expect(hazalinaReport!.overallAssessment, equals('Exceptional proposal readiness and sound design.'));

      // Endorsement succeeds for Dr. Hazalina
      final hazalinaEndorse = isolatedVm.endorseByProgrammeDirector(
        completeItCase.id,
        endorserName: 'Dr. Hazalina Hashim',
        academicId: hazalinaId,
        comments: 'Endorsed by canonical PD.',
      );
      expect(hazalinaEndorse, isTrue);

      // -----------------------------------------------------------------------
      // Outcome 2: Unavailable to David Wong in PD capacity; direct decision/report blocked without mutation
      // -----------------------------------------------------------------------
      // Fresh isolated VM with complete unendorsed case
      final isolatedVm2 = ApplicationsViewModel(
        initialData: [...viewModel.applications, completeItCase],
      );
      isolatedVm2.saveSupervisorPgr12_1Draft(itReport);

      final davidList = isolatedVm2.getApplicationsForProgrammeDirector(
        InstitutionConfig.pdFtasProfile.assignedProgrammes,
        academicName: 'Prof. Dr. David Wong',
        academicId: davidId,
      );
      expect(davidList.any((a) => a.id == completeItCase.id), isFalse);

      final davidPending = isolatedVm2.getPendingPdActions(
        InstitutionConfig.pdFtasProfile.assignedProgrammes,
        academicName: 'Prof. Dr. David Wong',
        academicId: davidId,
      );
      expect(davidPending.any((a) => a.id == completeItCase.id), isFalse);

      final davidReport = isolatedVm2.getSubmittedPgr12_1ReportForPd(
        caseId: completeItCase.id,
        pdAssignedProgrammes: InstitutionConfig.pdFtasProfile.assignedProgrammes,
        academicName: 'Prof. Dr. David Wong',
        academicId: davidId,
      );
      expect(davidReport, isNull, reason: 'David Wong is not canonical PD for PRG-PHD-IT');

      // Direct decision attempts blocked without mutation
      final preEndorseStage = completeItCase.stage;
      final preEndorseWaiting = completeItCase.waitingWith;
      final preTimelineCount = completeItCase.timeline.length;

      final davidEndorse = isolatedVm2.endorseByProgrammeDirector(
        completeItCase.id,
        endorserName: 'Prof. Dr. David Wong',
        academicId: davidId,
        comments: 'Unsupported endorsement attempt',
      );
      expect(davidEndorse, isFalse);

      isolatedVm2.returnByProgrammeDirector(
        completeItCase.id,
        endorserName: 'Prof. Dr. David Wong',
        academicId: davidId,
        reason: 'Unsupported return attempt',
      );

      isolatedVm2.rejectByProgrammeDirector(
        completeItCase.id,
        endorserName: 'Prof. Dr. David Wong',
        academicId: davidId,
        reason: 'Unsupported rejection attempt',
      );

      final unmutatedCase = isolatedVm2.applications.firstWhere((a) => a.id == completeItCase.id);
      expect(unmutatedCase.stage, equals(preEndorseStage));
      expect(unmutatedCase.waitingWith, equals(preEndorseWaiting));
      expect(unmutatedCase.timeline.length, equals(preTimelineCount));

      // -----------------------------------------------------------------------
      // Outcome 3: Incomplete application remains excluded even for correctly assigned PD
      // -----------------------------------------------------------------------
      // APP-2026-0109 (Lee Mei Ling) is PRG-PHD-IT but missing supervisor report
      final hazalinaApp0109Check = isolatedVm.getApplicationsForProgrammeDirector(
        itProgrammes,
        academicName: 'Dr. Hazalina Hashim',
        academicId: hazalinaId,
      );
      expect(hazalinaApp0109Check.any((a) => a.id == 'APP-2026-0109'), isFalse);

      final hazalinaPending0109Check = isolatedVm.getPendingPdActions(
        itProgrammes,
        academicName: 'Dr. Hazalina Hashim',
        academicId: hazalinaId,
      );
      expect(hazalinaPending0109Check.any((a) => a.id == 'APP-2026-0109'), isFalse);

      final hazalinaEndorseIncomplete = isolatedVm.endorseByProgrammeDirector(
        'APP-2026-0109',
        endorserName: 'Dr. Hazalina Hashim',
        academicId: hazalinaId,
        comments: 'Endorse incomplete case attempt',
      );
      expect(hazalinaEndorseIncomplete, isFalse, reason: 'Incomplete upstream case cannot be endorsed even by canonical PD');

      // -----------------------------------------------------------------------
      // Outcome 4: PRG-PHD-SC, which currently has no canonical PD assignment, grants no unsupported PD authority
      // -----------------------------------------------------------------------
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-SC'),
        isNull,
        reason: 'PRG-PHD-SC must have no canonical PD assignment in roster',
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Science)',
          academicId: davidId,
          academicName: 'Prof. Dr. David Wong',
        ),
        isFalse,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Science)',
          academicId: hazalinaId,
          academicName: 'Dr. Hazalina Hashim',
        ),
        isFalse,
      );

      final scEndorseAttempt = isolatedVm.endorseByProgrammeDirector(
        'APP-2026-0108',
        endorserName: 'Prof. Dr. David Wong',
        academicId: davidId,
        comments: 'Science endorsement attempt',
      );
      expect(scEndorseAttempt, isFalse);

      // -----------------------------------------------------------------------
      // Outcome 5: David’s legitimate access as an appointed supervisor remains separate and intact
      // -----------------------------------------------------------------------
      final davidSupervisedCase = ApplicationCase(
        id: 'APP-TEST-DAVID-SUPERVISED',
        orbitCaseRef: 'ORB-PGR12-2026-DW01',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        candidateId: 'CGS-2024-DW01',
        candidateName: 'Chai Min Ho',
        candidateEmail: 'minho.chai@oum.edu.my',
        faculty: 'Faculty of Technology & Applied Sciences',
        programme: 'PhD in Information Technology',
        stage: ApplicationStage.supervisorVerification,
        readiness: ReadinessStatus.actionRequired,
        waitingWith: WaitingWithParty.supervisor,
        ownership: const CaseOwnership(
          team: 'OUMGC Academic Governance',
          primaryOwner: 'Prototype Staff A',
          backupOwner: 'Prototype Staff B',
        ),
        titleControl: const TitleControlData(
          approvedTitle: 'Big Data Pipeline Architectures in Distributed Cloud Computing',
        ),
        ageDays: 3,
        submittedDate: '01 Oct 2026',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. David Wong',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'david.wong@oum.edu.my',
          ),
        ],
      );

      final isDavidAppointedSupervisor = davidSupervisedCase.supervisors.any((s) => s.name.contains('David Wong'));
      expect(isDavidAppointedSupervisor, isTrue);

      final supervisorDraftReport = Pgr12_1SupervisorReport(
        id: 'PGR12-1-SUPERVISOR-DRAFT',
        applicationId: davidSupervisedCase.id,
        candidateId: davidSupervisedCase.candidateId,
        candidateName: davidSupervisedCase.candidateName,
        programme: davidSupervisedCase.programme,
        learningCentre: 'Petaling Jaya',
        icPassportNumber: '910202-14-5678',
        intake: 'January 2024',
        currentSemester: 'Semester 4',
        researchTitle: davidSupervisedCase.titleControl.activeTitle,
        supervisorName: 'Prof. Dr. David Wong',
        supervisorAffiliation: 'Faculty of Technology & Applied Sciences',
        overallAssessment: 'Draft assessment in supervisory capacity.',
        certification: Pgr12_1ReadinessCertification.satisfactoryReady,
        isDraft: true,
      );
      isolatedVm.saveSupervisorPgr12_1Draft(supervisorDraftReport);
      final retrievedDraft = isolatedVm.getPgr12_1Report(davidSupervisedCase.id);
      expect(retrievedDraft, isNotNull);
      expect(retrievedDraft!.supervisorName, equals('Prof. Dr. David Wong'));
      expect(retrievedDraft.isDraft, isTrue);

      final davidProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. David Wong');
      expect(davidProfile.fullName, equals('David Wong'));
      expect(davidProfile.academicCategory.isInternal, isTrue);
      expect(davidProfile.doctoralSupervisionCompleted, equals(9));
      expect(davidProfile.doctoralSupervisionOngoing, equals(0), reason: 'Reconciled to 0 active supervisees under PO clarification');
    });

    test('17. David Wong Supervision & PD Reconciliation: 0 supported candidates, Hamzah 4, Noraini 2, Faridah Hassan 0', () {
      final davidProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. David Wong');
      expect(davidProfile.fullName, equals('David Wong'));
      expect(davidProfile.doctoralSupervisionCompleted, equals(9));
      expect(davidProfile.doctoralSupervisionOngoing, equals(0));
      expect(davidProfile.currentSuperviseesCount, equals(0));
      expect(davidProfile.availableDoctoralCapacity, equals(50));

      // Canonical appointments check
      final davidAppointments = SupervisionResolver.getAllActiveAppointmentsForSupervisor('PD_DAVID_WONG');
      expect(davidAppointments, isEmpty, reason: 'David Wong has 0 active supervisees under PO clarification');

      // Dynamic supervisees check for David Wong: empty roster
      final davidSupervisees = viewModel.getDynamicSupervisees('Prof. Dr. David Wong');
      expect(davidSupervisees, isEmpty);

      // Verify Lee Mei Ling is NOT in David's supervisees
      expect(davidSupervisees.any((s) => s.name.contains('Lee Mei Ling')), isFalse);

      // Verify Hamzah's supervisee list contains all 4: Ahmad Razak, Chong Mei Ling, Kavitha, Siti Hajar
      final hamzahSupervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah');
      expect(hamzahSupervisees.length, equals(4));
      expect(hamzahSupervisees.map((s) => s.name).toSet(), containsAll([
        'Ahmad Razak Bin Ismail',
        'Chong Mei Ling',
        'Kavitha a/p Rajan',
        'Siti Hajar binti Osman',
      ]));
      expect(hamzahSupervisees.every((s) => s.isMainSupervisor), isTrue);

      // Verify Noraini's supervisee list contains 2: Ahmad Razak and Siti Hajar (Co-Supervisor)
      final norainiSupervisees = viewModel.getDynamicSupervisees('Assoc. Prof. Dr. Noraini Ahmad');
      expect(norainiSupervisees.length, equals(2));
      expect(norainiSupervisees.map((s) => s.name).toSet(), equals({
        'Ahmad Razak Bin Ismail',
        'Siti Hajar binti Osman',
      }));
      expect(norainiSupervisees.every((s) => !s.isMainSupervisor), isTrue);

      // Verify Dr. Faridah Binti Hassan has 0 supervisees
      final faridahHassanSupervisees = viewModel.getDynamicSupervisees('Dr. Faridah Binti Hassan');
      expect(faridahHassanSupervisees, isEmpty);

      // Verify David Wong has no active PD programme assignments
      final davidProgrammes = OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
        academicId: 'PD_DAVID_WONG',
        name: 'Prof. Dr. David Wong',
      );
      expect(davidProgrammes, isEmpty);
    });

    test('18. Shared source of supervision data: Active count, capacity, and roster derive from canonical appointments', () {
      // 1. Canonical appointments source for David Wong: 0
      final davidCanonicalAppts = SupervisionResolver.getActiveDoctorialSupervisees('PD_DAVID_WONG');
      expect(davidCanonicalAppts, isEmpty);

      // 2. Capacity resolution derived from canonical appointments: 0 active, 50 available
      final davidCapacity = SupervisionResolver.getSupervisorCapacity('PD_DAVID_WONG');
      expect(davidCapacity.activeDoctoralCount, equals(0));
      expect(davidCapacity.maxCapacity, equals(50));
      expect(davidCapacity.availableSlots, equals(50));

      // 3. Profile derived from canonical appointments
      final davidProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. David Wong');
      expect(davidProfile.activeDoctoralLoad, equals(0));
      expect(davidProfile.availableDoctoralCapacity, equals(50));
      expect(davidProfile.maxDoctoralCapacity, equals(50));

      // 4. Supervisee roster derived from canonical appointments
      final davidRoster = viewModel.getDynamicSupervisees('Prof. Dr. David Wong');
      expect(davidRoster, isEmpty);

      // 5. Hamzah comparative check: 4 active supervisees, 46 available
      final hamzahCanonicalAppts = SupervisionResolver.getActiveDoctorialSupervisees('ACAD-HAMZAH');
      expect(hamzahCanonicalAppts.length, equals(4));
      final hamzahCapacity = SupervisionResolver.getSupervisorCapacity('ACAD-HAMZAH');
      expect(hamzahCapacity.activeDoctoralCount, equals(4));
      expect(hamzahCapacity.availableSlots, equals(46));
      final hamzahProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. Hamzah Ibrahim');
      expect(hamzahProfile.activeDoctoralLoad, equals(4));
      expect(hamzahProfile.availableDoctoralCapacity, equals(46));
      final hamzahRoster = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      expect(hamzahRoster.length, equals(4));

      // 6. Noraini comparative check: 2 active supervisees, 43 available (max 45 for Associate Professor)
      final norainiCanonicalAppts = SupervisionResolver.getActiveDoctorialSupervisees('ACAD-NORAINI');
      expect(norainiCanonicalAppts.length, equals(2));
      final norainiCapacity = SupervisionResolver.getSupervisorCapacity('ACAD-NORAINI');
      expect(norainiCapacity.activeDoctoralCount, equals(2));
      expect(norainiCapacity.maxCapacity, equals(45));
      expect(norainiCapacity.availableSlots, equals(43));

      // 7. Dr. Faridah Binti Hassan check: 0 active supervisees, 40 available
      final faridahHassanProfile = AcademicProfileRepository.getProfileByName('Dr. Faridah Binti Hassan');
      expect(faridahHassanProfile.activeDoctoralLoad, equals(0));
      expect(faridahHassanProfile.availableDoctoralCapacity, equals(40));
    });

    testWidgets('19. Appointment-level document isolation: Persona switching cannot expose or relabel another academic\'s letter', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // 1. Render Hamzah\'s Appointments & Letters (Tab 2)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              initialTab: 2,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hamzah sees Ahmad Razak\'s Main Supervisor letter
      expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);
      expect(find.textContaining('OUM/CGS/APPT/2023/0488'), findsWidgets);
      expect(find.text('To: Prof. Dr. Hamzah Ibrahim'), findsOneWidget);
      expect(find.textContaining('MAIN SUPERVISOR'), findsWidgets);

      // Hamzah also sees Chong Mei Ling, Kavitha, and Siti Hajar
      expect(find.text('Chong Mei Ling'), findsWidgets);
      expect(find.text('Kavitha a/p Rajan'), findsWidgets);
      expect(find.text('Siti Hajar binti Osman'), findsWidgets);

      // 2. Switch persona to Assoc. Prof. Dr. Noraini Ahmad (Co-Supervisor)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Assoc. Prof. Dr. Noraini Ahmad',
              initialTab: 2,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Noraini sees her Co-Supervisor letter, addressed to HER
      expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);
      expect(find.textContaining('OUM/CGS/APPT/2023/0489'), findsWidgets);
      expect(find.text('To: Assoc. Prof. Dr. Noraini Ahmad'), findsOneWidget);
      expect(find.textContaining('CO-SUPERVISOR'), findsWidgets);

      // Noraini CANNOT see Hamzah\'s Main Supervisor letter (0488) or Chong Mei Ling
      expect(find.textContaining('OUM/CGS/APPT/2023/0488'), findsNothing);
      expect(find.text('Chong Mei Ling'), findsNothing);

      // 3. Switch persona to Prof. Dr. David Wong (0 appointments)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. David Wong',
              initialTab: 2,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // David Wong has NO formal appointments; renders empty state
      expect(find.textContaining('No Formal Supervisory Appointments Found'), findsOneWidget);
      expect(find.textContaining('OUM/CGS/APPT/2023/0488'), findsNothing);
      expect(find.text('Chong Mei Ling'), findsNothing);

      // 4. Switch persona to Dr. Faridah Binti Hassan (0 appointments, FCA)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Dr. Faridah Binti Hassan',
              initialTab: 2,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Dr. Faridah Binti Hassan has NO formal appointments; renders empty state
      expect(find.textContaining('No Formal Supervisory Appointments Found'), findsOneWidget);
      // Ahmad\'s letter 0488 is NOT relabelled to Faridah Hassan
      expect(find.textContaining('OUM/CGS/APPT/2023/0488'), findsNothing);
      // Grace Wong Ling is NOT injected into Hassan\'s workspace
      expect(find.text('Grace Wong Ling'), findsNothing);
    });

    test('20. Shared first-name collision protection: "David Tan" cannot access David Wong\'s appointments or supervisees', () {
      // 1. Resolution for David Tan
      final davidTanId = OrganisationalAssignmentResolver.resolveAcademicId(name: 'David Tan');
      expect(davidTanId, isNull);

      final davidTanAppts = SupervisionResolver.getAllActiveAppointmentsForSupervisor('David Tan');
      expect(davidTanAppts, isEmpty);

      final davidTanSupervisees = viewModel.getDynamicSupervisees('David Tan');
      expect(davidTanSupervisees, isEmpty);

      // 2. Exact resolution for Prof. Dr. David Wong
      final davidWongId = OrganisationalAssignmentResolver.resolveAcademicId(name: 'Prof. Dr. David Wong');
      expect(davidWongId, equals('PD_DAVID_WONG'));

      final davidWongAppts = SupervisionResolver.getAllActiveAppointmentsForSupervisor('Prof. Dr. David Wong');
      expect(davidWongAppts, isEmpty);

      final davidWongSupervisees = viewModel.getDynamicSupervisees('Prof. Dr. David Wong');
      expect(davidWongSupervisees, isEmpty);
    });

    test('21. Mismatched academic-ID/name inputs and unknown identities are strictly rejected', () {
      // Mismatched inputs
      final mismatched = OrganisationalAssignmentResolver.resolveAcademicId(
        academicId: 'PD_DAVID_WONG',
        name: 'Prof. Dr. Hamzah Ibrahim',
      );
      expect(mismatched, isNull, reason: 'Conflicting ID and name must be rejected');

      // Unknown academic ID
      final unknownId = OrganisationalAssignmentResolver.resolveAcademicId(academicId: 'UNKNOWN-ACAD-99');
      expect(unknownId, isNull);

      // Unknown name
      final unknownName = OrganisationalAssignmentResolver.resolveAcademicId(name: 'Completely Unknown Academic');
      expect(unknownName, isNull);
    });

    test('22. Authoritative zero active appointments does NOT fall back to legacy ongoing count', () {
      // Dr. Zulhasni bin Othman (internal academic in AcademicRegistry with 0 active appointments)
      const zulhasniId = 'ACAD-ZULHASNI';
      expect(SupervisionResolver.isCoveredByCanonicalSource(zulhasniId), isTrue);

      final activeAppts = SupervisionResolver.getActiveDoctorialSupervisees(zulhasniId);
      expect(activeAppts, isEmpty);

      // Create a test profile for Zulhasni with legacy ongoing = 3
      final zulhasniProfile = SupervisorAcademicProfile(
        id: zulhasniId,
        personalTitle: 'Dr.',
        fullName: 'Zulhasni bin Othman',
        institutionalEmail: 'zulhasni@oum.edu.my',
        currentPosition: 'Senior Lecturer',
        department: 'Department of Applied Sciences',
        faculty: 'Faculty of Technology & Applied Sciences',
        primaryProgramme: 'Doctor of Philosophy (Information Technology)',
        academicRank: 'Senior Lecturer',
        academicCategory: AcademicCategory.regularInternalOum,
        officeAddress: 'OUM Menara',
        emergencyContactName: 'Contact',
        emergencyContactRelationship: 'Spouse',
        emergencyContactPhone: '+6012-0000000',
        doctoralSupervisionOngoing: 3, // Legacy non-zero number
      );

      // Must evaluate to 0 because academic is covered by canonical source
      expect(zulhasniProfile.activeDoctoralLoad, equals(0));
      expect(zulhasniProfile.currentSuperviseesCount, equals(0));
      expect(zulhasniProfile.availableDoctoralCapacity, equals(zulhasniProfile.maxDoctoralCapacity));

      // Supervisee roster must also be empty
      final roster = viewModel.getDynamicSupervisees('Dr. Zulhasni bin Othman');
      expect(roster, isEmpty);
    });

    test('23. Canonical Chong Mei Ling appointment is bound to Hamzah as Main Supervisor', () {
      final appts = SupervisionResolver.getAllActiveAppointmentsForSupervisor('ACAD-HAMZAH');
      final chongAppt = appts.firstWhere((a) => a.candidateId == 'CAND-CHONG-MEI-LING');
      expect(chongAppt.role, equals(SupervisionRole.mainSupervisor));
      expect(chongAppt.appointmentStatus, equals(AppointmentStatus.accepted));
      expect(chongAppt.isApproved, isTrue);
      expect(chongAppt.isAccepted, isTrue);

      final davidAppts = SupervisionResolver.getAllActiveAppointmentsForSupervisor('PD_DAVID_WONG');
      expect(davidAppts, isEmpty);
    });

    testWidgets('24. Appointments UI displays empty state with zero leakage for David Wong and Faridah Hassan', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // David Wong
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. David Wong',
              initialTab: 2,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('No Formal Supervisory Appointments Found'), findsOneWidget);

      // Dr. Faridah Binti Hassan
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Dr. Faridah Binti Hassan',
              initialTab: 2,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('No Formal Supervisory Appointments Found'), findsOneWidget);
    });
  });
}
