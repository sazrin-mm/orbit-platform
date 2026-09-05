import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';

/// Data class representing a Quick Action launch item.
class QuickActionItem {
  const QuickActionItem({
    required this.id,
    required this.title,
    required this.icon,
    this.badgeLabel,
    this.badgeVariant = OrbitBadgeVariant.neutral,
    this.accentColor = OrbitColors.blueHorizon,
    this.tooltip,
    this.isM03Handoff = false,
  });

  final String id;
  final String title;
  final IconData icon;
  final String? badgeLabel;
  final OrbitBadgeVariant badgeVariant;
  final Color accentColor;
  final String? tooltip;
  final bool isM03Handoff;
}

/// Structured Quick Actions management component with the 8 primary operational command launches.
class QuickActionsSection extends StatelessWidget {
  const QuickActionsSection({
    super.key,
    this.onActionTap,
  });

  final ValueChanged<QuickActionItem>? onActionTap;

  @override
  Widget build(BuildContext context) {
    const launchActions = [
      QuickActionItem(
        id: 'applications_centre',
        title: 'Applications Management Centre',
        icon: Icons.folder_shared_rounded,
        badgeLabel: 'M02',
        badgeVariant: OrbitBadgeVariant.primary,
        accentColor: OrbitColors.blueHorizon,
        tooltip: 'Launch postgraduate applications triage & evaluation queue',
      ),
      QuickActionItem(
        id: 'ready_pgc',
        title: 'Ready for PGC Staging Queue',
        icon: Icons.checklist_rtl_rounded,
        badgeLabel: '3 Cleared',
        badgeVariant: OrbitBadgeVariant.success,
        accentColor: OrbitColors.success,
        tooltip: 'View verified cases queued for upcoming PGC committee cycle',
      ),
      QuickActionItem(
        id: 'team_workload',
        title: 'Team Workload & Assignment Centre',
        icon: Icons.groups_rounded,
        badgeLabel: 'Workload',
        badgeVariant: OrbitBadgeVariant.secondary,
        accentColor: OrbitColors.tealIlluminate,
        tooltip: 'Manage 4-tier case ownership, task board and officer capacity',
      ),
      QuickActionItem(
        id: 'mjpau_queue',
        title: 'MJPAU Approved Work Queue',
        icon: Icons.verified_user_rounded,
        badgeLabel: '5 Cases',
        badgeVariant: OrbitBadgeVariant.success,
        accentColor: OrbitColors.blueHorizon,
        tooltip: 'Launch post-MJPAU operational execution and issuance queue',
      ),
      QuickActionItem(
        id: 'session_scheduling',
        title: 'Session Scheduling & Appointments',
        icon: Icons.event_available_rounded,
        badgeLabel: 'FLM-001',
        badgeVariant: OrbitBadgeVariant.primary,
        accentColor: OrbitColors.sky,
        tooltip: 'Launch tentative date coordination, panel checks & letters',
      ),
      QuickActionItem(
        id: 'calendar_meet',
        title: 'Upcoming Events / Calendar',
        icon: Icons.calendar_month_rounded,
        badgeLabel: 'Calendar',
        badgeVariant: OrbitBadgeVariant.info,
        accentColor: OrbitColors.blueHorizon,
        tooltip: 'View schedule, PGC/MJPAU dates and examiner clash detection',
      ),
      QuickActionItem(
        id: 'attention_queue',
        title: 'Attention Required / Escalations',
        icon: Icons.warning_amber_rounded,
        badgeLabel: '34 Items',
        badgeVariant: OrbitBadgeVariant.critical,
        accentColor: OrbitColors.critical,
        tooltip: 'Triage overdue reports, corrections & candidate risks',
      ),
      QuickActionItem(
        id: 'pgc',
        title: 'Governance & Committee Centre',
        icon: Icons.account_balance_rounded,
        badgeLabel: 'M03',
        badgeVariant: OrbitBadgeVariant.violet,
        accentColor: OrbitColors.muniraViolet,
        tooltip: 'Launch PGC & MJPAU committee governance workspace',
      ),
    ];

    return OrbitCard(
      title: 'Command Centre Quick Launches',
      subtitle: 'Direct launch points to operational centres, governance staging and assignment workflows',
      titleIcon: Icons.rocket_launch_rounded,
      headerAction: const OrbitBadge(
        label: '8 Operational Launches',
        variant: OrbitBadgeVariant.neutral,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final crossAxisCount = width >= 720
              ? 4
              : width >= 480
                  ? 3
                  : 2;

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: launchActions.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: OrbitSpacing.sm,
              mainAxisSpacing: OrbitSpacing.sm,
              childAspectRatio: 1.55,
            ),
            itemBuilder: (context, index) {
              final action = launchActions[index];
              return _QuickActionButton(
                action: action,
                onTap: () => onActionTap?.call(action),
              );
            },
          );
        },
      ),
    );
  }
}

class _QuickActionButton extends StatefulWidget {
  const _QuickActionButton({
    required this.action,
    required this.onTap,
  });

  final QuickActionItem action;
  final VoidCallback onTap;

  @override
  State<_QuickActionButton> createState() => _QuickActionButtonState();
}

class _QuickActionButtonState extends State<_QuickActionButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final action = widget.action;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Tooltip(
        message: action.tooltip ?? action.title,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: OrbitSpacing.borderRadiusMd,
            hoverColor: OrbitColors.surfaceSubdued.withValues(alpha: 0.8),
            child: Container(
              padding: const EdgeInsets.all(OrbitSpacing.sm),
              decoration: BoxDecoration(
                color: _isHovered
                    ? OrbitColors.surfaceSubdued
                    : OrbitColors.surface,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(
                  color: _isHovered
                      ? action.accentColor.withValues(alpha: 0.5)
                      : (action.isM03Handoff
                          ? OrbitColors.muniraViolet.withValues(alpha: 0.3)
                          : OrbitColors.border),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: action.accentColor.withValues(alpha: 0.12),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                        ),
                        child: Icon(action.icon, size: 15, color: action.accentColor),
                      ),
                      if (action.badgeLabel != null)
                        Flexible(
                          child: OrbitBadge(
                            label: action.badgeLabel!,
                            variant: action.badgeVariant,
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          ),
                        ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          action.title,
                          style: OrbitTypography.bodySmall(
                            color: OrbitColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        action.isM03Handoff ? Icons.open_in_new_rounded : Icons.arrow_forward_rounded,
                        size: 13,
                        color: _isHovered ? action.accentColor : OrbitColors.textMuted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
