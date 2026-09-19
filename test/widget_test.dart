import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/dashboard/views/dashboard_view.dart';
import 'package:orbit_platform/features/governance/views/governance_centre_view.dart';
import 'package:orbit_platform/main.dart';

void main() {
  group('ORBIT Manager Command Centre Tests - Revision 05', () {
    setUp(() {
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
    });

    testWidgets('Renders Manager Command Centre dashboard and Team Workload preview',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Verify Header & Single Primary PROTOTYPE Badge
      expect(find.text('OUMGC Manager'), findsOneWidget);
      expect(find.text('Prototype Manager'), findsOneWidget);
      expect(find.text('PROTOTYPE'), findsOneWidget);
      expect(find.text('Ask MUNIRA'), findsOneWidget);

      // Verify Full ORBIT Meaning & Tagline in Brand Area
      expect(
        find.text(
          'ORBIT — Open Research Business Intelligence & Transformation',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Connecting Research. Driving Excellence.'),
        findsOneWidget,
      );

      // Verify MY WORK navigation: My Tasks, Team Workload, Schedule & Deadlines
      expect(find.text('My Tasks'), findsOneWidget);
      expect(find.text('Team Workload'), findsWidgets);
      expect(find.text('Schedule & Deadlines'), findsOneWidget);

      // Verify Page Title & Subtitle
      expect(find.text('Manager Command Centre'), findsOneWidget);

      // Verify 4 Top-Level KPI Cards
      expect(find.text('Active Research Candidates'), findsOneWidget);
      expect(find.text('1,060'), findsWidgets);
      expect(find.text('PD / Viva Sessions YTD'), findsOneWidget);
      expect(find.text('97 / 150'), findsOneWidget);
      expect(find.text('Potential Graduation Pipeline'), findsOneWidget);
      expect(find.text('23'), findsWidgets);
      expect(find.text('Cases Requiring Attention'), findsOneWidget);
      expect(find.text('34'), findsWidgets);

      // Verify Team Workload Preview Card on Dashboard
      expect(find.text('Team Workload & Capacity'), findsOneWidget);
      expect(find.text('View Team Workload'), findsOneWidget);
      expect(find.text('+ Assign Task'), findsWidgets);
      expect(find.text('Near/Over Capacity'), findsOneWidget);
      expect(find.text('Overdue Tasks'), findsOneWidget);
      expect(find.text('Unassigned'), findsWidgets);
      expect(find.text('Due This Wk'), findsOneWidget);
      expect(find.textContaining('Highest: Prototype Staff C'), findsOneWidget);
      // Verify Upcoming Sessions status readability (Revision 05C)
      expect(find.text('3/3 Received'), findsWidgets);
      expect(find.text('2/3 Pending 1'), findsOneWidget);
      expect(find.text('1/3 Overdue'), findsOneWidget);
      expect(find.text('Pending Notice'), findsOneWidget);
      expect(find.text('Action Required'), findsWidgets);
    });

    testWidgets('Sidebar Team Workload item navigates to Team Workload & Assignment Centre',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Find Team Workload item in sidebar
      final sidebarTeamWorkload = find.text('Team Workload').first;
      await tester.tap(sidebarTeamWorkload);
      await tester.pumpAndSettle();

      // Verify on Team Workload & Assignment Centre screen
      expect(find.text('Team Workload & Assignment Centre'), findsOneWidget);
    });

    testWidgets('Opens Assign Task modal from dashboard and fills form',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Tap + Assign Task button
      final assignButton = find.text('+ Assign Task').first;
      await tester.scrollUntilVisible(
        assignButton,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(assignButton);
      await tester.pumpAndSettle();

      // Verify Assign Task modal opened
      expect(find.text('Assign Operational Task'), findsOneWidget);
      expect(
        find.text('4-Tier Ownership: Team + Primary + Backup + Manager Oversight'),
        findsOneWidget,
      );
      expect(find.text('TASK / CASE TITLE *'), findsOneWidget);
      expect(find.text('PRIMARY OWNER *'), findsOneWidget);
      expect(find.text('BACKUP OWNER *'), findsOneWidget);

      // Enter task title inside Dialog
      final titleField = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      ).first;
      await tester.enterText(
        titleField,
        'Audit Examiner Report Clearance Docket',
      );
      await tester.pumpAndSettle();

      // Tap Assign Task submit button inside Dialog
      final submitButton = find.descendant(
        of: find.byType(Dialog),
        matching: find.widgetWithText(ElevatedButton, 'Assign Task'),
      );
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Verify modal closed
      expect(find.text('Assign Operational Task'), findsNothing);
    });

    testWidgets('Navigates to Team Workload & Assignment Centre and tests all 4 tabs',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Tap View Team Workload in preview card
      final viewWorkloadButton = find.text('View Team Workload');
      await tester.scrollUntilVisible(
        viewWorkloadButton,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(viewWorkloadButton);
      await tester.pumpAndSettle();

      // Verify on Team Workload & Assignment Centre screen
      expect(find.text('Team Workload & Assignment Centre'), findsOneWidget);
      expect(
        find.text('Team capacity, task distribution, effort and operational workload'),
        findsOneWidget,
      );

      // Tab 1: Overview & Capacity Status Badges (Revision 05C)
      expect(find.text('Staff Workload Distribution & Operational Capacity'), findsOneWidget);
      expect(find.text('Prototype Staff A'), findsOneWidget);
      expect(find.text('84% · Moderate High'), findsOneWidget);
      expect(find.text('Prototype Staff B'), findsOneWidget);
      expect(find.text('63% · Optimal Capacity'), findsOneWidget);
      expect(find.text('Prototype Staff C'), findsOneWidget);
      expect(find.text('96% · High / Overloaded'), findsOneWidget);
      expect(find.text('Prototype Staff D'), findsOneWidget);
      expect(find.text('48% · Healthy Available'), findsOneWidget);

      // Tab 2: Task Board
      await tester.tap(find.text('Task Board'));
      await tester.pumpAndSettle();
      expect(find.text('Task Assignment Board & Operational Docket'), findsOneWidget);
      expect(find.text('Review Overdue Examiner Reports & Follow-up Notice'), findsOneWidget);

      // Tab 3: Man-Hours
      await tester.tap(find.text('Man-Hours'));
      await tester.pumpAndSettle();
      expect(find.text('ORBIT Man-Hour Principle: Effort ≠ Elapsed Duration'), findsOneWidget);
      expect(find.text('Active Processing Time'), findsOneWidget);
      expect(find.text('Total Elapsed Duration'), findsOneWidget);

      // Tab 4: Costing & Efficiency
      await tester.tap(find.text('Costing & Efficiency'));
      await tester.pumpAndSettle();
      expect(find.text('Illustrative Prototype Data — Not Actual OUM Salary Information'), findsOneWidget);
      expect(find.text('Labour Cost Model Formula & Employment Parameters'), findsOneWidget);
      expect(find.text('Process Effort Transformation & Labour Value Released'), findsOneWidget);
      expect(find.text('Intelligence & ROI Bridge — Investment Assumptions'), findsOneWidget);

      // Navigate Back to Command Centre
      final backButton = find.text('Command Centre');
      await tester.tap(backButton);
      await tester.pumpAndSettle();
      expect(find.text('Manager Command Centre'), findsOneWidget);
    });

    testWidgets('Opens Calendar & Meet modal with clash detection and agenda',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      final calendarButton = find.text('Upcoming Events / Calendar');
      expect(calendarButton, findsOneWidget);
      await tester.scrollUntilVisible(
        calendarButton,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(calendarButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Calendar & Meet — Operational Schedule'),
        findsOneWidget,
      );
      expect(find.text('1 Schedule Clash Detected'), findsOneWidget);

      final closeButton = find.byIcon(Icons.close_rounded);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();
    });

    testWidgets('Opens MUNIRA panel and selects prompt',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      final muniraButton = find.text('Ask MUNIRA');
      expect(muniraButton, findsOneWidget);
      await tester.tap(muniraButton);
      await tester.pumpAndSettle();

      expect(find.text('Enterprise Digital Research Officer'), findsOneWidget);
      expect(find.text('What needs my attention today?'), findsOneWidget);

      await tester.tap(find.text('What needs my attention today?'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Daily Manager Triage Summary'), findsOneWidget);
    });

    testWidgets('Sidebar Applications navigation paths and tab synchronisation (Revision 01B)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // 1. Click parent 'Applications' in sidebar
      final sidebarApplications = find.text('Applications').first;
      await tester.tap(sidebarApplications);
      await tester.pumpAndSettle();

      expect(find.text('Applications Management Centre'), findsOneWidget);
      expect(find.text('All Applications'), findsOneWidget);
      expect(find.text('12 Displayed'), findsOneWidget);

      // 2. Click 'Supervisor Nomination / Change' in sidebar submenu
      final sidebarSupervisor = find.text('Supervisor Nomination / Change').first;
      await tester.tap(sidebarSupervisor);
      await tester.pumpAndSettle();

      expect(find.text('Applications Management Centre'), findsOneWidget);
      expect(find.text('6 Displayed'), findsOneWidget);

      // 3. Click 'Proposal Defence' in sidebar submenu
      final sidebarPd = find.text('Proposal Defence').first;
      await tester.tap(sidebarPd);
      await tester.pumpAndSettle();

      expect(find.text('Applications Management Centre'), findsOneWidget);
      expect(find.text('4 Displayed'), findsOneWidget);

      // 4. Click 'Viva Voce' in sidebar submenu
      final sidebarViva = find.text('Viva Voce').first;
      await tester.tap(sidebarViva);
      await tester.pumpAndSettle();

      expect(find.text('Applications Management Centre'), findsOneWidget);
      expect(find.text('2 Displayed'), findsOneWidget);

      // 5. Two-Way Sync: Click 'All Applications' tab in Applications Centre
      final allTab = find.text('All Applications').first;
      await tester.tap(allTab);
      await tester.pumpAndSettle();

      expect(find.text('12 Displayed'), findsOneWidget);
    });

    testWidgets('Fluid Desktop Shell: Responds without overflow across 75%, 90%, 100%, 110%, 125% zoom equivalents',
        (WidgetTester tester) async {
      final viewports = [
        const Size(1920, 1080), // ~75% zoom equivalent on 1440p
        const Size(1600, 900),  // ~90% zoom equivalent
        const Size(1440, 900),  // 100% standard desktop
        const Size(1280, 800),  // ~110% zoom equivalent
        const Size(1152, 720),  // ~125% zoom equivalent
        const Size(1024, 768),  // Tablet / compact desktop
      ];

      for (final size in viewports) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(const OrbitApp());
        await tester.pumpAndSettle();

        // Verify core elements render at every resolution
        expect(find.text('Manager Command Centre'), findsOneWidget);
        expect(find.text('Upcoming PD & Viva Voce Sessions'), findsOneWidget);
        expect(find.text('Attention Required'), findsOneWidget);
        expect(find.text('Candidate Progression Pipeline'), findsOneWidget);

        // Verify no RenderFlex overflow
        expect(tester.takeException(), isNull);
      }
      tester.view.resetPhysicalSize();
    });

    testWidgets('Fluid Shell: Sidebar collapse dynamically expands main workspace',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Find collapse/expand button in header
      final toggleButton = find.byTooltip('Collapse sidebar');
      expect(toggleButton, findsOneWidget);

      await tester.tap(toggleButton);
      await tester.pumpAndSettle();

      // Verify header and dashboard adjust cleanly
      expect(find.text('Manager Command Centre'), findsOneWidget);
      expect(find.byTooltip('Expand sidebar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ORB-UI-M01 Revision 06: Renders Governance Pipeline, MJPAU Handoff, Session Scheduling & Reminder Monitor',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // 1. Governance & Execution Pipeline
      expect(find.text('Governance & Execution Pipeline'), findsOneWidget);
      expect(find.text('Ready for PGC'), findsWidgets);
      expect(find.text('PGC Scheduled'), findsOneWidget);
      expect(find.text('Ready for MJPAU'), findsOneWidget);
      expect(find.text('MJPAU Approved — Awaiting Execution'), findsOneWidget);

      // 2. Post-MJPAU Approved Work Queue
      expect(find.text('MJPAU Approved — Operational Handoff'), findsOneWidget);
      expect(find.textContaining('5 Approved Cases'), findsOneWidget);
      expect(find.text('Total Awaiting'), findsOneWidget);
      expect(find.textContaining('Zulfaqar bin Osman'), findsOneWidget);
      expect(find.text('Supervisor Appointment'), findsOneWidget);

      // 3. Session Scheduling & Appointment Readiness
      final schedulingHeading = find.text('Session Scheduling & Appointment Readiness');
      expect(schedulingHeading, findsOneWidget);
      expect(find.textContaining('Scheduling Cases'), findsOneWidget);
      expect(find.text('Action Required (2)'), findsOneWidget);

      // 4. Automated Reminder & Escalation Monitor (embedded in Attention Required)
      final reminderHeading = find.text('Reminder & Escalation Monitor');
      expect(reminderHeading, findsOneWidget);
      expect(find.textContaining('5 Escalations'), findsOneWidget);
      expect(find.textContaining('Assessor Report Reminders'), findsOneWidget);
      expect(find.textContaining('Examiner Report Reminders'), findsOneWidget);

      // 5. Command Centre Quick Launches
      final quickLaunchesHeading = find.text('Command Centre Quick Launches');
      expect(quickLaunchesHeading, findsOneWidget);
      await tester.scrollUntilVisible(quickLaunchesHeading, 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text('8 Operational Launches'), findsOneWidget);
      expect(find.text('Applications Management Centre'), findsWidgets);
      expect(find.text('Ready for PGC Staging Queue'), findsOneWidget);
      expect(find.text('Governance & Committee Centre'), findsWidgets);

      // 6. Test Open Governance Centre (M03) Button
      expect(find.text('Open Governance Centre (M03)'), findsOneWidget);
    });

    testWidgets('Clicking sidebar PGC / MJPAU renders GovernanceCentreView with all 7 tabs and unmounts M01',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Initially on Manager Command Centre
      expect(find.text('Manager Command Centre'), findsOneWidget);
      expect(find.text('Overview'), findsNothing);

      // Scroll sidebar to find GOVERNANCE -> PGC / MJPAU
      final pgcSidebarItem = find.text('PGC / MJPAU');
      await tester.scrollUntilVisible(
        pgcSidebarItem,
        100.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(pgcSidebarItem, findsOneWidget);

      await tester.tap(pgcSidebarItem);
      await tester.pumpAndSettle();

      // Verify M01 is no longer rendered
      expect(find.byType(DashboardView), findsNothing);

      // Verify GovernanceCentreView is rendered with all 7 tabs
      expect(find.byType(GovernanceCentreView), findsOneWidget);
      expect(find.text('ORB-UI-M03'), findsOneWidget);
      expect(find.text('All changes saved'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('PGC Meeting'), findsOneWidget);
      expect(find.text('MJPAU Meeting'), findsOneWidget);
      expect(find.text('Papers & Agenda'), findsOneWidget);
      expect(find.text('Decisions & Handoffs'), findsOneWidget);
      expect(find.text('Meeting Records'), findsOneWidget);
      expect(find.text('Timeline & Audit'), findsOneWidget);

      // Test reverse route: PGC / MJPAU -> Home
      final homeSidebarItem = find.text('Home');
      await tester.scrollUntilVisible(
        homeSidebarItem,
        -100.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(homeSidebarItem, findsOneWidget);

      await tester.tap(homeSidebarItem);
      await tester.pumpAndSettle();

      // Verify M03 is unmounted and Manager Command Centre is rendered again
      expect(find.byType(GovernanceCentreView), findsNothing);
      expect(find.text('ORB-UI-M03'), findsNothing);
      expect(find.byType(DashboardView), findsOneWidget);
      expect(find.text('Manager Command Centre'), findsOneWidget);
    });

    testWidgets('M01 Governance Pipeline & Quick Launch deep links open M03 GovernanceCentreView',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Scroll dashboard until Open Governance Centre (M03) is visible
      final openM03Button = find.text('Open Governance Centre (M03)');
      await tester.scrollUntilVisible(
        openM03Button,
        200.0,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(openM03Button, findsOneWidget);

      await tester.tap(openM03Button);
      await tester.pumpAndSettle();

      // Verify M03 workspace is active and M01 unmounted
      expect(find.text('Manager Command Centre'), findsNothing);
      expect(find.text('ORB-UI-M03'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
    });

    testWidgets('M02 Ready for PGC staging deep link opens M03 GovernanceCentreView',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Navigate to Applications Management Centre
      final appsSidebarItem = find.text('Applications');
      expect(appsSidebarItem, findsOneWidget);
      await tester.tap(appsSidebarItem);
      await tester.pumpAndSettle();

      expect(find.text('Applications Management Centre'), findsOneWidget);

      // Select Ready for PGC tab
      final readyPgcTab = find.text('Ready for PGC').first;
      await tester.tap(readyPgcTab);
      await tester.pumpAndSettle();

      // Tap Open Committee Record (M03)
      final openM03RecordButton = find.text('Open Committee Record (M03)').first;
      expect(openM03RecordButton, findsOneWidget);
      await tester.tap(openM03RecordButton);
      await tester.pumpAndSettle();

      // Verify M03 GovernanceCentreView opens and M02 is no longer rendered
      expect(find.text('Applications Management Centre'), findsNothing);
      expect(find.text('ORB-UI-M03'), findsOneWidget);
      expect(find.text('Governance & Committee Centre'), findsOneWidget);
    });
  });
}

