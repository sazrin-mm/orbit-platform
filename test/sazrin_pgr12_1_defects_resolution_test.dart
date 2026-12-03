import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/data/mock_applications_data.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/models/supervision_capacity_policy.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/features/programme_director/views/widgets/pd_review_modal.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';

void main() {
  setUp(() {
    AssessorAppointmentService.clearOutboundEmails();
    OrbitNotificationService.instance.resetForTesting();
    InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorAhmadZaidiProfile);
  });

  group('PGR12-1 Defect Resolution Tests (Candidate Sazrin bin Mohd)', () {
    // -------------------------------------------------------------------------
    // TEST 1: Missing Sazrin word count prevents Item 13 verification
    // -------------------------------------------------------------------------
    testWidgets('1. Missing Sazrin word count prevents Item 13 verification', (tester) async {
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

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open formatting checklist dialog
      final openChecklistBtn = find.text('Verify Formatting Checklist');
      expect(openChecklistBtn, findsOneWidget);
      await tester.tap(openChecklistBtn);
      await tester.pumpAndSettle();

      // Tap "Verify All 13 Items"
      final verifyAllBtn = find.text('Verify All 13 Items');
      expect(verifyAllBtn, findsOneWidget);
      await tester.tap(verifyAllBtn);
      await tester.pumpAndSettle();

      // Item 13 must remain unverified, showing 12/13 ITEMS VERIFIED
      expect(find.text('12/13 ITEMS VERIFIED'), findsWidgets);

      // Scroll to Item 13 to verify status and badges
      await tester.scrollUntilVisible(
        find.text('Candidate: Pending Candidate Word Count'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Candidate: Pending Candidate Word Count'), findsOneWidget);
      expect(find.text('Pending Candidate Word Count'), findsWidgets);

      // Attempt to tap Item 13's "Verified" chip directly
      final verifiedChips = find.widgetWithText(InkWell, 'Verified');
      // The last verified chip corresponds to item 13
      final item13VerifiedInkWell = tester.widget<InkWell>(verifiedChips.last);
      // Because candidate word count is invalid, Item 13's verified chip is disabled (onTap is null)
      expect(item13VerifiedInkWell.onTap, isNull);

      // Item 13 remains unverified and count remains 12/13
      expect(find.text('12/13 ITEMS VERIFIED'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // TEST 2: Missing word count prevents "Endorse & Save Verification"
    // -------------------------------------------------------------------------
    testWidgets('2. Missing word count prevents "Endorse & Save Verification"', (tester) async {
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
        candidateActualWordCount: null,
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

      // Open formatting checklist dialog
      await tester.tap(find.text('Verify Formatting Checklist'));
      await tester.pumpAndSettle();

      // Tap "Verify All 13 Items"
      await tester.tap(find.text('Verify All 13 Items'));
      await tester.pumpAndSettle();

      // "Endorse & Save Verification" button MUST BE DISABLED
      final endorseBtn = find.text('Endorse & Save Verification');
      expect(endorseBtn, findsOneWidget);
      final elevatedBtn = tester.widget<ElevatedButton>(find.ancestor(of: endorseBtn, matching: find.byType(ElevatedButton)));
      expect(elevatedBtn.onPressed, isNull);

      // Footer status shows warning
      expect(find.textContaining('Item 13: Pending Candidate Word Count · Word count required for verification'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 3: Missing word count prevents "Certify & Submit (PGR12-1)"
    // -------------------------------------------------------------------------
    testWidgets('3. Missing word count prevents "Certify & Submit (PGR12-1)"', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool submitted = false;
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
        candidateActualWordCount: null, // MISSING
        isFormattingChecklistVerifiedBySupervisor: false,
      );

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

      // Tap "Certify & Submit (PGR12-1)"
      final submitBtn = find.text('Certify & Submit (PGR12-1)');
      expect(submitBtn, findsOneWidget);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Submission blocked, form remains open, callback not invoked
      expect(submitted, isFalse);

      // Shows validation banner explaining candidate actual word count is required and must be between 30,000 and 35,000 words
      expect(find.byKey(const Key('pgr12_1_validation_error_banner')), findsOneWidget);
      expect(find.textContaining('30,000 and 35,000 words'), findsWidgets);
      expect(find.textContaining('Pending Candidate Word Count'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // TEST 4: No Programme Director notification created when word count is missing
    // -------------------------------------------------------------------------
    test('4. No Programme Director notification is created when the word count is missing', () {
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(app.actualWordCount, isNull);

      // Attempt to endorse Sazrin without valid word count
      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
      );

      // Dr. Nusrah (Programme Director) has NO notifications for Sazrin
      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(
        nusrahNotifs.any((n) => n.targetEntityId == 'CGS-2026-PROP' || n.message.contains('Sazrin')),
        isFalse,
      );
    });

    // -------------------------------------------------------------------------
    // TEST 5: Sazrin does not appear in Dr. Nusrah's queue while word count is missing
    // -------------------------------------------------------------------------
    test('5. Sazrin does not appear in Dr. Nusrah’s queue while the word count is missing', () {
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      // Verified case has no word count
      expect(app.actualWordCount, isNull);

      // Check eligibility for PD Action Centre
      final isEligible = vm.isApplicationEligibleForPdActionCentre(
        app,
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );
      expect(isEligible, isFalse);

      // Check pending PD action queue
      final pdQueue = vm.getPendingPdActions(
        ['Doctor of Business Administration (DBA)'],
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );
      expect(pdQueue.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1' || a.candidateId == 'CGS-2026-PROP'), isFalse);
    });

    // -------------------------------------------------------------------------
    // TEST 6: Valid submitted case allows Dr. Nusrah to open the submitted proposal
    // -------------------------------------------------------------------------
    testWidgets('6. A valid submitted case allows Dr. Nusrah to open the submitted proposal', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      final app = MockApplicationsData.initialApplications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1').copyWith(
        actualWordCount: 33500,
        stage: ApplicationStage.facultyReview,
        waitingWith: WaitingWithParty.programmeDirector,
        documents: const [
          VersionedDocument(
            id: 'DOC-PROP-01',
            name: 'Research_Proposal_Chapters_1_to_3_CGS-2026-PROP.pdf',
            version: '1.0',
            fileType: 'pdf',
            uploadedBy: 'Sazrin bin Mohd',
            uploadedDate: '12 Oct 2026',
            sizeBytesString: '3.6 MB',
            status: DocumentStatus.verified,
          ),
        ],
      );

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

      // Find "View Submitted Proposal" button in PD review modal and scroll to it
      final viewProposalBtn = find.byKey(const Key('pd_view_submitted_proposal_button'));
      expect(viewProposalBtn, findsOneWidget);
      await tester.scrollUntilVisible(
        viewProposalBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(viewProposalBtn);
      await tester.pumpAndSettle();

      // Verifies all required candidate and proposal particulars are displayed
      expect(find.text('Sazrin bin Mohd'), findsWidgets);
      expect(find.text('CGS-2026-PROP'), findsWidgets);
      expect(find.text('Doctor of Business Administration (DBA)'), findsWidgets);
      expect(find.text('Faculty of Business & Management'), findsWidgets);
      expect(find.text('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'), findsWidgets);

      // Verifies Chapters 1, 2, and 3 only
      expect(find.textContaining('Submitted Research Proposal (Chapters 1–3)'), findsWidgets);
      expect(find.textContaining('Verified Doctoral Proposal Submission'), findsWidgets);
      expect(find.textContaining('CHAPTER 1: INTRODUCTION'), findsOneWidget);
      expect(find.textContaining('CHAPTER 2: LITERATURE REVIEW'), findsOneWidget);
      expect(find.textContaining('CHAPTER 3: METHODOLOGY'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 7: No unrelated candidate workflow is changed
    // -------------------------------------------------------------------------
    test('7. No unrelated candidate workflow is changed', () {
      final vm = ApplicationsViewModel();

      // Four-Persona Roster Verification (per AGENTS.md Operating Brief)
      // 1. Prof. Dr. Hamzah Ibrahim: 4 active Main-Supervisor supervisees (Ahmad Razak, Chong Mei Ling, Kavitha a/p Rajan, Siti Hajar)
      final hamzahSupervisees = vm.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      final hamzahCandidateIds = hamzahSupervisees.map((s) => s.candidateId).toSet();
      expect(hamzahCandidateIds, equals({'CGS-2023-8819', 'CAND-8821', 'CGS-2022-9011', 'CGS-2022-7712'}));
      expect(hamzahSupervisees.where((s) => s.isMainSupervisor).length, equals(4));
      expect(hamzahSupervisees.where((s) => !s.isMainSupervisor).length, equals(0));

      // Rank: Professor (50 capacity, 46 available)
      final hamzahProfile = AcademicProfileRepository.getProfileByName('Prof. Dr. Hamzah Ibrahim');
      expect(hamzahProfile.academicRank, equals('Professor'));
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Professor'), equals(50));
      expect(50 - hamzahSupervisees.length, equals(46));

      // 2. Assoc. Prof. Dr. Noraini Ahmad: 2 Co-Supervisor supervisees (Ahmad Razak, Siti Hajar)
      final norainiSupervisees = vm.getDynamicSupervisees('Assoc. Prof. Dr. Noraini Ahmad');
      final norainiCandidateIds = norainiSupervisees.map((s) => s.candidateId).toSet();
      expect(norainiCandidateIds, equals({'CGS-2023-8819', 'CGS-2022-7712'}));
      expect(norainiSupervisees.where((s) => !s.isMainSupervisor).length, equals(2));

      // Rank: Associate Professor (45 capacity, 43 available)
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Associate Professor'), equals(45));
      expect(45 - norainiSupervisees.length, equals(43));

      // 3. Prof. Dr. David Wong: 0 supported active supervisees (50 capacity, 50 available)
      final davidSupervisees = vm.getDynamicSupervisees('Prof. Dr. David Wong');
      expect(davidSupervisees.isEmpty, isTrue);
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Professor'), equals(50));

      // 4. Dr. Faridah Binti Hassan: 0 supported active supervisees (40 capacity, 40 available)
      final faridahSupervisees = vm.getDynamicSupervisees('Dr. Faridah Binti Hassan');
      expect(faridahSupervisees.isEmpty, isTrue);
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Senior Lecturer'), equals(40));

      // Siti Hajar candidate ID displayed as CGS-2022-7712
      final sitiApp = vm.applications.firstWhere((a) => a.candidateId == 'CGS-2022-7712');
      expect(sitiApp.candidateName, contains('Siti Hajar'));
      expect(sitiApp.candidateId, equals('CGS-2022-7712'));

      // Item 12 "Appendices" is Recommended (isOptional: true)
      final item12 = authoritativeProposalFormattingChecklist.firstWhere((i) => i.number == 12);
      expect(item12.item, equals('Appendices'));
      expect(item12.isOptional, isTrue);
    });

    // -------------------------------------------------------------------------
    // TEST 8: Live defect regression — Pre-verified Item 13 without word count
    // automatically normalizes to pendingReview, blocks 13/13, disables Endorse,
    // and prevents PD notification
    // -------------------------------------------------------------------------
    testWidgets('8. Pre-verified Item 13 without word count normalizes to pendingReview, blocks 13/13, disables Endorse, and prevents PD notification', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Construct a report with null word count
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
        candidateActualWordCount: null, // Null word count
      );

      // Simulate corrupted/legacy hydrated state where Item 13 (and all items) was pre-verified
      for (final item in report.formattingChecklistItems) {
        item.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      report.isFormattingChecklistVerifiedBySupervisor = true;

      // Ensure that calling normalizeChecklist or accessing verifiedChecklistCount enforces invalid word count
      report.normalizeChecklist();
      expect(report.formattingChecklistItems[12].supervisorStatus, equals(SupervisorItemVerificationStatus.pendingReview));
      expect(report.isFormattingChecklistVerifiedBySupervisor, isFalse);

      // Forcibly re-corrupt Item 13 to simulate an unnormalized object being passed into the modal
      report.formattingChecklistItems[12].supervisorStatus = SupervisorItemVerificationStatus.verified;
      report.isFormattingChecklistVerifiedBySupervisor = true;

      // Pump the modal
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Upon opening/building the modal, normalization must have taken effect
      expect(report.formattingChecklistItems[12].supervisorStatus, equals(SupervisorItemVerificationStatus.pendingReview));
      expect(report.isFormattingChecklistVerifiedBySupervisor, isFalse);

      // Open formatting checklist dialog
      final openChecklistBtn = find.text('Verify Formatting Checklist');
      expect(openChecklistBtn, findsOneWidget);
      await tester.tap(openChecklistBtn);
      await tester.pumpAndSettle();

      // Must NOT display "13/13 ITEMS VERIFIED"
      expect(find.text('13/13 ITEMS VERIFIED'), findsNothing);
      // Must display "12/13 ITEMS VERIFIED"
      expect(find.text('12/13 ITEMS VERIFIED'), findsWidgets);

      // Scroll to Item 13
      await tester.scrollUntilVisible(
        find.text('Candidate: Pending Candidate Word Count'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Candidate: Pending Candidate Word Count'), findsOneWidget);

      // Verified chip for Item 13 must be disabled (onTap: null)
      final verifiedChips = find.widgetWithText(InkWell, 'Verified');
      final item13VerifiedInkWell = tester.widget<InkWell>(verifiedChips.last);
      expect(item13VerifiedInkWell.onTap, isNull);

      // "Endorse & Save Verification" button must be disabled (onPressed: null)
      final endorseBtnFinder = find.text('Endorse & Save Verification');
      expect(endorseBtnFinder, findsOneWidget);
      final elevatedBtn = tester.widget<ElevatedButton>(find.ancestor(of: endorseBtnFinder, matching: find.byType(ElevatedButton)));
      expect(elevatedBtn.onPressed, isNull);

      // Close dialog
      final closeBtn = find.widgetWithText(TextButton, 'Close').last;
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      // Verify that no Programme Director notification was created for Dr. Nusrah Samat
      final nusrahNotifications = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(nusrahNotifications.where((n) => n.title.contains('PGR12-1') || n.message.contains('Sazrin bin Mohd')), isEmpty);
    });
  });
}

