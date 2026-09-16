import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'config/institution_config.dart';
import 'design_system/orbit_theme.dart';
import 'features/applications/view_models/applications_view_model.dart';
import 'features/applications/views/applications_centre_view.dart';
import 'features/dashboard/view_models/dashboard_view_model.dart';
import 'features/dashboard/views/dashboard_view.dart';
import 'features/workload/view_models/workload_view_model.dart';
import 'features/workload/views/my_tasks_view.dart';
import 'features/workload/views/workload_centre_view.dart';
import 'features/schedule_deadlines/views/schedule_deadlines_view.dart';
import 'features/governance/view_models/governance_view_model.dart';
import 'features/governance/views/governance_centre_view.dart';
import 'features/governance/views/presentation/orbit_presentation_view.dart';
import 'shared/services/window_launcher/window_launcher.dart';
import 'shared/shell/orbit_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OrbitApp());
}

/// Root application widget for ORBIT platform.
class OrbitApp extends StatefulWidget {
  const OrbitApp({super.key});

  @override
  State<OrbitApp> createState() => _OrbitAppState();
}

class _OrbitAppState extends State<OrbitApp> {
  late final DashboardViewModel _dashboardViewModel;
  late final WorkloadViewModel _workloadViewModel;
  late final ApplicationsViewModel _applicationsViewModel;
  late final GovernanceViewModel _governanceViewModel;
  String _currentRoute = 'home';

  @override
  void initState() {
    super.initState();
    _dashboardViewModel = DashboardViewModel();
    _workloadViewModel = WorkloadViewModel();
    _applicationsViewModel = ApplicationsViewModel();
    _governanceViewModel = GovernanceViewModel();

    if (kIsWeb) {
      final hash = getWebWindowHash();
      if (hash != null && hash.startsWith('presentation')) {
        _currentRoute = hash;
      }
    }
  }

  @override
  void dispose() {
    _dashboardViewModel.dispose();
    _workloadViewModel.dispose();
    _applicationsViewModel.dispose();
    _governanceViewModel.dispose();
    super.dispose();
  }

  void _syncTabToRoute(String tab) {
    String newRoute;
    switch (tab) {
      case 'pgr01_pgr02':
        newRoute = 'app_supervisor';
        break;
      case 'pgr12_1':
        newRoute = 'app_pd';
        break;
      case 'pgr12_2':
        newRoute = 'app_viva';
        break;
      default:
        newRoute = 'applications';
        break;
    }
    if (_currentRoute != newRoute) {
      setState(() => _currentRoute = newRoute);
    }
  }

  String _getInitialTabForRoute(String route) {
    switch (route) {
      case 'applications_ready_pgc':
        return 'ready_pgc';
      case 'app_supervisor':
        return 'pgr01_pgr02';
      case 'app_pd':
        return 'pgr12_1';
      case 'app_viva':
        return 'pgr12_2';
      case 'applications':
      default:
        return 'all';
    }
  }

  int _getInitialGovernanceTabForRoute(String route) {
    switch (route) {
      case 'governance_pgc':
        return 1;
      case 'governance_mjpau':
        return 2;
      case 'governance_agenda':
        return 3;
      case 'governance_decisions':
      case 'mjpau_approved_queue':
        return 4;
      case 'governance_records':
        return 5;
      case 'governance_timeline':
        return 6;
      case 'm03_handoff':
      case 'pgc':
      case 'governance':
      case 'governance_committee':
      default:
        return 0;
    }
  }

  int _getInitialScheduleDeadlinesTabForRoute(String route) {
    switch (route) {
      case 'schedule_deadlines_calendar':
        return 0;
      case 'upcoming_events':
      case 'schedule_deadlines_upcoming':
        return 1;
      case 'deadlines':
      case 'schedule_deadlines_due_soon':
        return 2;
      case 'schedule_deadlines_overdue':
        return 3;
      case 'schedule_deadlines':
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    const config = InstitutionConfig.current;

    // Handle Standalone Presentation Window Route
    if (_currentRoute.startsWith('presentation')) {
      final uri = Uri.parse(_currentRoute);
      final docType = uri.queryParameters['type'] ?? 'paper';
      final docId = uri.queryParameters['id'];
      final version = uri.queryParameters['v'];
      final cycleCode = uri.queryParameters['cycle'];

      return MaterialApp(
        title: '${config.institutionShortName} | Presentation Mode',
        debugShowCheckedModeBanner: false,
        theme: OrbitTheme.lightTheme,
        home: SelectionArea(
          child: OrbitPresentationView(
            key: const ValueKey('orbit_presentation_view'),
            viewModel: _governanceViewModel,
            documentType: docType,
            documentId: docId,
            version: version,
            cycleCode: cycleCode,
            onClose: () => setState(() => _currentRoute = 'governance'),
          ),
        ),
      );
    }

    Widget body;
    switch (_currentRoute) {
      case 'my_tasks':
        _workloadViewModel.reloadTasks();
        body = MyTasksView(
          key: const ValueKey('my_tasks_view'),
          viewModel: _workloadViewModel,
          governanceViewModel: _governanceViewModel,
          onNavigateBack: () => setState(() => _currentRoute = 'home'),
          onNavigateToRoute: (route) => setState(() => _currentRoute = route),
        );
        break;
      case 'team_workload':
        _workloadViewModel.reloadTasks();
        body = WorkloadCentreView(
          key: const ValueKey('workload_centre_view_team'),
          viewModel: _workloadViewModel,
          initialTab: 0, // Overview
          onNavigateBack: () => setState(() => _currentRoute = 'home'),
        );
        break;
      case 'schedule_deadlines':
      case 'schedule_deadlines_calendar':
      case 'upcoming_events':
      case 'schedule_deadlines_upcoming':
      case 'deadlines':
      case 'schedule_deadlines_due_soon':
      case 'schedule_deadlines_overdue':
        body = ScheduleDeadlinesView(
          key: ValueKey('schedule_deadlines_$_currentRoute'),
          initialTab: _getInitialScheduleDeadlinesTabForRoute(_currentRoute),
          onNavigateBack: () => setState(() => _currentRoute = 'home'),
          onNavigateToRoute: (route) => setState(() => _currentRoute = route),
        );
        break;
      case 'pgc':
      case 'governance':
      case 'governance_committee':
      case 'governance_pgc':
      case 'governance_mjpau':
      case 'governance_agenda':
      case 'governance_decisions':
      case 'governance_records':
      case 'governance_timeline':
      case 'm03_handoff':
      case 'mjpau_approved_queue':
        body = GovernanceCentreView(
          key: ValueKey('governance_centre_${_getInitialGovernanceTabForRoute(_currentRoute)}'),
          viewModel: _governanceViewModel,
          initialTab: _getInitialGovernanceTabForRoute(_currentRoute),
          onNavigateToDashboard: () => setState(() => _currentRoute = 'home'),
          onNavigateToApplications: () => setState(() => _currentRoute = 'applications'),
        );
        break;
      case 'applications':
      case 'applications_ready_pgc':
      case 'session_scheduling':
      case 'app_supervisor':
      case 'app_pd':
      case 'app_viva':
        body = ApplicationsCentreView(
          key: ValueKey('applications_centre_${_getInitialTabForRoute(_currentRoute)}'),
          viewModel: _applicationsViewModel,
          initialTab: _getInitialTabForRoute(_currentRoute),
          onTabChanged: _syncTabToRoute,
          onNavigateBack: () => setState(() => _currentRoute = 'home'),
          onNavigateToRoute: (route) => setState(() => _currentRoute = route),
        );
        break;
      case 'home':
      default:
        body = DashboardView(
          key: const ValueKey('dashboard_view'),
          viewModel: _dashboardViewModel,
          workloadViewModel: _workloadViewModel,
          onNavigateToWorkload: () =>
              setState(() => _currentRoute = 'team_workload'),
          onNavigateToApplications: () =>
              setState(() => _currentRoute = 'applications'),
          onNavigateToRoute: (route) =>
              setState(() => _currentRoute = route),
        );
        break;
    }

    return MaterialApp(
      title: '${config.institutionShortName} | ${config.platformName}',
      debugShowCheckedModeBanner: false,
      theme: OrbitTheme.lightTheme,
      home: SelectionArea(
        child: OrbitShell(
          selectedRoute: _currentRoute,
          onRouteSelected: (route) => setState(() => _currentRoute = route),
          body: body,
        ),
      ),
    );
  }
}
