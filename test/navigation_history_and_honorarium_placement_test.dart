import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/supervisee_models.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/history/orbit_history_service.dart';
import 'package:orbit_platform/shared/shell/orbit_sidebar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Navigation History & Honorarium Placement Tests', () {
    setUp(() {
      OrbitHistoryService.instance.resetForTesting();
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile); // Prof. Dr. Hamzah Ibrahim
    });

    tearDown(() {
      OrbitHistoryService.instance.resetForTesting();
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
    });

    testWidgets('4. Honorarium is absent from Supervisor Workspace sub-tab row', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      final viewModel = ApplicationsViewModel();
      addTearDown(() => viewModel.dispose());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check all 9 canonical tabs are present
      expect(find.byKey(const ValueKey('supervisor_tab_Overview')), findsOneWidget);
      expect(find.byKey(const ValueKey('supervisor_tab_Calendar & Meet')), findsOneWidget);
      expect(find.byKey(const ValueKey('supervisor_tab_Appointments & Letters')), findsOneWidget);
      expect(find.byKey(const ValueKey('supervisor_tab_PGR01/PGR02 Nominations')), findsOneWidget);
      expect(find.byKey(const ValueKey('supervisor_tab_Supervisor Community & Announcements')), findsOneWidget);
      expect(find.byKey(const ValueKey('supervisor_tab_PGR12-1 Proposal Defence Recommendation')), findsOneWidget);
      expect(find.byKey(const ValueKey('supervisor_tab_PGR12-2 Viva Recommendation')), findsOneWidget);
      expect(find.byKey(const ValueKey('supervisor_tab_PGR11-3 Verification')), findsOneWidget);
      expect(find.byKey(const ValueKey('supervisor_tab_PGR09-2 Verification')), findsOneWidget);

      // Honorarium tab is strictly absent from tab row
      expect(find.byKey(const ValueKey('supervisor_tab_My Honorarium & Payments')), findsNothing);
    });

    testWidgets('5 & 6. Sidebar scoping: Hamzah sees Honorarium; internal academics do not', (tester) async {
      const config = InstitutionConfig.current;

      // 5. Prof. Dr. Hamzah Ibrahim (external eligible academic)
      final hamzahGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.supervisorProfile, config);
      final hamzahItems = hamzahGroups.expand((g) => g.items).toList();
      expect(hamzahItems.any((item) => item.id == 'honorarium_payments'), isTrue);

      // 6. Internal academics: David Wong, Harvinder Kaur, Faridah Binti Hassan
      final davidGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.pdFtasProfile, config);
      expect(davidGroups.expand((g) => g.items).any((item) => item.id == 'honorarium_payments'), isFalse);

      final harvinderGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.pdHarvinderProfile, config);
      expect(harvinderGroups.expand((g) => g.items).any((item) => item.id == 'honorarium_payments'), isFalse);

      final faridahGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.pdFcaProfile, config);
      expect(faridahGroups.expand((g) => g.items).any((item) => item.id == 'honorarium_payments'), isFalse);
    });

    testWidgets('7. Payment records, amounts, statuses, and entitlement rules remain unchanged', (tester) async {
      final viewModel = ApplicationsViewModel();
      addTearDown(() => viewModel.dispose());

      // Hamzah's claims
      final claims = viewModel.getHonorariumClaimsForUser('Prof. Dr. Hamzah Ibrahim');
      expect(claims, isNotEmpty);
      expect(claims.length, equals(6));

      // Entitlement policy checks
      expect(InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(AcademicCategory.externalMalaysian), isTrue);
      expect(InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(AcademicCategory.externalInternational), isTrue);
      expect(InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(AcademicCategory.regularInternalOum), isFalse);
      expect(InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(AcademicCategory.adjunctProfessor), isFalse);

      // Institutional rates check
      expect(InstitutionalHonorariumPolicy.externalPdAssessorRate, equals(300.00));
      expect(InstitutionalHonorariumPolicy.externalVivaExaminerRate, equals(700.00));
      expect(InstitutionalHonorariumPolicy.supervisorPhase1FullAllocation, equals(2000.00));
      expect(InstitutionalHonorariumPolicy.supervisorPhase1SharedAllocation, equals(1000.00));
    });

    testWidgets('1. Scenario 1: Supervisor PGR09-2 -> Honorarium -> Back returns to PGR09-2 (not Overview)', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // 1. Initial screen: Supervisor Workspace on Overview tab
      expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);

      // 2. Click PGR09-2 Verification tab
      final pgr09_2Tab = find.byKey(const ValueKey('supervisor_tab_PGR09-2 Verification'));
      expect(pgr09_2Tab, findsOneWidget);
      await tester.ensureVisible(pgr09_2Tab);
      await tester.pumpAndSettle();
      await tester.tap(pgr09_2Tab);
      await tester.pumpAndSettle();

      // Verify PGR09-2 content is displayed
      expect(find.text('Form PGR09-2 Post-Viva Voce Thesis Corrections Verification Desk'), findsOneWidget);
      expect(find.text('MY SUPERVISEES DOCKET'), findsNothing);

      // 3. Open My Honorarium & Payments from sidebar
      final honorariumNav = find.text('My Honorarium & Payments');
      expect(honorariumNav, findsOneWidget);
      await tester.tap(honorariumNav);
      await tester.pumpAndSettle();

      // Verify Honorarium desk view is rendered
      expect(find.textContaining('Authoritative payment governance lifecycle tracking & audit desk'), findsOneWidget);

      // 4. Click browser Back button via handlePopRoute
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // 5. Returns to Supervisor Workspace with PGR09-2 Verification still selected (NOT Overview!)
      expect(find.text('Form PGR09-2 Post-Viva Voce Thesis Corrections Verification Desk'), findsOneWidget);
      expect(find.text('MY SUPERVISEES DOCKET'), findsNothing);
    });

    testWidgets('2 & 3. Scenario 2: Supervisor -> Assessor -> Examiner -> Back -> Assessor -> Back -> Supervisor', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // 1. Supervisor Workspace
      expect(find.text('Supervisor Workspace'), findsWidgets);

      // 2. Navigate to Assessor Workspace
      await tester.tap(find.text('Assessor Workspace'));
      await tester.pumpAndSettle();
      expect(find.text('Assessor Workspace'), findsWidgets);

      // 3. Navigate to Examiner Workspace
      await tester.tap(find.text('Examiner Workspace'));
      await tester.pumpAndSettle();
      expect(find.text('Examiner Workspace'), findsWidgets);

      // 4. Click browser Back -> Returns to Assessor Workspace
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Assessor Workspace'), findsWidgets);

      // 5. Click Back again -> Returns to Supervisor Workspace
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);
    });

    testWidgets('8. Browser Forward restores exact route and sub-tab', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Select PGR09-2 Verification
      final pgr09_2Tab = find.byKey(const ValueKey('supervisor_tab_PGR09-2 Verification'));
      await tester.ensureVisible(pgr09_2Tab);
      await tester.pumpAndSettle();
      await tester.tap(pgr09_2Tab);
      await tester.pumpAndSettle();
      expect(find.text('Form PGR09-2 Post-Viva Voce Thesis Corrections Verification Desk'), findsOneWidget);

      // Navigate to My Honorarium & Payments
      await tester.tap(find.text('My Honorarium & Payments'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Authoritative payment governance lifecycle tracking & audit desk'), findsOneWidget);

      // Back to PGR09-2
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Form PGR09-2 Post-Viva Voce Thesis Corrections Verification Desk'), findsOneWidget);

      // Forward to Honorarium
      OrbitHistoryService.instance.forward();
      await tester.pumpAndSettle();
      expect(find.textContaining('Authoritative payment governance lifecycle tracking & audit desk'), findsOneWidget);
    });

    testWidgets('9. No identity or cross-persona data leakage occurs during navigation', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      // Set to Harvinder
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Harvinder should not see Hamzah's or Ahmad Razak's records
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);
      expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);

      // Navigate to Supervisor Workspace and back
      await tester.tap(find.text('Supervisor Workspace'));
      await tester.pumpAndSettle();

      // Zero supervisees for Harvinder
      expect(find.text('0 Assigned Candidates'), findsOneWidget);
      expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.displayName, equals('Assoc. Prof. Dr. Harvinder Kaur'));
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);
      expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);
    });
  });
}
