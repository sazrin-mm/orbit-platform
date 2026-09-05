import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';

/// Tab 9 of Application Case Workspace: Visual Lifecycle Timeline Audit Trail.
class CaseTimelineTab extends StatelessWidget {
  const CaseTimelineTab({
    super.key,
    required this.application,
  });

  final ApplicationCase application;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrbitCard(
            title: 'Application Lifecycle Journey & Governance Audit Trail',
            subtitle: 'Chronological timeline of submissions, reviews, endorsements and administrative milestones',
            titleIcon: Icons.timeline_rounded,
            headerAction: OrbitBadge(
              label: '${application.timeline.length} Events Logged',
              variant: OrbitBadgeVariant.primary,
            ),
            child: application.timeline.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(OrbitSpacing.xl),
                    alignment: Alignment.center,
                    child: Text(
                      'No timeline milestones recorded.',
                      style: OrbitTypography.body(color: OrbitColors.textMuted),
                    ),
                  )
                : Column(
                    children: [
                      for (int i = 0; i < application.timeline.length; i++)
                        _buildTimelineItem(
                          event: application.timeline[i],
                          isLast: i == application.timeline.length - 1,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required TimelineEvent event,
    required bool isLast,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Dot and Vertical Line
        Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: event.isKeyMilestone
                    ? OrbitColors.success.withValues(alpha: 0.15)
                    : OrbitColors.blueHorizon.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: event.isKeyMilestone ? OrbitColors.success : OrbitColors.blueHorizon,
                  width: 2,
                ),
              ),
              child: Icon(
                event.isKeyMilestone ? Icons.check_rounded : Icons.radio_button_checked,
                size: 14,
                color: event.isKeyMilestone ? OrbitColors.success : OrbitColors.blueHorizon,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 48,
                color: OrbitColors.border,
              ),
          ],
        ),
        const SizedBox(width: OrbitSpacing.md),

        // Right Column: Milestone Card
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: OrbitSpacing.md),
            child: Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: event.isKeyMilestone ? OrbitColors.successLight : Colors.white,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(
                  color: event.isKeyMilestone ? OrbitColors.successBorder : OrbitColors.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        event.title,
                        style: OrbitTypography.tableCell(isBold: true).copyWith(
                          color: event.isKeyMilestone ? OrbitColors.success : OrbitColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        event.timestamp,
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.description,
                    style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.person_outline, size: 12, color: OrbitColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        '${event.actor} · ${event.actorRole}',
                        style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w500),
                      ),
                      const Spacer(),
                      OrbitBadge(
                        label: event.stage.label,
                        variant: event.stage.badgeVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
