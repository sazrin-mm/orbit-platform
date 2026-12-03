import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_academic_review_tab.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_documents_tab.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_verification_tab.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_service.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    OrbitNotificationService.instance.resetForTesting();
    MockGovernanceRepository.clearMemoryCache();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
  });

  group('PGR12-1 Governance Role and Proposal Download Correction Tests', () {
    // -------------------------------------------------------------------------
    // Criteria 1 & 2: Governance Cards in Academic Review Tab
    // -------------------------------------------------------------------------
    testWidgets('1 & 2. Card 2 displays Programme Director Dr. Nusrah and Card 3 displays PGC Recommendation; Dean is not approving authority', (tester) async {
      final appVm = ApplicationsViewModel();
      final caseItem = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CaseAcademicReviewTab(
              application: caseItem,
              supervisors: caseItem.supervisors,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Card 2 must display Programme Director Academic Verification & Endorsement
      expect(find.text('Programme Director Academic Verification & Endorsement'), findsOneWidget);
      expect(find.textContaining('Dr. Nusrah binti Samat'), findsWidgets);

      // Card 3 must display Postgraduate Committee (PGC) Recommendation & Endorsement
      expect(find.text('PGC Recommendation & Endorsement'), findsOneWidget);
      expect(find.text('Postgraduate Committee (PGC)'), findsWidgets);

      // Dean / Deputy Dean must NOT be displayed as approving authority for PGR12-1
      expect(find.text('Faculty Recommendation & Endorsement'), findsNothing);
      expect(find.text('Dean / Deputy Dean (Faculty of Business and Management)'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // Criteria 3 & 4: Authoritative Proposal Download & Error Handling
    // -------------------------------------------------------------------------
    testWidgets('3. Clicking Preview / Download initiates actual browser download using authoritative proposal bytes', (tester) async {
      final appVm = ApplicationsViewModel();
      final caseItem = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      // Clear any prior download attempts
      OrbitFileService.resetTracking();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CaseDocumentsTab(
              application: caseItem,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Locate Preview / Download button for the proposal
      final downloadBtn = find.byKey(const ValueKey('case_doc_download_button'));
      expect(downloadBtn, findsOneWidget);

      await tester.tap(downloadBtn);
      await tester.pumpAndSettle();

      // Verify OrbitFileService recorded the download initiation with real anchor click
      expect(OrbitFileService.wasDownloadAnchorTriggered, isTrue);
      expect(OrbitFileService.lastAttemptedAction, equals('downloadFile'));
      expect(OrbitFileService.lastHandledFile, isNotNull);
      expect(OrbitFileService.lastHandledFile!.name, equals('Proposal for PD_Sazrin Bin Mohd.pdf'));
      expect(OrbitFileService.lastHandledFile!.bytes, isNotNull);
      expect(OrbitFileService.lastHandledFile!.bytes!.length, equals(1003170));
      expect(OrbitFileService.lastHandledFile!.mimeType, equals('application/pdf'));

      // Verify visible completion state in snackbar
      expect(find.textContaining('Download initiated: Proposal for PD_Sazrin Bin Mohd.pdf'), findsOneWidget);
    });

    testWidgets('4. If proposal file content is unavailable, the correct specific error message is shown', (tester) async {
      // Create a test application with an unresolvable dummy proposal document
      final dummyApp = ApplicationCase(
        id: 'APP-TEST-UNAVAILABLE-DOC',
        orbitCaseRef: 'ORB-PGR12-1-2026-999',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        candidateId: 'CGS-DUMMY',
        candidateName: 'Test Candidate',
        candidateEmail: 'test@oum.edu.my',
        faculty: 'Faculty of Business and Management',
        programme: 'Doctor of Business Administration (DBA)',
        stage: ApplicationStage.oumgcVerification,
        readiness: ReadinessStatus.actionRequired,
        waitingWith: WaitingWithParty.oumgc,
        submittedDate: '10 Oct 2026',
        ageDays: 1,
        dueDays: 5,
        isOverdue: false,
        titleControl: const TitleControlData(
          approvedTitle: 'Research Title Dummy',
        ),
        ownership: const CaseOwnership(
          team: 'OUMGC Operations',
          primaryOwner: 'Prototype Manager',
          backupOwner: 'Prototype Officer C',
        ),
        documents: const [
          VersionedDocument(
            id: 'DOC-MISSING-01',
            name: 'NonExistentProposal.pdf',
            version: 'v1.0',
            fileType: 'PDF',
            uploadedBy: 'Test Candidate',
            uploadedDate: '10 Oct 2026',
            sizeBytesString: '1.2 MB',
            status: DocumentStatus.verified,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CaseDocumentsTab(
              application: dummyApp,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final downloadBtn = find.text('Preview / Download');
      expect(downloadBtn, findsOneWidget);

      await tester.tap(downloadBtn);
      await tester.pumpAndSettle();

      // Specific error message per Part B.8
      expect(find.text('The submitted proposal file content is unavailable.'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criteria 5: Sazrin Nominees: Prof. Dr. Kenneth Tan & Assoc. Prof. Dr. Zabeda
    // -------------------------------------------------------------------------
    test('5. Sazrin DBA PGR12-1 record contains both Kenneth Tan and Zabeda Abdul Hamid as external assessor nominees', () {
      final appVm = ApplicationsViewModel();
      final caseItem = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      expect(caseItem.nominees.length, greaterThanOrEqualTo(2));

      final kenneth = caseItem.nominees.firstWhere((n) => n.name.contains('Kenneth Tan'));
      expect(kenneth.role, equals('External Assessor'));
      expect(kenneth.institution, equals('Universiti Malaya'));
      expect(kenneth.isExternal, isTrue);

      final zabeda = caseItem.nominees.firstWhere((n) => n.name.contains('Zabeda'));
      expect(zabeda.role, equals('External Assessor'));
      expect(zabeda.institution, equals('International Islamic University Malaysia'));
      expect(zabeda.isExternal, isTrue);
    });

    // -------------------------------------------------------------------------
    // Criteria 6: Nominee Validation for DBA (Min 2 external, no internals, no single nominee)
    // -------------------------------------------------------------------------
    test('6. Nominee validation enforces minimum 2 external assessors for DBA PGR12-1 and blocks internal academics', () {
      final appVm = ApplicationsViewModel();
      final caseItem = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      // Verify that internal academics are not present in Sazrin's nominees
      for (final nominee in caseItem.nominees) {
        expect(nominee.isExternal, isTrue);
        expect(nominee.institution, isNot(contains('Open University Malaysia')));
      }

      // Verify that the count is at least 2
      expect(caseItem.nominees.where((n) => n.isExternal).length, greaterThanOrEqualTo(2));
    });

    // -------------------------------------------------------------------------
    // Criteria 7: OUMGC Officer Assignment updates primary owner, team, manager oversight, waiting with
    // -------------------------------------------------------------------------
    test('7. Assigning case to Prototype Officer C updates primary owner, team, manager oversight, and waiting-with', () {
      final appVm = ApplicationsViewModel();
      const caseId = 'APP-2026-SAZRIN-PGR12-1';

      appVm.reassignCase(
        caseId,
        primaryOwner: 'Prototype Officer C',
        backupOwner: 'Prototype Officer B',
        reason: 'OUMGC workload assignment for Proposal Defence verification',
      );

      final reassignedCase = appVm.applications.firstWhere((a) => a.id == caseId);

      expect(reassignedCase.ownership.primaryOwner, equals('Prototype Officer C'));
      expect(reassignedCase.ownership.backupOwner, equals('Prototype Officer B'));
      expect(reassignedCase.ownership.team, equals('OUMGC Operations'));
      expect(reassignedCase.ownership.managerOversight, equals('Prototype Manager'));
      expect(reassignedCase.waitingWith, equals(WaitingWithParty.oumgc));
    });

    // -------------------------------------------------------------------------
    // Criteria 8: Officer B queue separation and processing restriction
    // -------------------------------------------------------------------------
    testWidgets('8. Prototype Officer B cannot process case assigned to Officer C and sees team-queue visibility notice', (tester) async {
      final appVm = ApplicationsViewModel();
      const caseId = 'APP-2026-SAZRIN-PGR12-1';

      appVm.reassignCase(
        caseId,
        primaryOwner: 'Prototype Officer C',
        backupOwner: 'Prototype Officer B',
        reason: 'OUMGC assignment to Officer C',
      );

      final assignedCase = appVm.applications.firstWhere((a) => a.id == caseId);

      // Set active profile to Officer B
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.officerBProfile;

      // In ApplicationsViewModel: Officer B's "My Cases" filter does NOT contain the case
      appVm.setQuickFilter('My Cases');
      expect(appVm.filteredApplications.any((a) => a.id == caseId), isFalse);

      // In ApplicationsViewModel: Shared queue ("All") DOES contain the case for team visibility
      appVm.setQuickFilter(null);
      expect(appVm.filteredApplications.any((a) => a.id == caseId), isTrue);

      // In UI: CaseVerificationTab displays team-queue visibility notice and disables actions
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CaseVerificationTab(
              application: assignedCase,
              onToggleChecklistItem: (_, __) {},
              onUpdateVerificationNotes: (_) {},
              onVerifyAndMarkReady: (_) {},
              onReturnForAction: (_, __) {},
              onMarkBlocked: (_, __) {},
              onSendFollowUp: (_, __) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Team visibility notice banner must be present
      expect(
        find.text('Team visibility only: This case is assigned to Prototype Officer C. Explicit assignment is required to process this case.'),
        findsOneWidget,
      );

      // Verify button must be disabled (null onPressed)
      final verifyButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Verify & Mark Ready for PGC'),
      );
      expect(verifyButton.onPressed, isNull);
    });

    // -------------------------------------------------------------------------
    // Criteria 9: Exactly one completed PGR01 record and one PGR12-1 record
    // -------------------------------------------------------------------------
    test('9. Exactly one completed PGR01 record and one PGR12-1 record exist for Sazrin', () {
      final appVm = ApplicationsViewModel();

      final sazrinCases = appVm.applications.where((a) => a.candidateName.contains('Sazrin bin Mohd')).toList();

      final pgr01Cases = sazrinCases.where((a) => a.applicationType == ApplicationType.pgr01Nomination).toList();
      final pgr12_1Cases = sazrinCases.where((a) => a.applicationType == ApplicationType.pgr12_1ProposalDefence).toList();

      expect(pgr01Cases.length, equals(1), reason: 'Exactly one PGR01 record must exist');
      expect(pgr12_1Cases.length, equals(1), reason: 'Exactly one PGR12-1 record must exist');

      final pgr01 = pgr01Cases.first;
      expect(pgr01.id, equals('APP-2026-SAZRIN-PGR01'));
      expect(pgr01.stage, equals(ApplicationStage.approved));

      final pgr12_1 = pgr12_1Cases.first;
      expect(pgr12_1.id, equals('APP-2026-SAZRIN-PGR12-1'));

      // PGR01 must be excluded from active supervisor nomination queue (pgr01_pgr02)
      appVm.setActiveTab('pgr01_pgr02');
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      // PGR01 must be visible in All Applications tab
      appVm.setActiveTab('all');
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isTrue);
    });

    // -------------------------------------------------------------------------
    // Criteria 10: PD endorsement moves case to OUMGC Verification & live state
    // -------------------------------------------------------------------------
    test('10. Authoritative live case is at OUMGC Verification with Prototype Manager and OUMGC Operations', () {
      final appVm = ApplicationsViewModel();
      final caseItem = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      // Stage must be OUMGC Verification
      expect(caseItem.stage, equals(ApplicationStage.oumgcVerification));

      // Primary Owner: Prototype Manager / OUMGC
      expect(caseItem.ownership.primaryOwner, contains('Prototype Manager'));

      // Team: OUMGC Operations
      expect(caseItem.ownership.team, equals('OUMGC Operations'));

      // Waiting With: OUMGC Operations
      expect(caseItem.waitingWith, equals(WaitingWithParty.oumgc));

      // Next action: Complete OUMGC verification and prepare the case for PGC staging
      expect(caseItem.nextAction, equals('Complete OUMGC verification and prepare the case for PGC staging'));

      // Nominees remain intact: Kenneth Tan & Zabeda Abdul Hamid
      expect(caseItem.nominees.length, greaterThanOrEqualTo(2));
      expect(caseItem.nominees.any((n) => n.name.contains('Kenneth Tan') && n.isExternal), isTrue);
      expect(caseItem.nominees.any((n) => n.name.contains('Zabeda') && n.isExternal), isTrue);

      // Verify endorseByProgrammeDirector logic explicitly
      final dummyFacultyApp = caseItem.copyWith(
        stage: ApplicationStage.facultyReview,
        waitingWith: WaitingWithParty.programmeDirector,
        ownership: caseItem.ownership.copyWith(
          primaryOwner: 'Dr. Nusrah binti Samat',
          team: 'Faculty of Business and Management',
        ),
      );
      appVm.updateApplication(dummyFacultyApp);

      final endorsed = appVm.endorseByProgrammeDirector(
        dummyFacultyApp.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        email: 'nusrah_samat@oum.edu.my',
        comments: 'Academic readiness and external assessor nominations verified.',
      );
      expect(endorsed, isTrue);

      final updated = appVm.getApplicationById(dummyFacultyApp.id)!;
      expect(updated.stage, equals(ApplicationStage.oumgcVerification));
      expect(updated.waitingWith, equals(WaitingWithParty.oumgc));
      expect(updated.ownership.team, equals('OUMGC Operations'));
      expect(updated.ownership.primaryOwner, contains('Prototype Manager'));
      expect(updated.nextAction, equals('Complete OUMGC verification and prepare the case for PGC staging'));
    });
  });
}
