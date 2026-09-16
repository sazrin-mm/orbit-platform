import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/schedule_deadlines/views/schedule_deadlines_view.dart';
import 'package:orbit_platform/features/workload/views/my_tasks_view.dart';
import 'package:orbit_platform/features/workload/views/workload_centre_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/shared/shell/orbit_sidebar.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';

void main() {
  setUp(() {
    SharedStorageService.clear();
    MockGovernanceRepository.clearMemoryCache();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile; // Manager default
  });

  tearDown(() {
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
  });

  group('LIVE UAT OBSERVATION 02 — MY WORK Architecture Simplification Tests', () {
    testWidgets('MY WORK sidebar contains exactly 3 destinations and removes Upcoming Events / Deadlines',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Verify the 3 approved destinations in MY WORK group
      final sidebar = find.byType(OrbitSidebar);
      expect(find.descendant(of: sidebar, matching: find.text('My Tasks')), findsOneWidget);
      expect(find.descendant(of: sidebar, matching: find.text('Team Workload')), findsOneWidget);
      expect(find.descendant(of: sidebar, matching: find.text('Schedule & Deadlines')), findsOneWidget);

      // Verify removed sidebar destinations are NOT in the sidebar
      expect(find.descendant(of: sidebar, matching: find.text('Upcoming Events')), findsNothing);
      expect(find.descendant(of: sidebar, matching: find.text('Deadlines')), findsNothing);
    });

    testWidgets('Sidebar "My Tasks" navigates directly to dedicated MyTasksView',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Tap "My Tasks" in sidebar
      final sidebar = find.byType(OrbitSidebar);
      await tester.tap(find.descendant(of: sidebar, matching: find.text('My Tasks')));
      await tester.pumpAndSettle();

      // Verify MyTasksView is rendered
      expect(find.byType(MyTasksView), findsOneWidget);
      expect(find.byType(WorkloadCentreView), findsNothing);
      expect(find.text('My Tasks — Personal Action Centre'), findsOneWidget);
    });

    testWidgets('Sidebar "Team Workload" navigates to WorkloadCentreView control centre',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Tap "Team Workload" in sidebar
      final sidebar = find.byType(OrbitSidebar);
      await tester.tap(find.descendant(of: sidebar, matching: find.text('Team Workload')));
      await tester.pumpAndSettle();

      // Verify WorkloadCentreView is rendered
      expect(find.byType(WorkloadCentreView), findsOneWidget);
      expect(find.byType(MyTasksView), findsNothing);
      expect(find.text('Team Workload & Assignment Centre'), findsOneWidget);
    });

    testWidgets('Sidebar "Schedule & Deadlines" navigates to ScheduleDeadlinesView and tests all 4 tabs',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Tap "Schedule & Deadlines" in sidebar
      final sidebar = find.byType(OrbitSidebar);
      await tester.tap(find.descendant(of: sidebar, matching: find.text('Schedule & Deadlines')));
      await tester.pumpAndSettle();

      // Verify ScheduleDeadlinesView is rendered
      expect(find.byType(ScheduleDeadlinesView), findsOneWidget);
      expect(find.text('Schedule & Deadlines'), findsWidgets);

      // Verify 4 Authoritative Tabs
      expect(find.text('Calendar'), findsOneWidget);
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('Due Soon'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);

      // Tab 1: Calendar View (Default)
      expect(find.text('September 2026 — Operational Calendar'), findsOneWidget);

      // Tab 2: Upcoming View
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();
      expect(find.text('Forthcoming Operational Sessions & Milestones'), findsOneWidget);

      // Tab 3: Due Soon View
      await tester.tap(find.text('Due Soon'));
      await tester.pumpAndSettle();
      expect(find.text('Approaching Deadlines & Reading Period Due Dates'), findsOneWidget);

      // Tab 4: Overdue View
      await tester.tap(find.text('Overdue'));
      await tester.pumpAndSettle();
      expect(find.text('Critical Overdue Exceptions Requiring Intervention'), findsOneWidget);
    });

    testWidgets('Officer experience renders Candidate Work Packages and hides Manager Triage',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Switch to Officer Profile (e.g., Prototype Officer A)
      final officerProfile = InstitutionConfig.officerAProfile;
      InstitutionConfig.activeProfileNotifier.value = officerProfile;

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Navigate to My Tasks
      final sidebar = find.byType(OrbitSidebar);
      await tester.tap(find.descendant(of: sidebar, matching: find.text('My Tasks')));
      await tester.pumpAndSettle();

      // Verify Officer Experience is displayed
      expect(find.byType(MyTasksView), findsOneWidget);
      expect(find.text('My Tasks — Personal Action Centre'), findsOneWidget);
      expect(find.text('ASSIGNED CANDIDATE WORK PACKAGES'), findsOneWidget);
      expect(find.text('RESEARCH GOVERNANCE LEAD'), findsOneWidget);

      // Verify Candidate Work Packages or Empty queue message
      expect(find.text('Assigned Cases'), findsOneWidget);
      expect(find.text('Action Required'), findsOneWidget);

      // Verify Managerial Controls are NOT shown in Officer mode
      expect(find.text('Unassigned Handoffs Requiring Officer Allocation'), findsNothing);
      expect(find.text('Assign Officer'), findsNothing);
    });

    testWidgets('Manager experience renders Personal Triage & Clearances Deck',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Ensure Manager Profile
      final managerProfile = InstitutionConfig.managerProfile;
      InstitutionConfig.activeProfileNotifier.value = managerProfile;

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Navigate to My Tasks
      final sidebar = find.byType(OrbitSidebar);
      await tester.tap(find.descendant(of: sidebar, matching: find.text('My Tasks')));
      await tester.pumpAndSettle();

      // Verify Manager Experience is displayed
      expect(find.byType(MyTasksView), findsOneWidget);
      expect(find.text('My Tasks — Personal Action Centre'), findsOneWidget);
      expect(find.text('MANAGER ACTIONS'), findsOneWidget);
      expect(find.text('Unassigned Triage'), findsOneWidget);
      expect(find.text('Blocked Conditions'), findsOneWidget);
      expect(find.text('Overdue Escalations'), findsOneWidget);
      expect(find.text('Direct Manager Tasks'), findsOneWidget);
      expect(find.text('Unassigned Handoffs Requiring Officer Allocation'), findsOneWidget);
      expect(find.text('Blocked Conditions & Supervisory Clearances'), findsOneWidget);
    });
  });
}
