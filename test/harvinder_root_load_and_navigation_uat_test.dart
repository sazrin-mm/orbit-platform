import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/dashboard/views/dashboard_view.dart';
import 'package:orbit_platform/features/programme_director/views/programme_director_action_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/history/orbit_history_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Harvinder Kaur Same-Persona UAT & Navigation Regression Tests', () {
    setUp(() {
      OrbitHistoryService.instance.resetForTesting();
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);
    });

    tearDown(() {
      OrbitHistoryService.instance.resetForTesting();
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
    });

    testWidgets('1 & 2. Header identity remains Harvinder Kaur on initial load', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Header identity must be Harvinder Kaur
      expect(find.text('Assoc. Prof. Dr. Harvinder Kaur'), findsWidgets);

      // Body must be Programme Director Action Centre
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.text('Assigned Programmes:'), findsOneWidget);
      expect(find.text('Doctor of Philosophy (Education)'), findsWidgets);

      // Invariant: Manager Command Centre and candidate data must NOT appear
      expect(find.byType(DashboardView), findsNothing);
      expect(find.text('Manager Command Centre'), findsNothing);
      expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);
      expect(find.text('CGS-2023-8819'), findsNothing);
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);
    });

    testWidgets('3. Root URL #/ for Harvinder resolves to Programme Director Action Centre', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Simulate explicit navigation to root URL #/ or home
      OrbitHistoryService.instance.push(
        route: 'home',
        profileId: InstitutionConfig.pdHarvinderProfile.id,
      );
      await tester.pumpAndSettle();

      // Invariant: Must still render Programme Director Action Centre
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.byType(DashboardView), findsNothing);
      expect(find.text('Manager Command Centre'), findsNothing);
      expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);
      expect(find.text('CGS-2023-8819'), findsNothing);
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);
    });

    testWidgets('4. Open #/programme_director renders Programme Director Action Centre', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Navigate to programme_director
      OrbitHistoryService.instance.push(
        route: 'programme_director',
        profileId: InstitutionConfig.pdHarvinderProfile.id,
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Harvinder Kaur'), findsWidgets);
      expect(find.byType(DashboardView), findsNothing);
      expect(find.text('Manager Command Centre'), findsNothing);
      expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);
    });

    testWidgets('5. Refresh simulation preserves Harvinder and Programme Director Action Centre', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      // First mount
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);

      // Simulate browser refresh by disposing and remounting root app
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      OrbitHistoryService.instance.resetForTesting();

      // Active profile in storage is still Harvinder
      expect(InstitutionConfig.activeProfile.id, equals(InstitutionConfig.pdHarvinderProfile.id));

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Header remains Harvinder Kaur
      expect(find.text('Assoc. Prof. Dr. Harvinder Kaur'), findsWidgets);
      // Body remains Programme Director Action Centre
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      // Zero cross-persona data
      expect(find.byType(DashboardView), findsNothing);
      expect(find.text('Manager Command Centre'), findsNothing);
      expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);
      expect(find.text('CGS-2023-8819'), findsNothing);
    });

    testWidgets('6. Navigate away and back using browser Back/Forward preserves Harvinder and views', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Initial view: Programme Director Action Centre
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);

      // 1. Navigate to Supervisor Workspace from sidebar
      await tester.tap(find.text('Supervisor Workspace'));
      await tester.pumpAndSettle();

      // Supervisor Workspace rendered (Harvinder has 0 candidates)
      expect(find.text('0 Assigned Candidates'), findsOneWidget);
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);
      expect(find.text('Assoc. Prof. Dr. Harvinder Kaur'), findsWidgets);

      // 2. Click browser Back button
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Returns to Programme Director Action Centre
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Harvinder Kaur'), findsWidgets);
      expect(find.byType(DashboardView), findsNothing);
      expect(find.text('Manager Command Centre'), findsNothing);
      expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);

      // 3. Click browser Forward
      OrbitHistoryService.instance.forward();
      await tester.pumpAndSettle();

      // Returns forward to Supervisor Workspace
      expect(find.text('0 Assigned Candidates'), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Harvinder Kaur'), findsWidgets);
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);

      // 4. Click Back again to return to Programme Director Action Centre
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Harvinder Kaur'), findsWidgets);
    });
  });
}
