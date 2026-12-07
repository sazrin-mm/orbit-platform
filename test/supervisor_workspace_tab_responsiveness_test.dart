import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/shared/shell/orbit_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Supervisor Workspace Tab Responsiveness & Isolation Tests', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);
      viewModel = ApplicationsViewModel();
    });

    tearDown(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      viewModel.dispose();
    });

    testWidgets(
      'Harvinder: tabs switch successfully with zero supervisees and no cross-persona records',
      (tester) async {
        tester.view.physicalSize = const Size(2400, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: SupervisorWorkspaceView(
                key: ValueKey('test_sup_harvinder_${InstitutionConfig.activeProfile.id}'),
                viewModel: viewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Initial tab: Overview (Tab 0)
        expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);
        expect(find.text('No doctoral supervisees found matching criteria.'), findsOneWidget);
        expect(find.text('0 Assigned Candidates'), findsOneWidget);

        // Strict persona isolation checks on Overview
        expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);
        expect(find.text('Chong Mei Ling'), findsNothing);
        expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);
        expect(find.text('CGS-2023-8819'), findsNothing);

        // 2. Click Calendar & Meet tab
        final calendarTab = find.byKey(const ValueKey('supervisor_tab_Calendar & Meet'));
        expect(calendarTab, findsOneWidget);
        await tester.tap(calendarTab);
        await tester.pumpAndSettle();

        // Previous tab content is gone
        expect(find.text('MY SUPERVISEES DOCKET'), findsNothing);
        // Calendar content and accurate empty state are rendered
        expect(
          find.text('Supervision Consultation Schedule & Academic Calendar'),
          findsOneWidget,
        );
        expect(
          find.text('No supervisory consultations or deadlines scheduled.'),
          findsOneWidget,
        );
        // Zero supervisees leakage
        expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);
        expect(find.text('Chong Mei Ling'), findsNothing);
        expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);

        // 3. Click Appointments & Letters tab
        final apptTab = find.byKey(const ValueKey('supervisor_tab_Appointments & Letters'));
        expect(apptTab, findsOneWidget);
        await tester.tap(apptTab);
        await tester.pumpAndSettle();

        // Calendar content is gone
        expect(
          find.text('Supervision Consultation Schedule & Academic Calendar'),
          findsNothing,
        );
        // Accurate empty appointments state rendered
        expect(
          find.text('No Formal Supervisory Appointments Found'),
          findsOneWidget,
        );
        expect(
          find.text('No approved MJPAU appointment records match the current academic identity.'),
          findsOneWidget,
        );
        // Zero supervisees leakage
        expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);
        expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);

        // 4. Open the group workspace for the current supervisor.
        final groupTab = find.byKey(
          const ValueKey('supervisor_tab_All Supervisees Group Chat & Meet'),
        );
        expect(groupTab, findsOneWidget);
        await tester.ensureVisible(groupTab);
        await tester.tap(groupTab);
        await tester.pumpAndSettle();

        // Appointments content is gone
        expect(
          find.text('No Formal Supervisory Appointments Found'),
          findsNothing,
        );
        expect(find.textContaining('All Supervisees Group Channel'), findsOneWidget);
        expect(find.text('Schedule Group Meeting'), findsOneWidget);
        expect(find.textContaining('Supervisee: '), findsNothing);
        // Zero cross-persona records
        expect(find.text('Ahmad Razak Bin Ismail'), findsNothing);
        expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsNothing);

        // 5. Click back to Overview tab
        final overviewTab = find.byKey(const ValueKey('supervisor_tab_Overview'));
        expect(overviewTab, findsOneWidget);
        await tester.tap(overviewTab);
        await tester.pumpAndSettle();

        // Group chat content is gone and Overview is active.
        expect(
          find.textContaining('All Supervisees Group Channel'),
          findsNothing,
        );
        expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);
        expect(find.text('No doctoral supervisees found matching criteria.'), findsOneWidget);
      },
    );

    testWidgets(
      'Hamzah: tabs switch successfully with active supervisees and appointments',
      (tester) async {
        tester.view.physicalSize = const Size(2400, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());

        InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: SupervisorWorkspaceView(
                key: ValueKey('test_sup_hamzah_${InstitutionConfig.activeProfile.id}'),
                viewModel: viewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Overview Tab
        expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);
        expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);

        // 2. Switch to Calendar & Meet
        final calendarTab = find.byKey(const ValueKey('supervisor_tab_Calendar & Meet'));
        expect(calendarTab, findsOneWidget);
        await tester.tap(calendarTab);
        await tester.pumpAndSettle();

        expect(find.text('MY SUPERVISEES DOCKET'), findsNothing);
        expect(
          find.text('Supervision Consultation Schedule & Academic Calendar'),
          findsOneWidget,
        );

        // 3. Switch to Appointments & Letters
        final apptTab = find.byKey(const ValueKey('supervisor_tab_Appointments & Letters'));
        expect(apptTab, findsOneWidget);
        await tester.tap(apptTab);
        await tester.pumpAndSettle();

        expect(
          find.text('Supervision Consultation Schedule & Academic Calendar'),
          findsNothing,
        );
        expect(
          find.text('Formal Supervisory Appointments & Letters'),
          findsOneWidget,
        );
        expect(find.textContaining('Active Appointments (MJPAU)'), findsOneWidget);

        // 4. Open the group workspace and verify an assigned participant.
        final groupTab = find.byKey(
          const ValueKey('supervisor_tab_All Supervisees Group Chat & Meet'),
        );
        expect(groupTab, findsOneWidget);
        await tester.ensureVisible(groupTab);
        await tester.tap(groupTab);
        await tester.pumpAndSettle();

        expect(
          find.text('Formal Supervisory Appointments & Letters'),
          findsNothing,
        );
        expect(
          find.textContaining('All Supervisees Group Channel'),
          findsOneWidget,
        );
        expect(find.text('Supervisee: Ahmad Razak Bin Ismail'), findsOneWidget);

        // 5. Switch back to Overview
        final overviewTab = find.byKey(const ValueKey('supervisor_tab_Overview'));
        expect(overviewTab, findsOneWidget);
        await tester.tap(overviewTab);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('All Supervisees Group Channel'),
          findsNothing,
        );
        expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);
      },
    );

    testWidgets('OrbitShell smoothly renders route transitions without blank drop', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      String currentRoute = 'examiner_workspace';

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: StatefulBuilder(
            builder: (context, setState) {
              return OrbitShell(
                selectedRoute: currentRoute,
                onRouteSelected: (route) => setState(() => currentRoute = route),
                body: Text('View: $currentRoute'),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('View: examiner_workspace'), findsOneWidget);

      // Transition to programme_director via sidebar item 'PD Action Centre'
      await tester.tap(find.text('PD Action Centre'));
      await tester.pump(); // Start switch
      await tester.pump(const Duration(milliseconds: 60)); // Mid transition
      await tester.pumpAndSettle(); // Complete transition

      expect(find.text('View: programme_director'), findsOneWidget);
    });
  });
}
