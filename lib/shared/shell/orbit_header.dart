import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../config/institution_config.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import '../services/notifications/orbit_notification_service.dart';
import '../debug/orbit_debug_switch_panel.dart';
import '../widgets/munira_panel.dart';
import '../widgets/orbit_badge.dart';
import '../widgets/orbit_notification_panel.dart';
import '../widgets/orbit_reset_password_modal.dart';
import '../widgets/orbit_window_modal.dart';
import '../../features/candidate/views/admin_candidate_360_view.dart';
import '../../features/auth/doctoral_workspace.dart';

/// Persistent top header for the ORBIT platform.
class OrbitHeader extends StatelessWidget implements PreferredSizeWidget {
  const OrbitHeader({
    super.key,
    this.onMenuToggle,
    this.isSidebarCollapsed = false,
    this.onNavigateToRoute,
    this.onPersonaSelected,
    this.onAccountSelected,
  });

  final VoidCallback? onMenuToggle;
  final bool isSidebarCollapsed;
  final ValueChanged<String>? onNavigateToRoute;
  final ValueChanged<OrbitUserProfile>? onPersonaSelected;
  final VoidCallback? onAccountSelected;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    const config = InstitutionConfig.current;
    if (DoctoralWorkspaceScope.maybeOf(context) case final verified?) {
      return Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg),
        color: OrbitColors.surface,
        child: Row(children: [
          if (onMenuToggle != null)
            IconButton(onPressed: onMenuToggle, icon: const Icon(Icons.menu)),
          Expanded(child: Text(verified.workspace.name, overflow: TextOverflow.ellipsis)),
          IconButton(tooltip: 'My Profile', onPressed: onAccountSelected, icon: const Icon(Icons.account_circle_outlined)),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => onNavigateToRoute?.call('login'),
            icon: const Icon(Icons.logout),
          ),
        ]),
      );
    }

    return ValueListenableBuilder<OrbitUserProfile>(
      valueListenable: InstitutionConfig.activeProfileNotifier,
      builder: (context, _, _) {
        final activeProfile = InstitutionConfig.activeProfile;
        final isCandidate = activeProfile.isCandidate;

        return Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg),
          decoration: const BoxDecoration(
            color: OrbitColors.surface,
            border: Border(
              bottom: BorderSide(color: OrbitColors.border, width: 1),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 1050;
              final isVeryCompact = constraints.maxWidth < 750;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Mobile / Collapse toggle button
                  if (onMenuToggle != null) ...[
                    IconButton(
                      icon: Icon(
                        isSidebarCollapsed
                            ? Icons.menu_open_rounded
                            : Icons.menu_rounded,
                        color: OrbitColors.textSecondary,
                        size: 20,
                      ),
                      onPressed: onMenuToggle,
                      tooltip: isSidebarCollapsed ? 'Expand sidebar' : 'Collapse sidebar',
                    ),
                    const SizedBox(width: OrbitSpacing.xs),
                  ],

                  // Header Left Content: Search Field for Staff vs Title Context for Candidate
                  if (isCandidate && activeProfile.candidateId != null)
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: OrbitSpacing.sm,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
                              borderRadius: OrbitSpacing.borderRadiusSm,
                              border: Border.all(
                                color: OrbitColors.blueHorizon.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.school_rounded,
                                  size: 15,
                                  color: OrbitColors.blueHorizon,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'MY CANDIDATURE',
                                  style: OrbitTypography.badge(
                                    color: OrbitColors.blueHorizon,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isVeryCompact) ...[
                            const SizedBox(width: OrbitSpacing.sm),
                            Expanded(
                              child: Text(
                                '${activeProfile.displayName} (${activeProfile.candidateId ?? ""})',
                                style: OrbitTypography.bodySmall(
                                  color: OrbitColors.textMuted,
                                ).copyWith(fontWeight: FontWeight.w500),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    // Global Search Field for Internal / Staff Context
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 340),
                          child: SizedBox(
                            height: 38,
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: OrbitSpacing.borderRadiusMd,
                              child: InkWell(
                                borderRadius: OrbitSpacing.borderRadiusMd,
                                hoverColor: OrbitColors.blueHorizon.withValues(alpha: 0.08),
                                splashColor: OrbitColors.blueHorizon.withValues(alpha: 0.15),
                                onTap: () => _openGlobalSearchModal(context),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: OrbitColors.surfaceSubdued,
                                    borderRadius: OrbitSpacing.borderRadiusMd,
                                    border: Border.all(color: OrbitColors.border, width: 1),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.search_rounded,
                                        size: 18,
                                        color: OrbitColors.textMuted,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          isVeryCompact
                                              ? 'Global Navigation (Ctrl+K)...'
                                              : 'Global Navigation Search — Views & Modules (Ctrl+K)...',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: OrbitColors.textMuted,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(width: OrbitSpacing.sm),

                  // Environment Status Pill (PROTOTYPE)
                  if (!isCompact && !isCandidate) ...[
                    const OrbitBadge(
                      label: 'PROTOTYPE',
                      variant: OrbitBadgeVariant.secondary,
                      showDot: true,
                    ),
                    const SizedBox(width: OrbitSpacing.sm),
                  ],

                  // Prominent Ask MUNIRA AI Action Button (Violet Identity)
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => MuniraPanel.show(context),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: OrbitSpacing.md,
                          vertical: OrbitSpacing.xs + 2,
                        ),
                        decoration: BoxDecoration(
                          gradient: OrbitColors.muniraGradient,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          boxShadow: [
                            BoxShadow(
                              color: OrbitColors.muniraViolet.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            if (!isVeryCompact) ...[
                              const SizedBox(width: OrbitSpacing.xs),
                              Text(
                                'Ask MUNIRA',
                                style: OrbitTypography.button(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ).copyWith(fontSize: 13),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: OrbitSpacing.sm),

                  // Active Role Selector Dropdown (Shown ONLY for Staff / Internal users)
                  if (!isVeryCompact && !isCandidate && constraints.maxWidth > 1000) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: OrbitSpacing.sm,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.border, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.shield_outlined,
                            size: 15,
                            color: OrbitColors.blueHorizon,
                          ),
                          const SizedBox(width: OrbitSpacing.xs),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 160),
                            child: Text(
                              activeProfile.isManager
                                  ? config.currentRoleTitle
                                  : activeProfile.roleTitle,
                              style: OrbitTypography.badge(
                                color: OrbitColors.blueHorizon,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(width: OrbitSpacing.xxs),
                          const Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 18,
                            color: OrbitColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.md),
                  ],

                  // Notification Icon
                  AnimatedBuilder(
                    animation: OrbitNotificationService.instance,
                    builder: (context, _) {
                      final unreadCount = OrbitNotificationService.instance.getUnreadCount(activeProfile.id);

                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            key: const Key('global_notification_bell'),
                            iconSize: 33,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: const Icon(
                              Icons.notifications_none_rounded,
                              color: OrbitColors.textSecondary,
                              size: 33,
                            ),
                            tooltip: 'Notifications',
                            onPressed: () {
                              OrbitNotificationPanel.show(
                                context,
                                activeProfile: activeProfile,
                                onNavigateToRoute: onNavigateToRoute,
                              );
                            },
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 4,
                              top: 4,
                              child: IgnorePointer(
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: isCandidate ? OrbitColors.blueHorizon : OrbitColors.critical,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '$unreadCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(width: OrbitSpacing.xs),

                  // Reset Password Button (Available for ALL accounts)
                  if (onAccountSelected == null) IconButton(
                    key: const Key('global_reset_password_button'),
                    icon: const Icon(
                      Icons.lock_reset_rounded,
                      color: OrbitColors.textSecondary,
                      size: 22,
                    ),
                    tooltip: 'Reset Account Password / Admin User Password Recovery',
                    onPressed: () {
                      OrbitResetPasswordModal.show(
                        context,
                        profile: activeProfile,
                        initialTopTab: 0,
                      );
                    },
                  ),

                  // Login Page / Sign Out Button (Opens Login Page with Forgot Password link)
                  IconButton(
                    key: const Key('global_login_page_button'),
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: OrbitColors.textSecondary,
                      size: 20,
                    ),
                    tooltip: 'Sign Out / Open Login Page (Forgot Password)',
                    onPressed: () {
                      onNavigateToRoute?.call('login');
                    },
                  ),

                  const SizedBox(width: OrbitSpacing.xs),

                  // Vertical divider
                  Container(
                    width: 1,
                    height: 28,
                    color: OrbitColors.border,
                  ),

                  const SizedBox(width: OrbitSpacing.md),

              // User / Profile Area with Interactive Role Selector
              if (onAccountSelected != null)
                IconButton(
                  tooltip: 'My Profile',
                  onPressed: onAccountSelected,
                  icon: const Icon(Icons.account_circle_outlined),
                )
              else PopupMenuButton<OrbitUserProfile>(
                key: const Key('switch_user_role_button'),
                tooltip: 'Switch User Role / Identity',
                offset: const Offset(0, 42),
                constraints: const BoxConstraints(maxHeight: 560, maxWidth: 340),
                shape: RoundedRectangleBorder(
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  side: const BorderSide(color: OrbitColors.border),
                ),
                onSelected: (selectedProfile) {
                  debugPrint('[OrbitHeader.onSelected] item selected: id=${selectedProfile.id}, displayName=${selectedProfile.displayName}, hasForwarding=${onPersonaSelected != null}');
                  OrbitDebugTracker.selectorCallbackCount++;
                  OrbitDebugTracker.selectedProfileId = selectedProfile.id;
                  OrbitDebugTracker.notify();
                  if (onPersonaSelected != null) {
                    debugPrint('[OrbitHeader.onSelected] Forwarding to onPersonaSelected: ${selectedProfile.id}');
                    onPersonaSelected!(selectedProfile);
                  } else {
                    debugPrint('[OrbitHeader.onSelected] Fallback to InstitutionConfig.switchPersona: ${selectedProfile.id}');
                    InstitutionConfig.switchPersona(selectedProfile);
                  }
                },
                itemBuilder: (context) {
                  return [
                    PopupMenuItem<OrbitUserProfile>(
                      enabled: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: () {
                              Navigator.of(context).pop();
                              OrbitResetPasswordModal.show(
                                context,
                                profile: activeProfile,
                                initialTopTab: 0,
                              );
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Row(
                                children: const [
                                  Icon(Icons.lock_reset_rounded, size: 16, color: Color(0xFF1D4ED8)),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Reset My Account Password',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1E3A8A),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () {
                              Navigator.of(context).pop();
                              OrbitResetPasswordModal.showAdminResetOtherUser(
                                context,
                                profile: activeProfile,
                              );
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFFDE68A)),
                              ),
                              child: Row(
                                children: const [
                                  Icon(Icons.admin_panel_settings_outlined, size: 16, color: Color(0xFFB45309)),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "Admin: Reset Other User's Password",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () {
                              Navigator.of(context).pop();
                              onNavigateToRoute?.call('login');
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFCBD5E1)),
                              ),
                              child: Row(
                                children: const [
                                  Icon(Icons.logout_rounded, size: 16, color: Color(0xFF0F2A4A)),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Sign Out / Login Page (Forgot Password)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0F2A4A),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem<OrbitUserProfile>(
                      enabled: false,
                      child: Text(
                        'SWITCH USER ROLE (UAT PREVIEW)',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: OrbitColors.textMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    ...InstitutionConfig.availableProfiles.map((p) {
                      final isSelected = p.id == activeProfile.id;
                      return PopupMenuItem<OrbitUserProfile>(
                        key: Key('persona_item_${p.id}'),
                        value: p,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: isSelected
                                  ? OrbitColors.blueHorizon
                                  : OrbitColors.surfaceSubdued,
                              child: Text(
                                p.initials,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected ? Colors.white : OrbitColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    p.displayName,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                      color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    p.roleTitle,
                                    style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check_circle_rounded, size: 16, color: OrbitColors.blueHorizon),
                          ],
                        ),
                      );
                    }),
                  ];
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.border.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ValueListenableBuilder<Uint8List?>(
                        valueListenable: InstitutionConfig.candidateAvatarBytesNotifier,
                        builder: (context, avatarBytes, _) {
                          final candidateBytes = avatarBytes ??
                              (activeProfile.isCandidate
                                  ? InstitutionConfig.candidatePhotoBytesMap[activeProfile.candidateId ?? activeProfile.id]
                                  : null);
                          final hasPhoto = activeProfile.isCandidate && candidateBytes != null;
                          return CircleAvatar(
                            radius: 14,
                            backgroundColor: hasPhoto
                                ? Colors.transparent
                                : (activeProfile.isManager
                                    ? OrbitColors.blueHorizon
                                    : OrbitColors.muniraViolet),
                            backgroundImage: hasPhoto ? MemoryImage(candidateBytes) : null,
                            child: hasPhoto
                                ? null
                                : Text(
                                    activeProfile.initials,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          );
                        },
                      ),
                      if (!isCompact) ...[
                        const SizedBox(width: OrbitSpacing.xs),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeProfile.displayName,
                                style: OrbitTypography.tableCell(
                                  color: OrbitColors.textPrimary,
                                  isBold: true,
                                ).copyWith(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                              Text(
                                activeProfile.isManager
                                    ? config.graduateCentreShortName
                                    : activeProfile.roleTitle,
                                style: OrbitTypography.bodySmall(
                                  color: OrbitColors.textMuted,
                                ).copyWith(fontSize: 10),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: OrbitColors.textMuted),
                      ],
                    ],
                  ),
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

  void _openGlobalSearchModal(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _GlobalSearchModal(
        onNavigate: (route) {
          Navigator.pop(ctx);
          onNavigateToRoute?.call(route);
        },
        onSelectCandidate: (candidate) {
          Navigator.pop(ctx);
          onNavigateToRoute?.call(candidate['route'] ?? 'candidates');
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              AdminCandidate360Modal.show(
                context,
                candidateId: candidate['id']!,
                candidateName: candidate['name']!,
                programme: candidate['programme'] ?? '',
                currentStage: candidate['stage'] ?? '',
              );
            }
          });
        },
      ),
    );
  }
}

class _GlobalSearchModal extends StatefulWidget {
  const _GlobalSearchModal({
    required this.onNavigate,
    required this.onSelectCandidate,
  });

  final ValueChanged<String> onNavigate;
  final ValueChanged<Map<String, String>> onSelectCandidate;

  @override
  State<_GlobalSearchModal> createState() => _GlobalSearchModalState();
}

class _GlobalSearchModalState extends State<_GlobalSearchModal> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _activeTab = 'All';

  static const List<Map<String, String>> _candidates = [
    {
      'name': 'Sazrin bin Mohd',
      'id': 'CGS-2026-PROP',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'stage': 'Proposal Defence Verified (PGR12-1)',
      'route': 'candidates',
    },
    {
      'name': 'Ahmad Razak Bin Ismail',
      'id': 'CGS-2023-8819',
      'programme': 'Doctor of Philosophy (Education)',
      'faculty': 'Faculty of Education (FoE)',
      'stage': 'Proposal Stage',
      'route': 'candidates',
    },
    {
      'name': 'Tan Wei Ming',
      'id': 'CAND-8802',
      'programme': 'Doctor of Education (EdD)',
      'faculty': 'Faculty of Education (FoE)',
      'stage': 'Viva Voce (PGR12-2)',
      'route': 'candidates',
    },
    {
      'name': 'Syed Farhan bin Syed Ali',
      'id': 'CAND-8812',
      'programme': 'Doctor of Philosophy (Science)',
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'stage': 'Supervisor Nomination Staged',
      'route': 'candidates',
    },
    {
      'name': 'CHAN KONG LOONG @ CHAN MATHIVANAN',
      'id': 'CGS04687429',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'stage': 'Viva Voce (PGR12-2)',
      'route': 'candidates',
    },
    {
      'name': 'CHEW YEE KING',
      'id': 'CGS04671526',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'stage': 'Research & Fieldwork',
      'route': 'candidates',
    },
    {
      'name': 'Siti Hajar binti Mansor',
      'id': 'CGS-2022-7712',
      'programme': 'Doctor of Philosophy (Education)',
      'faculty': 'Faculty of Education (FoE)',
      'stage': 'Pre-Viva Examination',
      'route': 'candidates',
    },
    {
      'name': 'Harun bin Mat',
      'id': 'CAND-8822',
      'programme': 'Doctor of Philosophy (Information Technology)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'stage': 'Proposal Defence Preparation',
      'route': 'candidates',
    },
    {
      'name': 'Chong Mei Ling',
      'id': 'CAND-8804',
      'programme': 'Doctor of Philosophy (Science)',
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'stage': 'Data Collection / Fieldwork',
      'route': 'candidates',
    },
    {
      'name': 'Kavitha a/p Subramaniam',
      'id': 'CGS-2020-3321',
      'programme': 'Doctor of Philosophy (Business Administration)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'stage': 'Proposal Defence Preparation',
      'route': 'candidates',
    },
    {
      'name': 'Norhaslinda binti Ramli',
      'id': 'CAND-8850',
      'programme': 'Doctor of Philosophy (Arts)',
      'faculty': 'Faculty of Social Sciences and Humanities (FSSH)',
      'stage': 'Post-Viva Corrections',
      'route': 'candidates',
    },
    {
      'name': 'Zainab binti Abu Bakar',
      'id': 'CAND-8815',
      'programme': 'Doctor of Philosophy (Education)',
      'faculty': 'Faculty of Education (FoE)',
      'stage': 'Post-Viva Corrections',
      'route': 'candidates',
    },
    {
      'name': 'Edwin Soo Kim Seng',
      'id': 'CGS00549611',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'stage': 'Proposal Defence (PGR12-1)',
      'route': 'schedule_deadlines',
    },
    {
      'name': 'Priya Subramaniam',
      'id': 'CGS-2022-4412',
      'programme': 'Doctor of Philosophy (Education) (PhD EDU)',
      'faculty': 'Faculty of Education (FoE)',
      'stage': 'Proposal Defence (PGR12-1)',
      'route': 'schedule_deadlines',
    },
    {
      'name': 'David Tan',
      'id': 'CGS-2024-8891',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'stage': 'Proposal Defence (PGR12-1)',
      'route': 'schedule_deadlines',
    },
    {
      'name': 'Siti Sarah binti Wan',
      'id': 'CAND-8823',
      'programme': 'Doctor of Philosophy (Business Administration) (PhD BA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'stage': 'Research & Fieldwork',
      'route': 'candidates',
    },
    {
      'name': 'Tan Siew Ling',
      'id': 'CAND-8813',
      'programme': 'Doctor of Philosophy (Information Technology)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'stage': 'Proposal Defence Preparation',
      'route': 'candidates',
    },
    {
      'name': 'Mariam binti Abdul Rahman',
      'id': 'CGS-2024-5519',
      'programme': 'Doctor of Nursing (DN)',
      'faculty': 'Faculty of Technology & Applied Sciences (FTAS)',
      'stage': 'Proposal Defence Preparation',
      'route': 'candidates',
    },
    {
      'name': 'Mohd Faiz Bin Shahril',
      'id': 'CGS-2024-0021',
      'programme': 'Doctor of Philosophy (Information Technology)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'stage': 'Supervisor Nomination Staged',
      'route': 'candidates',
    },
    {
      'name': 'Nurul Huda Binti Razali',
      'id': 'CGS-2019-9012',
      'programme': 'Doctor of Philosophy (Education)',
      'faculty': 'Faculty of Education (FoE)',
      'stage': 'Pre-Viva Examination',
      'route': 'candidates',
    },
    {
      'name': 'Nurul Ain binti Hassan',
      'id': 'CAND-8837',
      'programme': 'Doctor of Philosophy (Information Technology)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'stage': 'Proposal Defence Preparation',
      'route': 'candidates',
    },
    {
      'name': 'Ramesh A/L Surianarayanan',
      'id': 'CGS02193629',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'stage': 'Proposal Defence Preparation',
      'route': 'candidates',
    },
    {
      'name': 'Mohd Hafiz bin Yusof',
      'id': 'CAND-8839',
      'programme': 'Doctor of Philosophy (Information Technology)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'stage': 'Post-Proposal Defence Correction',
      'route': 'candidates',
    },
    {
      'name': 'Zulfaqar bin Osman',
      'id': 'CAND-8830',
      'programme': 'Doctor of Philosophy (Education)',
      'faculty': 'Faculty of Education (FoE)',
      'stage': 'Proposal Stage',
      'route': 'candidates',
    },
    {
      'name': 'Fatimah binti Hassan',
      'id': 'CAND-8831',
      'programme': 'Doctor of Philosophy (Education)',
      'faculty': 'Faculty of Education (FoE)',
      'stage': 'Proposal Defence Preparation',
      'route': 'candidates',
    },
    {
      'name': 'Lim Chee Seng',
      'id': 'CAND-8832',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'stage': 'Viva Voce (PGR12-2)',
      'route': 'candidates',
    },
    {
      'name': 'Devi a/p Murugan',
      'id': 'CAND-8833',
      'programme': 'Doctor of Philosophy (Information Technology)',
      'faculty': 'Faculty of Computing & Analytics (FCA)',
      'stage': 'Proposal Defence Preparation',
      'route': 'candidates',
    },
    {
      'name': 'Ahmad Faizal bin Rashid',
      'id': 'CAND-8834',
      'programme': 'Doctor of Business Administration (DBA)',
      'faculty': 'Faculty of Business and Management (FBM)',
      'stage': 'Research & Fieldwork',
      'route': 'candidates',
    },
  ];

  static const List<Map<String, String>> _modules = [
    {
      'title': 'Doctorate Candidates Master Database',
      'subtitle': '1,060 Candidates · Registry & Progression Monitoring',
      'route': 'candidates',
      'icon': 'people',
    },
    {
      'title': 'Team Workload & Assignment Centre',
      'subtitle': 'Staff Capacity, Task Assignments & Operational Metrics',
      'route': 'team_workload',
      'icon': 'workload',
    },
    {
      'title': 'Schedule & Deadlines Calendar',
      'subtitle': 'Google Calendar Synchronized · Viva & PD Operational Slots',
      'route': 'schedule_deadlines',
      'icon': 'calendar',
    },
    {
      'title': 'Application Management Centre',
      'subtitle': '16 Active Applications · PGR01, PGR02, PGR12 Verification',
      'route': 'applications',
      'icon': 'assignment',
    },
    {
      'title': 'Supervision Monitoring',
      'subtitle': 'Academic Supervisors Portfolio, Load & Communication',
      'route': 'supervision_monitoring',
      'icon': 'supervisor',
    },
    {
      'title': 'PD & Viva Operations Centre',
      'subtitle': 'Proposal Defence & Viva Voce Session Staging & Logistics',
      'route': 'pd_viva',
      'icon': 'gavel',
    },
    {
      'title': 'PGC & MJPAU Governance Centre',
      'subtitle': 'Official Master Papers, Deliberation & Resolution Staging',
      'route': 'governance',
      'icon': 'governance',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase().trim();

    final filteredCandidates = _candidates.where((c) {
      if (q.isEmpty) return true;
      return c['name']!.toLowerCase().contains(q) ||
          c['id']!.toLowerCase().contains(q) ||
          c['programme']!.toLowerCase().contains(q) ||
          c['faculty']!.toLowerCase().contains(q) ||
          c['stage']!.toLowerCase().contains(q);
    }).toList();

    final filteredModules = _modules.where((m) {
      if (q.isEmpty) return true;
      return m['title']!.toLowerCase().contains(q) ||
          m['subtitle']!.toLowerCase().contains(q) ||
          m['route']!.toLowerCase().contains(q);
    }).toList();

    return OrbitWindowModal(
      title: 'Global Navigation Search & Command Palette',
      subtitle: 'Instant search across doctorate candidates, operational modules, dockets, and committee agendas',
      titleIcon: Icons.search_rounded,
      versionBadge: 'ORBIT GLOBAL SEARCH',
      normalMaxWidth: 860,
      normalMaxHeight: 640,
      enableSelectionArea: true,
      onClose: () => Navigator.pop(context),
      body: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Search Input Field
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Type candidate name, ID, module, or topic (e.g. Sazrin, Viva, FBM, 4412)...',
                prefixIcon: const Icon(Icons.search_rounded, color: OrbitColors.blueHorizon, size: 22),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: OrbitColors.surfaceSubdued,
                border: OutlineInputBorder(
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  borderSide: const BorderSide(color: OrbitColors.blueHorizon, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              onChanged: (val) => setState(() => _query = val),
            ),
            const SizedBox(height: OrbitSpacing.md),

            // Category Tab Chips
            Row(
              children: [
                _buildTabChip('All', _activeTab == 'All', filteredCandidates.length + filteredModules.length),
                const SizedBox(width: 8),
                _buildTabChip('Candidates', _activeTab == 'Candidates', filteredCandidates.length),
                const SizedBox(width: 8),
                _buildTabChip('Workspaces & Modules', _activeTab == 'Workspaces & Modules', filteredModules.length),
              ],
            ),
            const SizedBox(height: OrbitSpacing.md),
            const Divider(height: 1, color: OrbitColors.border),
            const SizedBox(height: OrbitSpacing.sm),

            // Search Results List
            Expanded(
              child: ListView(
                children: [
                  if ((_activeTab == 'All' || _activeTab == 'Workspaces & Modules') && filteredModules.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: Text(
                        'WORKSPACES & OPERATIONAL MODULES (${filteredModules.length})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: OrbitColors.textMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    ...filteredModules.map((m) => Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                            side: const BorderSide(color: OrbitColors.border),
                          ),
                          child: ListTile(
                            dense: true,
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(Icons.apps_rounded, color: OrbitColors.blueHorizon, size: 20),
                            ),
                            title: Text(
                              m['title']!,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                            subtitle: Text(
                              m['subtitle']!,
                              style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: OrbitColors.textMuted),
                            onTap: () => widget.onNavigate(m['route']!),
                          ),
                        )),
                    const SizedBox(height: 12),
                  ],

                  if ((_activeTab == 'All' || _activeTab == 'Candidates') && filteredCandidates.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: Text(
                        'DOCTORATE CANDIDATES (${filteredCandidates.length})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: OrbitColors.textMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    ...filteredCandidates.map((c) => Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                            side: const BorderSide(color: OrbitColors.border),
                          ),
                          child: ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: OrbitColors.blueHorizon,
                              child: Text(
                                c['name']!.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join(),
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    c['name']!,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    c['id']!,
                                    style: const TextStyle(
                                      color: OrbitColors.blueHorizon,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                '${c['programme']} • ${c['stage']}',
                                style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                              ),
                            ),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: OrbitColors.blueHorizon,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                              onPressed: () => widget.onSelectCandidate(c),
                              child: const Text('View 360 Dossier'),
                            ),
                            onTap: () => widget.onSelectCandidate(c),
                          ),
                        )),
                  ],

                  if (filteredCandidates.isEmpty && filteredModules.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.search_off_rounded, size: 48, color: OrbitColors.textMuted),
                          const SizedBox(height: 12),
                          Text(
                            'No results found for "$_query"',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: OrbitColors.textSecondary),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Try searching for candidate names, ID (CGS-2026-PROP), or module names.',
                            style: TextStyle(fontSize: 12, color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabChip(String label, bool isSelected, int count) {
    return InkWell(
      onTap: () => setState(() => _activeTab = label),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? OrbitColors.blueHorizon : OrbitColors.surfaceSubdued,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : OrbitColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withValues(alpha: 0.25) : OrbitColors.border,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : OrbitColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
