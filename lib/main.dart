import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'canonical/registries/organisational_assignment_resolver.dart';
import 'config/institution_config.dart';
import 'design_system/orbit_colors.dart';
import 'design_system/orbit_theme.dart';
import 'features/applications/models/application_models.dart';
import 'features/applications/view_models/applications_view_model.dart';
import 'features/applications/views/applications_centre_view.dart';
import 'features/applications/views/assessor_monitoring_view.dart';
import 'features/applications/views/examiner_monitoring_view.dart';
import 'features/applications/views/pd_viva_operations_view.dart';
import 'features/supervision/views/chairperson_workspace_view.dart';
import 'features/applications/views/corrections_monitoring_view.dart';
import 'features/applications/views/publication_governance_view.dart';
import 'features/applications/views/payment_operations_view.dart';
import 'features/applications/views/enquiries_management_view.dart';
import 'features/governance/views/institutional_document_repository_view.dart';
import 'features/candidate/views/knowledge_centre_view.dart';
import 'features/dashboard/views/analytics_strategic_view.dart';
import 'features/dashboard/views/oumgc_kpi_view.dart';
import 'features/dashboard/views/cost_roi_view.dart';
import 'features/dashboard/views/munira_ai_management_view.dart';
import 'features/supervision/views/supervisor_monitoring_view.dart';
import 'features/supervision/data/api_supervision_read_repository.dart';
import 'features/supervision/views/widgets/synthetic_supervision_panel.dart';
import 'features/dashboard/view_models/dashboard_view_model.dart';
import 'features/dashboard/views/dashboard_view.dart';
import 'features/workload/view_models/workload_view_model.dart';
import 'features/workload/views/my_tasks_view.dart';
import 'features/workload/views/workload_centre_view.dart';
import 'features/schedule_deadlines/views/schedule_deadlines_view.dart';
import 'features/governance/models/governance_models.dart';
import 'features/governance/view_models/governance_view_model.dart';
import 'features/governance/views/governance_centre_view.dart';
import 'features/governance/views/appointment_template_repository_view.dart';
import 'features/governance/views/presentation/orbit_presentation_view.dart';
import 'features/governance/views/pgc_member_paper_review_view.dart';
import 'features/candidate/models/candidate_models.dart';
import 'features/candidate/views/admin_candidate_360_view.dart';
import 'features/candidate/views/candidate_portal_view.dart';
import 'features/candidate/views/candidate_profile_view.dart';
import 'features/candidate/views/candidate_supervision_view.dart';
import 'features/candidate/views/candidate_community_view.dart';
import 'features/candidate/views/candidate_resources_view.dart';
import 'features/supervision/models/academic_profile_models.dart';
import 'features/supervision/models/supervisee_models.dart';
import 'features/supervision/views/academic_home_view.dart';
import 'features/supervision/views/academic_profile_view.dart';
import 'features/supervision/views/academic_profile_verification_view.dart';
import 'features/supervision/views/honorarium_payments_view.dart';
import 'features/supervision/views/supervisor_workspace_view.dart';
import 'features/supervision/views/widgets/supervision_video_call_modal.dart';
import 'features/supervision/views/assessor_workspace_view.dart';
import 'features/supervision/views/examiner_workspace_view.dart';
import 'features/supervision/views/academic_auxiliary_views.dart';
import 'features/programme_director/views/programme_director_action_view.dart';
import 'shared/debug/orbit_debug_switch_panel.dart';
import 'shared/services/history/orbit_history_service.dart';
import 'shared/services/window_launcher/window_launcher.dart';
import 'shared/shell/orbit_shell.dart';
import 'shared/views/orbit_login_view.dart';
import 'features/auth/development_account_app.dart';
import 'features/auth/doctoral_workspace.dart';
import 'canonical/services/proposal_payload_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ProposalPayloadRepository.init();
  if (!(kDebugMode &&
      (const bool.fromEnvironment('ORBIT_MOCK_WORKSPACES') ||
          const bool.fromEnvironment('ORBIT_SYNTHETIC_SUPERVISION')))) {
    runApp(DevelopmentAccountApp(
      openDoctoralWorkspace: kDebugMode &&
          const bool.fromEnvironment('ORBIT_DOCTORAL_WORKSPACES')
          ? (workspace, signOut) => OrbitApp(
        key: ValueKey(workspace.kind),
              authenticatedProfile: workspace.identity,
              doctoralWorkspace: workspace,
              onSignOut: signOut,
            )
          : null,
      openWorkspace: (profile, accountPage, signOut) => OrbitApp(
        key: ValueKey(profile.id),
        authenticatedProfile: profile,
        accountPage: accountPage,
        onSignOut: signOut,
      ),
    ));
    return;
  }
  runApp(const OrbitApp());
}

/// Root application widget for ORBIT platform.
class OrbitApp extends StatefulWidget {
  const OrbitApp({
    super.key, this.initialRoute, this.authenticatedProfile,
    this.accountPage, this.onSignOut, this.doctoralWorkspace,
  });

  final String? initialRoute;
  final OrbitUserProfile? authenticatedProfile;
  final WidgetBuilder? accountPage;
  final VoidCallback? onSignOut;
  final DoctoralWorkspace? doctoralWorkspace;

  static void switchPersona(OrbitUserProfile newProfile) {
    if (_OrbitAppState._activeState != null) {
      _OrbitAppState._activeState!._executeAuthoritativePersonaSwitch(newProfile);
    } else {
      InstitutionConfig.setActiveProfile(newProfile);
    }
  }

  @override
  State<OrbitApp> createState() => _OrbitAppState();
}

class _OrbitAppState extends State<OrbitApp> with WidgetsBindingObserver {
  static const _useSyntheticSupervision =
      kDebugMode && bool.fromEnvironment('ORBIT_SYNTHETIC_SUPERVISION');
  late final http.Client? _supervisionClient =
      _useSyntheticSupervision ? http.Client() : null;
  late final SyntheticSupervisionSession? _syntheticSupervision =
      _supervisionClient == null
          ? null
          : SyntheticSupervisionSession(
              ApiSupervisionReadRepository(_supervisionClient),
            );
  static _OrbitAppState? _activeState;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  late DashboardViewModel _dashboardViewModel;
  late WorkloadViewModel _workloadViewModel;
  late ApplicationsViewModel _applicationsViewModel;
  late GovernanceViewModel _governanceViewModel;
  String _currentRoute = 'home';
  OrbitUserProfile? _currentActiveProfile;
  bool _isSwitchingPersona = false;

  @override
  void initState() {
    super.initState();
    _activeState = this;
    InstitutionConfig.authenticatedProfile = widget.authenticatedProfile;
    WidgetsBinding.instance.addObserver(this);
    OrbitDebugTracker.committedProfileId = InstitutionConfig.activeProfile.id;
    _dashboardViewModel = DashboardViewModel();
    _workloadViewModel = WorkloadViewModel();
    _applicationsViewModel = ApplicationsViewModel();
    _governanceViewModel = GovernanceViewModel(applicationsViewModel: _applicationsViewModel);

    String? webHash;
    if (kIsWeb) {
      final hash = getWebWindowHash();
      if (hash != null) {
        final cleanHash = _normalizeRoute(hash);
        if (cleanHash.isNotEmpty) {
          webHash = cleanHash;
        }
      }
    }

    // Restore active profile from persistence or route context
    final effectiveInitialRoute = widget.initialRoute ?? webHash;
    final restoredProfile = widget.authenticatedProfile ??
        InstitutionConfig.getInitialProfile(initialRoute: effectiveInitialRoute);
    _currentActiveProfile = restoredProfile;
    if (InstitutionConfig.activeProfile.id != restoredProfile.id) {
      InstitutionConfig.setActiveProfile(restoredProfile);
    }

    // Initialize default route based on active profile
    _currentRoute = _getRouteForProfile(restoredProfile);
    InstitutionConfig.activeProfileNotifier.addListener(_onProfileChanged);
    InstitutionConfig.onPersonaSwitchRequested = (newProfile) => _executeAuthoritativePersonaSwitch(newProfile);

    if (widget.authenticatedProfile != null) {
      _currentRoute = _getRouteForProfile(restoredProfile);
    } else if (widget.initialRoute != null && widget.initialRoute!.isNotEmpty) {
      _currentRoute = widget.initialRoute!;
    } else if (webHash != null && webHash.isNotEmpty) {
      _currentRoute = webHash;
    }
    _currentRoute = _getPermittedRoute(_currentRoute, restoredProfile);

    OrbitHistoryService.instance.init(
      initialRoute: _currentRoute,
      initialProfileId: restoredProfile.id,
      onRestore: _onHistoryRestored,
    );
  }

  String _normalizeRoute(String raw) {
    var route = raw.trim();
    if (route.startsWith('/#/')) route = route.substring(3);
    if (route.startsWith('#/')) route = route.substring(2);
    if (route.startsWith('#')) route = route.substring(1);
    while (route.startsWith('/')) {
      route = route.substring(1);
    }
    String path;
    String? query;
    final qIndex = route.indexOf('?');
    if (qIndex >= 0) {
      path = route.substring(0, qIndex);
      query = route.substring(qIndex + 1);
    } else {
      path = route;
    }
    while (path.endsWith('/') && path.length > 1) {
      path = path.substring(0, path.length - 1);
    }
    if (path.isEmpty || path == '/') {
      path = 'home';
    }
    if (query != null && query.isNotEmpty) {
      return '$path?$query';
    }
    return path;
  }

  void _onHistoryRestored(OrbitHistoryEntry entry) {
    if (widget.authenticatedProfile != null &&
        const {'login', 'signin', 'video_call', 'presentation'}.contains(
          _normalizeRoute(entry.route).split('?').first,
        )) return;
    if (_isSwitchingPersona) return;
    // The route guard must NEVER change the active identity.
    final cleanRoute = _normalizeRoute(entry.route);
    final currentProfile = InstitutionConfig.activeProfile;
    final effectiveRequestedRoute = (cleanRoute == 'home' || cleanRoute.isEmpty)
        ? _getRouteForProfile(currentProfile)
        : cleanRoute;
    final safeRoute = _getPermittedRoute(effectiveRequestedRoute, currentProfile);
    _clearSyntheticSessionOnSignIn(safeRoute);
    if (_currentRoute != safeRoute) {
      setState(() => _currentRoute = safeRoute);
    }
    if (safeRoute != entry.route) {
      OrbitHistoryService.instance.replace(
        route: safeRoute,
        profileId: currentProfile.id,
      );
    }
  }

  void _navigateToRoute(String route) {
    final cleanRoute = _normalizeRoute(route);
    if (widget.authenticatedProfile != null &&
        const {'login', 'signin'}.contains(cleanRoute.split('?').first)) {
      widget.onSignOut?.call();
      return;
    }
    final currentProfile = InstitutionConfig.activeProfile;
    final safeRoute = _getPermittedRoute(cleanRoute, currentProfile);
    _clearSyntheticSessionOnSignIn(safeRoute);
    if (safeRoute.contains('gov') || safeRoute.contains('pgc') || safeRoute.contains('committee')) {
      _governanceViewModel.reconcileWithApplicationsViewModel(_applicationsViewModel);
    }
    if (_currentRoute == safeRoute) {
      if (safeRoute != route) {
        OrbitHistoryService.instance.replace(
          route: safeRoute,
          profileId: currentProfile.id,
        );
      }
      return;
    }
    setState(() => _currentRoute = safeRoute);
    OrbitHistoryService.instance.push(
      route: safeRoute,
      profileId: currentProfile.id,
    );
  }

  void _clearSyntheticSessionOnSignIn(String route) {
    if (const {'login', 'signin'}.contains(route.split('?').first)) {
      _syntheticSupervision?.clear();
    }
  }

  @override
  Future<bool> didPopRoute() async {
    final nav = _navigatorKey.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
      return true;
    }
    if (OrbitHistoryService.instance.canPop) {
      OrbitHistoryService.instance.pop();
      return true;
    }
    return false;
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async {
    final location = routeInformation.uri.toString();
    _navigateToRoute(location);
    return true;
  }

  @override
  Future<bool> didPushRoute(String route) async {
    _navigateToRoute(route);
    return true;
  }

  bool _isAuthorizedProgrammeDirector(OrbitUserProfile profile) {
    if (widget.doctoralWorkspace case final verified?) {
      return verified.routes.contains('programme_director');
    }
    if (!profile.isProgrammeDirector) return false;
    final authorized = OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
      academicId: profile.academicId ?? profile.id,
      name: profile.displayName,
      email: profile.email,
    );
    return authorized.isNotEmpty;
  }

  bool _isRoutePermitted(String requestedRoute, OrbitUserProfile profile) {
    final baseRoute = requestedRoute.split('?').first;

    // Login / Sign-In and Standalone Video Call routes are always permitted
    if (baseRoute == 'login' || baseRoute == 'signin' || baseRoute == 'video_call') {
      return true;
    }

    // Candidate routes (strictly for active candidate users)
    final isCandidateRoute = (baseRoute == 'candidates' ||
        baseRoute == 'candidate_portal' ||
        baseRoute.startsWith('candidate_')) && !profile.isManager && !profile.isOfficer;
    if (isCandidateRoute) {
      return profile.isCandidate && profile.candidateId != null;
    }

    // Manager / Officer routes (Full Institutional Governance & Command Centre Oversight)
    final isManagerRoute = baseRoute == 'home' ||
        baseRoute.isEmpty ||
        baseRoute == 'candidates' ||
        baseRoute == 'admin_candidate_360' ||
        baseRoute == 'team_workload' ||
        baseRoute == 'my_tasks' ||
        baseRoute == 'applications' ||
        baseRoute == 'app_supervisor' ||
        baseRoute == 'app_pd' ||
        baseRoute == 'app_viva' ||
        baseRoute == 'supervision_monitoring' ||
        baseRoute == 'assessor_monitoring' ||
        baseRoute == 'examiner_monitoring' ||
        baseRoute == 'proposal_defence' ||
        baseRoute == 'viva_voce' ||
        baseRoute == 'pd_viva' ||
        baseRoute == 'pd_viva_operations' ||
        baseRoute == 'corrections' ||
        baseRoute == 'publications' ||
        baseRoute == 'documents' ||
        baseRoute == 'templates' ||
        baseRoute == 'compliance' ||
        baseRoute == 'payments' ||
        baseRoute == 'digital_library' ||
        baseRoute == 'enquiries' ||
        baseRoute == 'analytics' ||
        baseRoute == 'kpi' ||
        baseRoute == 'cost_roi' ||
        baseRoute == 'munira' ||
        baseRoute == 'knowledge_centre' ||
        baseRoute == 'configuration' ||
        baseRoute == 'applications_ready_pgc' ||
        baseRoute == 'session_scheduling' ||
        baseRoute == 'governance' ||
        baseRoute.startsWith('governance_') ||
        baseRoute == 'pgc' ||
        baseRoute == 'm03_handoff' ||
        baseRoute == 'mjpau_approved_queue' ||
        baseRoute == 'appointment_template_repository' ||
        baseRoute == 'governance_templates' ||
        baseRoute == 'schedule_deadlines' ||
        baseRoute.startsWith('schedule_deadlines_') ||
        baseRoute == 'upcoming_events' ||
        baseRoute == 'deadlines' ||
        baseRoute == 'presentation';
    if (isManagerRoute) {
      if (profile.id == 'budget_coordinator') {
        return baseRoute == 'home' || baseRoute.isEmpty || baseRoute == 'payments' || baseRoute == 'honorarium_payments' || baseRoute == 'documents' || baseRoute == 'configuration';
      }
      return profile.isManager || profile.isOfficer;
    }

    // Programme Director routes
    if (baseRoute == 'programme_director' || baseRoute == 'pd_action_centre') {
      return _isAuthorizedProgrammeDirector(profile);
    }

    // Supervisor routes
    if (baseRoute == 'supervision' || baseRoute == 'supervisor_workspace') {
      return profile.isAcademic ||
          profile.isSupervisor ||
          profile.isCoSupervisor ||
          profile.isAssessor ||
          profile.isExaminer ||
          profile.isProgrammeDirector ||
          profile.isChairperson ||
          profile.isManager ||
          profile.isOfficer;
    }

    // Assessor routes
    if (baseRoute == 'assessor_workspace' || baseRoute == 'assessor_examiner') {
      return profile.isAcademic ||
          profile.isAssessor ||
          profile.isSupervisor ||
          profile.isCoSupervisor ||
          profile.isExaminer ||
          profile.isProgrammeDirector ||
          profile.isChairperson ||
          profile.isManager ||
          profile.isOfficer;
    }

    // PGC Papers review route
    if (baseRoute == 'pgc_papers') {
      return profile.isPgcMember || profile.isManager || profile.isOfficer || profile.isProgrammeDirector || _isAuthorizedProgrammeDirector(profile);
    }

    // Examiner routes
    if (baseRoute == 'examiner_workspace') {
      return profile.isAcademic ||
          profile.isExaminer ||
          profile.isAssessor ||
          profile.isSupervisor ||
          profile.isCoSupervisor ||
          profile.isProgrammeDirector ||
          profile.isChairperson ||
          profile.isManager ||
          profile.isOfficer;
    }

    // Chairperson routes
    if (baseRoute == 'chairperson_workspace' || baseRoute == 'chairperson') {
      return profile.isChairperson || profile.isManager || profile.isOfficer;
    }

    // Academic Profile Verification
    if (baseRoute == 'academic_profile_verification') {
      return profile.canVerifyAcademicProfiles;
    }

    // Academic Home / Profile
    if (baseRoute == 'academic_home' || baseRoute == 'academic_profile') {
      return profile.isAcademic;
    }

    // General Academic Utility routes
    if (baseRoute == 'notifications' || baseRoute == 'help_account' || baseRoute == 'help') {
      return true;
    }

    // Honorarium Payments
    if (baseRoute == 'honorarium_payments' ||
        baseRoute == 'supervisor_honorarium' ||
        baseRoute == 'supervisor_workspace:honorarium') {
      if (profile.isManager || profile.isOfficer || profile.id == 'budget_coordinator') {
        return true;
      }
      final academicProfile = AcademicProfileRepository.getProfileByName(profile.displayName);
      return InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(academicProfile.academicCategory);
    }

    return false;
  }

  String _getPermittedRoute(String requestedRoute, OrbitUserProfile profile) {
    final baseRoute = requestedRoute.split('?').first;
    if (widget.doctoralWorkspace case final verified?) {
      return verified.permittedRoute(requestedRoute);
    }

    // Generic home must never render another persona's workspace; resolve immediately
    if (baseRoute == 'home' || baseRoute.isEmpty) {
      if (profile.isManager || profile.isOfficer) {
        return 'home';
      }
      return _getRouteForProfile(profile);
    }

    // PGC Stage & Route Guard: Block direct navigation or deep links
    // targeting PGC meeting or publication for cases that are not ready
    final uri = Uri.tryParse(requestedRoute);
    final explicitCaseId = uri?.queryParameters['case'] ??
        uri?.queryParameters['caseId'] ??
        uri?.queryParameters['app'] ??
        uri?.queryParameters['appId'] ??
        uri?.queryParameters['applicationId'] ??
        uri?.queryParameters['id'];

    final isPgcTarget = baseRoute == 'governance_pgc' ||
        baseRoute == 'pgc' ||
        (baseRoute == 'governance' &&
            (uri?.queryParameters['tab'] == 'pgc' || uri?.queryParameters['tab'] == '1')) ||
        (baseRoute == 'presentation' && uri?.queryParameters['type'] == 'paper');

    final subParam = uri?.queryParameters['sub'] ?? uri?.queryParameters['subTab'] ?? '';
    final isPublishedSubTab = subParam.toLowerCase().contains('publish') ||
        subParam.toLowerCase().contains('pgc member');

    if (explicitCaseId != null && (isPgcTarget || isPublishedSubTab)) {
      final appCase = _applicationsViewModel.applications
          .where((a) => a.id == explicitCaseId || a.candidateId == explicitCaseId)
          .firstOrNull;
      final govCase = _governanceViewModel.cases
          .where((c) => c.id == explicitCaseId || c.candidateId == explicitCaseId || c.orbitCaseRef == explicitCaseId)
          .firstOrNull;
      final isEligible = (govCase != null && (govCase.isOumgcVerified || govCase.isReadyForPgcStaging || govCase.stage == GovernanceStage.pgcScheduled || govCase.stage == GovernanceStage.pgcDecisionPending || govCase.stage == GovernanceStage.readyForMjpau || govCase.isGrandfatheredLegacyCase)) ||
          (appCase != null && (_applicationsViewModel.isApplicationEligibleForPgc(appCase) || appCase.stage == ApplicationStage.readyForPgc || appCase.isOumgcVerified == true));
      if (!isEligible) {
        void showBlockedFeedback() {
          final messenger = _scaffoldMessengerKey.currentState;
          if (messenger != null) {
            messenger.showSnackBar(
              const SnackBar(
                content: Text(
                  'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
                ),
                backgroundColor: OrbitColors.warning,
              ),
            );
          } else {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _scaffoldMessengerKey.currentState?.showSnackBar(
                const SnackBar(
                  content: Text(
                    'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
                  ),
                  backgroundColor: OrbitColors.warning,
                ),
              );
            });
          }
        }

        showBlockedFeedback();
        final targetId = appCase?.id ?? explicitCaseId;
        return 'applications?tab=verification&app=$targetId';
      }
    }

    if (!_isRoutePermitted(requestedRoute, profile)) {
      return _getRouteForProfile(profile);
    }

    return requestedRoute;
  }

  String _getRouteForProfile(OrbitUserProfile profile) {
    if (widget.doctoralWorkspace case final verified?) {
      return verified.routes.first;
    }
    if (profile.isCandidate && profile.candidateId != null) {
      return 'candidates';
    } else if (profile.id == 'supervisor_ahmad_zaidi' || (profile.isSupervisor && !profile.isProgrammeDirector)) {
      return 'supervision';
    } else if (profile.id == 'pd_nusrah') {
      return 'programme_director';
    } else if (profile.id == 'assessor_zabeda') {
      return 'assessor_workspace';
    } else if (profile.id == 'assessor_mutalib') {
      return 'assessor_workspace';
    } else if (profile.id == 'pd_mutalib' || profile.id == 'dr_abdul_mutalib') {
      return 'programme_director';
    } else if (_isAuthorizedProgrammeDirector(profile)) {
      return 'programme_director';
    } else if (profile.isSupervisor || profile.isCoSupervisor) {
      return 'supervision';
    } else if (profile.isAssessor) {
      return 'assessor_workspace';
    } else if (profile.isExaminer) {
      return 'examiner_workspace';
    } else if (profile.isAcademic) {
      return 'academic_home';
    } else if (profile.isManager || profile.isOfficer) {
      return 'home';
    }
    return 'home';
  }

  String _getWorkspaceType(String route, OrbitUserProfile profile) {
    final baseRoute = route.split('?').first;
    switch (baseRoute) {
      case 'applications':
      case 'applications_ready_pgc':
      case 'session_scheduling':
      case 'app_supervisor':
      case 'app_pd':
      case 'app_viva':
        return 'ApplicationsCentreView';
      case 'supervision_monitoring':
        return 'SupervisorMonitoringView';
      case 'assessor_monitoring':
        return 'AssessorMonitoringView';
      case 'examiner_monitoring':
        return 'ExaminerMonitoringView';
      case 'supervision':
      case 'supervisor_workspace':
        if (profile.isManager || profile.isOfficer) return 'SupervisorMonitoringView';
        return 'SupervisorWorkspaceView';
      case 'programme_director':
      case 'pd_action_centre':
        return 'ProgrammeDirectorActionView';
      case 'pgc_papers':
        return 'PgcMemberPaperReviewView';
      case 'assessor_workspace':
      case 'assessor_examiner':
        return 'AssessorWorkspaceView';
      case 'examiner_workspace':
        return 'ExaminerWorkspaceView';
      case 'candidates':
      case 'candidate_portal':
        if (profile.isManager || profile.isOfficer) return 'AdminCandidate360View';
        return 'CandidatePortalView';
      case 'candidate_profile':
        return 'CandidateProfileView';
      case 'candidate_supervision':
        return 'CandidateSupervisionView';
      case 'candidate_community':
        return 'CandidateCommunityView';
      case 'candidate_resources':
      case 'publications':
      case 'digital_library':
        return 'CandidateResourcesView';
      case 'proposal_defence':
      case 'viva_voce':
      case 'pd_viva':
        return 'PdVivaOperationsView';
      case 'chairperson_workspace':
        return 'ChairpersonWorkspaceView';
      case 'corrections':
        return 'CorrectionsMonitoringView';
      case 'documents':
        return 'AppointmentTemplateRepositoryView';
      case 'compliance':
        return 'GovernanceCentreView';
      case 'payments':
        return 'HonorariumPaymentsView';
      case 'enquiries':
        return 'AcademicHelpAccountView';
      case 'analytics':
      case 'kpi':
      case 'cost_roi':
      case 'munira':
        return 'DashboardView';
      case 'academic_home':
        return 'AcademicHomeView';
      case 'academic_profile':
        return 'AcademicProfileView';
      case 'academic_profile_verification':
        return 'AcademicProfileVerificationView';
      case 'honorarium_payments':
      case 'supervisor_honorarium':
      case 'supervisor_workspace:honorarium':
        return 'HonorariumPaymentsView';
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
        return 'GovernanceCentreView';
      case 'appointment_template_repository':
      case 'governance_templates':
      case 'templates':
        return 'AppointmentTemplateRepositoryView';
      case 'my_tasks':
        return 'MyTasksView';
      case 'team_workload':
        return 'WorkloadCentreView';
      case 'schedule_deadlines':
      case 'schedule_deadlines_calendar':
      case 'upcoming_events':
      case 'schedule_deadlines_upcoming':
      case 'deadlines':
      case 'schedule_deadlines_due_soon':
      case 'schedule_deadlines_overdue':
        return 'ScheduleDeadlinesView';
      case 'admin_candidate_360':
        return 'AdminCandidate360View';
      case 'notifications':
        return 'AcademicNotificationsView';
      case 'help_account':
      case 'help':
        return 'AcademicHelpAccountView';
      case 'presentation':
        return 'OrbitPresentationView';
      case 'home':
      default:
        if (profile.isManager || profile.isOfficer) return 'DashboardView';
        return _getWorkspaceType(_getRouteForProfile(profile), profile);
    }
  }

  Widget _getFallbackBodyForProfile(OrbitUserProfile profile) {
    if (profile.isCandidate && profile.candidateId != null) {
      final cId = profile.candidateId!;
      final isAisyah = cId == 'CGS-2024-9102';
      final isSiti = cId == 'CGS-2022-7712';
      final isSazrin = cId == 'CGS-2026-PROP';
      return CandidatePortalView(
        syntheticSupervision: _syntheticSupervision,
        key: ValueKey('candidate_portal_view_${profile.id}'),
        viewModel: _applicationsViewModel,
        candidateId: cId,
        candidateName: profile.displayName,
        candidateEmail: profile.email,
        programme: profile.programme ?? (isAisyah ? 'Doctor of Philosophy (Business Administration)' : (isSazrin ? 'Doctor of Business Administration (DBA)' : 'Doctor of Philosophy (Education)')),
        faculty: profile.faculty ?? (isAisyah ? 'Faculty of Business and Management' : (isSazrin ? 'Faculty of Business and Management' : 'Faculty of Education')),
        intake: isAisyah
            ? 'September 2024 (Semester 1)'
            : (isSiti
                ? 'September 2022 (Semester 8)'
                : (isSazrin ? 'January 2026 (Semester 2)' : 'May 2023 (Semester 3)')),
        onNavigateToRoute: _navigateToRoute,
      );
    } else if (_isAuthorizedProgrammeDirector(profile)) {
      final uri = Uri.tryParse(_currentRoute);
      final tabParam = uri?.queryParameters['tab'];
      final appParam = uri?.queryParameters['app'] ??
          uri?.queryParameters['appId'] ??
          uri?.queryParameters['applicationId'];
      return ProgrammeDirectorActionView(
        key: ValueKey('programme_director_action_view_${profile.id}_${tabParam ?? ""}_${appParam ?? ""}'),
        viewModel: _applicationsViewModel,
        programmeDirectorName: profile.displayName,
        programmeDirectorId: profile.id,
        initialTab: tabParam,
        initialApplicationId: appParam,
        onNavigateToRoute: _navigateToRoute,
      );
    } else if (profile.id == 'assessor_mutalib' || (profile.isAssessor && !profile.isSupervisor)) {
      final uri = Uri.tryParse(_currentRoute);
      final tabParam = uri?.queryParameters['tab'];
      final appParam = uri?.queryParameters['app'] ??
          uri?.queryParameters['appId'] ??
          uri?.queryParameters['applicationId'];
      return AssessorWorkspaceView(
        key: ValueKey('assessor_workspace_view_${profile.id}_${tabParam ?? ""}_${appParam ?? ""}'),
        viewModel: _applicationsViewModel,
        academicId: profile.id,
        assessorName: profile.displayName,
        initialTabName: tabParam,
        initialApplicationId: appParam,
        onNavigateToRoute: _navigateToRoute,
      );
    } else if (profile.isSupervisor || profile.isCoSupervisor) {
      return SupervisorWorkspaceView(
        syntheticSupervision: _syntheticSupervision,
        key: ValueKey('supervisor_workspace_view_${profile.id}'),
        viewModel: _applicationsViewModel,
        supervisorName: profile.displayName,
        supervisorId: profile.id,
        onNavigateToRoute: _navigateToRoute,
      );
    } else if (profile.isAcademic) {
      return AcademicHomeView(
        key: ValueKey('academic_home_view_${profile.id}'),
        viewModel: _applicationsViewModel,
        onNavigateToRoute: _navigateToRoute,
      );
    }
    return ApplicationsCentreView(
      key: ValueKey('applications_centre_${profile.id}_all'),
      viewModel: _applicationsViewModel,
      initialTab: 'all',
      onTabChanged: _syncTabToRoute,
      onNavigateBack: () => _navigateToRoute('home'),
      onNavigateToRoute: _navigateToRoute,
    );
  }

  void _onProfileChanged() {
    final newProfile = InstitutionConfig.activeProfile;
    if (_currentActiveProfile?.id == newProfile.id) {
      return;
    }
    _executeAuthoritativePersonaSwitch(newProfile);
  }

  OrbitUserProfile? _pendingPersonaSwitch;

  void _executeAuthoritativePersonaSwitch(OrbitUserProfile newProfile) {
    if (widget.authenticatedProfile != null) return;
    debugPrint('[OrbitPersonaSwitch:ENTRY] targetProfile=${newProfile.id}, isSwitching=$_isSwitchingPersona, currentActiveProfile=${_currentActiveProfile?.id}');
    if (_isSwitchingPersona) {
      debugPrint('[OrbitPersonaSwitch:REJECT] RejectionReason: BUSY_SWITCHING. Target ${newProfile.id} enqueued as pending switch.');
      _pendingPersonaSwitch = newProfile;
      return;
    }
    _isSwitchingPersona = true;
    _syntheticSupervision?.clear();
    final previousProfile = _currentActiveProfile ?? InstitutionConfig.activeProfile;
    final previousRoute = _currentRoute;
    final currentTx = ++OrbitDebugTracker.switchTransactionId;
    try {
      // Boundary 1: ENTRY
      OrbitDebugTracker.recordBoundary('B1_ENTRY', txId: currentTx);
      OrbitDebugTracker.lastSwitchException = null;
      OrbitDebugTracker.failedTransactionId = null;
      OrbitDebugTracker.switchHandlerCount++;
      OrbitDebugTracker.selectedProfileId = newProfile.id;
      debugPrint('[OrbitPersonaSwitch Boundary 1: ENTRY] targetProfile=${newProfile.id}, isSwitching=$_isSwitchingPersona, mounted=$mounted (TX #$currentTx)');

      final previousAppId = _applicationsViewModel.selectedCase?.id;
      final previousVmIdentity = identityHashCode(_applicationsViewModel);
      final oldWorkspaceType = _getWorkspaceType(previousRoute, previousProfile);

      // Boundary 2: POPUP/MODAL DISMISSAL
      OrbitDebugTracker.recordBoundary('B2_DISMISSAL', txId: currentTx);
      debugPrint('[OrbitPersonaSwitch Boundary 2: DISMISSAL] Scheduling safe modal/popup dismissal');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = _navigatorKey.currentState;
        if (nav != null && nav.canPop()) {
          try {
            nav.popUntil((route) => route.isFirst);
            debugPrint('[OrbitPersonaSwitch Boundary 2: DISMISSAL] Navigator popUntil completed');
          } catch (e, st) {
            OrbitDebugTracker.lastSwitchException = 'B2_NAV: $e';
            debugPrint('[OrbitPersonaSwitch Boundary 2: DISMISSAL EXCEPTION] $e\n$st');
          }
        }
      });

      // Boundary 3: STATE PREPARATION
      OrbitDebugTracker.recordBoundary('B3_STATE_PREP', txId: currentTx);
      debugPrint('[OrbitPersonaSwitch Boundary 3: STATE_PREP] Resetting transient state for persona switch');
      if (OrbitDebugTracker.testSwitchFailureInjector != null) {
        OrbitDebugTracker.testSwitchFailureInjector!(newProfile.id, 'B3_STATE_PREP');
      }
      _applicationsViewModel.clearStateForPersonaSwitch();

      // Boundary 4: PROFILE COMMIT
      OrbitDebugTracker.recordBoundary('B4_PROFILE_COMMIT', txId: currentTx);
      debugPrint('[OrbitPersonaSwitch Boundary 4: PROFILE_COMMIT] Committing profile ${newProfile.id}');
      _currentActiveProfile = newProfile;
      InstitutionConfig.commitActiveProfile(newProfile);
      OrbitDebugTracker.committedProfileId = newProfile.id;
      debugPrint('[OrbitPersonaSwitch Boundary 4: PROFILE_COMMIT] Committed. Current activeProfile: ${InstitutionConfig.activeProfile.id}');

      // Boundary 5: ROUTE ASSIGNMENT
      OrbitDebugTracker.recordBoundary('B5_ROUTE_ASSIGN', txId: currentTx);
      final safeRoute = _getRouteForProfile(newProfile);
      debugPrint('[OrbitPersonaSwitch Boundary 5: ROUTE_ASSIGN] Resolved canonical safeRoute=$safeRoute');
      OrbitHistoryService.instance.replace(
        route: safeRoute,
        profileId: newProfile.id,
      );

      // Boundary 6: SETSTATE SCHEDULING
      OrbitDebugTracker.recordBoundary('B6_SETSTATE', txId: currentTx);
      debugPrint('[OrbitPersonaSwitch Boundary 6: SETSTATE] Calling setState with route=$safeRoute, mounted=$mounted');
      if (mounted) {
        setState(() {
          _currentRoute = safeRoute;
        });
        debugPrint('[OrbitPersonaSwitch Boundary 6: SETSTATE] setState completed successfully');
      } else {
        _currentRoute = safeRoute;
        debugPrint('[OrbitPersonaSwitch Boundary 6: SETSTATE] Not mounted, set _currentRoute directly');
      }

      // Runtime diagnostic log
      final newVmIdentity = identityHashCode(_applicationsViewModel);
      final newWorkspaceType = _getWorkspaceType(safeRoute, newProfile);
      final selectedAppAfter = _applicationsViewModel.selectedCase?.id;

      debugPrint('''[OrbitPersonaSwitch] Transaction COMPLETE:
  previousProfileId: ${previousProfile.id}
  newProfileId: ${newProfile.id}
  routeBefore: $previousRoute
  routeAfter: $safeRoute
  workspaceBefore: $oldWorkspaceType
  workspaceAfter: $newWorkspaceType
  profileRenderedByPageBody: ${newProfile.id} (${newProfile.displayName})
  viewModelIdentityBefore: $previousVmIdentity
  viewModelIdentityAfter: $newVmIdentity
  selectedCaseBefore: $previousAppId
  selectedCaseAfter: $selectedAppAfter''');

      debugPrint('''[PersonaSwitchAfterSelector]
previousProfileId=${previousProfile.id}
newProfileId=${newProfile.id}
route=$safeRoute
workspaceType=$newWorkspaceType
pageBodyProfileId=${newProfile.id}
sidebarProfileId=${InstitutionConfig.activeProfile.id}
headerProfileId=${InstitutionConfig.activeProfile.id}
viewModelId=$newVmIdentity''');
    } catch (e, st) {
      _isSwitchingPersona = false;
      _pendingPersonaSwitch = null;
      OrbitDebugTracker.recordFailure(
        txId: currentTx,
        boundary: '${OrbitDebugTracker.lastBoundaryReached}_FAILED',
        exception: '$e',
      );
      _currentActiveProfile = previousProfile;
      InstitutionConfig.commitActiveProfile(previousProfile);
      OrbitDebugTracker.committedProfileId = previousProfile.id;
      _currentRoute = previousRoute;
      debugPrint('[OrbitPersonaSwitch EXCEPTION at ${OrbitDebugTracker.lastBoundaryReached}] $e\n$st');
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (_isSwitchingPersona) {
        _isSwitchingPersona = false;
      }
      if (_pendingPersonaSwitch != null) {
        final nextProfile = _pendingPersonaSwitch!;
        _pendingPersonaSwitch = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _executeAuthoritativePersonaSwitch(nextProfile);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    if (identical(InstitutionConfig.authenticatedProfile, widget.authenticatedProfile)) {
      InstitutionConfig.authenticatedProfile = null;
    }
    InstitutionConfig.onPersonaSwitchRequested = null;
    if (_activeState == this) _activeState = null;
    WidgetsBinding.instance.removeObserver(this);
    OrbitHistoryService.instance.dispose();
    InstitutionConfig.activeProfileNotifier.removeListener(_onProfileChanged);
    _dashboardViewModel.dispose();
    _workloadViewModel.dispose();
    _applicationsViewModel.dispose();
    _governanceViewModel.dispose();
    _syntheticSupervision?.dispose();
    _supervisionClient?.close();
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
    _navigateToRoute(newRoute);
  }

  String _getInitialTabForRoute(String route) {
    final base = route.split('?').first;
    switch (base) {
      case 'applications_ready_pgc':
        return 'ready_pgc';
      case 'app_supervisor':
        return 'pgr01_pgr02';
      case 'app_pd':
      case 'proposal_defence':
        return 'pgr12_1';
      case 'app_viva':
      case 'viva_voce':
        return 'pgr12_2';
      case 'corrections':
        return 'returned';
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
      final faculty = uri.queryParameters['faculty'];
      final adminParam = uri.queryParameters['admin'];
      final isAdmin = adminParam != null ? (adminParam.toLowerCase() == 'true' || adminParam == '1') : null;

      return MaterialApp(
        title: '${config.institutionShortName} | Presentation Mode',
        debugShowCheckedModeBanner: false,
        theme: OrbitTheme.lightTheme,
        builder: OrbitTheme.textScaleBuilder,
        home: SelectionArea(
          child: OrbitPresentationView(
            key: ValueKey('orbit_presentation_${docType}_${docId ?? ""}_${faculty ?? ""}'),
            viewModel: _governanceViewModel,
            documentType: docType,
            documentId: docId,
            version: version,
            cycleCode: cycleCode,
            faculty: faculty,
            isAdmin: isAdmin,
            onClose: () => setState(() => _currentRoute = 'governance'),
          ),
        ),
      );
    }

    // Handle Standalone Login / Sign-In Portal Route (with Forgot Password link)
    final baseCurrentRoute = _currentRoute.split('?').first;
    if (baseCurrentRoute == 'login' || baseCurrentRoute == 'signin') {
      return MaterialApp(
        navigatorKey: _navigatorKey,
        scaffoldMessengerKey: _scaffoldMessengerKey,
        title: '${config.institutionShortName} | ${config.platformName} Login',
        debugShowCheckedModeBanner: false,
        theme: OrbitTheme.lightTheme,
        builder: OrbitTheme.textScaleBuilder,
        home: SelectionArea(
          child: OrbitLoginView(
            key: const ValueKey('orbit_login_view'),
            onSignedIn: (profile) {
              if (profile.id != InstitutionConfig.activeProfile.id) {
                _executeAuthoritativePersonaSwitch(profile);
              } else {
                final targetRoute = _getRouteForProfile(profile);
                _navigateToRoute(targetRoute);
              }
            },
            onReturnToWorkspace: () {
              final targetRoute = _getRouteForProfile(InstitutionConfig.activeProfile);
              _navigateToRoute(targetRoute);
            },
          ),
        ),
      );
    }

    // Handle Standalone Pop-Out Video Call Window (for Multi-Screen / Dual Monitor usage)
    if (baseCurrentRoute == 'video_call') {
      final uri = Uri.tryParse(_currentRoute);
      final title = uri?.queryParameters['title'] ?? 'ORBIT Online Supervision Video Meeting';
      final subtitle = uri?.queryParameters['subtitle'] ?? 'Standalone Multi-Screen Video Meeting • AI Notetaker Active';
      final code = uri?.queryParameters['code'] ?? 'meet.google.com/orb-sup-live';
      final isGroup = uri?.queryParameters['group'] == '1';
      final activeUser = uri?.queryParameters['user'] ?? InstitutionConfig.activeProfile.displayName;
      final activeRole = uri?.queryParameters['role'] ?? InstitutionConfig.activeProfile.roleTitle;
      final rawParticipants = uri?.queryParameters['participants'] ?? '';
      final parsedParticipants = <SupervisionCallParticipant>[];
      if (rawParticipants.isNotEmpty) {
        final items = rawParticipants.split(';');
        for (int i = 0; i < items.length; i++) {
          final fields = items[i].split('|');
          if (fields.length >= 2) {
            final pName = Uri.decodeComponent(fields[0]);
            final pRole = Uri.decodeComponent(fields[1]);
            final isSelf = fields.length >= 3 && fields[2] == '1';
            final roleLower = pRole.toLowerCase();
            final roleColor = roleLower.contains('co-supervisor')
                ? const Color(0xFF7C3AED)
                : (roleLower.contains('supervisor')
                    ? const Color(0xFF2563EB)
                    : const Color(0xFF059669));
            parsedParticipants.add(
              SupervisionCallParticipant(
                name: pName,
                roleBadge: pRole,
                roleColor: roleColor,
                isSelf: isSelf,
                isSpeaking: i == 0,
              ),
            );
          }
        }
      }
      if (parsedParticipants.isEmpty) {
        parsedParticipants.addAll([
          SupervisionCallParticipant(
            name: activeUser,
            roleBadge: activeRole,
            roleColor: const Color(0xFF2563EB),
            isSelf: true,
            isSpeaking: true,
          ),
        ]);
      }

      return MaterialApp(
        title: '${config.institutionShortName} | $title',
        debugShowCheckedModeBanner: false,
        theme: OrbitTheme.lightTheme,
        builder: OrbitTheme.textScaleBuilder,
        home: SelectionArea(
          child: SupervisionVideoCallModal(
            key: ValueKey('standalone_video_call_$code'),
            roomTitle: title,
            roomSubtitle: subtitle,
            meetingCode: code,
            isGroupCall: isGroup,
            activeUserName: activeUser,
            activeUserRole: activeRole,
            participants: parsedParticipants,
            isStandaloneWindow: true,
            onCloseStandalone: () {
              final targetRoute = _getRouteForProfile(InstitutionConfig.activeProfile);
              _navigateToRoute(targetRoute);
            },
          ),
        ),
      );
    }

    // Strictly enforce permitted route against active profile at the root of build
    final activeProfile = InstitutionConfig.activeProfile;
    final effectiveRoute = _getPermittedRoute(_currentRoute, activeProfile);

    OrbitDebugTracker.orbitAppRebuildCount++;
    OrbitDebugTracker.rawRoute = _currentRoute;
    OrbitDebugTracker.resolvedRoute = effectiveRoute;
    OrbitDebugTracker.bodyFactoryCount++;
    if (_isSwitchingPersona && OrbitDebugTracker.lastSwitchException == null) {
      OrbitDebugTracker.recordBoundary('B7_APP_BUILD', txId: OrbitDebugTracker.switchTransactionId);
    }
    if (widget.doctoralWorkspace == null) {
      debugPrint('[OrbitPersonaSwitch Boundary 7: APP_BUILD] rebuildCount=${OrbitDebugTracker.orbitAppRebuildCount}, rawRoute=$_currentRoute, effectiveRoute=$effectiveRoute, activeProfile=${activeProfile.id}');
    }

    if (effectiveRoute != _currentRoute) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _currentRoute != effectiveRoute) {
          setState(() => _currentRoute = effectiveRoute);
          OrbitHistoryService.instance.replace(
            route: effectiveRoute,
            profileId: activeProfile.id,
          );
        }
      });
    }

    if (_isSwitchingPersona && OrbitDebugTracker.lastSwitchException == null) {
      OrbitDebugTracker.recordBoundary('B8_WORKSPACE_FACTORY', txId: OrbitDebugTracker.switchTransactionId);
    }
    if (widget.doctoralWorkspace == null) {
      debugPrint('[OrbitPersonaSwitch Boundary 8: WORKSPACE_FACTORY] Resolving body for effectiveRoute=$effectiveRoute, activeProfile=${activeProfile.id}');
    }
    Widget body;
    switch (effectiveRoute.split('?').first) {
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
          key: ValueKey('governance_centre_${activeProfile.id}_${_getInitialGovernanceTabForRoute(_currentRoute)}'),
          viewModel: _governanceViewModel,
          initialTab: _getInitialGovernanceTabForRoute(_currentRoute),
          onNavigateToDashboard: () => setState(() => _currentRoute = 'home'),
          onNavigateToApplications: () => setState(() => _currentRoute = 'applications'),
        );
        break;
      case 'pgc_papers':
        body = PgcMemberPaperReviewView(
          key: ValueKey('pgc_member_paper_review_${activeProfile.id}'),
          viewModel: _governanceViewModel,
          onNavigateBack: () => setState(() => _currentRoute = 'home'),
        );
        break;
      case 'appointment_template_repository':
      case 'governance_templates':
      case 'templates':
        final activeProf = InstitutionConfig.activeProfile;
        if (!activeProf.isManager && !activeProf.isOfficer) {
          body = _getFallbackBodyForProfile(activeProf);
        } else {
          body = AppointmentTemplateRepositoryView(
            key: const ValueKey('appointment_template_repository_view'),
            onNavigateBack: () => setState(() => _currentRoute = 'governance'),
          );
        }
        break;
      case 'applications':
      case 'applications_ready_pgc':
      case 'session_scheduling':
      case 'app_supervisor':
      case 'app_pd':
      case 'app_viva':
        final appUri = Uri.tryParse(effectiveRoute);
        final tabParam = appUri?.queryParameters['tab'];
        final appParam = appUri?.queryParameters['app'] ??
            appUri?.queryParameters['appId'] ??
            appUri?.queryParameters['applicationId'];
        if (appParam != null && appParam.isNotEmpty) {
          _applicationsViewModel.selectCase(appParam);
        }
        if (tabParam != null && tabParam.isNotEmpty) {
          _applicationsViewModel.setActiveCaseTab(tabParam);
        }
        body = ApplicationsCentreView(
          key: ValueKey('applications_centre_${activeProfile.id}_${_getInitialTabForRoute(_currentRoute)}_${appParam ?? ""}_${tabParam ?? ""}'),
          viewModel: _applicationsViewModel,
          initialTab: _getInitialTabForRoute(_currentRoute),
          onTabChanged: _syncTabToRoute,
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'candidates':
      case 'candidate_portal':
        final activeProf = InstitutionConfig.activeProfile;
        if (activeProf.isManager || activeProf.isOfficer) {
          body = AdminCandidate360View(
            key: const ValueKey('admin_candidate_360_view'),
            viewModel: _applicationsViewModel,
            onNavigateToRoute: _navigateToRoute,
          );
        } else if (!activeProf.isCandidate || activeProf.candidateId == null) {
          body = _getFallbackBodyForProfile(activeProf);
        } else {
          final cId = activeProf.candidateId!;
          final isAisyah = cId == 'CGS-2024-9102';
          final isSiti = cId == 'CGS-2022-7712';
          final isSazrin = cId == 'CGS-2026-PROP';
          body = CandidatePortalView(
            syntheticSupervision: _syntheticSupervision,
            key: ValueKey('candidate_portal_view_${activeProf.id}'),
            viewModel: _applicationsViewModel,
            candidateId: cId,
            candidateName: activeProf.displayName,
            candidateEmail: activeProf.email,
            programme: activeProf.programme ?? (isAisyah ? 'Doctor of Philosophy (Business Administration)' : (isSazrin ? 'Doctor of Business Administration (DBA)' : 'Doctor of Philosophy (Education)')),
            faculty: activeProf.faculty ?? (isAisyah ? 'Faculty of Business and Management' : (isSazrin ? 'Faculty of Business and Management' : 'Faculty of Education')),
            intake: isAisyah
                ? 'September 2024 (Semester 1)'
                : (isSiti
                    ? 'September 2022 (Semester 8)'
                    : (isSazrin ? 'January 2026 (Semester 2)' : 'May 2023 (Semester 3)')),
            onNavigateToRoute: _navigateToRoute,
          );
        }
        break;
      case 'admin_candidate_360':
        final activeProf = InstitutionConfig.activeProfile;
        if (!activeProf.isManager && !activeProf.isOfficer) {
          body = _getFallbackBodyForProfile(activeProf);
        } else {
          body = AdminCandidate360View(
            key: const ValueKey('admin_candidate_360_view'),
            viewModel: _applicationsViewModel,
            onNavigateToRoute: _navigateToRoute,
          );
        }
        break;
      case 'candidate_profile':
        final profCandidate = InstitutionConfig.activeProfile;
        if (!profCandidate.isCandidate || profCandidate.candidateId == null) {
          body = _getFallbackBodyForProfile(profCandidate);
          break;
        }
        final candidateProf = CandidateContactProfile.profileForUser(profCandidate);
        body = CandidateProfileView(
          key: ValueKey('candidate_profile_view_${profCandidate.id}'),
          initialProfile: candidateProf,
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'candidate_supervision':
        final supCandidate = InstitutionConfig.activeProfile;
        if (!supCandidate.isCandidate || supCandidate.candidateId == null) {
          body = _getFallbackBodyForProfile(supCandidate);
          break;
        }
        final cId = supCandidate.candidateId!;
        final isPreResearchSup = cId == 'CGS-2024-9102';
        final isSiti = cId == 'CGS-2022-7712';
        final isSazrin = cId == 'CGS-2026-PROP';
        final supContext = CandidateSupervisionContext.contextForCandidate(candidateId: cId);
        body = CandidateSupervisionView(
          syntheticSupervision: _syntheticSupervision,
          key: ValueKey('candidate_supervision_view_${supCandidate.id}'),
          viewModel: _applicationsViewModel,
          candidateId: cId,
          candidateName: supCandidate.displayName,
          candidateStage: isPreResearchSup
              ? 'Supervisor Nomination / Pre-Research Stage'
              : (isSiti
                  ? 'Thesis Examination & Viva Voce (Pre-Viva)'
                  : (isSazrin ? 'Proposal Development Stage' : 'Proposal Development Stage')),
          hasSupervisoryCommittee: !isPreResearchSup,
          mainSupervisor: supContext.mainSupervisor,
          coSupervisor: supContext.coSupervisor,
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'candidate_community':
        final comCandidate = InstitutionConfig.activeProfile;
        if (!comCandidate.isCandidate || comCandidate.candidateId == null) {
          body = _getFallbackBodyForProfile(comCandidate);
          break;
        }
        final cId = comCandidate.candidateId!;
        final isPreResearchCom = cId == 'CGS-2024-9102';
        body = CandidateCommunityView(
          key: ValueKey('candidate_community_view_${comCandidate.id}'),
          candidateName: comCandidate.displayName,
          candidateProgramme: comCandidate.programme ?? (isPreResearchCom ? 'Doctor of Philosophy (Business Administration)' : 'Doctor of Philosophy (Education)'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'candidate_resources':
        final resCandidate = InstitutionConfig.activeProfile;
        if (!resCandidate.isCandidate || resCandidate.candidateId == null) {
          body = _getFallbackBodyForProfile(resCandidate);
          break;
        }
        body = CandidateResourcesView(
          key: ValueKey('candidate_resources_view_${resCandidate.id}'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'academic_home':
        body = AcademicHomeView(
          key: ValueKey('academic_home_view_${InstitutionConfig.activeProfile.id}'),
          viewModel: _applicationsViewModel,
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'academic_profile':
        body = AcademicProfileView(
          key: ValueKey('academic_profile_view_${InstitutionConfig.activeProfile.id}'),
          viewModel: _applicationsViewModel,
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'academic_profile_verification':
        final activeProf = InstitutionConfig.activeProfile;
        if (!activeProf.canVerifyAcademicProfiles) {
          body = _getFallbackBodyForProfile(activeProf);
        } else {
          body = AcademicProfileVerificationView(
            key: ValueKey('academic_profile_verification_view_${activeProf.id}'),
            viewModel: _applicationsViewModel,
            onNavigateToRoute: _navigateToRoute,
          );
        }
        break;
      case 'supervision_monitoring':
        body = SupervisorMonitoringView(
          syntheticSupervision: _syntheticSupervision,
          key: const ValueKey('supervisor_monitoring_view'),
          viewModel: _applicationsViewModel,
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'assessor_monitoring':
        body = AssessorMonitoringView(
          key: const ValueKey('assessor_monitoring_view'),
          viewModel: _applicationsViewModel,
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'examiner_monitoring':
        body = ExaminerMonitoringView(
          key: const ValueKey('examiner_monitoring_view'),
          viewModel: _applicationsViewModel,
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'supervision':
      case 'supervisor_workspace':
        final activeProf = InstitutionConfig.activeProfile;
        if (activeProf.isManager || activeProf.isOfficer) {
          body = SupervisorMonitoringView(
            syntheticSupervision: _syntheticSupervision,
            key: const ValueKey('supervisor_monitoring_view_mgr'),
            viewModel: _applicationsViewModel,
            onNavigateBack: () => _navigateToRoute('home'),
            onNavigateToRoute: _navigateToRoute,
          );
        } else {
          final uri = Uri.tryParse(effectiveRoute);
          final tabParam = uri?.queryParameters['tab'];
          final candidateParam = uri?.queryParameters['candidate'] ??
              uri?.queryParameters['candidateId'] ??
              uri?.queryParameters['appId'];
          final initialTab = supervisorSlugToTab(tabParam);
          body = SupervisorWorkspaceView(
            syntheticSupervision: _syntheticSupervision,
            key: ValueKey('supervisor_workspace_view_${activeProf.id}_${tabParam ?? ""}_${candidateParam ?? ""}'),
            viewModel: _applicationsViewModel,
            supervisorName: activeProf.displayName,
            supervisorId: activeProf.id,
            initialTab: initialTab,
            targetCandidateId: candidateParam,
            onNavigateToRoute: _navigateToRoute,
          );
        }
        if (!_useSyntheticSupervision &&
            kIsWeb && const bool.fromEnvironment('ORBIT_LOCAL_ROSTER_PILOT')) {
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton(
                onPressed: () => launchExternalUrl('http://127.0.0.1:8081'),
                child: const Text('Open PostgreSQL roster pilot'),
              ),
              Expanded(child: body),
            ],
          );
        }
        break;
      case 'payments':
        final activeProf = InstitutionConfig.activeProfile;
        if (activeProf.isManager || activeProf.isOfficer || activeProf.id == 'budget_coordinator') {
          body = PaymentOperationsView(
            key: const ValueKey('payment_operations_view'),
            viewModel: _applicationsViewModel,
            onNavigateBack: () => _navigateToRoute('home'),
            onNavigateToRoute: _navigateToRoute,
          );
        } else {
          body = HonorariumPaymentsView(
            key: ValueKey('honorarium_payments_view_${activeProf.id}'),
            viewModel: _applicationsViewModel,
            onNavigateToRoute: _navigateToRoute,
          );
        }
        break;
      case 'honorarium_payments':
      case 'supervisor_workspace:honorarium':
      case 'supervisor_honorarium':
        final activeProf = InstitutionConfig.activeProfile;
        if (activeProf.isManager || activeProf.isOfficer) {
          body = HonorariumPaymentsView(
            key: ValueKey('honorarium_payments_view_${activeProf.id}'),
            viewModel: _applicationsViewModel,
            onNavigateToRoute: _navigateToRoute,
          );
        } else {
          final academicProfile = AcademicProfileRepository.getProfileByName(activeProf.displayName);
          if (!InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(academicProfile.academicCategory)) {
            body = _getFallbackBodyForProfile(activeProf);
          } else {
            body = HonorariumPaymentsView(
              key: ValueKey('honorarium_payments_view_${activeProf.id}'),
              viewModel: _applicationsViewModel,
              onNavigateToRoute: _navigateToRoute,
            );
          }
        }
        break;
      case 'assessor_workspace':
      case 'assessor_examiner':
        final uri = Uri.tryParse(effectiveRoute);
        final tabParam = uri?.queryParameters['tab'];
        final appParam = uri?.queryParameters['app'] ??
            uri?.queryParameters['appId'] ??
            uri?.queryParameters['applicationId'];
        final activeProf = InstitutionConfig.activeProfile;
        final asrName = (activeProf.isManager || activeProf.isOfficer)
            ? 'Assoc. Prof. Dr. Zabeda Abdul Hamid'
            : activeProf.displayName;
        final asrId = (activeProf.isManager || activeProf.isOfficer)
            ? 'ACAD-EXT-ZABEDA'
            : (activeProf.academicId ?? activeProf.id);
        body = AssessorWorkspaceView(
          key: ValueKey('assessor_workspace_view_${activeProf.id}_${tabParam ?? ""}_${appParam ?? ""}'),
          viewModel: _applicationsViewModel,
          academicId: asrId,
          assessorName: asrName,
          initialTabName: tabParam,
          initialApplicationId: appParam,
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'examiner_workspace':
        final activeProf = InstitutionConfig.activeProfile;
        final exName = (activeProf.isManager || activeProf.isOfficer)
            ? 'Prof. Dr. Hamzah Ibrahim'
            : activeProf.displayName;
        final exId = (activeProf.isManager || activeProf.isOfficer)
            ? 'prof_hamzah'
            : activeProf.id;
        body = ExaminerWorkspaceView(
          key: ValueKey('examiner_workspace_view_${activeProf.id}'),
          viewModel: _applicationsViewModel,
          examinerName: exName,
          examinerId: exId,
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'proposal_defence':
        if (activeProfile.isManager || activeProfile.isOfficer) {
          body = PdVivaOperationsView(
            key: const ValueKey('pd_viva_operations_view_pd'),
            viewModel: _applicationsViewModel,
            initialSessionType: 'Proposal Defence',
            onNavigateBack: () => _navigateToRoute('home'),
            onNavigateToRoute: _navigateToRoute,
          );
        } else {
          body = ApplicationsCentreView(
            key: ValueKey('applications_centre_${activeProfile.id}_pd'),
            viewModel: _applicationsViewModel,
            initialTab: 'pd',
            onTabChanged: _syncTabToRoute,
            onNavigateToRoute: _navigateToRoute,
          );
        }
        break;
      case 'viva_voce':
        if (activeProfile.isManager || activeProfile.isOfficer) {
          body = PdVivaOperationsView(
            key: const ValueKey('pd_viva_operations_view_viva'),
            viewModel: _applicationsViewModel,
            initialSessionType: 'Viva Voce',
            onNavigateBack: () => _navigateToRoute('home'),
            onNavigateToRoute: _navigateToRoute,
          );
        } else {
          body = ApplicationsCentreView(
            key: ValueKey('applications_centre_${activeProfile.id}_viva'),
            viewModel: _applicationsViewModel,
            initialTab: 'viva',
            onTabChanged: _syncTabToRoute,
            onNavigateToRoute: _navigateToRoute,
          );
        }
        break;
      case 'pd_viva':
      case 'pd_viva_operations':
        body = PdVivaOperationsView(
          key: const ValueKey('pd_viva_operations_view'),
          viewModel: _applicationsViewModel,
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'chairperson_workspace':
        final activeProf = InstitutionConfig.activeProfile;
        body = ChairpersonWorkspaceView(
          key: ValueKey('chairperson_workspace_view_${activeProf.id}'),
          viewModel: _applicationsViewModel,
          chairpersonName: activeProf.displayName,
          chairpersonId: activeProf.id,
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'corrections':
        body = CorrectionsMonitoringView(
          key: const ValueKey('corrections_monitoring_view'),
          viewModel: _applicationsViewModel,
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'publications':
        body = PublicationGovernanceView(
          key: const ValueKey('publication_governance_view'),
          viewModel: _applicationsViewModel,
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'documents':
        body = InstitutionalDocumentRepositoryView(
          key: const ValueKey('institutional_document_repository_view'),
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'compliance':
        body = GovernanceCentreView(
          key: ValueKey('governance_centre_compliance_${activeProfile.id}'),
          viewModel: _governanceViewModel,
          initialTab: 4,
          onNavigateToDashboard: () => setState(() => _currentRoute = 'home'),
          onNavigateToApplications: () => setState(() => _currentRoute = 'applications'),
        );
        break;
      case 'digital_library':
        body = SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => _navigateToRoute('home'),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Tan Sri Dr. Abdullah Sanusi Digital Library',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: OrbitColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.local_library_outlined, color: OrbitColors.primary, size: 36),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Connecting to OUM Institutional Digital Library Gateway',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Access over 190,000 e-books, 50+ subscribed scholarly research databases, Scopus, ScienceDirect, and the OUM Institutional Digital Repository.',
                                  style: TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: OrbitColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            ),
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('Open OUM Digital Library (digitallibrary.oum.edu.my)'),
                            onPressed: () {
                              launchExternalUrl('https://digitallibrary.oum.edu.my/');
                            },
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            ),
                            icon: const Icon(Icons.school_outlined),
                            label: const Text('Go to Knowledge Centre'),
                            onPressed: () => _navigateToRoute('knowledge_centre'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
        break;
      case 'knowledge_centre':
        body = KnowledgeCentreView(
          key: const ValueKey('knowledge_centre_view'),
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'enquiries':
        if (activeProfile.isManager || activeProfile.isOfficer) {
          body = EnquiriesManagementView(
            key: const ValueKey('enquiries_management_view'),
            onNavigateBack: () => _navigateToRoute('home'),
            onNavigateToRoute: _navigateToRoute,
          );
        } else {
          body = AcademicHelpAccountView(
            key: ValueKey('academic_help_account_view_${activeProfile.id}'),
            profile: activeProfile,
            onNavigateBack: () => setState(() => _currentRoute = 'home'),
            onNavigateToRoute: _navigateToRoute,
          );
        }
        break;
      case 'analytics':
        body = AnalyticsStrategicView(
          key: const ValueKey('analytics_strategic_view'),
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'kpi':
        body = OumgcKpiView(
          key: const ValueKey('oumgc_kpi_view'),
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'cost_roi':
        body = CostRoiView(
          key: const ValueKey('cost_roi_view'),
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'munira':
        body = MuniraAiManagementView(
          key: const ValueKey('munira_ai_management_view'),
          onNavigateBack: () => _navigateToRoute('home'),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'notifications':
        body = AcademicNotificationsView(
          key: ValueKey('academic_notifications_view_${InstitutionConfig.activeProfile.id}'),
          onNavigateBack: () => setState(() => _currentRoute = _getRouteForProfile(InstitutionConfig.activeProfile)),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'help_account':
      case 'help':
        body = AcademicHelpAccountView(
          key: ValueKey('academic_help_account_view_${InstitutionConfig.activeProfile.id}'),
          profile: InstitutionConfig.activeProfile,
          onNavigateBack: () => setState(() => _currentRoute = _getRouteForProfile(InstitutionConfig.activeProfile)),
          onNavigateToRoute: _navigateToRoute,
        );
        break;
      case 'programme_director':
      case 'pd_action_centre':
        if (!_isAuthorizedProgrammeDirector(InstitutionConfig.activeProfile)) {
          body = AcademicHomeView(
            key: ValueKey('academic_home_view_${InstitutionConfig.activeProfile.id}'),
            viewModel: _applicationsViewModel,
            onNavigateToRoute: _navigateToRoute,
          );
        } else {
          final uri = Uri.tryParse(effectiveRoute);
          final tabParam = uri?.queryParameters['tab'];
          final appParam = uri?.queryParameters['app'] ??
              uri?.queryParameters['appId'] ??
              uri?.queryParameters['applicationId'];
          body = ProgrammeDirectorActionView(
            key: ValueKey('programme_director_action_view_${InstitutionConfig.activeProfile.id}_${tabParam ?? ""}_${appParam ?? ""}'),
            viewModel: _applicationsViewModel,
            programmeDirectorId: InstitutionConfig.activeProfile.id,
            programmeDirectorName: InstitutionConfig.activeProfile.displayName,
            initialTab: tabParam,
            initialApplicationId: appParam,
            onNavigateToRoute: _navigateToRoute,
          );
        }
        break;
      case 'home':
      default:
        final activeProf = InstitutionConfig.activeProfile;
        if (!activeProf.isManager && !activeProf.isOfficer) {
          body = _getFallbackBodyForProfile(activeProf);
        } else {
          body = DashboardView(
            key: const ValueKey('dashboard_view'),
            viewModel: _dashboardViewModel,
            workloadViewModel: _workloadViewModel,
            onNavigateToWorkload: () => _navigateToRoute('team_workload'),
            onNavigateToApplications: () => _navigateToRoute('applications'),
            onNavigateToRoute: _navigateToRoute,
          );
        }
        break;
    }

    OrbitDebugTracker.mountedWorkspaceClass = body.runtimeType.toString();
    final workspaceIdentity = widget.doctoralWorkspace == null
        ? OrbitDebugTracker.extractWorkspaceIdentity(body) : 'verified';
    OrbitDebugTracker.profileCapturedByWorkspace = workspaceIdentity;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.doctoralWorkspace == null &&
          OrbitDebugTracker.lastSwitchException == null &&
          OrbitDebugTracker.committedProfileId == activeProfile.id &&
          OrbitDebugTracker.isDestinationMatched(activeProfile, body)) {
        OrbitDebugTracker.recordBoundary('B9_DESTINATION_FRAME', txId: OrbitDebugTracker.switchTransactionId);
        debugPrint('[OrbitPersonaSwitch Boundary 9: DESTINATION_FRAME] Frame mounted and painted successfully on display. mountedClass=${OrbitDebugTracker.mountedWorkspaceClass}, workspaceIdentity=$workspaceIdentity');
      }
    });

    final app = MaterialApp(
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      title: '${config.institutionShortName} | ${config.platformName}',
      debugShowCheckedModeBanner: false,
      theme: OrbitTheme.lightTheme,
      builder: OrbitTheme.textScaleBuilder,
      home: SelectionArea(
        child: OrbitShell(
          key: ValueKey('orbit_shell_${activeProfile.id}_$effectiveRoute'),
          selectedRoute: effectiveRoute,
          onRouteSelected: _navigateToRoute,
          onPersonaSelected: widget.authenticatedProfile == null
              ? _executeAuthoritativePersonaSwitch : null,
          authenticated: widget.authenticatedProfile != null,
          onAccountSelected: widget.doctoralWorkspace != null
              ? () => _navigateToRoute(activeProfile.isCandidate
                  ? 'candidate_profile' : 'academic_profile')
              : widget.accountPage == null ? null : () => _navigateToRoute(
                  activeProfile.isCandidate ? 'candidate_profile' :
                  activeProfile.isAcademic ? 'academic_profile' : 'help_account',
                ),
          body: body,
        ),
      ),
    );
    final verified = widget.doctoralWorkspace;
    return verified == null ? app : DoctoralWorkspaceScope(
      workspace: verified, route: effectiveRoute, child: app,
    );
  }
}
