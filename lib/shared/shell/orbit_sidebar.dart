import 'package:flutter/material.dart';
import '../../canonical/registries/organisational_assignment_resolver.dart';
import '../../canonical/services/assessor_appointment_service.dart';
import '../../config/institution_config.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import '../../features/supervision/models/academic_profile_models.dart';
import '../../features/supervision/models/supervisee_models.dart';
import '../../features/auth/doctoral_workspace.dart';
import '../services/window_launcher/window_launcher.dart';

class NavSubItemData {
  const NavSubItemData({
    required this.id,
    required this.label,
    this.badge,
  });

  final String id;
  final String label;
  final String? badge;
}

class NavItemData {
  const NavItemData({
    required this.id,
    required this.label,
    required this.icon,
    this.badge,
    this.isAi = false,
    this.subItems = const [],
  });

  final String id;
  final String label;
  final IconData icon;
  final String? badge;
  final bool isAi;
  final List<NavSubItemData> subItems;
}

class NavGroupData {
  const NavGroupData({
    required this.title,
    required this.items,
  });

  final String title;
  final List<NavItemData> items;
}

/// Collapsible, independently scrollable left navigation sidebar for the ORBIT platform.
class OrbitSidebar extends StatefulWidget {
  const OrbitSidebar({
    super.key,
    required this.selectedRoute,
    required this.onRouteSelected,
    this.isCollapsed = false,
    this.customWidth,
    this.onToggleCollapse,
  });

  final String selectedRoute;
  final ValueChanged<String> onRouteSelected;
  final bool isCollapsed;
  final double? customWidth;
  final VoidCallback? onToggleCollapse;

  static List<NavGroupData> getNavGroupsForProfile(
    OrbitUserProfile activeProfile, [
    InstitutionConfig config = const InstitutionConfig(),
  ]) {
    if (activeProfile.isCandidate && activeProfile.candidateId != null) {
      return [
        const NavGroupData(
          title: 'MY CANDIDATURE',
          items: [
            NavItemData(
              id: 'candidates',
              label: 'Home',
              icon: Icons.dashboard_outlined,
            ),
            NavItemData(
              id: 'candidate_profile',
              label: 'My Profile',
              icon: Icons.person_outline_rounded,
            ),
          ],
        ),
        const NavGroupData(
          title: 'SUPERVISION',
          items: [
            NavItemData(
              id: 'candidate_supervision',
              label: 'Supervision Workspace',
              icon: Icons.supervisor_account_outlined,
            ),
          ],
        ),
        const NavGroupData(
          title: 'COMMUNITY',
          items: [
            NavItemData(
              id: 'candidate_community',
              label: 'Doctoral Community',
              icon: Icons.forum_outlined,
            ),
          ],
        ),
        const NavGroupData(
          title: 'RESOURCES',
          items: [
            NavItemData(
              id: 'candidate_resources',
              label: 'Resources',
              icon: Icons.menu_book_outlined,
            ),
          ],
        ),
      ];
    }

    final isAuthorizedPd = activeProfile.isProgrammeDirector &&
        activeProfile.id != 'assessor_mutalib' &&
        OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
          academicId: activeProfile.academicId ?? activeProfile.id,
          name: activeProfile.displayName,
          email: activeProfile.email,
        ).isNotEmpty;

    final academicProfile = AcademicProfileRepository.getProfileByName(activeProfile.displayName);
    final isHonorariumEligible = InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(academicProfile.academicCategory);

    if (isAuthorizedPd) {
      return [
        NavGroupData(
          title: 'PROGRAMME DIRECTOR',
          items: [
            const NavItemData(
              id: 'academic_home',
              label: 'Home',
              icon: Icons.dashboard_outlined,
            ),
            const NavItemData(
              id: 'programme_director',
              label: 'PD Action Centre',
              icon: Icons.school_outlined,
            ),

            const NavItemData(
              id: 'academic_profile',
              label: 'My Profile',
              icon: Icons.person_outline_rounded,
            ),
            if (activeProfile.isPgcMember)
              const NavItemData(
                id: 'pgc_papers',
                label: 'View PGC Paper',
                icon: Icons.article_outlined,
              ),
            if (activeProfile.isChairperson)
              const NavItemData(
                id: 'chairperson_workspace',
                label: 'Chairperson Workspace',
                icon: Icons.how_to_reg_outlined,
              ),
            const NavItemData(
              id: 'supervisor_workspace',
              label: 'Supervisor Workspace',
              icon: Icons.supervisor_account_outlined,
            ),
            const NavItemData(
              id: 'assessor_workspace',
              label: 'Assessor Workspace',
              icon: Icons.assignment_turned_in_outlined,
            ),
            const NavItemData(
              id: 'examiner_workspace',
              label: 'Examiner Workspace',
              icon: Icons.gavel_rounded,
            ),
            const NavItemData(
              id: 'notifications',
              label: 'Notifications',
              icon: Icons.notifications_outlined,
            ),
            const NavItemData(
              id: 'help_account',
              label: 'Help / Account',
              icon: Icons.help_outline_rounded,
            ),
            if (isHonorariumEligible)
              const NavItemData(
                id: 'honorarium_payments',
                label: 'My Honorarium & Payments',
                icon: Icons.payments_outlined,
              ),
          ],
        ),
      ];
    }

    if (activeProfile.isAcademic ||
        activeProfile.isSupervisor ||
        activeProfile.isCoSupervisor ||
        activeProfile.isAssessor ||
        activeProfile.isExaminer) {
      final isZabeda = activeProfile.id == 'assessor_zabeda' ||
          activeProfile.academicId == 'ACAD-EXT-ZABEDA' ||
          activeProfile.displayName.contains('Zabeda');
      final isStandaloneAssessor = isZabeda ||
          (activeProfile.isAssessor &&
              !activeProfile.isSupervisor &&
              !activeProfile.isCoSupervisor &&
              !activeProfile.isProgrammeDirector &&
              !activeProfile.isExaminer);

      if (isStandaloneAssessor) {
        return [
          NavGroupData(
            title: 'ASSESSOR PORTAL',
            items: [
              const NavItemData(
                id: 'academic_home',
                label: 'Home',
                icon: Icons.dashboard_outlined,
              ),
              const NavItemData(
                id: 'academic_profile',
                label: 'Profile',
                icon: Icons.person_outline_rounded,
              ),
              const NavItemData(
                id: 'assessor_workspace',
                label: 'Assessor Workspace',
                icon: Icons.assignment_turned_in_outlined,
              ),
              const NavItemData(
                id: 'notifications',
                label: 'Notifications',
                icon: Icons.notifications_outlined,
              ),
              const NavItemData(
                id: 'help_account',
                label: 'Help / Account',
                icon: Icons.help_outline_rounded,
              ),
            ],
          ),
        ];
      }

      final isHamzah = activeProfile.id == 'supervisor_hamzah' || activeProfile.id == 'assessor_examiner_hamzah';
      final isNoraini = activeProfile.id == 'co_supervisor_noraini';
      return [
        NavGroupData(
          title: 'ACADEMIC PORTAL',
          items: [
            const NavItemData(
              id: 'academic_home',
              label: 'Home',
              icon: Icons.dashboard_outlined,
            ),
            const NavItemData(
              id: 'academic_profile',
              label: 'My Profile',
              icon: Icons.person_outline_rounded,
            ),
            if (activeProfile.isPgcMember)
              const NavItemData(
                id: 'pgc_papers',
                label: 'View PGC Paper',
                icon: Icons.article_outlined,
              ),
            if (activeProfile.isChairperson)
              const NavItemData(
                id: 'chairperson_workspace',
                label: 'Chairperson Workspace',
                icon: Icons.how_to_reg_outlined,
              ),
            NavItemData(
              id: 'supervisor_workspace',
              label: 'Supervisor Workspace',
              icon: Icons.supervisor_account_outlined,
              badge: isHamzah ? '4' : (isNoraini ? '2' : null),
            ),
            const NavItemData(
              id: 'assessor_workspace',
              label: 'Assessor Workspace',
              icon: Icons.assignment_turned_in_outlined,
            ),
            NavItemData(
              id: 'examiner_workspace',
              label: 'Examiner Workspace',
              icon: Icons.gavel_rounded,
              badge: isHamzah ? '2' : null,
            ),
            const NavItemData(
              id: 'notifications',
              label: 'Notifications',
              icon: Icons.notifications_outlined,
            ),
            const NavItemData(
              id: 'help_account',
              label: 'Help / Account',
              icon: Icons.help_outline_rounded,
            ),
            if (isHonorariumEligible)
              const NavItemData(
                id: 'honorarium_payments',
                label: 'My Honorarium & Payments',
                icon: Icons.payments_outlined,
              ),
          ],
        ),
      ];
    }

    return [
      const NavGroupData(
        title: 'HOME',
        items: [
          NavItemData(
            id: 'home',
            label: 'Home',
            icon: Icons.dashboard_outlined,
          ),
        ],
      ),
      const NavGroupData(
        title: 'MY WORK',
        items: [
          NavItemData(
            id: 'my_tasks',
            label: 'My Tasks',
            icon: Icons.task_alt_outlined,
            badge: '6',
          ),
          NavItemData(
            id: 'team_workload',
            label: 'Team Workload',
            icon: Icons.groups_outlined,
            badge: '4',
          ),
          NavItemData(
            id: 'schedule_deadlines',
            label: 'Schedule & Deadlines',
            icon: Icons.calendar_month_outlined,
            badge: '7',
          ),
        ],
      ),
      NavGroupData(
        title: 'RESEARCH MANAGEMENT',
        items: [
          const NavItemData(
            id: 'candidates',
            label: 'Candidates',
            icon: Icons.people_outline_rounded,
            badge: '1,060',
          ),
          NavItemData(
            id: 'applications',
            label: 'Applications',
            icon: Icons.assignment_turned_in_outlined,
            badge: '16',
            subItems: [
              NavSubItemData(
                id: 'app_supervisor',
                label: 'Supervisor Nomination / Change',
                badge: '${config.formPgr01} · ${config.formPgr02}',
              ),
              NavSubItemData(
                id: 'app_pd',
                label: 'Proposal Defence',
                badge: config.formPgr12_1,
              ),
              NavSubItemData(
                id: 'app_viva',
                label: 'Viva Voce',
                badge: config.formPgr12_2,
              ),
            ],
          ),
          const NavItemData(
            id: 'supervision_monitoring',
            label: 'Supervision Monitoring',
            icon: Icons.supervisor_account_outlined,
          ),
          const NavItemData(
            id: 'assessor_monitoring',
            label: 'Assessor Monitoring',
            icon: Icons.assignment_turned_in_outlined,
          ),
          const NavItemData(
            id: 'examiner_monitoring',
            label: 'Examiner Monitoring',
            icon: Icons.gavel_rounded,
          ),
          const NavItemData(
            id: 'pd_viva',
            label: 'PD & Viva',
            icon: Icons.event_available_outlined,
            badge: '71',
          ),
          const NavItemData(
            id: 'corrections',
            label: 'Corrections',
            icon: Icons.edit_note_outlined,
            badge: '11',
          ),
          const NavItemData(
            id: 'publications',
            label: 'Publications',
            icon: Icons.menu_book_outlined,
          ),
        ],
      ),
      NavGroupData(
        title: 'GOVERNANCE',
        items: [
          if (activeProfile.canVerifyAcademicProfiles)
            NavItemData(
              id: 'academic_profile_verification',
              label: 'Academic Profile Verification',
              icon: Icons.verified_user_outlined,
              badge: AcademicProfileRepository.getPendingVerificationCount() > 0
                  ? '${AcademicProfileRepository.getPendingVerificationCount()}'
                  : null,
            ),
          const NavItemData(
            id: 'pgc',
            label: 'PGC / MJPAU',
            icon: Icons.account_balance_outlined,
          ),
          const NavItemData(
            id: 'documents',
            label: 'Documents',
            icon: Icons.folder_open_outlined,
          ),
          if (activeProfile.isManager || activeProfile.isOfficer)
            const NavItemData(
              id: 'templates',
              label: 'Templates',
              icon: Icons.source_outlined,
            ),
          NavItemData(
            id: 'compliance',
            label: 'Compliance',
            icon: Icons.verified_outlined,
          ),
        ],
      ),
      const NavGroupData(
        title: 'OPERATIONS',
        items: [
          NavItemData(
            id: 'payments',
            label: 'Payment Operations',
            icon: Icons.credit_card_outlined,
          ),
          NavItemData(
            id: 'digital_library',
            label: 'Digital Library',
            icon: Icons.local_library_outlined,
          ),
          NavItemData(
            id: 'knowledge_centre',
            label: 'Knowledge Centre',
            icon: Icons.school_outlined,
          ),
          NavItemData(
            id: 'enquiries',
            label: 'Enquiries',
            icon: Icons.help_outline_rounded,
          ),
        ],
      ),
      const NavGroupData(
        title: 'INTELLIGENCE',
        items: [
          NavItemData(
            id: 'analytics',
            label: 'Analytics',
            icon: Icons.insights_outlined,
          ),
          NavItemData(
            id: 'kpi',
            label: 'Departmental KPI',
            icon: Icons.speed_outlined,
          ),
          NavItemData(
            id: 'cost_roi',
            label: 'Cost and ROI',
            icon: Icons.trending_up_rounded,
          ),
          NavItemData(
            id: 'munira',
            label: 'MUNIRA AI Agent',
            icon: Icons.auto_awesome_outlined,
            isAi: true,
          ),
        ],
      ),
      const NavGroupData(
        title: 'SYSTEM',
        items: [
          NavItemData(
            id: 'configuration',
            label: 'Configuration',
            icon: Icons.settings_outlined,
          ),
        ],
      ),
    ];
  }

  @override
  State<OrbitSidebar> createState() => _OrbitSidebarState();
}

class _OrbitSidebarState extends State<OrbitSidebar> {
  final Set<String> _expandedNavItems = {'applications'};

  @override
  void didUpdateWidget(covariant OrbitSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedRoute == 'applications' ||
        widget.selectedRoute == 'app_supervisor' ||
        widget.selectedRoute == 'app_pd' ||
        widget.selectedRoute == 'app_viva') {
      _expandedNavItems.add('applications');
    }
  }

  List<NavGroupData> _buildNavGroups(InstitutionConfig config, OrbitUserProfile activeProfile) {
    if (DoctoralWorkspaceScope.maybeOf(context) case final verified?) {
      const pages = {
        'candidates': ('Candidate Portal', Icons.school_outlined),
        'candidate_profile': ('Candidate Profile', Icons.account_circle_outlined),
        'candidate_supervision': ('Candidate Supervision', Icons.groups_outlined),
        'academic_profile': ('Academic Profile', Icons.account_circle_outlined),
        'supervision': ('Supervisor Workspace', Icons.groups_outlined),
        'programme_director': ('Programme Director', Icons.school_outlined),
        'assessor_workspace': ('Assessor Workspace', Icons.assignment_outlined),
        'examiner_workspace': ('Examiner Workspace', Icons.assignment_outlined),
      };
      return [NavGroupData(title: 'WORKSPACE', items: [
        for (final route in verified.workspace.routes)
          NavItemData(id: route, label: pages[route]!.$1, icon: pages[route]!.$2),
      ])];
    }
    return OrbitSidebar.getNavGroupsForProfile(activeProfile, config);
  }

  @override
  Widget build(BuildContext context) {
    const config = InstitutionConfig.current;
    final width = widget.isCollapsed ? 68.0 : (widget.customWidth ?? 268.0);

    return ValueListenableBuilder<OrbitUserProfile>(
      valueListenable: InstitutionConfig.activeProfileNotifier,
      builder: (context, _, _) {
        final activeProfile = InstitutionConfig.activeProfile;
        final navGroups = _buildNavGroups(config, activeProfile);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          width: width,
          decoration: const BoxDecoration(
            color: OrbitColors.sidebarBackground,
            border: Border(
              right: BorderSide(color: OrbitColors.sidebarBorder, width: 1),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, sidebarConstraints) {
              final isNarrow = sidebarConstraints.maxWidth < 160 || widget.isCollapsed;

              return Column(
                children: [
                  // -------------------------------------------------------------------
                  // Enhanced Institutional Brand Area (OUM Logo + Expansion + Tagline)
                  // -------------------------------------------------------------------
                  Container(
                    padding: EdgeInsets.all(
                      isNarrow ? OrbitSpacing.sm : OrbitSpacing.md,
                    ),
                    decoration: const BoxDecoration(
                      color: OrbitColors.sidebarSurface,
                      border: Border(
                        bottom: BorderSide(color: OrbitColors.sidebarBorder, width: 1),
                      ),
                    ),
                    child: isNarrow
                        ? _buildCollapsedBrandBlock(config)
                        : _buildExpandedBrandBlock(config),
                  ),

                  // -------------------------------------------------------------------
                  // Independently Scrollable Navigation Area
                  // -------------------------------------------------------------------
                  Expanded(
                    child: Scrollbar(
                      thumbVisibility: false,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          vertical: OrbitSpacing.sm,
                          horizontal: OrbitSpacing.xs + 2,
                        ),
                        children: [
                          for (final group in navGroups) ...[
                            if (!isNarrow)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  OrbitSpacing.md,
                                  OrbitSpacing.md,
                                  OrbitSpacing.sm,
                                  OrbitSpacing.xs,
                                ),
                                child: Text(
                                  group.title,
                                  style: OrbitTypography.navigationGroupHeader(),
                                ),
                              )
                            else
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 4),
                                child: Divider(
                                  color: OrbitColors.sidebarBorder,
                                  thickness: 1,
                                  indent: 8,
                                  endIndent: 8,
                                ),
                              ),
                            for (final item in group.items) ...[
                              _buildNavItem(context, item, isNarrow: isNarrow),
                              if (!isNarrow &&
                                  item.subItems.isNotEmpty &&
                                  _expandedNavItems.contains(item.id))
                                for (final subItem in item.subItems)
                                  _buildSubNavItem(context, subItem),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),

                  // -------------------------------------------------------------------
                  // Stable Bottom Footer (Collapse Toggle + Minimal Version Label)
                  // -------------------------------------------------------------------
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: OrbitSpacing.md,
                      vertical: OrbitSpacing.xs + 2,
                    ),
                    decoration: const BoxDecoration(
                      color: OrbitColors.sidebarSurface,
                      border: Border(
                        top: BorderSide(color: OrbitColors.sidebarBorder, width: 1),
                      ),
                    ),
                    child: isNarrow
                        ? Center(
                            child: IconButton(
                              icon: const Icon(
                                Icons.chevron_right_rounded,
                                color: OrbitColors.sidebarTextMuted,
                                size: 20,
                              ),
                              onPressed: widget.onToggleCollapse,
                              tooltip: 'Expand navigation',
                            ),
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: Text(
                                  config.versionLabel,
                                  style: OrbitTypography.badge(
                                    color: OrbitColors.sidebarTextMuted,
                                    fontWeight: FontWeight.w600,
                                  ).copyWith(fontSize: 11, letterSpacing: 0.5),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.chevron_left_rounded,
                                  color: OrbitColors.sidebarTextMuted,
                                  size: 20,
                                ),
                                onPressed: widget.onToggleCollapse,
                                tooltip: 'Collapse navigation',
                                splashRadius: 18,
                              ),
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  /// Collapsed Brand Representation with full meaning accessible via Tooltip
  Widget _buildCollapsedBrandBlock(InstitutionConfig config) {
    return Tooltip(
      message:
          '${config.presentationTitle}\n${config.platformName} — ${config.platformFullName}\n${config.tagline}',
      waitDuration: const Duration(milliseconds: 200),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: OrbitColors.primaryGradient,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(
                  color: OrbitColors.tealIlluminate.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: const Text(
                'OUM',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'ORBIT',
              style: TextStyle(
                color: OrbitColors.tealIlluminate,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Full Brand Block with OUM Logo Slot, Full ORBIT Meaning, and Tagline
  Widget _buildExpandedBrandBlock(InstitutionConfig config) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Top Row: OUM Logo Slot + Platform Branding
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Official OUM Logo Slot (with elegant fallback placeholder)
            _buildOumLogoSlot(config),
            const SizedBox(width: OrbitSpacing.sm),
            // Brand Title & Unit
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          config.institutionShortName,
                          style: OrbitTypography.sectionTitle(
                            color: Colors.white,
                          ).copyWith(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          ' | ',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.4),
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          config.platformName,
                          style: OrbitTypography.sectionTitle(
                            color: OrbitColors.tealIlluminate,
                          ).copyWith(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    config.graduateCentreName,
                    style: OrbitTypography.bodySmall(
                      color: OrbitColors.sidebarTextMuted,
                    ).copyWith(fontSize: 11, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: OrbitSpacing.xs + 2),

        // Full Expansion: ORBIT — Open Research Business Intelligence & Transformation
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: OrbitColors.sidebarBackground.withValues(alpha: 0.4),
            borderRadius: OrbitSpacing.borderRadiusSm,
          ),
          child: Text(
            '${config.platformName} — ${config.platformFullName}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
          ),
        ),

        const SizedBox(height: 4),

        // Full Tagline (Cleanly readable, never truncated)
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: OrbitSpacing.xs + 2,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            color: OrbitColors.sidebarBackground.withValues(alpha: 0.6),
            borderRadius: OrbitSpacing.borderRadiusSm,
            border: Border.all(
              color: OrbitColors.sidebarBorder,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: OrbitColors.tealIlluminate,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  config.tagline,
                  style: OrbitTypography.bodySmall(
                    color: Colors.white.withValues(alpha: 0.9),
                  ).copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.1,
                  ),
                  maxLines: 2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// OUM Logo Slot: Reads asset from assets/images/oum_logo.png or renders placeholder
  Widget _buildOumLogoSlot(InstitutionConfig config) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: OrbitColors.tealIlluminate.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        config.logoAssetPath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          // Neutral institutional placeholder when asset is not yet placed
          return Container(
            color: OrbitColors.blueHorizon,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(2),
            child: const FittedBox(
              fit: BoxFit.contain,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'OUM',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                      height: 1,
                    ),
                  ),
                  Text(
                    'LOGO',
                    style: TextStyle(
                      color: OrbitColors.tealIlluminate,
                      fontSize: 7,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, NavItemData item, {bool isNarrow = false}) {
    final currentBaseRoute = widget.selectedRoute.split('?').first;
    final isSelected = currentBaseRoute == item.id ||
        (item.id == 'supervision' && currentBaseRoute == 'supervisor_workspace') ||
        (item.id == 'supervisor_workspace' && currentBaseRoute == 'supervision') ||
        (item.id == 'assessor_workspace' && currentBaseRoute == 'assessor_examiner') ||
        (item.id == 'assessor_examiner' && currentBaseRoute == 'assessor_workspace') ||
        (item.id == 'applications' &&
            (currentBaseRoute == 'app_supervisor' ||
                currentBaseRoute == 'app_pd' ||
                currentBaseRoute == 'app_viva' ||
                currentBaseRoute == 'applications_ready_pgc')) ||
        (item.id == 'pgc' &&
            (currentBaseRoute == 'governance' ||
                currentBaseRoute == 'governance_committee' ||
                currentBaseRoute == 'governance_pgc' ||
                currentBaseRoute == 'governance_mjpau' ||
                currentBaseRoute == 'governance_agenda' ||
                currentBaseRoute == 'governance_decisions' ||
                currentBaseRoute == 'governance_records' ||
                currentBaseRoute == 'governance_timeline' ||
                currentBaseRoute == 'm03_handoff' ||
                currentBaseRoute == 'mjpau_approved_queue'));
    final hasSubItems = item.subItems.isNotEmpty;
    final isExpanded = _expandedNavItems.contains(item.id);

    Color iconColor;
    Color textColor;
    Color bgColor;

    if (item.isAi) {
      iconColor = OrbitColors.muniraViolet;
      textColor = item.isAi && isSelected
          ? Colors.white
          : const Color(0xFFD8B4E2);
      bgColor = isSelected
          ? OrbitColors.muniraViolet
          : Colors.transparent;
    } else if (isSelected) {
      iconColor = OrbitColors.tealIlluminate;
      textColor = OrbitColors.sidebarTextActive;
      bgColor = OrbitColors.blueHorizon;
    } else {
      iconColor = OrbitColors.sidebarTextMuted;
      textColor = OrbitColors.sidebarTextMuted;
      bgColor = Colors.transparent;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Tooltip(
        message: isNarrow ? item.label : '',
        waitDuration: const Duration(milliseconds: 300),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              if (item.id == 'digital_library') {
                launchExternalUrl('https://digitallibrary.oum.edu.my/');
                widget.onRouteSelected(item.id);
              } else if (item.isAi) {
                widget.onRouteSelected(item.id);
              } else if (hasSubItems && !isNarrow) {
                if (item.id == 'applications') {
                  setState(() {
                    _expandedNavItems.add('applications');
                  });
                  widget.onRouteSelected(item.id);
                } else {
                  setState(() {
                    if (isExpanded) {
                      _expandedNavItems.remove(item.id);
                    } else {
                      _expandedNavItems.add(item.id);
                    }
                  });
                  widget.onRouteSelected(item.id);
                }
              } else {
                widget.onRouteSelected(item.id);
              }
            },
            borderRadius: OrbitSpacing.borderRadiusMd,
            hoverColor: OrbitColors.sidebarSurface.withValues(alpha: 0.8),
            child: Container(
              height: 38,
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 0 : OrbitSpacing.md - 2,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: isSelected && !item.isAi
                    ? Border.all(
                        color: OrbitColors.tealIlluminate.withValues(alpha: 0.4),
                        width: 1,
                      )
                    : null,
              ),
              child: Row(
                mainAxisAlignment: isNarrow
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  Icon(
                    item.icon,
                    size: 18,
                    color: iconColor,
                  ),
                  if (!isNarrow) ...[
                    const SizedBox(width: OrbitSpacing.sm),
                    Expanded(
                      child: Text(
                        item.label,
                        style: OrbitTypography.navigationLabel(
                          color: textColor,
                          isActive: isSelected,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (item.badge != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.2)
                              : OrbitColors.sidebarSurface,
                          borderRadius: OrbitSpacing.borderRadiusFull,
                        ),
                        child: Text(
                          item.badge!,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : OrbitColors.sidebarTextMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (hasSubItems) ...[
                      const SizedBox(width: 4),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: OrbitColors.sidebarTextMuted,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubNavItem(BuildContext context, NavSubItemData subItem) {
    final isSelected = widget.selectedRoute == subItem.id;

    return Padding(
      padding: const EdgeInsets.only(left: OrbitSpacing.xl, top: 1, bottom: 1),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => widget.onRouteSelected(subItem.id),
          borderRadius: OrbitSpacing.borderRadiusSm,
          hoverColor: OrbitColors.sidebarSurface.withValues(alpha: 0.8),
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? OrbitColors.blueHorizon.withValues(alpha: 0.5)
                  : Colors.transparent,
              borderRadius: OrbitSpacing.borderRadiusSm,
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? OrbitColors.tealIlluminate
                        : OrbitColors.sidebarTextMuted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: OrbitSpacing.xs + 2),
                Expanded(
                  child: Text(
                    subItem.label,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : OrbitColors.sidebarTextMuted,
                      fontSize: 11.5,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (subItem.badge != null) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: OrbitColors.sidebarSurface,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                    child: Text(
                      subItem.badge!,
                      style: const TextStyle(
                        color: OrbitColors.tealIlluminate,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
