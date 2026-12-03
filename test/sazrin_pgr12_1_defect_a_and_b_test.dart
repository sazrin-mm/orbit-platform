import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/data/mock_applications_data.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_documents_tab.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_panel_nominees_tab.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_service.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/programme_director/views/widgets/pd_review_modal.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_application_tab.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    OrbitNotificationService.instance.resetForTesting();
    MockGovernanceRepository.clearMemoryCache();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;

    final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    final bytes = file.existsSync() ? file.readAsBytesSync() : Uint8List(0);
    if (bytes.isNotEmpty) {
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: bytes.length,
          bytes: bytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
          sha256Hash: ProposalPayloadRepository.computeSha256(bytes),
        ),
      );
    }
  });

  group('Sazrin bin Mohd PGR12-1 Defects A & B Live-State Repair Tests', () {
    // -------------------------------------------------------------------------
    // TEST 1: Kenneth Tan and Zabeda both appear in the live Panel / Nominees tab
    // -------------------------------------------------------------------------
    testWidgets('1. Kenneth Tan and Zabeda both appear in the live Panel / Nominees tab', (tester) async {
      final appVm = ApplicationsViewModel();
      appVm.selectCase('APP-2026-SAZRIN-PGR12-1');
      final caseItem = appVm.selectedCase!;

      // Verify authoritative nominee list contains exactly the two external nominees
      expect(caseItem.nominees.length, equals(2));
      expect(caseItem.nominees.any((n) => n.name.contains('Kenneth Tan')), isTrue);
      expect(caseItem.nominees.any((n) => n.name.contains('Zabeda')), isTrue);

      // Both must be external academics with non-OUM institutions
      final kenneth = caseItem.nominees.firstWhere((n) => n.name.contains('Kenneth Tan'));
      final zabeda = caseItem.nominees.firstWhere((n) => n.name.contains('Zabeda'));

      expect(kenneth.role, equals('External Assessor'));
      expect(kenneth.institution, equals('Universiti Malaya'));
      expect(kenneth.institution.toLowerCase().contains('open university malaysia'), isFalse);

      expect(zabeda.role, equals('External Assessor'));
      expect(zabeda.institution, equals('International Islamic University Malaysia'));
      expect(zabeda.institution.toLowerCase().contains('open university malaysia'), isFalse);

      // Render the actual Panel / Nominees Tab
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CasePanelNomineesTab(application: caseItem),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // UI assertions: both nominees must be visible
      expect(find.textContaining('Prof. Dr. Kenneth Tan'), findsOneWidget);
      expect(find.textContaining('Universiti Malaya'), findsOneWidget);
      expect(find.textContaining('Assoc. Prof. Dr. Zabeda Abdul Hamid'), findsOneWidget);
      expect(find.textContaining('International Islamic University Malaysia'), findsOneWidget);
      expect(find.text('2 Nominees'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 2: Both nominees survive PD endorsement and OUMGC handoff
    // -------------------------------------------------------------------------
    test('2. Both nominees survive PD endorsement and OUMGC handoff', () async {
      const caseId = 'APP-TEST-PD-HANDOFF';
      final baseApp = MockApplicationsData.initialApplications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      const kennethNominee = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD in Strategic Human Resource Management & Public Governance',
        expertise: 'Public Sector Workforce Productivity',
        isCvAttached: true,
        cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
        isExternal: true,
      );
      const zabedaNominee = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD in Business Administration / Management',
        expertise: 'Public Sector Management, Job Performance',
        isCvAttached: true,
        cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
        isExternal: true,
      );

      final facultyReviewCase = baseApp.copyWith(
        id: caseId,
        candidateId: 'CGS-TEST-PD',
        programme: 'Doctor of Business Administration (DBA)',
        stage: ApplicationStage.facultyReview,
        waitingWith: WaitingWithParty.programmeDirector,
        ownership: baseApp.ownership.copyWith(primaryOwner: 'Dr. Nusrah binti Samat'),
        nominees: [kennethNominee, zabedaNominee],
        actualWordCount: 33334,
      );

      final testApps = List<ApplicationCase>.from(MockApplicationsData.initialApplications)..add(facultyReviewCase);
      final appVm = ApplicationsViewModel(initialData: testApps);
      appVm.selectCase(caseId);

      expect(appVm.selectedCase!.nominees.length, equals(2));

      // Programme Director endorses
      final success = appVm.endorseByProgrammeDirector(
        caseId,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Formally endorsed for OUMGC verification.',
      );
      expect(success, isTrue);

      // Verify transition to OUMGC Verification
      final oumgcCase = appVm.applications.firstWhere((a) => a.id == caseId);
      expect(oumgcCase.stage, equals(ApplicationStage.oumgcVerification));
      expect(oumgcCase.waitingWith, equals(WaitingWithParty.oumgc));
      expect(oumgcCase.ownership.primaryOwner, contains('Prototype Manager'));

      // Both nominees survived PD endorsement & handoff
      expect(oumgcCase.nominees.length, equals(2));
      expect(oumgcCase.nominees[0].name, contains('Kenneth Tan'));
      expect(oumgcCase.nominees[1].name, contains('Zabeda'));

      // Also verify VM selectedCase stayed in sync
      appVm.selectCase(caseId);
      expect(appVm.selectedCase!.nominees.length, equals(2));
      expect(appVm.selectedCase!.stage, equals(ApplicationStage.oumgcVerification));
    });

    // -------------------------------------------------------------------------
    // TEST 3: A DBA case with only one external nominee cannot proceed
    // -------------------------------------------------------------------------
    test('3. A DBA case with only one external nominee cannot proceed', () async {
      const caseId = 'APP-TEST-DBA-SINGLE';
      final baseApp = MockApplicationsData.initialApplications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      const singleNominee = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD in Business Administration / Management',
        expertise: 'Public Sector Management',
        isCvAttached: true,
        isExternal: true,
      );

      final singleNomineeApp = baseApp.copyWith(
        id: caseId,
        candidateId: 'CGS-TEST-SINGLE',
        programme: 'Doctor of Business Administration (DBA)',
        stage: ApplicationStage.facultyReview,
        waitingWith: WaitingWithParty.programmeDirector,
        nominees: [singleNominee],
        actualWordCount: 33334,
      );

      final testApps = List<ApplicationCase>.from(MockApplicationsData.initialApplications)..add(singleNomineeApp);
      final appVm = ApplicationsViewModel(initialData: testApps);

      // PD endorsement must be blocked when fewer than 2 external nominees exist
      final pdEndorseResult = appVm.endorseByProgrammeDirector(
        caseId,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Attempted endorsement with single nominee.',
      );
      expect(pdEndorseResult, isFalse);

      // Even in oumgcVerification stage, verifyAndMarkReadyForPgc must block when fewer than 2 external nominees exist
      const oumgcCaseId = 'APP-TEST-DBA-OUMGC-SINGLE';
      final oumgcSingleApp = singleNomineeApp.copyWith(
        id: oumgcCaseId,
        candidateId: 'CGS-TEST-OUMGC-SINGLE',
        stage: ApplicationStage.oumgcVerification,
        waitingWith: WaitingWithParty.oumgc,
      );
      final testApps2 = List<ApplicationCase>.from(MockApplicationsData.initialApplications)..add(oumgcSingleApp);
      final appVm2 = ApplicationsViewModel(initialData: testApps2);

      appVm2.verifyAndMarkReadyForPgc(oumgcCaseId, pgcCycle: 'PGC Cycle 03/2026');
      expect(appVm2.applications.firstWhere((a) => a.id == oumgcCaseId).stage, equals(ApplicationStage.oumgcVerification));

      // With 2 external nominees, Sazrin's case can proceed to readyForPgc
      final sazrinVm = ApplicationsViewModel();
      sazrinVm.verifyAndMarkReadyForPgc('APP-2026-SAZRIN-PGR12-1', pgcCycle: 'PGC Cycle 03/2026');
      expect(sazrinVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1').stage, equals(ApplicationStage.readyForPgc));
    });

    // -------------------------------------------------------------------------
    // TEST 4: The nominee list remains identical after refresh and persona switching
    // -------------------------------------------------------------------------
    test('4. The nominee list remains identical after refresh and persona switching', () {
      final appVm = ApplicationsViewModel();
      final caseId = 'APP-2026-SAZRIN-PGR12-1';
      appVm.selectCase(caseId);

      final initialNominees = List<ExaminerNominee>.from(appVm.selectedCase!.nominees);
      expect(initialNominees.length, equals(2));

      // Persona Switch 1: Switch to Main Supervisor (Prof. Dr. Ahmad Zaidi)
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.supervisorAhmadZaidiProfile;
      appVm.selectCase(caseId);
      expect(appVm.selectedCase!.nominees.length, equals(2));
      expect(appVm.selectedCase!.nominees[0].name, equals(initialNominees[0].name));
      expect(appVm.selectedCase!.nominees[1].name, equals(initialNominees[1].name));

      // Persona Switch 2: Switch to Programme Director (Dr. Nusrah)
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.pdNusrahProfile;
      appVm.selectCase(caseId);
      expect(appVm.selectedCase!.nominees.length, equals(2));
      expect(appVm.selectedCase!.nominees[0].name, equals(initialNominees[0].name));
      expect(appVm.selectedCase!.nominees[1].name, equals(initialNominees[1].name));

      // Persona Switch 3: Switch to Prototype Manager (OUMGC)
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
      appVm.selectCase(caseId);
      expect(appVm.selectedCase!.nominees.length, equals(2));
      expect(appVm.selectedCase!.nominees[0].name, equals(initialNominees[0].name));
      expect(appVm.selectedCase!.nominees[1].name, equals(initialNominees[1].name));

      // Simulate Page Refresh: create fresh VM instance and verify persistence
      final refreshedVm = ApplicationsViewModel();
      refreshedVm.selectCase(caseId);
      expect(refreshedVm.selectedCase!.nominees.length, equals(2));
      expect(refreshedVm.selectedCase!.nominees[0].name, equals(initialNominees[0].name));
      expect(refreshedVm.selectedCase!.nominees[0].institution, equals('Universiti Malaya'));
      expect(refreshedVm.selectedCase!.nominees[1].name, equals(initialNominees[1].name));
      expect(refreshedVm.selectedCase!.nominees[1].institution, equals('International Islamic University Malaysia'));
    });

    // -------------------------------------------------------------------------
    // TEST 5: Ready for PGC cannot coexist with an editable or actionable 0/13 supervisor checklist
    // -------------------------------------------------------------------------
    testWidgets('5. Ready for PGC cannot coexist with an editable or actionable 0/13 supervisor checklist', (tester) async {
      final appVm = ApplicationsViewModel();
      final caseId = 'APP-2026-SAZRIN-PGR12-1';
      appVm.selectCase(caseId);

      // Verify that Sazrin's post-supervisor report has all 13 items verified
      final report = appVm.getOrCreatePgr12_1Report(appVm.selectedCase!, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      expect(report.isFormattingChecklistVerifiedBySupervisor, isTrue);
      expect(report.formattingChecklistItems.where((i) => i.isVerified).length, equals(13));

      // Invariant: If a case somehow has < 13 items verified, it CANNOT be marked readyForPgc
      const incompleteCaseId = 'APP-TEST-INCOMPLETE-CHECKLIST';
      final incompleteApp = appVm.selectedCase!.copyWith(
        id: incompleteCaseId,
        candidateId: 'CGS-TEST-INCOMPLETE',
        stage: ApplicationStage.oumgcVerification,
        waitingWith: WaitingWithParty.oumgc,
      );
      final testApps = List<ApplicationCase>.from(MockApplicationsData.initialApplications)..add(incompleteApp);
      final appVm2 = ApplicationsViewModel(initialData: testApps);
      final unverifiedReport = Pgr12_1SupervisorReport(
        id: 'PGR12-1-$incompleteCaseId',
        applicationId: incompleteCaseId,
        candidateId: 'CGS-TEST-INCOMPLETE',
        candidateName: 'Test Candidate',
        programme: 'Doctor of Business Administration (DBA)',
        learningCentre: 'Main Campus',
        icPassportNumber: '990101-14-1234',
        intake: 'May 2023 Intake',
        currentSemester: 'Semester 4',
        researchTitle: 'Test Research Title',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business and Management',
        candidateActualWordCount: 33334,
        isFormattingChecklistVerifiedBySupervisor: false,
      );
      appVm2.saveSupervisorPgr12_1Draft(unverifiedReport);

      // Trying to mark Ready for PGC with incomplete checklist MUST fail
      appVm2.verifyAndMarkReadyForPgc(incompleteCaseId, pgcCycle: 'PGC Cycle 03/2026');
      expect(appVm2.applications.firstWhere((a) => a.id == incompleteCaseId).stage, equals(ApplicationStage.oumgcVerification));

      // With complete 13 items verified, it can proceed
      appVm.verifyAndMarkReadyForPgc(caseId, pgcCycle: 'PGC Cycle 03/2026');
      expect(appVm.applications.firstWhere((a) => a.id == caseId).stage, equals(ApplicationStage.readyForPgc));

      // Now pump Pgr12_1SupervisorReportModal in read-only mode (as seen when Ready for PGC or OUMGC Verification)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              isReadOnly: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The button MUST say 'View Formatting Checklist', NOT 'Verify Formatting Checklist'
      expect(find.text('View Formatting Checklist'), findsOneWidget);
      expect(find.text('Verify Formatting Checklist'), findsNothing);

      // The checklist badge and status MUST display 13/13 items verified
      expect(find.text('13/13 ITEMS VERIFIED'), findsWidgets);
      expect(find.textContaining('13/13 items verified'), findsWidgets);

      // Tap 'View Formatting Checklist' to open the dialog
      await tester.ensureVisible(find.text('View Formatting Checklist'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View Formatting Checklist'));
      await tester.pumpAndSettle();

      // In read-only mode, the endorsement action button must NOT be present
      expect(find.text('Endorse & Save Verification'), findsNothing);
      expect(find.text('Endorse & Save'), findsNothing);
      expect(find.text('Verify All 13 Items'), findsNothing);
      expect(find.text('13/13 ITEMS VERIFIED'), findsWidgets);
      expect(find.textContaining('13/13 items verified'), findsWidgets);
      expect(find.text('Close'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // TEST 6: The proposal download still opens the authentic uploaded PDF
    // -------------------------------------------------------------------------
    testWidgets('6. The proposal download still opens the authentic uploaded PDF', (tester) async {
      final appVm = ApplicationsViewModel();
      appVm.selectCase('APP-2026-SAZRIN-PGR12-1');
      final caseItem = appVm.selectedCase!;

      OrbitFileService.resetTracking();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CaseDocumentsTab(application: caseItem),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final downloadBtn = find.byKey(const ValueKey('case_doc_download_button'));
      expect(downloadBtn, findsOneWidget);

      await tester.tap(downloadBtn);
      await tester.pumpAndSettle();

      expect(OrbitFileService.wasDownloadAnchorTriggered, isTrue);
      expect(OrbitFileService.lastAttemptedAction, equals('downloadFile'));
      expect(OrbitFileService.lastHandledFile, isNotNull);
      expect(OrbitFileService.lastHandledFile!.name, equals('Proposal for PD_Sazrin Bin Mohd.pdf'));
      expect(OrbitFileService.lastHandledFile!.bytes, isNotNull);
      expect(OrbitFileService.lastHandledFile!.bytes!.length, equals(1003170));
      expect(OrbitFileService.lastHandledFile!.mimeType, equals('application/pdf'));

      expect(find.textContaining('Download initiated: Proposal for PD_Sazrin Bin Mohd.pdf'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 7: Both Kenneth Tan and Zabeda appear in Dr. Nusrah's PD Review Modal
    // -------------------------------------------------------------------------
    testWidgets('7. Both Kenneth Tan and Zabeda appear in Dr. Nusrah PD review modal', (tester) async {
      final appVm = ApplicationsViewModel();
      appVm.selectCase('APP-2026-SAZRIN-PGR12-1');
      final caseItem = appVm.selectedCase!;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdReviewModal(
              viewModel: appVm,
              applicationCase: caseItem,
              programmeDirectorName: 'Dr. Nusrah binti Samat',
              programmeDirectorProgramme: 'Doctor of Business Administration (DBA)',
              authorizedProgrammes: const ['Doctor of Business Administration (DBA)'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Prof. Dr. Kenneth Tan'), findsOneWidget);
      expect(find.textContaining('Assoc. Prof. Dr. Zabeda Abdul Hamid'), findsOneWidget);
      expect(find.textContaining('Universiti Malaya'), findsOneWidget);
      expect(find.textContaining('International Islamic University Malaysia'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 8: Part C of supervisor report displays both Kenneth Tan and Zabeda
    // -------------------------------------------------------------------------
    testWidgets('8. Part C of supervisor report displays both Kenneth Tan and Zabeda', (tester) async {
      final appVm = ApplicationsViewModel();
      appVm.selectCase('APP-2026-SAZRIN-PGR12-1');
      final caseItem = appVm.selectedCase!;
      final report = appVm.getOrCreatePgr12_1Report(caseItem);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              isReadOnly: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Prof. Dr. Kenneth Tan'), findsWidgets);
      expect(find.textContaining('Assoc. Prof. Dr. Zabeda Abdul Hamid'), findsWidgets);
      expect(find.textContaining('Complete: 2'), findsOneWidget);
      expect(find.textContaining('Complete: 1'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // TEST 9: Status banner shows OUMGC VERIFICATION — READ ONLY when in OUMGC stage
    // -------------------------------------------------------------------------
    testWidgets('9. Status banner shows OUMGC VERIFICATION — READ ONLY when in OUMGC stage', (tester) async {
      final appVm = ApplicationsViewModel();
      appVm.selectCase('APP-2026-SAZRIN-PGR12-1');
      final caseItem = appVm.selectedCase!;
      final report = appVm.getOrCreatePgr12_1Report(caseItem);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              isReadOnly: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // In OUMGC Verification, banner must display STATUS: OUMGC VERIFICATION — READ ONLY
      expect(find.text('STATUS: OUMGC VERIFICATION — READ ONLY'), findsOneWidget);
      expect(find.text('STATUS: READY FOR PGC — READ ONLY'), findsNothing);
      expect(find.text('13/13 ITEMS VERIFIED'), findsWidgets);
      expect(find.text('View Formatting Checklist'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 10: CaseApplicationTab displays both Kenneth Tan and Zabeda
    // -------------------------------------------------------------------------
    testWidgets('10. CaseApplicationTab displays both Kenneth Tan and Zabeda', (tester) async {
      final appVm = ApplicationsViewModel();
      appVm.selectCase('APP-2026-SAZRIN-PGR12-1');
      final caseItem = appVm.selectedCase!;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CaseApplicationTab(application: caseItem),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Prof. Dr. Kenneth Tan'), findsOneWidget);
      expect(find.textContaining('Assoc. Prof. Dr. Zabeda Abdul Hamid'), findsOneWidget);
    });
  });
}
