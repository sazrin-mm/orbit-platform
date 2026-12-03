import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/admin_template_repository.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_profile_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/dashboard/views/dashboard_view.dart';
import 'package:orbit_platform/features/programme_director/views/programme_director_action_view.dart';
import 'package:orbit_platform/features/supervision/views/assessor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/debug/orbit_debug_switch_panel.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    AssessorAppointmentService.resetSimulationState();
    AdminTemplateRepository.resetDefaults();
    ProposalPayloadRepository.clearSession();
    InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
    OrbitDebugTracker.reset();
  });

  group('ORB-CORE-IDENTITY-RESCUE-004 Regression Suite', () {
    testWidgets('1. Seamless persona transitions via actual dropdown: Sazrin -> Manager, then Manager -> Sazrin -> Ahmad -> Nusrah -> Mutalib -> Zabeda -> Manager', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'candidates'));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(OrbitDebugTracker.buildId, equals('ORBIT-BLD-20261025-04-R4'));
      expect(OrbitDebugTracker.committedProfileId, equals('candidate_sazrin'));

      // 1. First prove Sazrin -> Manager works via actual dropdown
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_manager')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(DashboardView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.text('Prototype Manager'), findsWidgets);
      expect(find.text('OUMGC'), findsWidgets);
      expect(OrbitDebugTracker.committedProfileId, equals('manager'));
      expect(OrbitDebugTracker.profileCapturedByWorkspace, equals('manager'));
      expect(OrbitDebugTracker.lastSwitchException, isNull);
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B9_DESTINATION_FRAME'));

      // 2. Full chain: Manager -> Sazrin -> Ahmad -> Nusrah -> Mutalib -> Zabeda -> Manager
      // Manager -> Sazrin
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_candidate_sazrin')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.text('Sazrin bin Mohd'), findsWidgets);
      expect(find.text('CGS-2026-PROP'), findsWidgets);
      expect(OrbitDebugTracker.committedProfileId, equals('candidate_sazrin'));
      expect(OrbitDebugTracker.lastSwitchException, isNull);
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B9_DESTINATION_FRAME'));

      // Sazrin -> Ahmad Zaidi (Main Supervisor)
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_supervisor_ahmad_zaidi')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.text('Prof. Dr. Ahmad Zaidi'), findsWidgets);
      expect(OrbitDebugTracker.committedProfileId, equals('supervisor_ahmad_zaidi'));
      expect(OrbitDebugTracker.profileCapturedByWorkspace, equals('supervisor_ahmad_zaidi'));
      expect(OrbitDebugTracker.lastSwitchException, isNull);
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B9_DESTINATION_FRAME'));

      // Ahmad -> Nusrah (Programme Director)
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_pd_nusrah')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.byType(SupervisorWorkspaceView), findsNothing);
      expect(find.text('Dr. Nusrah binti Samat'), findsWidgets);
      expect(OrbitDebugTracker.committedProfileId, equals('pd_nusrah'));
      expect(OrbitDebugTracker.profileCapturedByWorkspace, equals('pd_nusrah'));
      expect(OrbitDebugTracker.lastSwitchException, isNull);
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B9_DESTINATION_FRAME'));

      // Nusrah -> Mutalib (Assessor Dr. Abdul Mutalib)
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_assessor_mutalib')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('assessor_mutalib'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);
      expect(find.textContaining('Dr. Abdul Mutalib'), findsWidgets);
      expect(OrbitDebugTracker.committedProfileId, equals('assessor_mutalib'));
      expect(OrbitDebugTracker.profileCapturedByWorkspace, equals('assessor_mutalib'));
      expect(OrbitDebugTracker.lastSwitchException, isNull);
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B9_DESTINATION_FRAME'));

      // Mutalib -> Zabeda (Assessor Assoc. Prof. Dr. Zabeda)
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_assessor_zabeda')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('assessor_zabeda'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Zabeda Abdul Hamid'), findsWidgets);
      expect(OrbitDebugTracker.committedProfileId, equals('assessor_zabeda'));
      expect(OrbitDebugTracker.profileCapturedByWorkspace, equals('assessor_zabeda'));
      expect(OrbitDebugTracker.lastSwitchException, isNull);
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B9_DESTINATION_FRAME'));

      // Zabeda -> Manager
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_manager')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(DashboardView), findsOneWidget);
      expect(find.byType(AssessorWorkspaceView), findsNothing);
      expect(find.text('Prototype Manager'), findsWidgets);
      expect(OrbitDebugTracker.committedProfileId, equals('manager'));
      expect(OrbitDebugTracker.profileCapturedByWorkspace, equals('manager'));
      expect(OrbitDebugTracker.lastSwitchException, isNull);
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B9_DESTINATION_FRAME'));
    });

    testWidgets('2. Switching from Candidate Profile route directly mounts destination workspace: Sazrin My Profile -> Ahmad Zaidi', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Start on Candidate Profile as Sazrin
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'candidate_profile'));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidateProfileView), findsOneWidget);
      expect(find.text('MY PROFILE'), findsWidgets);

      // Switch directly to Prof. Dr. Ahmad Zaidi via dropdown
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_supervisor_ahmad_zaidi')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byType(CandidateProfileView), findsNothing);
      expect(find.text('Prof. Dr. Ahmad Zaidi'), findsWidgets);
      expect(OrbitDebugTracker.committedProfileId, equals('supervisor_ahmad_zaidi'));
      expect(OrbitDebugTracker.lastSwitchException, isNull);
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B9_DESTINATION_FRAME'));
    });

    testWidgets('3. Diagnostic boundary isolation and controlled failure rollback inside real transaction with mounted OrbitApp', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'candidates'));
      await tester.pumpAndSettle();

      expect(OrbitDebugTracker.committedProfileId, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(OrbitDebugTracker.committedProfileId, isNot(equals('uninitialized')));

      // Inject controlled failure inside the real transaction at B3_STATE_PREP
      OrbitDebugTracker.testSwitchFailureInjector = (profileId, boundary) {
        throw Exception('Controlled failure during state prep at $boundary');
      };

      // Trigger switch via actual production dropdown composition
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_manager')));
      await tester.pumpAndSettle();

      // Assert:
      // 1. OrbitApp remains mounted and previous identity & route remain consistent
      expect(find.byType(OrbitApp), findsOneWidget);
      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.byType(DashboardView), findsNothing);

      // 2. Failure is immediately visible on diagnostic panel
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B3_STATE_PREP_FAILED'));
      expect(OrbitDebugTracker.lastBoundaryReached, isNot(equals('B9_DESTINATION_FRAME')));
      expect(OrbitDebugTracker.failedTransactionId, equals(1));
      expect(find.textContaining('TX #1'), findsWidgets);
      expect(find.textContaining('Controlled failure during state prep at B3_STATE_PREP'), findsWidgets);

      // 3. Failed boundaries are not overwritten by subsequent workspace rebuild
      await tester.pump();
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B3_STATE_PREP_FAILED'));

      // 4. Switching guard is released, allowing subsequent valid retry
      OrbitDebugTracker.testSwitchFailureInjector = null;

      // 5. Subsequent dropdown retry succeeds cleanly to destination
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_manager')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(DashboardView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.text('Prototype Manager'), findsWidgets);
      expect(find.text('OUMGC'), findsWidgets);
      expect(OrbitDebugTracker.committedProfileId, equals('manager'));
      expect(OrbitDebugTracker.lastSwitchException, isNull);
      expect(OrbitDebugTracker.lastBoundaryReached, equals('B9_DESTINATION_FRAME'));
    });

    testWidgets('4. Missing submitted proposal remains unavailable even when similarly named asset exists', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Clear session so no in-memory bytes exist
      ProposalPayloadRepository.clearSession();

      // Retrieve proposal for Candidate Sazrin without pre-populating
      final unseededResolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );

      // Verify explicit unavailable state
      expect(unseededResolution.status, equals(ProposalIdentityStatus.unavailable));
      expect(unseededResolution.file.bytes, isNull);
      expect(unseededResolution.isValid, isFalse);

      // Test Pgr121SubmissionModal displays explicit unavailable warning message
      final appVm = ApplicationsViewModel();
      final sazrinApp = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: appVm,
              candidateId: 'CGS-2026-PROP',
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin.mohd@oum.edu.my',
              faculty: 'Faculty of Business and Management',
              programme: 'Doctor of Business Administration (DBA)',
              researchTitle: sazrinApp.titleControl.approvedTitle,
              supervisors: sazrinApp.supervisors,
              isReadOnly: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Explicit unavailable notice must be visible on the submission card
      expect(find.text('The submitted proposal file content is unavailable.'), findsOneWidget);
      // Status badge and read-only banner reflect canonical Ready for PGC
      expect(find.textContaining('Ready for PGC'), findsWidgets);
    });

    test('5. Authentic binary provenance: Verified independently against genuine file hash and size', () {
      final diskFile = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      expect(diskFile.existsSync(), isTrue);

      final genuineBytes = diskFile.readAsBytesSync();
      expect(genuineBytes.length, equals(1003170));

      final computedSha256 = ProposalPayloadRepository.computeSha256(genuineBytes);
      const expectedSha256 = 'e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e';
      expect(computedSha256, equals(expectedSha256));

      // Store authentic binary explicitly under scoped key
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: genuineBytes.length,
          bytes: genuineBytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
          sha256Hash: computedSha256,
        ),
      );

      final verifiedResolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );

      expect(verifiedResolution.status, equals(ProposalIdentityStatus.valid));
      expect(verifiedResolution.file.bytes, isNotNull);
      expect(verifiedResolution.file.bytes!.length, equals(1003170));
      expect(verifiedResolution.file.sha256Hash, equals(expectedSha256));
      expect(verifiedResolution.isValid, isTrue);
    });

    testWidgets('6. Candidate card status and modal status banner alignment: Both display Ready for PGC', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final appVm = ApplicationsViewModel();
      final sazrinApp = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      // Canonical stage is readyForPgc
      expect(sazrinApp.stage, equals(ApplicationStage.readyForPgc));

      // Test Pgr121SubmissionModal displays Ready for PGC and NOT 'awaiting supervisor verification'
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: appVm,
              candidateId: 'CGS-2026-PROP',
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin.mohd@oum.edu.my',
              faculty: 'Faculty of Business and Management',
              programme: 'Doctor of Business Administration (DBA)',
              researchTitle: sazrinApp.titleControl.approvedTitle,
              supervisors: sazrinApp.supervisors,
              isReadOnly: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure banner contains Ready for PGC
      expect(find.textContaining('Ready for PGC'), findsWidgets);
      // Ensure the conflicting message is absent
      expect(find.textContaining('awaiting supervisor verification'), findsNothing);
    });
  });
}
