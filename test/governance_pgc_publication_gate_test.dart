import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart'
    hide AcademicSupervisor, ExaminerNominee;
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/faculty_pgc_workspace_view.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/main.dart';

void _setupSazrinInOumgcVerification(ApplicationsViewModel vm) {
  const sazrinCandId = 'CGS-2026-PROP';
  const sazrinAppId = 'APP-2026-SAZRIN-PGR12-1';
  const profZaidi = 'Prof. Dr. Ahmad Zaidi';
  const drNusrah = 'Dr. Nusrah Samat';
  const enteredWc = 34100;

  final dummyProposalDoc = [
    const VersionedDocument(
      id: 'DOC-PROP-1',
      name: 'Sazrin_DBA_Proposal_Manuscript.pdf',
      version: 'v1.0',
      fileType: 'PDF',
      uploadedBy: 'Sazrin bin Mohd (Candidate)',
      uploadedDate: 'Today',
      sizeBytesString: '1.2 MB',
      status: DocumentStatus.verified,
    ),
  ];

  // 1. Submit PGR12-1
  vm.submitPgr12_1ProposalDefence(
    candidateId: sazrinCandId,
    candidateName: 'Sazrin bin Mohd',
    candidateEmail: 'sazrin.mohd@oum.edu.my',
    faculty: 'Faculty of Business and Management',
    programme: 'Doctor of Business Administration (DBA)',
    researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
    supervisors: [
      const AcademicSupervisor(
        name: profZaidi,
        role: 'Main Supervisor',
        affiliation: 'Internal OUM',
      ),
    ],
    actualWordCount: enteredWc,
    documents: dummyProposalDoc,
  );

  // 2. Supervisor checklist & nominees
  final app = vm.applications.firstWhere((a) => a.id == sazrinAppId);
  final report = vm.getOrCreatePgr12_1Report(app);
  for (final item in report.formattingChecklistItems) {
    item.supervisorStatus = SupervisorItemVerificationStatus.verified;
  }
  report.isFormattingChecklistVerifiedBySupervisor = true;
  report.candidateActualWordCount = enteredWc;

  final nominees = [
    const ExaminerNominee(
      name: 'Prof. Dr. Kenneth Tan',
      role: 'External Assessor',
      institution: 'Universiti Malaya',
      designation: 'Professor',
      qualification: 'PhD in Strategic Human Resource Management & Public Governance',
      expertise: 'Public Sector Workforce Productivity',
      isCvAttached: true,
      cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
      coiStatus: 'COI Declaration Complete',
      isCoiCleared: true,
      nominationSource: 'Main Supervisor',
      email: 'kenneth.tan@um.edu.my',
      phone: '+60 12-334 4112',
      isExternal: true,
    ),
    const ExaminerNominee(
      name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      role: 'External Assessor',
      institution: 'International Islamic University Malaysia',
      designation: 'Associate Professor',
      qualification: 'PhD in Business Administration / Management',
      expertise: 'Public Sector Management',
      isCvAttached: true,
      cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
      coiStatus: 'COI Declaration Complete',
      isCoiCleared: true,
      nominationSource: 'Main Supervisor',
      email: 'zabeda@iium.edu.my',
      phone: '+60 3-6421 6421',
      isExternal: true,
    ),
  ];

  vm.saveSupervisorPgr12_1Draft(report);
  vm.endorseSupervisorReadiness(
    sazrinAppId,
    supervisorName: profZaidi,
    remarks: 'Candidate is fully prepared for proposal defence.',
    nominees: nominees,
  );

  // 3. Programme Director endorsement moves case to OUMGC Verification
  vm.endorseByProgrammeDirector(
    sazrinAppId,
    endorserName: drNusrah,
    academicId: 'ACAD-NUSRAH-SAMAT',
    comments: 'Proposal is rigorous and assessor panel meets faculty standards.',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String expectedFeedbackMessage =
      'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.';

  setUp(() {
    SharedStorageService.clear();
    MockGovernanceRepository.clearMemoryCache();
    ProposalPayloadRepository.clearSession();
  });

  group('PGC Publication Gate & Governance Protocol Tests', () {
    test('1. Sazrin in OUMGC Verification is absent from PGC Meeting and cannot be staged or published', () {
      final appVm = ApplicationsViewModel();
      _setupSazrinInOumgcVerification(appVm);
      final govVm = GovernanceViewModel(applicationsViewModel: appVm);

      // Verify Sazrin initial state: in OUMGC verification
      final sazrin = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(sazrin.stage, ApplicationStage.oumgcVerification);
      expect(sazrin.isOumgcVerified, isFalse);

      // Sazrin must not be considered eligible for PGC
      expect(appVm.isApplicationEligibleForPgc(sazrin), isFalse);

      // PGC views for FBM (Faculty of Business and Management) must not include Sazrin in PGC Published or Ready for Staging
      final fbmPublished = govVm.getFacultyCases(
        'Faculty of Business and Management',
        subTab: 'Published to PGC Member',
      );
      expect(fbmPublished.any((c) => c.id == sazrin.id || c.candidateId == sazrin.candidateId), isFalse);

      final fbmStaging = govVm.getFacultyCases(
        'Faculty of Business and Management',
        subTab: 'Ready for Staging',
      );
      expect(fbmStaging.any((c) => c.id == sazrin.id || c.candidateId == sazrin.candidateId), isFalse);
    });

    test('2. Direct service method invocation is rejected with authoritative feedback message', () {
      final appVm = ApplicationsViewModel();
      _setupSazrinInOumgcVerification(appVm);
      final govVm = GovernanceViewModel(applicationsViewModel: appVm);
      final sazrin = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      // Select unverified Sazrin case
      govVm.selectCase(sazrin.id);
      expect(govVm.isSelectedCaseEligibleForPgc, isFalse);
      expect(govVm.pgcPublicationIneligibilityReason, expectedFeedbackMessage);

      // Direct call to publishToPgcMembers must throw StateError with exact message
      expect(
        () => govVm.publishToPgcMembers(
          faculty: 'Faculty of Business and Management',
          cycleCode: 'PGC Cycle 09/2026',
          publishedBy: 'Secretariat Officer',
        ),
        throwsA(
          isA<StateError>().having((e) => e.message, 'message', expectedFeedbackMessage),
        ),
      );

      // Direct call to publishPgcPreRead on unverified case must throw StateError with exact message
      expect(
        () => govVm.publishPgcPreRead(
          caseId: sazrin.id,
          publishedBy: 'Secretariat Officer',
        ),
        throwsA(
          isA<StateError>().having((e) => e.message, 'message', expectedFeedbackMessage),
        ),
      );
    });

    test('3. GovernanceGatekeeper rejects unverified modern cases from PGC Scheduled and Staging', () {
      final appVm = ApplicationsViewModel();
      _setupSazrinInOumgcVerification(appVm);
      final govVm = GovernanceViewModel(applicationsViewModel: appVm);
      final sazrin = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      // Create an unverified modern GovernanceCase copy
      final unverifiedCase = govVm.cases.first.copyWith(
        id: sazrin.id,
        candidateName: sazrin.candidateName,
        candidateId: sazrin.candidateId,
        orbitCaseRef: sazrin.orbitCaseRef,
        faculty: sazrin.faculty,
        programme: sazrin.programme,
        stage: GovernanceStage.readyForPgc,
        oumgcVerification: const OumgcVerificationRecord(
          verifierName: 'Encik Hafiz bin Yusof',
          verifiedAt: '12 Aug 2026',
          status: OumgcVerificationStatus.awaitingOumgcVerification,
          isReadyForPgc: false,
        ),
      );

      // Transition to pgcScheduled must be blocked
      final scheduledGuard = GovernanceGatekeeper.canTransition(unverifiedCase, GovernanceStage.pgcScheduled);
      expect(scheduledGuard.isAllowed, isFalse);
      expect(scheduledGuard.reason, expectedFeedbackMessage);

      // Staging for PGC must be blocked
      final stagingGuard = GovernanceGatekeeper.canStageForPgc(unverifiedCase);
      expect(stagingGuard.isAllowed, isFalse);
      expect(stagingGuard.reason, expectedFeedbackMessage);

      // Transition to readyForPgc must be blocked
      final readyGuard = GovernanceGatekeeper.canTransition(unverifiedCase, GovernanceStage.readyForPgc);
      expect(readyGuard.isAllowed, isFalse);
      expect(readyGuard.reason, expectedFeedbackMessage);
    });

    test('4. FacultyWorkspaceStageHelper maps tab names and aliases correctly', () {
      expect(
        FacultyWorkspaceStageHelper.fromTabName('Published to PGC Member'),
        FacultyWorkspaceStage.publishedOrCirculated,
      );
      expect(
        FacultyWorkspaceStageHelper.fromTabName('Published to PGC Members'),
        FacultyWorkspaceStage.publishedOrCirculated,
      );
      expect(
        FacultyWorkspaceStageHelper.fromTabName('Published / Circulated'),
        FacultyWorkspaceStage.publishedOrCirculated,
      );
      expect(
        FacultyWorkspaceStageHelper.fromTabName('published'),
        FacultyWorkspaceStage.publishedOrCirculated,
      );
      expect(
        FacultyWorkspaceStageHelper.fromTabName('OUMGC Verification'),
        FacultyWorkspaceStage.oumgcVerification,
      );
    });

    test('5. Completed OUMGC verification promotes application to readyForPgc and enables PGC publication', () {
      final appVm = ApplicationsViewModel();
      _setupSazrinInOumgcVerification(appVm);
      final govVm = GovernanceViewModel(applicationsViewModel: appVm);
      final sazrin = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      // Satisfy all OUMGC verification checkpoints
      for (final item in sazrin.verification.items) {
        appVm.toggleChecklistItem(sazrin.id, item.id, true);
      }

      // Verify and mark ready
      final verified = appVm.verifyAndMarkReadyForPgc(sazrin.id, pgcCycle: 'PGC Cycle 09/2026');
      expect(verified, isTrue);

      final updatedApp = appVm.applications.firstWhere((a) => a.id == sazrin.id);
      expect(updatedApp.stage, ApplicationStage.readyForPgc);
      expect(updatedApp.isOumgcVerified, isTrue);
      expect(appVm.isApplicationEligibleForPgc(updatedApp), isTrue);

      // Refresh governance view model cases from repository
      govVm.reloadData();

      // Sazrin must now be eligible in governance
      expect(govVm.isCaseIdEligibleForPgc(sazrin.id), isTrue);

      // Select Sazrin
      govVm.selectCase(sazrin.id);
      expect(govVm.isSelectedCaseEligibleForPgc, isTrue);
      expect(govVm.pgcPublicationIneligibilityReason, isNull);

      // Publication now succeeds
      expect(
        () => govVm.publishToPgcMembers(
          faculty: 'Faculty of Business and Management',
          cycleCode: 'PGC Cycle 09/2026',
          publishedBy: 'Secretariat Officer',
        ),
        returnsNormally,
      );

      // Case is now scheduled and published
      final publishedCase = govVm.cases.firstWhere((c) => c.id == sazrin.id);
      expect(publishedCase.stage, GovernanceStage.pgcScheduled);
      expect(publishedCase.paper.isPreReadPublished, isTrue);
    });

    testWidgets('6. FacultyPgcWorkspaceView UI buttons are disabled when unverified case is selected', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      final appVm = ApplicationsViewModel();
      _setupSazrinInOumgcVerification(appVm);
      final govVm = GovernanceViewModel(applicationsViewModel: appVm);

      // Unverified Sazrin selected
      govVm.selectCase('APP-2026-SAZRIN-PGR12-1');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FacultyPgcWorkspaceView(
              faculty: 'Faculty of Business and Management',
              viewModel: govVm,
              onBackToLanding: () {},
              onNavigateToApplications: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find Publish to PGC Members button
      final publishButtonFinder = find.byKey(const ValueKey('publish_to_pgc_members_button'));
      expect(publishButtonFinder, findsOneWidget);

      final ElevatedButton publishButton = tester.widget(publishButtonFinder);
      expect(publishButton.onPressed, isNull, reason: 'Button must be disabled when unverified case is selected');

      // Find Present Master Paper button
      final presentButtonFinder = find.byKey(const ValueKey('present_pgc_master_paper_button'));
      expect(presentButtonFinder, findsOneWidget);

      final ElevatedButton presentButton = tester.widget(presentButtonFinder);
      expect(presentButton.onPressed, isNull, reason: 'Present button must be disabled when unverified case is selected');

      // Helper text must be displayed
      final helperTextFinder = find.byKey(const ValueKey('pgc_publication_ineligibility_helper_text'));
      expect(helperTextFinder, findsOneWidget);
      expect(find.text(expectedFeedbackMessage), findsWidgets);
    });

    testWidgets('7. Route guard intercepts PGC navigation for unverified case and redirects with SnackBar', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      await tester.pumpWidget(
        const OrbitApp(
          initialRoute: 'governance_pgc?case=APP-2026-SAZRIN-PGR12-1',
        ),
      );
      await tester.pumpAndSettle();

      // Feedback SnackBar must be displayed
      expect(find.text(expectedFeedbackMessage), findsOneWidget);
    });
  });
}
