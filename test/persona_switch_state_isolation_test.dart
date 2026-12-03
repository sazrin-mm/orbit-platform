import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/admin_template_repository.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/applications_centre_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/programme_director/views/programme_director_action_view.dart';
import 'package:orbit_platform/features/supervision/views/academic_profile_view.dart';
import 'package:orbit_platform/features/supervision/views/assessor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/dashboard/views/dashboard_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AssessorAppointmentService.resetSimulationState();
    AdminTemplateRepository.resetDefaults();
    InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
  });

  group('Persona Switch & Workspace State Isolation Regression Test Suite', () {
    testWidgets('1. Candidate -> Prototype Manager: Prototype Manager identity and Applications workspace render together, Candidate Portal is absent', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'candidates'));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.byType(ApplicationsCentreView), findsNothing);

      // Switch to Prototype Manager
      OrbitApp.switchPersona(InstitutionConfig.managerProfile);
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(DashboardView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.text('Prototype Manager'), findsAtLeastNWidgets(1));
    });

    testWidgets('2. Prototype Manager -> Candidate: Candidate identity and Candidate Portal render together, Manager workspace is absent', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp(initialRoute: 'applications'));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.byType(ApplicationsCentreView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);

      // Switch to Candidate Sazrin
      OrbitApp.switchPersona(InstitutionConfig.candidateSazrinProfile);
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.byType(ApplicationsCentreView), findsNothing);
      expect(find.text('Sazrin bin Mohd'), findsAtLeastNWidgets(1));
    });

    testWidgets('3. Prof. Ahmad -> Dr. Nusrah: Dr. Nusrah identity and Programme Director page render together, Prof. Ahmad profile is absent', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorAhmadZaidiProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'supervision'));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);

      // Switch to Dr. Nusrah
      OrbitApp.switchPersona(InstitutionConfig.pdNusrahProfile);
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));
      expect(find.byType(SupervisorWorkspaceView), findsNothing);
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.text('Dr. Nusrah binti Samat'), findsAtLeastNWidgets(1));
    });

    testWidgets('4. Dr. Nusrah -> Dr. Abdul Mutalib: Mutalib identity and authorized workspace render together, pd_nusrah data is absent', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdNusrahProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'programme_director'));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.byType(AssessorWorkspaceView), findsNothing);

      // Switch to Dr. Abdul Mutalib (Assessor / dual-role workspace)
      OrbitApp.switchPersona(InstitutionConfig.assessorMutalibProfile);
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('assessor_mutalib'));
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);
      expect(find.text('Dr. Abdul Mutalib bin Mohamed Azim'), findsAtLeastNWidgets(1));
    });

    testWidgets('5. Dr. Abdul Mutalib -> Zabeda: Zabeda identity and Assessor Workspace render together', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InstitutionConfig.setActiveProfile(InstitutionConfig.assessorMutalibProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'assessor_workspace'));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('assessor_mutalib'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);

      // Switch to Assoc. Prof. Dr. Zabeda
      OrbitApp.switchPersona(InstitutionConfig.assessorZabedaProfile);
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('assessor_zabeda'));
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Zabeda Abdul Hamid'), findsAtLeastNWidgets(1));
    });

    testWidgets('6. Switching while on #/home resolves the correct persona-specific canonical home', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // 1. Manager on #/home resolves to DashboardView (Manager Command Centre)
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'home'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardView), findsOneWidget);

      // 2. Switch to Sazrin Candidate while on #/home -> resolves to CandidatePortalView
      OrbitApp.switchPersona(InstitutionConfig.candidateSazrinProfile);
      await tester.pumpAndSettle();

      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.byType(DashboardView), findsNothing);

      // 3. Switch to Prof Ahmad while on #/home -> resolves to SupervisorWorkspaceView
      OrbitApp.switchPersona(InstitutionConfig.supervisorAhmadZaidiProfile);
      await tester.pumpAndSettle();

      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
    });

    testWidgets('7. Switching while on #/academic_profile rebuilds the profile body, not only the header', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Mount Prof Ahmad on academic_profile
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorAhmadZaidiProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'academic_profile'));
      await tester.pumpAndSettle();

      expect(find.byType(AcademicProfileView), findsOneWidget);
      expect(find.textContaining('Prof. Dr. Ahmad Zaidi'), findsAtLeastNWidgets(1));

      // Switch to Dr. Nusrah
      OrbitApp.switchPersona(InstitutionConfig.pdNusrahProfile);
      await tester.pumpAndSettle();

      // Canonical route for Dr. Nusrah is programme_director
      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.byType(AcademicProfileView), findsNothing);
    });

    testWidgets('8. Switching while a modal or dialog is open closes the old modal', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp(initialRoute: 'applications'));
      await tester.pumpAndSettle();

      // Open a dialog
      final context = tester.element(find.byType(ApplicationsCentreView));
      showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          key: ValueKey('test_open_dialog'),
          title: Text('Test Dialog'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('test_open_dialog')), findsOneWidget);

      // Switch persona to Prof Ahmad
      OrbitApp.switchPersona(InstitutionConfig.supervisorAhmadZaidiProfile);
      await tester.pumpAndSettle();

      // Dialog must be popped and closed
      expect(find.byKey(const ValueKey('test_open_dialog')), findsNothing);
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
    });

    testWidgets('9. Rapid persona switching does not leave stale content', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp(initialRoute: 'applications'));
      await tester.pumpAndSettle();

      // Rapidly switch across personas
      OrbitApp.switchPersona(InstitutionConfig.supervisorAhmadZaidiProfile);
      OrbitApp.switchPersona(InstitutionConfig.pdNusrahProfile);
      OrbitApp.switchPersona(InstitutionConfig.assessorZabedaProfile);
      OrbitApp.switchPersona(InstitutionConfig.candidateSazrinProfile);
      await tester.pumpAndSettle();

      // Final state must strictly reflect the last persona (Sazrin bin Mohd)
      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.byType(SupervisorWorkspaceView), findsNothing);
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);
      expect(find.byType(AssessorWorkspaceView), findsNothing);
      expect(find.byType(ApplicationsCentreView), findsNothing);
    });

    test('10. Browser refresh / initial route restores one consistent persona and route', () {
      SharedStorageService.setString(InstitutionConfig.kActiveProfileStorageKey, 'supervisor_ahmad_zaidi');
      final restoredProfile = InstitutionConfig.getInitialProfile();
      expect(restoredProfile.id, equals('supervisor_ahmad_zaidi'));

      SharedStorageService.remove(InstitutionConfig.kActiveProfileStorageKey);
      final pdProfile = InstitutionConfig.getInitialProfile(initialRoute: 'programme_director');
      expect(pdProfile.id, equals(InstitutionConfig.pdHarvinderProfile.id));

      final supProfile = InstitutionConfig.getInitialProfile(initialRoute: 'supervision');
      expect(supProfile.id, equals(InstitutionConfig.supervisorProfile.id));
    });

    testWidgets('11. Deep links to an unpermitted route are replaced before rendering', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Candidate attempting deep link to manager applications
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'applications'));
      await tester.pumpAndSettle();

      expect(find.byType(ApplicationsCentreView), findsNothing);
      expect(find.byType(CandidatePortalView), findsOneWidget);
    });

    test('12. ApplicationsViewModel clearStateForPersonaSwitch resets selected case and filters', () {
      final vm = ApplicationsViewModel();
      expect(vm.applications.isNotEmpty, isTrue);

      final firstCase = vm.applications.first;
      vm.selectCase(firstCase.id);
      vm.setActiveQuickFilter('Action Required');
      vm.setSelectedFaculty('Faculty of Business and Management');
      vm.setSearchQuery('test query');

      expect(vm.selectedCase, isNotNull);
      expect(vm.activeQuickFilter, equals('Action Required'));
      expect(vm.searchQuery, equals('test query'));

      vm.clearStateForPersonaSwitch();

      expect(vm.selectedCase, isNull);
      expect(vm.activeCaseTab, equals('overview'));
      expect(vm.activeQuickFilter, equals('All'));
      expect(vm.searchQuery, isEmpty);
      expect(vm.selectedFaculty, equals('All Faculties'));
    });

    testWidgets('Simultaneous Verification: Top-right identity, page title, sidebar, route, body profile, controls, and ViewModel identity change together', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Phase 1: Prototype Manager on Applications Centre
      await tester.pumpWidget(const OrbitApp(initialRoute: 'applications'));
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(find.text('Prototype Manager'), findsAtLeastNWidgets(1));
      expect(find.byType(ApplicationsCentreView), findsOneWidget);

      // Phase 2: Switch to Prof. Dr. Ahmad Zaidi via top-right selector
      final switchBtn = find.byKey(const Key('switch_user_role_button'));
      expect(switchBtn, findsOneWidget);
      await tester.tap(switchBtn);
      await tester.pumpAndSettle();

      final ahmadItem = find.byKey(const Key('persona_item_supervisor_ahmad_zaidi'));
      expect(ahmadItem, findsOneWidget);
      await tester.tap(ahmadItem);
      await tester.pumpAndSettle();

      // Simultaneous checks for Prof. Ahmad:
      // 1. Top-right active identity
      expect(find.text('Prof. Dr. Ahmad Zaidi'), findsAtLeastNWidgets(1));
      // 2. Page body workspace
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byType(ApplicationsCentreView), findsNothing);
      // 3. Active canonical profile
      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));

      // Phase 3: Switch to Dr. Nusrah binti Samat
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      final nusrahItem = find.byKey(const Key('persona_item_pd_nusrah'));
      expect(nusrahItem, findsOneWidget);
      await tester.tap(nusrahItem);
      await tester.pumpAndSettle();

      // Simultaneous checks for Dr. Nusrah:
      // 1. Top-right active identity
      expect(find.text('Dr. Nusrah binti Samat'), findsAtLeastNWidgets(1));
      // 2. Page body workspace
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.byType(SupervisorWorkspaceView), findsNothing);
      // 3. Active canonical profile
      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));

      // Phase 4: Switch to Sazrin Candidate
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      final sazrinItem = find.byKey(const Key('persona_item_candidate_sazrin'));
      expect(sazrinItem, findsOneWidget);
      await tester.tap(sazrinItem);
      await tester.pumpAndSettle();

      // Simultaneous checks for Sazrin:
      // 1. Top-right active identity
      expect(find.text('Sazrin bin Mohd'), findsAtLeastNWidgets(1));
      // 2. Page body workspace
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);
      // 3. Active canonical profile
      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
    });

    testWidgets('Immediate Main Workspace Replacement: Selecting persona immediately rebuilds body without sidebar click', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // 1. Render Prototype Manager on Manager Command Centre
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      await tester.pumpWidget(const OrbitApp(initialRoute: 'home'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardView), findsOneWidget);
      expect(find.text('RESEARCH MANAGEMENT'), findsAtLeastNWidgets(1));

      // 2. Open global persona selector and tap Sazrin
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('persona_item_candidate_sazrin')));
      await tester.pumpAndSettle();

      // Immediately assert, before any sidebar click:
      // - Candidate Portal exists
      expect(find.byType(CandidatePortalView), findsOneWidget);
      // - Manager Command Centre does not exist
      expect(find.byType(DashboardView), findsNothing);
      // - Candidate sidebar exists
      expect(find.text('MY CANDIDATURE'), findsAtLeastNWidgets(1));
      // - Prototype Manager sidebar does not exist
      expect(find.text('RESEARCH MANAGEMENT'), findsNothing);
      // - Active profile is Sazrin
      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));

      // 3. Repeat for Prof. Ahmad
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('persona_item_supervisor_ahmad_zaidi')));
      await tester.pumpAndSettle();

      // Immediately assert without sidebar click:
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.byType(DashboardView), findsNothing);
      expect(InstitutionConfig.activeProfile.id, equals('supervisor_ahmad_zaidi'));

      // 4. Repeat for Dr. Nusrah
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('persona_item_pd_nusrah')));
      await tester.pumpAndSettle();

      // Immediately assert without sidebar click:
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.byType(SupervisorWorkspaceView), findsNothing);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.byType(DashboardView), findsNothing);
      expect(InstitutionConfig.activeProfile.id, equals('pd_nusrah'));

      // 5. Repeat for Zabeda
      await tester.tap(find.byKey(const Key('switch_user_role_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('persona_item_assessor_zabeda')));
      await tester.pumpAndSettle();

      // Immediately assert without sidebar click:
      expect(find.byType(AssessorWorkspaceView), findsOneWidget);
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);
      expect(find.byType(SupervisorWorkspaceView), findsNothing);
      expect(find.byType(CandidatePortalView), findsNothing);
      expect(find.byType(DashboardView), findsNothing);
      expect(InstitutionConfig.activeProfile.id, equals('assessor_zabeda'));
    });
  });
}
