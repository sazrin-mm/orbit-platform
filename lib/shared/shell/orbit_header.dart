import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../config/institution_config.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import '../widgets/munira_panel.dart';
import '../widgets/orbit_badge.dart';

/// Persistent top header for the ORBIT platform.
class OrbitHeader extends StatelessWidget implements PreferredSizeWidget {
  const OrbitHeader({
    super.key,
    this.onMenuToggle,
    this.isSidebarCollapsed = false,
  });

  final VoidCallback? onMenuToggle;
  final bool isSidebarCollapsed;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    const config = InstitutionConfig.current;

    return ValueListenableBuilder<OrbitUserProfile>(
      valueListenable: InstitutionConfig.activeProfileNotifier,
      builder: (context, activeProfile, _) {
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
                  if (isCandidate)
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
                                '${activeProfile.displayName} (${activeProfile.candidateId ?? "CGS-2023-8819"})',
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
                            child: TextField(
                              decoration: InputDecoration(
                                hintText: isVeryCompact
                                    ? 'Search (Ctrl+K)...'
                                    : 'Search candidate, ID, supervisor, session (Ctrl+K)...',
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 18,
                                  color: OrbitColors.textMuted,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: OrbitSpacing.sm,
                                  vertical: 0,
                                ),
                                filled: true,
                                fillColor: OrbitColors.surfaceSubdued,
                                border: OutlineInputBorder(
                                  borderRadius: OrbitSpacing.borderRadiusMd,
                                  borderSide: const BorderSide(
                                    color: OrbitColors.border,
                                    width: 1,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: OrbitSpacing.borderRadiusMd,
                                  borderSide: const BorderSide(
                                    color: OrbitColors.border,
                                    width: 1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: OrbitSpacing.borderRadiusMd,
                                  borderSide: const BorderSide(
                                    color: OrbitColors.blueHorizon,
                                    width: 1.5,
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
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.notifications_none_rounded,
                          color: OrbitColors.textSecondary,
                          size: 22,
                        ),
                        tooltip: 'Notifications',
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isCandidate
                                    ? '2 active candidature notifications'
                                    : '5 active triage notifications',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isCandidate ? OrbitColors.blueHorizon : OrbitColors.critical,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            isCandidate ? '2' : '5',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ],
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
              PopupMenuButton<OrbitUserProfile>(
                tooltip: 'Switch User Role / Identity',
                offset: const Offset(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  side: const BorderSide(color: OrbitColors.border),
                ),
                onSelected: (selectedProfile) {
                  InstitutionConfig.setActiveProfile(selectedProfile);
                },
                itemBuilder: (context) {
                  return [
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
}
