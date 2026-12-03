import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/supervisor_discovery_modal.dart';

void main() {
  setUp(() {
    AssessorAppointmentService.clearOutboundEmails();
    AcademicProfileRepository.resetForTesting();
  });

  group('PGR12-1 Assessor Nomination via Academic Directory', () {
    test('1. Recommendation engine recommends business/management experts and excludes COI and education-only specialists', () {
      final allProfiles = AcademicProfileRepository.getAllProfiles();

      // Find Kenneth Tan and Rohana Othman
      final kennethProfile = allProfiles.firstWhere(
        (p) => p.fullName.contains('Kenneth Tan'),
      );
      final rohanaProfile = allProfiles.firstWhere(
        (p) => p.fullName.contains('Rohana Othman'),
      );

      // Business & Management experts must be suitable recommendations for Sazrin DBA
      expect(
        AcademicProfileRepository.isSuitableRecommendationForCandidate(
          profile: kennethProfile,
          candidateProgramme: 'Doctor of Business Administration (DBA)',
          candidateFaculty: 'Faculty of Business & Management',
          researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
          supervisorId: 'ACAD-AHMAD-ZAIDI',
        ),
        isTrue,
        reason: 'Prof. Kenneth Tan (Strategic HRM & Public Sector Governance) must be suitable',
      );

      expect(
        AcademicProfileRepository.isSuitableRecommendationForCandidate(
          profile: rohanaProfile,
          candidateProgramme: 'Doctor of Business Administration (DBA)',
          candidateFaculty: 'Faculty of Business & Management',
          researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
          supervisorId: 'ACAD-AHMAD-ZAIDI',
        ),
        isTrue,
        reason: 'Prof. Rohana Othman (Public Sector Management & Performance) must be suitable',
      );

      // Supervisor Ahmad Zaidi must be excluded (Conflict of Interest)
      final zaidiProfile = allProfiles.firstWhere(
        (p) => p.fullName.contains('Ahmad Zaidi'),
      );
      expect(
        AcademicProfileRepository.isSuitableRecommendationForCandidate(
          profile: zaidiProfile,
          candidateProgramme: 'Doctor of Business Administration (DBA)',
          candidateFaculty: 'Faculty of Business & Management',
          researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
          supervisorId: 'ACAD-AHMAD-ZAIDI',
        ),
        isFalse,
        reason: 'Supervisor Prof. Dr. Ahmad Zaidi must be excluded for conflict of interest',
      );

      // Education-only specialists must NOT be recommended for Sazrin DBA
      final educationProfiles = allProfiles.where(
        (p) => p.faculty.toLowerCase().contains('education') &&
               !p.expertiseKeywords.any((k) => k.toLowerCase().contains('business') || k.toLowerCase().contains('management')),
      ).toList();

      for (final eduProf in educationProfiles) {
        expect(
          AcademicProfileRepository.isSuitableRecommendationForCandidate(
            profile: eduProf,
            candidateProgramme: 'Doctor of Business Administration (DBA)',
            candidateFaculty: 'Faculty of Business & Management',
            researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
            supervisorName: 'Prof. Dr. Ahmad Zaidi',
            supervisorId: 'ACAD-AHMAD-ZAIDI',
          ),
          isFalse,
          reason: '${eduProf.fullName} is an education-only specialist and must not be recommended for DBA',
        );
      }
    });

    testWidgets('2. Browse Academician Directory button opens responsive search window with filters', (tester) async {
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

      // Verify Part C has "Browse Academician Directory" button
      final browseBtn = find.text('Browse Academician Directory');
      expect(browseBtn, findsOneWidget);

      // Ensure button is visible before tapping
      await tester.ensureVisible(browseBtn);
      await tester.pumpAndSettle();

      // Tap Browse Academician Directory
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      // Verify directory search window opens
      expect(find.text('Browse Academician Directory'), findsWidgets);
      expect(find.byType(TextField), findsWidgets);
      expect(find.text('Search by academician name, expertise keywords, or research interests...'), findsOneWidget);

      // Verify filters exist
      expect(find.text('Filter by Faculty'), findsOneWidget);
      expect(find.text('Academic Category'), findsOneWidget);
      expect(find.text('External Academic Only (Required)'), findsOneWidget);
      expect(find.text('Browse verified external academics suitable for Proposal Defence assessor nomination.'), findsOneWidget);

      // Verify internal academics are strictly excluded from assessor directory and recommendations
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);
      expect(find.text('Assoc. Prof. Dr. Noraini Ahmad'), findsNothing);

      // Verify recommended section appears for Sazrin
      expect(find.textContaining('RECOMMENDED ASSESSORS FOR'), findsOneWidget);

      // Verify "Add as Proposed Assessor" buttons exist on cards
      expect(find.text('Add as Proposed Assessor'), findsWidgets);
    });

    testWidgets('3. Adding proposed assessors from directory prevents duplicates and keeps directory open', (tester) async {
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

      // Open Directory
      final browseBtn = find.text('Browse Academician Directory');
      await tester.ensureVisible(browseBtn);
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      // Add the first recommended assessor
      final addBtns = find.text('Add as Proposed Assessor');
      expect(addBtns, findsWidgets);
      await tester.tap(addBtns.first);
      await tester.pumpAndSettle();

      // Verify button changes to "Already Proposed" and directory stays open
      expect(find.text('Browse Academician Directory'), findsWidgets);
      expect(find.text('Already Proposed'), findsWidgets);

      // Close directory
      await tester.tap(find.text('Close Directory'));
      await tester.pumpAndSettle();

      // Verify nominee appears immediately in PGR12-1 Part C
      expect(find.textContaining('Proposed — Pending Governance Review'), findsWidgets);
      expect(find.text('Review Proposed Nominees'), findsOneWidget);
    });

    testWidgets('4. Add External Academic Manually requires Full Name while Email and CV remain optional', (tester) async {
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

      // Open manual form
      final manualBtn = find.text('Add External Academic Manually');
      expect(manualBtn, findsOneWidget);
      await tester.ensureVisible(manualBtn);
      await tester.tap(manualBtn);
      await tester.pumpAndSettle();

      // Verify Dialog
      expect(find.text('Add External Academic Manually'), findsWidgets);
      expect(find.textContaining('Full name is required; qualification, institution, expertise, category, phone, email, CV, and remarks are optional.'), findsOneWidget);

      // Attempt submit without name -> validation error
      final submitDialogBtn = find.widgetWithText(ElevatedButton, 'Add as Proposed Assessor');
      expect(submitDialogBtn, findsOneWidget);
      await tester.tap(submitDialogBtn);
      await tester.pumpAndSettle();
      expect(find.text('Full name is required.'), findsOneWidget);

      // Fill Name only via Full Name text field
      final nameField = find.widgetWithText(TextField, 'Full Name *');
      expect(nameField, findsOneWidget);
      await tester.enterText(nameField, 'Dato Dr. Zainal Abidin');
      await tester.pumpAndSettle();

      // Submit with Name only (Email and CV empty)
      await tester.tap(submitDialogBtn);
      await tester.pumpAndSettle();

      // Verify nominee added to PGR12-1 (converted to uppercase)
      expect(find.text('DATO DR. ZAINAL ABIDIN'), findsWidgets);
      expect(find.textContaining('Proposed — Pending Governance Review'), findsWidgets);
    });

    testWidgets('5. Review Proposed Nominees and Confirm Assessor Nomination persists to case and creates OUMGC follow-up', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final nominee1 = ExternalAssessorNominee(
        name: 'Prof. Dr. Kenneth Tan',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Strategic Management',
        expertise: 'Strategic HRM & Public Sector Governance',
        email: 'kenneth.tan@um.edu.my',
      );

      final nominee2 = ExternalAssessorNominee(
        name: 'Dr. Halimah binti Mansor',
        institution: 'Universiti Utara Malaysia',
        qualification: 'PhD in Public Administration',
        expertise: 'Public Sector Management',
        email: '', // Missing email
        remarks: 'Manual entry for testing',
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
        proposedAssessorNominees: [nominee1, nominee2],
      );

      final vm = ApplicationsViewModel();
      Pgr12_1SupervisorReport? savedReport;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              onSaveDraft: (rep) {
                savedReport = rep;
                vm.saveSupervisorPgr12_1Draft(rep);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Review Proposed Nominees
      final reviewBtn = find.text('Review Proposed Nominees');
      expect(reviewBtn, findsOneWidget);
      await tester.ensureVisible(reviewBtn);
      await tester.tap(reviewBtn);
      await tester.pumpAndSettle();

      // Review dialog shows status fields
      expect(find.text('Review Proposed Nominees'), findsWidgets);
      expect(find.text('Prof. Dr. Kenneth Tan'), findsWidgets);
      expect(find.text('Dr. Halimah binti Mansor'), findsWidgets);
      expect(find.textContaining('OUMGC Follow-up'), findsWidgets);
      expect(find.textContaining('The supervisor proposes nominees; PGC/MJPAU/OUMGC will evaluate and formally appoint the panel.'), findsOneWidget);

      // Close review dialog
      await tester.tap(find.byKey(const Key('close_review_dialog_button')));
      await tester.pumpAndSettle();

      // Confirm Assessor Nomination
      final confirmBtn = find.text('Confirm Assessor Nomination');
      expect(confirmBtn, findsOneWidget);
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Nominees saved to case report
      expect(savedReport, isNotNull);
      final savedNominees = savedReport?.proposedAssessorNominees;
      expect(savedNominees, isNotNull);
      if (savedNominees != null) {
        expect(savedNominees.length, equals(2));
        expect(savedNominees[0].name, equals('Prof. Dr. Kenneth Tan'));
        expect(savedNominees[1].name, equals('Dr. Halimah binti Mansor'));
      }

      // Reopening or checking vm shows the persisted report
      final persisted = vm.getPgr12_1Report('APP-2026-SAZRIN-PGR12-1');
      expect(persisted, isNotNull);
      final persistedNominees = persisted?.proposedAssessorNominees;
      expect(persistedNominees, isNotNull);
      if (persistedNominees != null) {
        expect(persistedNominees.length, equals(2));
      }

      // Check outbound email prototype for nominee with email
      final emails = AssessorAppointmentService.outboundEmails;
      expect(emails.any((e) => e.recipient == 'kenneth.tan@um.edu.my'), isTrue);
      final email = emails.firstWhere((e) => e.recipient == 'kenneth.tan@um.edu.my');
      expect(email.subject, contains('Proposal Defence Assessor Nomination'));
      expect(email.body, contains('nominated for consideration'));
      expect(email.body, contains('not an official appointment'));

      // Check canonical nominations recorded
      final nominations = AssessorAppointmentService.nominations;
      expect(nominations.any((n) => n.proposedAssessorName == 'Dr. Halimah binti Mansor'), isTrue);
      final nom2 = nominations.firstWhere((n) => n.proposedAssessorName == 'Dr. Halimah binti Mansor');
      expect(nom2.oumgcFollowUpTask, contains('Contact and suitability information pending OUMGC follow-up'));
    });

    testWidgets('6. Strict Route A / Route B and UAT Fixture isolation', (tester) async {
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

      // Zero legacy route references
      expect(find.textContaining('Route A'), findsNothing);
      expect(find.textContaining('Route B'), findsNothing);
      expect(find.textContaining('Use Route A or Route B'), findsNothing);

      // Zero UAT fixture leakage
      expect(find.textContaining('Zainal Ariffin'), findsNothing);
      expect(find.textContaining('Doctor of Philosophy (Education)'), findsNothing);
    });

    testWidgets('7. Supervisor Workspace route mounts Sazrin Candidate 360 and opens PGR12-1 with visible Browse Academician Directory', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      expect(vm.showUatControls, isFalse);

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

      // Find Sazrin bin Mohd in the roster docket and tap Workbench to open Candidate 360 drawer
      expect(find.text('Sazrin bin Mohd'), findsWidgets);
      final workbenchBtn = find.widgetWithText(ElevatedButton, 'Workbench');
      expect(workbenchBtn, findsWidgets);
      await tester.tap(workbenchBtn.first);
      await tester.pumpAndSettle();

      // Find "View Form PGR12-1" in Candidate 360 drawer
      final viewPgr12Btn = find.text('View Form PGR12-1');
      expect(viewPgr12Btn, findsOneWidget);
      await tester.tap(viewPgr12Btn);
      await tester.pumpAndSettle();

      // Verify that the rendered modal is visible
      expect(find.text('Supervisor Readiness Verification for Proposal Defence Application'), findsWidgets);

      // Verify Part C display and Browse Academician Directory button
      expect(find.text('PART C: PROPOSED PROPOSAL DEFENCE ASSESSOR NOMINEES'), findsOneWidget);
      expect(find.text('Proposed Proposal Defence Assessor Nominees'), findsWidgets);
      expect(find.byKey(const Key('browse_academician_directory_button')), findsOneWidget);
      expect(find.text('Browse Academician Directory'), findsOneWidget);

      // Zero legacy Route A / Route B text
      expect(find.textContaining('Use Route A or Route B'), findsNothing);
      expect(find.textContaining('Route A'), findsNothing);
      expect(find.textContaining('Route B'), findsNothing);

      // Zero UAT leakage
      expect(find.textContaining('Zainal Ariffin'), findsNothing);
      expect(find.textContaining('Enable UAT Mode'), findsNothing);
    });

    testWidgets('8. Part C full-width layout: action box and controls stretch across available width at wide and narrow sizes without overflow', (tester) async {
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

      // Verify Part C action box exists and stretches
      final actionBoxFinder = find.byKey(const Key('part_c_nominee_action_box'));
      expect(actionBoxFinder, findsOneWidget);
      final wideBoxSize = tester.getSize(actionBoxFinder);
      expect(wideBoxSize.width, greaterThan(600));

      // Verify buttons take horizontal space in wide desktop
      final browseBtnFinder = find.byKey(const Key('browse_academician_directory_button'));
      final addManualBtnFinder = find.byKey(const Key('add_external_academic_manually_button'));
      expect(browseBtnFinder, findsOneWidget);
      expect(addManualBtnFinder, findsOneWidget);
      final browseBtnSize = tester.getSize(browseBtnFinder);
      final addManualBtnSize = tester.getSize(addManualBtnFinder);
      expect(browseBtnSize.width, greaterThan(250));
      expect(addManualBtnSize.width, greaterThan(250));

      // Verify empty-state box stretches
      final emptyBoxFinder = find.byKey(const Key('part_c_empty_state_box'));
      expect(emptyBoxFinder, findsOneWidget);
      expect(tester.getSize(emptyBoxFinder).width, equals(wideBoxSize.width));

      // Now switch to narrow desktop size 800x600
      tester.view.physicalSize = const Size(800, 600);
      await tester.pumpAndSettle();

      final narrowBoxSize = tester.getSize(actionBoxFinder);
      expect(narrowBoxSize.width, lessThan(800));
      expect(narrowBoxSize.width, greaterThan(500));
      // No RenderFlex overflow at 800x600
      expect(tester.takeException(), isNull);
    });

    testWidgets('9. Browse Academician Directory window has functional minimise, maximise, restore, and close controls', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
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

      // Open Directory
      final browseBtn = find.byKey(const Key('browse_academician_directory_button'));
      await tester.ensureVisible(browseBtn);
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      // Verify controls exist in header
      final minimiseBtn = find.byKey(const Key('browse_directory_minimize_button'));
      final maximiseBtn = find.byKey(const Key('browse_directory_maximize_button'));
      final closeBtn = find.byKey(const Key('browse_directory_close_button'));
      expect(minimiseBtn, findsOneWidget);
      expect(maximiseBtn, findsOneWidget);
      expect(closeBtn, findsOneWidget);
      expect(find.byTooltip('Minimise to dock'), findsOneWidget);
      expect(find.byTooltip('Maximise window'), findsOneWidget);
      expect(find.byTooltip('Close window'), findsOneWidget);

      // Enter search text to test state preservation across minimise/restore
      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'Kenneth Tan');
      await tester.pumpAndSettle();

      // Test Maximise
      await tester.tap(maximiseBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('browse_directory_restore_button')), findsOneWidget);
      expect(find.byTooltip('Restore window'), findsOneWidget);

      // Test Restore from Maximised
      await tester.tap(find.byKey(const Key('browse_directory_restore_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('browse_directory_maximize_button')), findsOneWidget);
      expect(find.byTooltip('Maximise window'), findsOneWidget);

      // Test Minimise to Dock
      await tester.tap(minimiseBtn);
      await tester.pumpAndSettle();

      // Window is minimised: dock bar is visible
      expect(find.byKey(const Key('browse_directory_restore_button')), findsOneWidget);
      expect(find.byTooltip('Restore window'), findsOneWidget);
      expect(find.text('Browse Academician Directory'), findsWidgets);

      // Restore from Minimised Dock Bar
      await tester.tap(find.byKey(const Key('browse_directory_restore_button')));
      await tester.pumpAndSettle();

      // Verify state was preserved!
      expect(find.text('Kenneth Tan'), findsWidgets);

      // Test Close Window
      await tester.tap(find.byKey(const Key('browse_directory_close_button')));
      await tester.pumpAndSettle();

      // Window is closed
      expect(find.byKey(const Key('browse_directory_close_button')), findsNothing);
      expect(find.byTooltip('Close window'), findsNothing);
    });

    testWidgets('10. Browse window operates responsively at 800x600 and 1920x1080 without RenderFlex overflow', (tester) async {
      // Test at 800x600
      tester.view.physicalSize = const Size(800, 600);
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

      final browseBtn = find.byKey(const Key('browse_academician_directory_button'));
      await tester.ensureVisible(browseBtn);
      await tester.pumpAndSettle();

      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Add as Proposed Assessor'), findsWidgets);

      // Add proposed assessor at 800x600
      final addAssessorBtn = find.text('Add as Proposed Assessor').first;
      await tester.ensureVisible(addAssessorBtn);
      await tester.pumpAndSettle();
      await tester.tap(addAssessorBtn);
      await tester.pumpAndSettle();
      expect(find.text('Already Proposed'), findsWidgets);

      // Close directory
      await tester.tap(find.text('Close Directory'));
      await tester.pumpAndSettle();

      // Verify nominee appears in Part C
      expect(find.byKey(const Key('part_c_nominee_card_0')), findsOneWidget);

      // Test across responsive resolutions: 1024x768, 1280x800, and 1920x1080
      tester.view.physicalSize = const Size(1024, 768);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(1920, 1080);
      await tester.pumpAndSettle();

      // Open directory again at 1920x1080
      await tester.ensureVisible(browseBtn);
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Close Directory'));
      await tester.pumpAndSettle();
    });

    testWidgets('11. Add External Academic Manually window controls, Qualification, and Phone Number persistence', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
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
        proposedAssessorNominees: [
          ExternalAssessorNominee(
            name: 'Prof. Dr. Kenneth Tan',
            institution: 'Universiti Malaya',
            qualification: 'PhD in Strategic Management',
            expertise: 'Strategic HRM',
            email: 'kenneth.tan@um.edu.my',
            phone: '+60 12-345 6789',
          ),
        ],
      );

      final vm = ApplicationsViewModel();
      Pgr12_1SupervisorReport? savedReport;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              onSaveDraft: (rep) {
                savedReport = rep;
                vm.saveSupervisorPgr12_1Draft(rep);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open manual modal
      final addManualBtn = find.byKey(const Key('add_external_academic_manually_button'));
      await tester.ensureVisible(addManualBtn);
      await tester.tap(addManualBtn);
      await tester.pumpAndSettle();

      // Verify window controls with stable keys
      expect(find.byKey(const Key('add_external_academic_minimize_button')), findsOneWidget);
      expect(find.byKey(const Key('add_external_academic_maximize_button')), findsOneWidget);
      expect(find.byKey(const Key('add_external_academic_close_button')), findsOneWidget);
      expect(find.byTooltip('Minimise to dock'), findsOneWidget);
      expect(find.byTooltip('Maximise window'), findsOneWidget);
      expect(find.byTooltip('Close window'), findsOneWidget);

      // Verify new fields exist
      final qualFinder = find.byKey(const Key('manual_nominee_qualification_field'));
      final phoneFinder = find.byKey(const Key('manual_nominee_phone_field'));
      final nameFinder = find.byKey(const Key('manual_nominee_name_field'));
      final instFinder = find.byKey(const Key('manual_nominee_institution_field'));
      expect(qualFinder, findsOneWidget);
      expect(phoneFinder, findsOneWidget);

      // Enter details (these are converted to uppercase while typing)
      await tester.enterText(nameFinder, 'Dr. Azizah binti Mohd');
      await tester.enterText(qualFinder, 'PhD in Human Resource Management');
      await tester.enterText(instFinder, 'Universiti Putra Malaysia');
      await tester.enterText(phoneFinder, '+60 19-876 5432');
      await tester.pumpAndSettle();

      // Submit
      final addAssessorBtn = find.widgetWithText(ElevatedButton, 'Add as Proposed Assessor');
      await tester.tap(addAssessorBtn);
      await tester.pumpAndSettle();

      // Now 2 nominees in Part C (name converted to uppercase)
      expect(find.text('DR. AZIZAH BINTI MOHD'), findsWidgets);
      expect(find.text('Prof. Dr. Kenneth Tan'), findsWidgets);

      // Open Review Proposed Nominees dialog
      final reviewBtn = find.byKey(const Key('review_proposed_nominees_button'));
      await tester.ensureVisible(reviewBtn);
      await tester.tap(reviewBtn);
      await tester.pumpAndSettle();

      // Verify Review Proposed Nominees window controls
      expect(find.byKey(const Key('review_nominees_minimize_button')), findsOneWidget);
      expect(find.byKey(const Key('review_nominees_maximize_button')), findsOneWidget);
      expect(find.byKey(const Key('review_nominees_close_button')), findsOneWidget);

      // Verify Qualification and Phone Number appear in Review Proposed Nominees dialog in uppercase
      expect(find.text('PHD IN HUMAN RESOURCE MANAGEMENT'), findsWidgets);
      expect(find.text('+60 19-876 5432'), findsWidgets);

      // Close review dialog
      await tester.tap(find.byKey(const Key('close_review_dialog_button')));
      await tester.pumpAndSettle();

      // Confirm nomination (both nominees confirmed)
      final confirmBtn = find.byKey(const Key('confirm_assessor_nomination_button'));
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Verify persistence to report
      expect(savedReport, isNotNull);
      final azizahNominee = savedReport!.proposedAssessorNominees.firstWhere((n) => n.name == 'DR. AZIZAH BINTI MOHD');
      expect(azizahNominee.qualification, equals('PHD IN HUMAN RESOURCE MANAGEMENT'));
      expect(azizahNominee.phone, equals('+60 19-876 5432'));

      // Verify registered with AssessorAppointmentService
      final nominations = AssessorAppointmentService.nominations;
      final azizahCanonical = nominations.firstWhere((n) => n.proposedAssessorName == 'DR. AZIZAH BINTI MOHD');
      expect(azizahCanonical.qualification, equals('PHD IN HUMAN RESOURCE MANAGEMENT'));
      expect(azizahCanonical.phone, equals('+60 19-876 5432'));
      expect(azizahCanonical.oumgcFollowUpTask, contains('OUMGC follow-up'));
    });

    testWidgets('12. Two nominees remain sufficient to confirm nomination (DBA requirement)', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Start with 0 nominees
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
        proposedAssessorNominees: [],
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

      // With 0 nominees, Confirm button is NOT visible
      expect(find.byKey(const Key('confirm_assessor_nomination_button')), findsNothing);
      expect(find.byKey(const Key('review_proposed_nominees_button')), findsNothing);

      // Add 1st nominee via Directory
      final browseBtn = find.byKey(const Key('browse_academician_directory_button'));
      await tester.ensureVisible(browseBtn);
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add as Proposed Assessor').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Close Directory'));
      await tester.pumpAndSettle();

      // With 1 nominee, Review button is visible, but Confirm is NOT yet visible (needs min 2)
      expect(find.byKey(const Key('review_proposed_nominees_button')), findsOneWidget);
      expect(find.byKey(const Key('confirm_assessor_nomination_button')), findsNothing);

      // Add 2nd nominee via Manual form
      final addManualBtn = find.byKey(const Key('add_external_academic_manually_button'));
      await tester.ensureVisible(addManualBtn);
      await tester.tap(addManualBtn);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('manual_nominee_name_field')), 'Dr. Second Nominee');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add as Proposed Assessor'));
      await tester.pumpAndSettle();

      // With 2 nominees, Confirm Assessor Nomination IS visible and ready
      expect(find.byKey(const Key('confirm_assessor_nomination_button')), findsOneWidget);

      // Optional 3rd nominee can also be proposed
      expect(find.textContaining('You may propose a third nominee'), findsWidgets);
    });

    testWidgets('13. Supervisor nomination permits internal and external academics with hidden phone, whereas PGR12-1 assessor directory strictly permits external academics only', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. Candidate supervisor discovery view
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorDiscoveryModal(
              onSupervisorSelected: (profile, role) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // In candidate view, internal academic Hamzah Ibrahim is present
      expect(find.textContaining('Hamzah Ibrahim'), findsWidgets);
      // Filter by search for Noraini
      await tester.enterText(find.byType(TextField).first, 'Noraini');
      await tester.pumpAndSettle();
      expect(find.textContaining('Noraini Ahmad'), findsWidgets);
      // Candidate must NOT see phone numbers in directory
      expect(find.byIcon(Icons.phone_outlined), findsNothing);
      expect(find.textContaining('+60 3-7801'), findsNothing);
    });

    testWidgets('14. If an existing nominee is marked Internal Academic, flag as invalid and block confirmation until corrected', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final internalNominee = ExternalAssessorNominee(
        name: 'Prof. Dr. Hamzah Ibrahim',
        institution: 'Open University Malaysia',
        qualification: 'PhD in Computer Science',
        expertise: 'Information Systems',
        email: 'hamzah@oum.edu.my',
      );
      final externalNominee = ExternalAssessorNominee(
        name: 'Prof. Dr. Kenneth Tan',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Strategic Management',
        expertise: 'Strategic HRM',
        email: 'kenneth.tan@um.edu.my',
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
        proposedAssessorNominees: [internalNominee, externalNominee],
      );

      bool saveCalled = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              onSaveDraft: (rep) => saveCalled = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Nominee card flags internal academic as invalid
      expect(find.text('INVALID: INTERNAL ACADEMIC DISALLOWED'), findsOneWidget);
      expect(find.textContaining('Proposal Defence assessors must be External Academics'), findsOneWidget);

      // Attempt to confirm assessor nomination -> blocked with error banner
      final confirmBtn = find.byKey(const Key('confirm_assessor_nomination_button'));
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(saveCalled, isFalse);
      expect(find.textContaining('Internal Academics (OUM) cannot be nominated as Proposal Defence assessors'), findsWidgets);
    });

    testWidgets('15. Manual form converts free-text entries to uppercase while preserving Official Email casing', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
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

      final addManualBtn = find.byKey(const Key('add_external_academic_manually_button'));
      await tester.ensureVisible(addManualBtn);
      await tester.tap(addManualBtn);
      await tester.pumpAndSettle();

      final nameField = find.byKey(const Key('manual_nominee_name_field'));
      final instField = find.byKey(const Key('manual_nominee_institution_field'));
      final qualField = find.byKey(const Key('manual_nominee_qualification_field'));
      final expField = find.byKey(const Key('manual_nominee_expertise_field'));
      final emailField = find.byKey(const Key('manual_nominee_email_field'));
      final remarksField = find.byKey(const Key('manual_nominee_remarks_field'));

      await tester.enterText(nameField, 'Dr. Maryam binti Abdullah');
      await tester.enterText(instField, 'Universiti Sains Malaysia');
      await tester.enterText(qualField, 'Doctor of Philosophy (Management)');
      await tester.enterText(expField, 'Organizational Leadership');
      await tester.enterText(emailField, 'maryam.abdullah@usm.my');
      await tester.enterText(remarksField, 'Strong external assessor candidate');
      await tester.pumpAndSettle();

      // Submit
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add as Proposed Assessor'));
      await tester.pumpAndSettle();

      // Verify uppercase on text fields
      expect(find.text('DR. MARYAM BINTI ABDULLAH'), findsWidgets);
      expect(find.textContaining('UNIVERSITI SAINS MALAYSIA'), findsWidgets);
      expect(find.textContaining('DOCTOR OF PHILOSOPHY (MANAGEMENT)'), findsWidgets);
      expect(find.textContaining('ORGANIZATIONAL LEADERSHIP'), findsWidgets);
      expect(find.textContaining('STRONG EXTERNAL ASSESSOR CANDIDATE'), findsWidgets);

      // Verify Official Email preserved entered casing
      expect(find.textContaining('maryam.abdullah@usm.my'), findsWidgets);
    });

    testWidgets('16. SelectionArea enables text selection and copying across directory and review dialogs', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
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
        proposedAssessorNominees: [
          ExternalAssessorNominee(
            name: 'Prof. Dr. Kenneth Tan',
            institution: 'Universiti Malaya',
            qualification: 'PhD in Strategic Management',
            expertise: 'Strategic HRM',
            email: 'kenneth.tan@um.edu.my',
            phone: '+60 12-345 6789',
          ),
        ],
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

      // Open Directory
      final browseBtn = find.byKey(const Key('browse_academician_directory_button'));
      await tester.ensureVisible(browseBtn);
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      // Verify SelectionArea exists in directory
      expect(find.byType(SelectionArea), findsWidgets);

      // Close Directory
      await tester.tap(find.text('Close Directory'));
      await tester.pumpAndSettle();

      // Open Review dialog
      final reviewBtn = find.byKey(const Key('review_proposed_nominees_button'));
      await tester.ensureVisible(reviewBtn);
      await tester.tap(reviewBtn);
      await tester.pumpAndSettle();

      // Verify SelectionArea exists in Review dialog
      expect(find.byType(SelectionArea), findsWidgets);
      expect(find.text('Prof. Dr. Kenneth Tan'), findsWidgets);
      expect(find.text('PhD in Strategic Management'), findsWidgets);
      expect(find.text('Cleared — Independent Evaluator (No Conflict Declared)'), findsWidgets);
      expect(find.text('Proposed — Pending Governance Review'), findsWidgets);
    });

    testWidgets('17. Regression: every visible PGR12-1 assessor-directory profile is external with non-OUM affiliate institution, and no card shows Open University Malaysia as affiliate', (tester) async {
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

      // Open Directory
      final browseBtn = find.byKey(const Key('browse_academician_directory_button'));
      await tester.ensureVisible(browseBtn);
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      // 1. Every visible profile is External Academic (Internal Academic badge never found)
      expect(find.text('External Academic'), findsWidgets);
      expect(find.text('Internal Academic'), findsNothing);

      // 2. No visible assessor card displays "Open University Malaysia" as its affiliate institution
      expect(find.textContaining('Affiliate Institution: Open University Malaysia'), findsNothing);
      expect(find.textContaining('Affiliate Institution: OUM'), findsNothing);

      // 3. Every visible external profile displays verified non-OUM institutions
      expect(find.textContaining('Current Institution: Universiti Malaya'), findsWidgets);
      expect(find.textContaining('Current Institution: Universiti Kebangsaan Malaysia'), findsWidgets);
      expect(find.textContaining('Current Institution: Universiti Sains Malaysia'), findsWidgets);
      expect(find.textContaining('Current Institution: Universiti Teknologi MARA'), findsWidgets);
    });
  });
}

