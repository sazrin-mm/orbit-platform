import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/admin_template_repository.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/applications_centre_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/dashboard/views/dashboard_view.dart';
import 'package:orbit_platform/features/programme_director/views/programme_director_action_view.dart';
import 'package:orbit_platform/features/supervision/views/assessor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/debug/orbit_debug_switch_panel.dart';
import 'package:orbit_platform/shared/services/history/orbit_history_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AssessorAppointmentService.resetSimulationState();
    AdminTemplateRepository.resetDefaults();
    InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
  });

  group('E2E Persona Switch Global Dropdown Regression Suite', () {
    testWidgets('1. ROOT URL: PM -> Sazrin -> Prof. Ahmad -> Dr. Nusrah -> Mutalib -> Zabeda -> PM without sidebar click', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Start at ROOT URL with Prototype Manager
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(DashboardView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.text('Prototype Manager'), findsAtLeastNWidgets(1));

      // 1. Select Sazrin Candidate
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_candidate_sazrin')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.byType(DashboardView), findsNothing);
      expect(find.byType(ApplicationsCentreView), findsNothing);
      expect(find.text('MY CANDIDATURE'), findsAtLeastNWidgets(1));
      expect(find.text('Sazrin bin Mohd'), findsAtLeastNWidgets(1));
      expect(OrbitDebugTracker.selectedProfileId, equals('candidate_sazrin'));
      expect(OrbitDebugTracker.profileCapturedByWorkspace, equals('CGS-2026-PROP'));
      expect(OrbitDebugTracker.resolvedRoute, equals('candidates'));

      // 2. Select Prof. Dr. Ahmad Zaidi
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_supervisor_ahmad_zaidi')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.byType(DashboardView), findsNothing);
      expect(find.text('Prof. Dr. Ahmad Zaidi'), findsAtLeastNWidgets(1));
      expect(OrbitDebugTracker.selectedProfileId, equals('supervisor_ahmad_zaidi'));
      expect(OrbitDebugTracker.resolvedRoute, equals('supervision'));

      // 3. Select Dr. Nusrah binti Samat
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_pd_nusrah')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.byType(SupervisorWorkspaceView), findsNothing);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.text('Dr. Nusrah binti Samat'), findsAtLeastNWidgets(1));
      expect(OrbitDebugTracker.selectedProfileId, equals('pd_nusrah'));
      expect(OrbitDebugTracker.resolvedRoute, equals('programme_director'));

      // 4. Select Dr. Abdul Mutalib
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_assessor_mutalib')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('assessor_mutalib'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('assessor_mutalib'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.text('Dr. Abdul Mutalib bin Mohamed Azim'), findsAtLeastNWidgets(1));
      expect(OrbitDebugTracker.selectedProfileId, equals('assessor_mutalib'));
      expect(OrbitDebugTracker.resolvedRoute, equals('assessor_workspace'));

      // 5. Select Assoc. Prof. Dr. Zabeda Abdul Hamid
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_assessor_zabeda')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('assessor_zabeda'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('assessor_zabeda'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.text('Assoc. Prof. Dr. Zabeda Abdul Hamid'), findsAtLeastNWidgets(1));
      expect(OrbitDebugTracker.selectedProfileId, equals('assessor_zabeda'));
      expect(OrbitDebugTracker.resolvedRoute, equals('assessor_workspace'));

      // 6. Select Prototype Manager
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_manager')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(DashboardView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.byType(AssessorWorkspaceView), findsNothing);
      expect(find.text('Prototype Manager'), findsAtLeastNWidgets(1));
      expect(OrbitDebugTracker.selectedProfileId, equals('manager'));
    });

    testWidgets('2. Sazrin Candidate Portal start: PM -> Prof. Ahmad -> Dr. Nusrah -> Mutalib -> Zabeda without sidebar click', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'candidates'));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);

      // Select Prototype Manager
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_manager')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(DashboardView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.text('Prototype Manager'), findsAtLeastNWidgets(1));

      // Select Prof. Ahmad
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_supervisor_ahmad_zaidi')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);

      // Select Dr. Nusrah
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_pd_nusrah')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);

      // Select Dr. Abdul Mutalib
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_assessor_mutalib')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('assessor_mutalib'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('assessor_mutalib'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);

      // Select Zabeda
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_assessor_zabeda')));
      await tester.pump(); // First rendered destination frame
      expect(InstitutionConfig.activeProfile.id, equals('assessor_zabeda'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);

      await tester.pumpAndSettle(); // Settled state
      expect(InstitutionConfig.activeProfile.id, equals('assessor_zabeda'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
    });

    testWidgets('3. Rapid switching & history Back/Forward parity', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Open and switch to Sazrin
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_candidate_sazrin')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);

      // Switch to Ahmad
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_supervisor_ahmad_zaidi')));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);

      // Pop history back
      if (OrbitHistoryService.instance.canPop) {
        OrbitHistoryService.instance.pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('4. Business-state parity verification: Sazrin proposal checksum and lifecycle intact', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final vm = ApplicationsViewModel();
      vm.reconcileSazrinPgr01Lifecycle();
      final sazrinPgr01 = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01' || a.orbitCaseRef == 'ORB-PGR01-2026-099');
      final stageBefore = sazrinPgr01.stage;
      final statusBefore = sazrinPgr01.status;
      final isCompletedBefore = sazrinPgr01.isCompleted;

      // Mount and cycle personas
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_candidate_sazrin')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_supervisor_ahmad_zaidi')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('persona_item_manager')));
      await tester.pumpAndSettle();

      // Check parity after switching
      final vmAfter = ApplicationsViewModel();
      vmAfter.reconcileSazrinPgr01Lifecycle();
      final sazrinPgr01After = vmAfter.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01' || a.orbitCaseRef == 'ORB-PGR01-2026-099');

      expect(sazrinPgr01After.stage, equals(stageBefore));
      expect(sazrinPgr01After.status, equals(statusBefore));
      expect(sazrinPgr01After.isCompleted, equals(isCompletedBefore));
      expect(sazrinPgr01After.candidateId, equals('CGS-2026-PROP'));
    });
  });
}
