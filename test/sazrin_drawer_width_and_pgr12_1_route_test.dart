import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/supervisee_detail_drawer.dart';

void main() {
  group('A. Candidate 360 Drawer Full-Width and Responsive Tests', () {
    for (final size in [
      const Size(1920, 1080),
      const Size(1280, 800),
      const Size(1024, 768),
      const Size(800, 600),
    ]) {
      testWidgets('Drawer occupies full available width at ${size.width.toInt()}x${size.height.toInt()} without overflow', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final vm = ApplicationsViewModel();
        bool closed = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: Stack(
                children: [
                  const Center(child: Text('Underlying Workspace')),
                  Positioned.fill(
                    child: SuperviseeDetailDrawer(
                      viewModel: vm,
                      candidateName: 'Sazrin bin Mohd',
                      candidateId: 'CGS-2026-PROP',
                      programme: 'Doctor of Business Administration (DBA)',
                      faculty: 'Faculty of Business & Management',
                      intake: 'January 2026 (Sem 2)',
                      researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
                      currentStage: 'Proposal Defence Stage',
                      supervisors: const [],
                      supervisorName: 'Prof. Dr. Ahmad Zaidi',
                      onClose: () => closed = true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verify drawer occupies full available width
        final drawerFinder = find.byType(SuperviseeDetailDrawer);
        expect(drawerFinder, findsOneWidget);
        final renderBox = tester.renderObject<RenderBox>(drawerFinder);
        expect(renderBox.size.width, equals(size.width));

        // 2. Verify candidate identity header elements are visible
        expect(find.text('Sazrin bin Mohd'), findsOneWidget);
        expect(find.textContaining('CGS-2026-PROP'), findsWidgets);
        expect(find.text('360 Overview & Progress'), findsOneWidget);

        // 3. Verify close button works
        final closeBtn = find.byIcon(Icons.close_rounded);
        expect(closeBtn, findsOneWidget);
        await tester.tap(closeBtn);
        expect(closed, isTrue);

        // 4. Verify no RenderFlex overflow errors occurred
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('B, C, D, E. PGR12-1 Unification, Routing & UAT Isolation Tests', () {
    test('Drawer and PGR12-1 tab read from and write to same authoritative repository record', () {
      final vm = ApplicationsViewModel();

      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(app.candidateId, equals('CGS-2026-PROP'));
      expect(app.candidateName, equals('Sazrin bin Mohd'));
      expect(app.programme, equals('Doctor of Business Administration (DBA)'));
      expect(app.faculty, equals('Faculty of Business and Management'));

      // Fetch or create report via authoritative helper
      final report1 = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      expect(report1.candidateId, equals('CGS-2026-PROP'));
      expect(report1.programme, equals('Doctor of Business Administration (DBA)'));
      expect(report1.researchTitle, equals('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'));

      // Simulate adding assessor nomination draft
      report1.proposedAssessorNominees.clear();
      report1.proposedAssessorNominees.add(
        ExternalAssessorNominee(
          name: 'Prof. Dr. Kenneth Tan',
          institution: 'Universiti Malaya',
          qualification: 'PhD in Strategic HRM',
          expertise: 'Public Sector Governance',
          source: AssessorNominationSource.orbitDirectory,
        ),
      );
      vm.saveSupervisorPgr12_1Draft(report1);

      // Verify that query by candidateId returns the exact updated record
      final reportByCandidate = vm.getPgr12_1Report('CGS-2026-PROP');
      expect(reportByCandidate, isNotNull);
      expect(reportByCandidate!.proposedAssessorNominees.length, equals(1));
      expect(reportByCandidate.proposedAssessorNominees.first.name, equals('Prof. Dr. Kenneth Tan'));

      // Verify that query by applicationId returns the exact same record
      final reportByApp = vm.getPgr12_1Report('APP-2026-SAZRIN-PGR12-1');
      expect(reportByApp, isNotNull);
      expect(reportByApp!.proposedAssessorNominees.first.name, equals('Prof. Dr. Kenneth Tan'));
    });

    testWidgets('Clicking View PGR12-1 in drawer navigates with candidate context', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      String? routedTo;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SuperviseeDetailDrawer(
              viewModel: vm,
              candidateName: 'Sazrin bin Mohd',
              candidateId: 'CGS-2026-PROP',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              intake: 'January 2026 (Sem 2)',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              currentStage: 'Proposal Defence Stage',
              supervisors: const [],
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
              onClose: () {},
              onNavigateToRoute: (route) => routedTo = route,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find PGR12-1 button in toolbar or banner
      final pgr12Btn = find.textContaining('PGR12-1');
      expect(pgr12Btn, findsWidgets);
      await tester.tap(pgr12Btn.first);
      await tester.pumpAndSettle();

      expect(routedTo, equals('supervisor_workspace?tab=pgr12_1&candidate=CGS-2026-PROP'));
    });

    testWidgets('Live PGR12-1 tab displays Sazrin case and zero UAT leakage in normal runtime', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      // Ensure UAT controls are not enabled
      expect(vm.showUatControls, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: vm,
              initialTab: 5,
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
              targetCandidateId: 'CGS-2026-PROP',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Form title must be exact
      expect(
        find.text('Supervisor Readiness Verification for Proposal Defence Application'),
        findsOneWidget,
      );

      // 2. Candidate metadata
      expect(find.text('Sazrin bin Mohd'), findsOneWidget);
      expect(find.text('CGS-2026-PROP'), findsOneWidget);
      expect(find.textContaining('Doctor of Business Administration (DBA)'), findsWidgets);
      expect(find.textContaining('Faculty of Business and Management'), findsWidgets);
      expect(find.textContaining('Prof. Dr. Ahmad Zaidi'), findsWidgets);
      expect(
        find.textContaining('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'),
        findsOneWidget,
      );

      // 3. Strict elimination of UAT leakage
      expect(find.text('Enable UAT Mode'), findsNothing);
      expect(find.text('UAT Mode: Active'), findsNothing);
      expect(find.text('Reset UAT Fixture'), findsNothing);
      expect(find.text('UAT Readiness'), findsNothing);
      expect(find.textContaining('[UAT Test Fixture]'), findsNothing);
      expect(find.textContaining('Zainal Ariffin'), findsNothing);
      expect(find.textContaining('CAND-UAT-RET01'), findsNothing);
      expect(find.textContaining('Doctor of Philosophy (Education)'), findsNothing);

      // 4. No RenderFlex errors
      expect(tester.takeException(), isNull);
    });

    testWidgets('PGR12-1 tab preserves candidate context and survives tab changes', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();

      // Pre-save an assessor nomination to test persistence
      final app = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      report.proposedAssessorNominees.clear();
      report.proposedAssessorNominees.add(
        ExternalAssessorNominee(
          name: 'Assoc. Prof. Dr. Rahim Kassim',
          institution: 'Universiti Utara Malaysia',
          qualification: 'PhD in Public Administration',
          expertise: 'Public Sector HRM',
          source: AssessorNominationSource.orbitDirectory,
        ),
      );
      vm.saveSupervisorPgr12_1Draft(report);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: vm,
              initialTab: 5,
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
              targetCandidateId: 'CGS-2026-PROP',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify nominee chip is rendered
      expect(find.textContaining('Assoc. Prof. Dr. Rahim Kassim'), findsOneWidget);
      expect(find.textContaining('Universiti Utara Malaysia'), findsOneWidget);

      // Re-pump simulating route re-entry / Ctrl+F5 refresh with targetCandidateId
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: vm,
              initialTab: 5,
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
              targetCandidateId: 'CGS-2026-PROP',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sazrin and nominee chip still present
      expect(find.text('Sazrin bin Mohd'), findsOneWidget);
      expect(find.textContaining('Assoc. Prof. Dr. Rahim Kassim'), findsOneWidget);
      expect(find.textContaining('Zainal Ariffin'), findsNothing);
    });

    testWidgets('Negative Isolation Test: Sazrin does not appear under another supervisor with empty queue', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      expect(vm.showUatControls, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: vm,
              initialTab: 5,
              supervisorName: 'Prof. Dr. David Wong',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify empty queue state is displayed
      expect(find.text('0 Cases'), findsOneWidget);
      expect(
        find.text('No proposal defence endorsement cases pending supervisor action.'),
        findsOneWidget,
      );

      // Verify Sazrin and Ahmad Zaidi case metadata are strictly absent
      expect(find.text('Sazrin bin Mohd'), findsNothing);
      expect(find.text('CGS-2026-PROP'), findsNothing);
      expect(find.text('Doctor of Business Administration (DBA)'), findsNothing);
      expect(find.textContaining('MAXIMIZING JOB PERFORMANCE'), findsNothing);
      expect(find.textContaining('Ahmad Zaidi'), findsNothing);
      expect(find.textContaining('Zainal Ariffin'), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Negative Authorization Test: David Wong or Faridah opening targetCandidateId=CGS-2026-PROP sees empty state and zero Sazrin leakage', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      expect(vm.showUatControls, isFalse);

      for (final unauthorizedSupervisor in ['Prof. Dr. David Wong', 'Dr. Faridah Binti Hassan']) {
        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: SupervisorWorkspaceView(
                viewModel: vm,
                initialTab: 5,
                supervisorName: unauthorizedSupervisor,
                targetCandidateId: 'CGS-2026-PROP',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Must see empty queue state
        expect(find.text('0 Cases'), findsOneWidget);
        expect(
          find.text('No proposal defence endorsement cases pending supervisor action.'),
          findsOneWidget,
        );

        // 2. Must NOT see Sazrin, DBA, FBM, research title, or Ahmad Zaidi data
        expect(find.text('Sazrin bin Mohd'), findsNothing);
        expect(find.text('CGS-2026-PROP'), findsNothing);
        expect(find.textContaining('Doctor of Business Administration (DBA)'), findsNothing);
        expect(find.textContaining('Faculty of Business & Management'), findsNothing);
        expect(find.textContaining('MAXIMIZING JOB PERFORMANCE'), findsNothing);
        expect(find.textContaining('Ahmad Zaidi'), findsNothing);
        expect(find.textContaining('Zainal Ariffin'), findsNothing);

        expect(tester.takeException(), isNull);
      }
    });
  });
}
