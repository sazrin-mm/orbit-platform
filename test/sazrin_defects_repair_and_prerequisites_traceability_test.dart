import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_verification_tab.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/faculty_pgc_workspace_view.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const candidateId = 'CGS-2026-PROP';
  const applicationId = 'APP-2026-SAZRIN-PGR12-1';
  const candidateName = 'Sazrin bin Mohd';
  const candidateEmail = 'sazrin.mohd@oum.edu.my';
  const faculty = 'Faculty of Business and Management';
  const programme = 'Doctor of Business Administration (DBA)';
  const researchTitle = 'Strategic Leadership in Digital Transformation within Malaysian Telecommunications';

  late Uint8List pdfBytes;
  late String pdfSha256;

  setUpAll(() {
    final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    if (file.existsSync()) {
      pdfBytes = file.readAsBytesSync();
      pdfSha256 = ProposalPayloadRepository.computeSha256(pdfBytes);
    } else {
      pdfBytes = Uint8List.fromList('SAZRIN BIN MOHD RESEARCH PROPOSAL MANUSCRIPT DBA'.codeUnits);
      pdfSha256 = ProposalPayloadRepository.computeSha256(pdfBytes);
    }
  });

  const zaidiSupervisor = AcademicSupervisor(
    name: 'Prof. Dr. Ahmad Zaidi',
    role: 'Main Supervisor',
    affiliation: 'Faculty of Business and Management',
    institutionName: 'Open University Malaysia',
    email: 'ahmad_zaidi@oum.edu.my',
    canonicalAcademicId: 'ACAD-AHMAD-ZAIDI',
  );

  const sazrinDocuments = [
    VersionedDocument(
      id: 'DOC-PROP-SAZRIN-001',
      name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
      version: 'v1.0',
      fileType: 'PDF',
      uploadedBy: 'Sazrin bin Mohd (Candidate)',
      uploadedDate: 'Today',
      sizeBytesString: '1.29 MB',
      status: DocumentStatus.verified,
    ),
  ];

  const kennethNominee = ExaminerNominee(
    name: 'Prof. Dr. Kenneth Tan',
    role: 'External Assessor',
    institution: 'Universiti Malaya',
    designation: 'Professor of Strategic Management',
    qualification: 'PhD in Management (Monash)',
    expertise: 'Corporate Strategy & Innovation',
    isExternal: true,
    isCvAttached: true,
    cvFileName: 'cv_prof_kenneth_tan.pdf',
    coiStatus: 'COI Declaration Complete',
    isCoiCleared: true,
  );

  const zabedaNominee = ExaminerNominee(
    name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
    role: 'External Assessor',
    institution: 'Universiti Kebangsaan Malaysia',
    designation: 'Associate Professor of Business Administration',
    qualification: 'PhD in Business (UKM)',
    expertise: 'Leadership & Organisational Performance',
    isExternal: true,
    isCvAttached: true,
    cvFileName: 'cv_dr_zabeda_abdul_hamid.pdf',
    coiStatus: 'COI Declaration Complete',
    isCoiCleared: true,
  );

  void verifySupervisorChecklist(Pgr12_1SupervisorReport rep, ApplicationsViewModel vm) {
    rep.candidateActualWordCount = 33500;
    rep.isFormattingChecklistVerifiedBySupervisor = true;
    rep.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';
    rep.formattingChecklistVerifiedAt = DateTime.now();
    for (final it in rep.formattingChecklistItems) {
      it.supervisorStatus = SupervisorItemVerificationStatus.verified;
    }
    rep.normalizeChecklist();
    vm.saveSupervisorPgr12_1Draft(rep);
  }

  void storeSazrinProposalInPayloadRepo() {
    ProposalPayloadRepository.storeScopedProposal(
      applicationId: applicationId,
      candidateId: candidateId,
      documentVersion: 'v1.0',
      file: OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: pdfBytes.length,
        bytes: pdfBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: pdfSha256,
      ),
    );
  }

  setUp(() {
    SharedStorageService.clear();
    MockGovernanceRepository.clearMemoryCache();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
    OrbitNotificationService.instance.removeNotificationsWhere(
      personaId: 'ACAD-AHMAD-ZAIDI',
      test: (item) => true,
    );
    OrbitNotificationService.instance.removeNotificationsWhere(
      personaId: 'ACAD-NUSRAH-SAMAT',
      test: (item) => true,
    );
    storeSazrinProposalInPayloadRepo();
  });

  group('DEFECT 1 & 2: Verification of All 12 Mandatory Requirements', () {
    // -------------------------------------------------------------------------
    // TEST 1: Candidate submission creates exactly one supervisor notification
    // -------------------------------------------------------------------------
    test('1. Candidate submission creates exactly one supervisor notification with consolidated title and required metadata', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      expect(app.stage, ApplicationStage.supervisorVerification);

      final zaidiNotifs = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI');
      final consolidatedNotifs = zaidiNotifs.where(
        (n) => n.title == 'PGR12-1 Proposal Defence Submission — Supervisor Verification Required',
      ).toList();

      expect(consolidatedNotifs.length, equals(1));
      final notif = consolidatedNotifs.first;

      // Deterministic key: applicationId + eventType + revision
      final expectedKey = OrbitNotificationService.generateDeterministicKey(
        applicationId: applicationId,
        eventType: 'CANDIDATE_SUBMIT',
        revision: 1,
      );
      expect(notif.id, equals(expectedKey));

      // Verifies identification of candidate, ID, app ID, PGR12-1, proposal filename, deep link
      expect(notif.message, contains(candidateName));
      expect(notif.message, contains(candidateId));
      expect(notif.message, contains(applicationId));
      expect(notif.message, contains('Proposal Defence PGR12-1'));
      expect(notif.message, contains('.pdf'));
      expect(notif.effectiveDestination, contains('tab=pgr12_1'));
      expect(notif.effectiveDestination, contains('candidate=$candidateId'));

      // Ensure duplicate or legacy titles are absent
      expect(zaidiNotifs.any((n) => n.title == 'PGR12-1 Supervisor Readiness Verification Submitted'), isFalse);
      expect(zaidiNotifs.any((n) => n.title == 'PGR12-1 Proposal Defence Dossier Received'), isFalse);
    });

    // -------------------------------------------------------------------------
    // TEST 2: Rebuilding the ViewModel does not create a duplicate
    // -------------------------------------------------------------------------
    test('2. Rebuilding the ViewModel does not create a duplicate notification', () {
      final vm1 = ApplicationsViewModel();
      vm1.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      vm1.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      final countBefore = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI').length;
      expect(countBefore, equals(1));

      // Rebuild ViewModel instance
      final vm2 = ApplicationsViewModel();
      expect(vm2.applications.isNotEmpty, isTrue);

      final countAfter = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI').length;
      expect(countAfter, equals(1));
    });

    // -------------------------------------------------------------------------
    // TEST 3: Refreshing the browser does not create a duplicate
    // -------------------------------------------------------------------------
    test('3. Refreshing the browser / re-invoking submission does not create a duplicate', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      // Re-invoking submission throws StateError because already submitted
      expect(
        () => vm.submitPgr12_1ProposalDefence(
          candidateId: candidateId,
          candidateName: candidateName,
          candidateEmail: candidateEmail,
          faculty: faculty,
          programme: programme,
          researchTitle: researchTitle,
          supervisors: const [zaidiSupervisor],
          actualWordCount: 33500,
          documents: sazrinDocuments,
        ),
        throwsA(isA<StateError>()),
      );

      final zaidiNotifs = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI');
      expect(zaidiNotifs.length, equals(1));
    });

    // -------------------------------------------------------------------------
    // TEST 4: Supervisor endorsement creates exactly one Programme Director notification
    // -------------------------------------------------------------------------
    test('4. Supervisor endorsement creates exactly one Programme Director notification and zero supervisor self-notifications', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      vm.supervisorEndorsePgr12_1(
        applicationId: applicationId,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Candidate is fully prepared for DBA proposal defence.',
        nominees: const [kennethNominee, zabedaNominee],
      );

      // Verify Programme Director received exactly one notification
      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(nusrahNotifs.length, equals(1));
      expect(nusrahNotifs.first.title, contains('Programme Director Review Required'));

      // Verify Prof. Dr. Ahmad Zaidi has NO self-notification created
      final zaidiNotifs = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI');
      expect(zaidiNotifs.any((n) => n.title == 'PGR12-1 Supervisor Readiness Verification Submitted'), isFalse);
    });

    // -------------------------------------------------------------------------
    // TEST 5: OUMGC verification does not create duplicate governance records
    // -------------------------------------------------------------------------
    test('5. OUMGC verification does not create duplicate governance records', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      vm.supervisorEndorsePgr12_1(
        applicationId: applicationId,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Ready for PD Review',
        nominees: const [kennethNominee, zabedaNominee],
      );

      vm.endorseByProgrammeDirector(
        applicationId,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'Approved by Programme Director for OUMGC verification.',
      );

      final updatedApp = vm.applications.firstWhere((a) => a.id == applicationId);
      for (final item in updatedApp.verification.items) {
        vm.toggleChecklistItem(applicationId, item.id, true);
      }

      final verified = vm.verifyAndMarkReadyForPgc(applicationId);
      expect(verified, isTrue, reason: 'Validation errors: ${vm.getStagingValidationErrors(applicationId)}');

      final govVm = GovernanceViewModel(applicationsViewModel: vm);
      govVm.reloadData();
      final facultyCases = govVm.getFacultyCases('Faculty of Business and Management', subTab: 'Ready for Staging');
      final sazrinGovCases = facultyCases.where((c) => c.candidateId == candidateId || c.id == applicationId).toList();
      expect(sazrinGovCases.length, equals(1));
    });

    // -------------------------------------------------------------------------
    // TEST 6: An incomplete OUMGC checklist blocks PGC staging
    // -------------------------------------------------------------------------
    test('6. An incomplete OUMGC checklist blocks PGC staging', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      vm.supervisorEndorsePgr12_1(
        applicationId: applicationId,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Ready for PD',
        nominees: const [kennethNominee, zabedaNominee],
      );

      vm.endorseByProgrammeDirector(
        applicationId,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'PD approved',
      );

      // Do NOT complete checkpoints; attempt PGC staging
      final verified = vm.verifyAndMarkReadyForPgc(applicationId);
      expect(verified, isFalse);

      final errors = vm.getStagingValidationErrors(applicationId);
      expect(errors.any((e) => e.contains('OUMGC verification checkpoints')), isTrue);
    });

    // -------------------------------------------------------------------------
    // TEST 7: Sazrin is absent from PGC before verification
    // -------------------------------------------------------------------------
    test('7. Sazrin is absent from PGC before verification', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      final govVm = GovernanceViewModel(applicationsViewModel: vm);
      final pgcCases = govVm.getFacultyCases('Faculty of Business and Management', subTab: 'PGC Meeting');
      final publishedCases = govVm.getFacultyCases('Faculty of Business and Management', subTab: 'Published to PGC Members');
      final agendaCases = govVm.getFacultyCases('Faculty of Business and Management', subTab: 'Papers & Agenda');

      expect(pgcCases.any((c) => c.candidateId == candidateId || c.id == applicationId), isFalse);
      expect(publishedCases.any((c) => c.candidateId == candidateId || c.id == applicationId), isFalse);
      expect(agendaCases.any((c) => c.candidateId == candidateId || c.id == applicationId), isFalse);
    });

    // -------------------------------------------------------------------------
    // TEST 8: Sazrin appears exactly once in PGC after verification
    // -------------------------------------------------------------------------
    test('8. Sazrin appears exactly once in PGC after verification', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      vm.supervisorEndorsePgr12_1(
        applicationId: applicationId,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Ready for PD',
        nominees: const [kennethNominee, zabedaNominee],
      );

      vm.endorseByProgrammeDirector(
        applicationId,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'PD approved',
      );

      final updatedApp = vm.applications.firstWhere((a) => a.id == applicationId);
      for (final item in updatedApp.verification.items) {
        vm.toggleChecklistItem(applicationId, item.id, true);
      }

      final verified = vm.verifyAndMarkReadyForPgc(applicationId);
      expect(verified, isTrue);

      final currentApp = vm.applications.firstWhere((a) => a.id == applicationId);
      expect(currentApp.stage, equals(ApplicationStage.readyForPgc));
      expect(currentApp.waitingWith, equals(WaitingWithParty.pgcCommittee));

      final govVm = GovernanceViewModel(applicationsViewModel: vm);
      govVm.reloadData();
      final stagingCases = govVm.getFacultyCases('Faculty of Business and Management', subTab: 'Ready for Staging');
      final matches = stagingCases.where((c) => c.candidateId == candidateId || c.id == applicationId).toList();
      expect(matches.length, equals(1));
    });

    // -------------------------------------------------------------------------
    // TEST 9 & 10: PGC actions disabled before verification and enabled after
    // -------------------------------------------------------------------------
    testWidgets('9 & 10. PGC actions are disabled before verification and enabled only after verification', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      final govVm = GovernanceViewModel(applicationsViewModel: vm);
      govVm.selectCase(applicationId);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: FacultyPgcWorkspaceView(
                faculty: 'Faculty of Business and Management',
                viewModel: govVm,
                onBackToLanding: () {},
                onNavigateToApplications: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Before verification: buttons must be visibly disabled when unverified case is selected
      final publishBtnBefore = tester.widget<ElevatedButton>(find.byKey(const ValueKey('publish_to_pgc_members_button')));
      final presentBtnBefore = tester.widget<ElevatedButton>(find.byKey(const ValueKey('present_pgc_master_paper_button')));
      expect(publishBtnBefore.onPressed, isNull);
      expect(presentBtnBefore.onPressed, isNull);

      // Now complete verification through all gates
      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      vm.supervisorEndorsePgr12_1(
        applicationId: applicationId,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Ready for PD',
        nominees: const [kennethNominee, zabedaNominee],
      );
      vm.endorseByProgrammeDirector(
        applicationId,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'PD approved',
      );
      final updatedApp = vm.applications.firstWhere((a) => a.id == applicationId);
      for (final item in updatedApp.verification.items) {
        vm.toggleChecklistItem(applicationId, item.id, true);
      }
      final verified = vm.verifyAndMarkReadyForPgc(applicationId);
      expect(verified, isTrue);

      govVm.reloadData();
      govVm.selectCase(applicationId);
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: FacultyPgcWorkspaceView(
                faculty: 'Faculty of Business and Management',
                viewModel: govVm,
                onBackToLanding: () {},
                onNavigateToApplications: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final publishBtnAfter = tester.widget<ElevatedButton>(find.byKey(const ValueKey('publish_to_pgc_members_button')));
      final presentBtnAfter = tester.widget<ElevatedButton>(find.byKey(const ValueKey('present_pgc_master_paper_button')));
      expect(publishBtnAfter.onPressed, isNotNull);
      expect(presentBtnAfter.onPressed, isNotNull);
    });

    // -------------------------------------------------------------------------
    // TEST 11: The 8 displayed checkpoints are traceable to all 10 mandatory requirements
    // -------------------------------------------------------------------------
    testWidgets('11. The 8 displayed checkpoints are traceable to all 10 mandatory requirements with expandable detail', (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      storeSazrinProposalInPayloadRepo();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 33500,
        documents: sazrinDocuments,
      );

      expect(app.verification.items.length, equals(8));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: CaseVerificationTab(
              application: app,
              viewModel: vm,
              onToggleChecklistItem: (_, _) {},
              onUpdateVerificationNotes: (_) {},
              onVerifyAndMarkReady: (_) {},
              onReturnForAction: (_, _) {},
              onMarkBlocked: (_, _) {},
              onSendFollowUp: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Confirm exactly 8 checkpoints displayed
      expect(find.byType(CheckboxListTile), findsNWidgets(8));

      // Confirm requirements traceability header exists
      expect(find.textContaining('10 Prerequisites across 8 Checkpoints'), findsOneWidget);
      expect(find.text('Expand All Requirements'), findsOneWidget);

      // Tap "Expand All Requirements"
      await tester.tap(find.text('Expand All Requirements'));
      await tester.pumpAndSettle();

      // Confirm all 10 requirements are visible
      expect(find.textContaining('Requirement 1: Complete PGR12-1 application data'), findsOneWidget);
      expect(find.textContaining('Requirement 2: Candidate actual word count of at least 30,000 words'), findsOneWidget);
      expect(find.textContaining('Requirement 3: Authentic PDF proposal manuscript attachment'), findsOneWidget);
      expect(find.textContaining('Requirement 4: Supervisor 13-item formatting'), findsOneWidget);
      expect(find.textContaining('Requirement 5: Programme Director approval and endorsement'), findsOneWidget);
      expect(find.textContaining('Requirement 6: Minimum two qualified external assessor nominees'), findsOneWidget);
      expect(find.textContaining('Requirement 7: Assessor qualifications verified'), findsOneWidget);
      expect(find.textContaining('Requirement 8: Conflict-of-interest (COI) clearance'), findsOneWidget);
      expect(find.textContaining('Requirement 9: Faculty/programme recommendation'), findsOneWidget);
      expect(find.textContaining('Requirement 10: OUMGC administrative verification checkpoints'), findsOneWidget);

      // Confirm toggle changes to "Collapse All Requirements"
      expect(find.text('Collapse All Requirements'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 12: Existing valid workflows and historical records remain unchanged
    // -------------------------------------------------------------------------
    test('12. Existing valid workflows and historical records remain unchanged', () {
      final vm = ApplicationsViewModel();
      expect(vm.applications.length, greaterThanOrEqualTo(10));

      // Sazrin's completed PGR01 record exists and is approved
      final pgr01 = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');
      expect(pgr01.candidateId, equals('CGS-2026-PROP'));
      expect(pgr01.stage, equals(ApplicationStage.approved));
      expect(pgr01.applicationType, equals(ApplicationType.pgr01Nomination));

      // Ahmad Razak's active doctoral application remains intact
      final ahmadApp = vm.applications.firstWhere((a) => a.candidateId == 'CGS-2023-8819');
      expect(ahmadApp.candidateName, contains('Ahmad Razak'));
      expect(ahmadApp.supervisors.first.name, equals('Prof. Dr. Hamzah Ibrahim'));

      // Siti Hajar's thesis viva case remains intact
      final sitiApp = vm.applications.firstWhere((a) => a.candidateId == 'CGS-2022-7712');
      expect(sitiApp.candidateName, equals('Siti Hajar binti Osman'));
      expect(sitiApp.applicationType, equals(ApplicationType.pgr12_2VivaVoce));
      expect(sitiApp.stage, equals(ApplicationStage.draft));
    });
  });
}
