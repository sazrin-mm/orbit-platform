import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_2_submission_modal.dart';
import 'package:orbit_platform/features/programme_director/views/widgets/pd_review_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_preview_modal.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';

void main() {
  group('1. Candidate submission locking tests', () {
    testWidgets('Candidate portal shows Awaiting Supervisor and View Submitted PGR12-1 button when in supervisorVerification', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: vm,
              candidateId: 'CGS-2026-PROP',
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin.mohd@oum.edu.my',
              faculty: 'Faculty of Business and Management',
              programme: 'Doctor of Business Administration (DBA)',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PGR12-1 submitted — awaiting supervisor verification.'), findsWidgets);
      expect(find.byKey(const ValueKey('view_submitted_pgr12_1_action_button')), findsOneWidget);
      expect(find.text('View Submitted PGR12-1'), findsWidgets);

      // Verify absence of un-submitted in-preparation wording
      expect(find.textContaining('In Preparation'), findsNothing);
      expect(find.textContaining('Submit Chapters 1–3'), findsNothing);
      expect(find.textContaining('Apply for Proposal Defence'), findsNothing);
    });

    testWidgets('Opening PGR12-1 modal while locked shows read-only banner and hides editing controls', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: vm,
              candidateId: 'CGS-2026-PROP',
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin.mohd@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business and Management',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              supervisors: const [],
              isReadOnly: true,
              applicationId: 'APP-2026-SAZRIN-PGR12-1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('pgr12_1_post_pd_readonly_banner')), findsOneWidget);
      expect(find.text('PGR12-1 submitted — awaiting supervisor verification. Read-only.'), findsOneWidget);
      expect(find.byKey(const ValueKey('view_submitted_pgr12_1_close_button')), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);

      expect(find.text('Save Draft'), findsNothing);
      expect(find.text('Submit for Supervisor Endorsement'), findsNothing);
      expect(find.text('Replace'), findsNothing);
      expect(find.byTooltip('Remove file'), findsNothing);
    });

    test('Reconcile Sazrin case retains single authoritative APP-2026-SAZRIN-PGR12-1 case and metadata', () {
      final vm = ApplicationsViewModel();
      final sazrinApps = vm.applications.where(
        (a) => a.candidateId == 'CGS-2026-PROP' && a.applicationType == ApplicationType.pgr12_1ProposalDefence,
      ).toList();

      expect(sazrinApps.length, 1);
      final app = sazrinApps.first;
      expect(app.id, 'APP-2026-SAZRIN-PGR12-1');
      expect(app.orbitCaseRef, 'ORB-PGR12-2026-SAZ01');
      expect(app.candidateName, 'Sazrin bin Mohd');
      expect(app.programme, 'Doctor of Business Administration (DBA)');
      expect(app.faculty, 'Faculty of Business and Management');
      expect(app.titleControl.activeTitle, 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA');
      expect(app.supervisors.first.name, 'Prof. Dr. Ahmad Zaidi');
      expect(app.documents.any((d) => d.name == 'Proposal for PD_Sazrin Bin Mohd.pdf'), isTrue);
    });

    testWidgets('Candidate portal renders at 800x600, 1024x768, 1280x800, and 1920x1080 without RenderFlex overflow', (tester) async {
      final sizes = [
        const Size(800, 600),
        const Size(1024, 768),
        const Size(1280, 800),
        const Size(1920, 1080),
      ];

      final vm = ApplicationsViewModel();

      for (final size in sizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: CandidatePortalView(
                viewModel: vm,
                candidateId: 'CGS-2026-PROP',
                candidateName: 'Sazrin bin Mohd',
                candidateEmail: 'sazrin.mohd@oum.edu.my',
                faculty: 'Faculty of Business and Management',
                programme: 'Doctor of Business Administration (DBA)',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'Failed without overflow at $size');
      }
    });
  });

  group('2. One authoritative proposal file tests', () {
    test('Candidate, Supervisor, and Programme Director all resolve Proposal for PD_Sazrin Bin Mohd.pdf', () {
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      final propDoc = app.documents.firstWhere((d) => d.name.contains('Proposal'));
      expect(propDoc.name, 'Proposal for PD_Sazrin Bin Mohd.pdf');

      final supervisorReport = vm.getOrCreatePgr12_1Report(app);
      expect(supervisorReport.proposalDocumentName, 'Proposal for PD_Sazrin Bin Mohd.pdf');
    });

    testWidgets('Proposal viewer modal opens OrbitFilePreviewModal when Open in New Window is pressed', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1ProposalViewerModal(
              candidateName: 'Sazrin bin Mohd',
              candidateId: 'CGS-2026-PROP',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              documentName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
              isDocumentAvailable: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Proposal for PD_Sazrin Bin Mohd.pdf'), findsOneWidget);
      final openBtn = find.text('Open in New Window');
      expect(openBtn, findsOneWidget);
      await tester.tap(openBtn);
      await tester.pumpAndSettle();

      expect(find.byType(OrbitFilePreviewModal), findsOneWidget);
      expect(find.text('Document Preview — Proposal for PD_Sazrin Bin Mohd.pdf'), findsOneWidget);
    });

    testWidgets('Proposal viewer modal displays clear error with filename when unavailable', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Pgr12_1ProposalViewerModal(
              candidateName: 'Sazrin bin Mohd',
              candidateId: 'CGS-2026-PROP',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              documentName: 'Missing_Proposal_File.pdf',
              isDocumentAvailable: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cannot preview file "Missing_Proposal_File.pdf"'), findsOneWidget);
    });
  });

  group('3. Duplicate notification repair tests', () {
    test('Notification service deduplicates by deterministic event key', () {
      final notifService = OrbitNotificationService.instance;
      final key = OrbitNotificationService.generateDeterministicKey(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        eventType: 'supervisor_verification_submitted_zaidi',
        revision: 1,
      );

      notifService.addNotification(
        OrbitNotificationItem(
          id: key,
          personaId: 'ACAD-AHMAD-ZAIDI',
          title: 'PGR12-1 Supervisor Readiness Verification Submitted',
          message: 'First delivery',
          timestamp: DateTime.now(),
          isRead: false,
          destinationRoute: 'supervision',
          targetEntityId: 'CGS-2026-PROP',
          requiredRole: 'supervisor',
        ),
      );

      final countBefore = notifService.getNotifications('ACAD-AHMAD-ZAIDI').where((n) => n.id == key).length;
      expect(countBefore, 1);

      // Repeat same notification (rebuilding/refreshing/hot reload)
      notifService.addNotification(
        OrbitNotificationItem(
          id: key,
          personaId: 'ACAD-AHMAD-ZAIDI',
          title: 'PGR12-1 Supervisor Readiness Verification Submitted',
          message: 'Second duplicate delivery',
          timestamp: DateTime.now(),
          isRead: false,
          destinationRoute: 'supervision',
          targetEntityId: 'CGS-2026-PROP',
          requiredRole: 'supervisor',
        ),
      );

      final countAfter = notifService.getNotifications('ACAD-AHMAD-ZAIDI').where((n) => n.id == key).length;
      expect(countAfter, 1);
    });
  });

  group('4. Programme Director notification routing tests', () {
    test('Candidate submission notifies supervisor only and suppresses candidate notifications from Dr. Nusrah', () {
      final notifService = OrbitNotificationService.instance;
      // Pre-populate stale candidate notification for Dr. Nusrah
      notifService.addNotification(
        OrbitNotificationItem(
          id: 'STALE-CANDIDATE-NOTIF',
          personaId: 'ACAD-NUSRAH-SAMAT',
          title: 'Candidate Sazrin submitted PGR12-1',
          message: 'Stale direct submission',
          timestamp: DateTime.now(),
          isRead: false,
          destinationRoute: 'programme_director',
          targetEntityId: 'CGS-2026-PROP',
          requiredRole: 'programme_director',
        ),
      );

      final vm = ApplicationsViewModel();
      vm.submitPgr12_1ProposalDefence(
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin.mohd@oum.edu.my',
        faculty: 'Faculty of Business & Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Ahmad Zaidi',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM Academic',
            institutionName: 'Open University Malaysia',
            email: 'ahmad_zaidi@oum.edu.my',
            qualification: 'PhD',
            expertiseKeywords: ['Human Resource Management'],
            mainSupervisionCount: 5,
            coSupervisionCount: 2,
          ),
        ],
        actualWordCount: 35500,
        resubmissionVersion: 2, // use revision 2 so it is allowed to submit
      );

      // Stale candidate submission notification must be suppressed from Dr. Nusrah's queue
      final nusrahCandidateNotifs = notifService.getNotifications('ACAD-NUSRAH-SAMAT')
          .where((n) => n.targetEntityId == 'CGS-2026-PROP' && n.title.contains('Candidate Sazrin'));
      expect(nusrahCandidateNotifs.isEmpty, isTrue);

      // Supervisor receives notification
      final supervisorNotifs = notifService.getNotifications('ACAD-AHMAD-ZAIDI')
          .where((n) => n.targetEntityId == 'CGS-2026-PROP' && n.title.contains('PGR12-1 Proposal Defence Submission — Supervisor Verification Required'));
      expect(supervisorNotifs.isNotEmpty, isTrue);
      expect(supervisorNotifs.length, 1);
      final supNotif = supervisorNotifs.first;
      expect(supNotif.message, contains('Sazrin bin Mohd'));
      expect(supNotif.message, contains('CGS-2026-PROP'));
      expect(supNotif.message, contains('APP-2026-SAZRIN-PGR12-1'));
      expect(supNotif.effectiveDestination, contains('tab=pgr12_1'));
      expect(supNotif.effectiveDestination, contains('candidate=CGS-2026-PROP'));
    });

    test('Supervisor endorsement sends notification to Dr. Nusrah identifying Ahmad Zaidi as submitting supervisor', () {
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      final report = vm.getOrCreatePgr12_1Report(app);
      report.candidateActualWordCount = 35500;
      report.isFormattingChecklistVerifiedBySupervisor = true;
      for (final it in report.formattingChecklistItems) {
        it.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }

      vm.supervisorEndorsePgr12_1(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Ready for Proposal Defence',
        nominees: const [
          ExaminerNominee(
            name: 'Prof. Dr. Siti Rohani',
            role: 'External Assessor',
            institution: 'Universiti Malaya',
            designation: 'Professor',
            qualification: 'PhD in Management',
            expertise: 'Public Sector Governance',
            isCvAttached: true,
            cvFileName: 'CV_Prof_Siti_Rohani.pdf',
          ),
          ExaminerNominee(
            name: 'Assoc. Prof. Dr. Zainal Abidin',
            role: 'External Assessor',
            institution: 'Universiti Kebangsaan Malaysia',
            designation: 'Associate Professor',
            qualification: 'PhD in Human Resource',
            expertise: 'Organisational Behaviour',
            isCvAttached: true,
            cvFileName: 'CV_Assoc_Prof_Zainal.pdf',
          ),
        ],
      );

      final notifService = OrbitNotificationService.instance;
      final pdNotifs = notifService.getNotifications('ACAD-NUSRAH-SAMAT')
          .where((n) => n.targetEntityId == 'CGS-2026-PROP' && n.message.contains('Prof. Dr. Ahmad Zaidi'));
      expect(pdNotifs.isNotEmpty, isTrue);
    });
  });

  group('5. PGR12-2 window controls tests', () {
    testWidgets('PGR12-2 modal contains minimise, maximise, restore, and close window controls', (tester) async {
      final vm = ApplicationsViewModel();
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr122SubmissionModal(
              viewModel: vm,
              candidateId: 'CGS-2026-PROP',
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin.mohd@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              thesisTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              supervisors: const [],
              isProposalDefenceCompleted: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pgr12_2_minimize_button')), findsOneWidget);
      expect(find.byKey(const Key('pgr12_2_maximize_button')), findsOneWidget);
      expect(find.byKey(const Key('pgr12_2_close_button')), findsOneWidget);

      // Tap maximise -> restore button appears
      await tester.tap(find.byKey(const Key('pgr12_2_maximize_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pgr12_2_restore_button')), findsOneWidget);

      // Tap restore -> maximise button appears
      await tester.tap(find.byKey(const Key('pgr12_2_restore_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pgr12_2_maximize_button')), findsOneWidget);
    });

    for (final size in [
      const Size(800, 600),
      const Size(1024, 768),
      const Size(1280, 800),
      const Size(1920, 1080),
    ]) {
      testWidgets('PGR12-2 modal renders without overflow at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final vm = ApplicationsViewModel();
        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: Pgr122SubmissionModal(
                viewModel: vm,
                candidateId: 'CGS-2026-PROP',
                candidateName: 'Sazrin bin Mohd',
                candidateEmail: 'sazrin.mohd@oum.edu.my',
                programme: 'Doctor of Business Administration (DBA)',
                faculty: 'Faculty of Business & Management',
                thesisTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
                supervisors: const [],
                isProposalDefenceCompleted: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  });

  group('6. Assessor CV viewing tests', () {
    testWidgets('PD Review modal renders View CV button when CV is attached and opens preview modal', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      final appWithNominees = ApplicationCase(
        id: 'APP-TEST-PD-NOMINEES',
        orbitCaseRef: 'ORB-PGR12-TEST-01',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        candidateId: 'CGS-2026-PROP',
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin.mohd@oum.edu.my',
        faculty: 'Faculty of Business & Management',
        programme: 'Doctor of Business Administration (DBA)',
        stage: ApplicationStage.facultyReview,
        readiness: ReadinessStatus.ready,
        waitingWith: WaitingWithParty.programmeDirector,
        submittedDate: '10 Oct 2026',
        ageDays: 1,
        dueDays: 5,
        isOverdue: false,
        actualWordCount: 35500,
        titleControl: const TitleControlData(approvedTitle: 'RESEARCH TITLE'),
        ownership: const CaseOwnership(
          team: 'OUMGC',
          primaryOwner: 'Dr. Nusrah',
          backupOwner: 'Postgraduate Secretariat',
        ),
        nominees: const [
          ExaminerNominee(
            name: 'Prof. Dr. Siti Rohani',
            role: 'External Assessor',
            institution: 'Universiti Malaya',
            designation: 'Professor',
            qualification: 'PhD in Management',
            expertise: 'Public Sector Governance',
            isCvAttached: true,
            cvFileName: 'CV_Prof_Siti_Rohani.pdf',
          ),
          ExaminerNominee(
            name: 'Assoc. Prof. Dr. Zainal Abidin',
            role: 'External Assessor',
            institution: 'Universiti Kebangsaan Malaysia',
            designation: 'Associate Professor',
            qualification: 'PhD in Human Resource',
            expertise: 'Organisational Behaviour',
            isCvAttached: false,
            cvFileName: null,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: PdReviewModal(
              applicationCase: appWithNominees,
              programmeDirectorName: 'Dr. Nusrah binti Samat',
              viewModel: vm,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Siti Rohani has CV -> View CV button present
      expect(find.text('CV: CV_Prof_Siti_Rohani.pdf'), findsOneWidget);
      final viewCvBtn = find.byKey(const ValueKey('view_assessor_cv_prof__dr__siti_rohani'));
      expect(viewCvBtn, findsOneWidget);

      // Zainal Abidin has no CV -> "CV not supplied" displayed
      expect(find.text('CV not supplied'), findsOneWidget);

      // Tap View CV -> opens OrbitFilePreviewModal
      await tester.ensureVisible(viewCvBtn);
      await tester.pumpAndSettle();
      await tester.tap(viewCvBtn);
      await tester.pumpAndSettle();

      expect(find.byType(OrbitFilePreviewModal), findsOneWidget);
      expect(find.text('Document Preview — CV_Prof_Siti_Rohani.pdf'), findsOneWidget);
    });
  });

  group('7. Word-count rule tests', () {
    test('DBA proposal word count compliance: 29999 rejected; 30000, 33334, 35000, 35500, 40000 allowed', () {
      final req = ResearchLengthPolicy.getRequirement(
        programme: 'Doctor of Business Administration (DBA)',
        stage: AcademicStage.proposal,
      );

      // 29,999: rejected (below minimum)
      final assess29999 = req.assess(29999);
      expect(assess29999, ResearchLengthAssessment.belowMinimum);
      expect(assess29999.isCompliant, isFalse);
      expect(assess29999.isNonCompliant, isTrue);
      expect(isValidPgr12WordCount(29999), isFalse);

      // 30,000: allowed
      final assess30000 = req.assess(30000);
      expect(assess30000.isCompliant, isTrue);
      expect(assess30000.isNonCompliant, isFalse);
      expect(isValidPgr12WordCount(30000), isTrue);

      // 33,334: allowed
      final assess33334 = req.assess(33334);
      expect(assess33334.isCompliant, isTrue);
      expect(assess33334.isNonCompliant, isFalse);
      expect(isValidPgr12WordCount(33334), isTrue);

      // 35,000: allowed
      final assess35000 = req.assess(35000);
      expect(assess35000.isCompliant, isTrue);
      expect(assess35000.isNonCompliant, isFalse);
      expect(isValidPgr12WordCount(35000), isTrue);

      // 35,500: allowed
      final assess35500 = req.assess(35500);
      expect(assess35500.isCompliant, isTrue);
      expect(assess35500.isNonCompliant, isFalse);
      expect(isValidPgr12WordCount(35500), isTrue);

      // 40,000: allowed
      final assess40000 = req.assess(40000);
      expect(assess40000.isCompliant, isTrue);
      expect(assess40000.isNonCompliant, isFalse);
      expect(isValidPgr12WordCount(40000), isTrue);
    });

    test('Item 13 in authoritativeProposalFormattingChecklist clarifies 30,000 minimum', () {
      final item13 = authoritativeProposalFormattingChecklist.firstWhere((i) => i.number == 13);
      expect(item13.specification.contains('30,000 words minimum'), isTrue);
      expect(item13.specification.contains('reference range: 30,000–35,000 words'), isTrue);
    });
  });
}
