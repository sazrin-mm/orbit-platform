import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/applications_centre_view.dart';
import 'package:orbit_platform/features/applications/views/widgets/application_case_workspace.dart';
import 'package:orbit_platform/features/applications/views/widgets/application_queue_table.dart';
import 'package:orbit_platform/features/applications/views/widgets/ready_for_pgc_view.dart';

void main() {
  group('ApplicationsCentreView Widget Tests (ORB-UI-M02)', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      viewModel = ApplicationsViewModel();
    });

    Widget createTestApp({String initialTab = 'all'}) {
      return MaterialApp(
        home: ApplicationsCentreView(
          viewModel: viewModel,
          initialTab: initialTab,
        ),
      );
    }

    testWidgets('Renders Applications Management Centre header and 5 summary metric cards',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Verify Header
      expect(find.text('Applications Management Centre'), findsOneWidget);
      expect(find.text('RESEARCH MANAGEMENT'), findsOneWidget);
      expect(find.text('All changes saved'), findsOneWidget);

      // Verify 5 Summary Cards
      expect(find.text('Active Applications'), findsOneWidget);
      expect(find.text('OUMGC Action Required'), findsOneWidget);
      expect(find.text('Waiting External / Faculty'), findsOneWidget);
      expect(find.text('Blocked / Incomplete'), findsAtLeast(1));
      expect(find.text('Ready for PGC'), findsAtLeast(1));

      // Verify Queue Table is rendered
      expect(find.byType(ApplicationQueueTable), findsOneWidget);
    });

    testWidgets('Clicking summary card filters application queue',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Tap on "Blocked / Incomplete" summary card
      final blockedCard = find.text('Blocked / Incomplete').first;
      await tester.tap(blockedCard);
      await tester.pumpAndSettle();

      // Quick filter should be set to "Blocked"
      expect(viewModel.activeQuickFilter, equals('Blocked'));
      expect(viewModel.filteredApplications.length, equals(2));
    });

    testWidgets('Switching to Ready for PGC tab renders ReadyForPgcView',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp(initialTab: 'ready_for_pgc'));
      await tester.pumpAndSettle();

      // Verify ReadyForPgcView is rendered
      expect(find.byType(ReadyForPgcView), findsOneWidget);
      expect(find.text('Target Cycle: 09/2026'), findsOneWidget);
      expect(find.text('Ready for Committee Paper'), findsAtLeast(1));
    });

    testWidgets('Selecting an application opens ApplicationCaseWorkspace with 9 tabs',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Select first case
      viewModel.selectCase('APP-2026-0101');
      await tester.pumpAndSettle();

      // Verify ApplicationCaseWorkspace is active
      expect(find.byType(ApplicationCaseWorkspace), findsOneWidget);
      expect(find.text('Ahmad Razak Bin Ismail'), findsAtLeast(1));
      expect(find.text('(CGS-2023-8819)'), findsAtLeast(1));
      expect(find.text('ORB-PGR01-2026-042'), findsAtLeast(1));

      // Verify Workspace Tabs
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Application (PGR01)'), findsOneWidget);
      expect(find.text('Academic Review'), findsOneWidget);
      expect(find.text('Verification (8/8)'), findsOneWidget);
      expect(find.text('Committee & Decisions'), findsOneWidget);

      // Verify 16-word title rule section in Overview tab
      expect(find.text('Research Title Control & 16-Counted-Word Rule'), findsOneWidget);
    });

    testWidgets('Deep-link initialTab activates correct tab and filters queue',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      // 1. PGR01 / PGR02 Deep Link
      await tester.pumpWidget(createTestApp(initialTab: 'pgr01_pgr02'));
      await tester.pumpAndSettle();
      expect(viewModel.activeTab, equals('pgr01_pgr02'));
      expect(viewModel.filteredApplications.length, equals(6));

      // 2. PGR12-1 Deep Link
      await tester.pumpWidget(createTestApp(initialTab: 'pgr12_1'));
      await tester.pumpAndSettle();
      expect(viewModel.activeTab, equals('pgr12_1'));
      expect(viewModel.filteredApplications.length, equals(4));

      // 3. PGR12-2 Deep Link
      await tester.pumpWidget(createTestApp(initialTab: 'pgr12_2'));
      await tester.pumpAndSettle();
      expect(viewModel.activeTab, equals('pgr12_2'));
      expect(viewModel.filteredApplications.length, equals(2));
    });

    testWidgets('Tapping tab in tab bar triggers onTabChanged callback',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      String? updatedTab;

      await tester.pumpWidget(
        MaterialApp(
          home: ApplicationsCentreView(
            viewModel: viewModel,
            initialTab: 'all',
            onTabChanged: (tab) => updatedTab = tab,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Proposal Defence tab
      final pdTab = find.text('Proposal Defence (PGR12-1)');
      await tester.tap(pdTab);
      await tester.pumpAndSettle();

      expect(viewModel.activeTab, equals('pgr12_1'));
      expect(updatedTab, equals('pgr12_1'));
    });
  });
}
