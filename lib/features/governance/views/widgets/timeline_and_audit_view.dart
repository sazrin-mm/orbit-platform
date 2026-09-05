import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../view_models/governance_view_model.dart';

/// Timeline & Audit Tab: Chronological governance audit trail (DEC-403).
class TimelineAndAuditView extends StatelessWidget {
  const TimelineAndAuditView({
    super.key,
    required this.viewModel,
  });

  final GovernanceViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final events = viewModel.timelineEvents;

    return OrbitCard(
      title: 'Governance Timeline & Audit Trail (DEC-403)',
      subtitle: 'Auditable record of key governance events: Staging → Paper Locked → Meeting → Decision → Operational Handoff',
      titleIcon: Icons.history_edu_rounded,
      headerAction: OrbitBadge(
        label: '${events.length} Major Milestones Logged',
        variant: OrbitBadgeVariant.secondary,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Following DEC-403, routine drafts autosave silently; the audit trail tracks formal governance actions, locked snapshots, and decision records.',
            style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: OrbitSpacing.md),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: events.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final evt = events[index];

              return Container(
                padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: evt.badgeVariant == OrbitBadgeVariant.success
                            ? OrbitColors.success.withValues(alpha: 0.12)
                            : OrbitColors.blueHorizon.withValues(alpha: 0.12),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                      ),
                      child: Icon(
                        evt.eventType == 'handoff'
                            ? Icons.output_rounded
                            : (evt.eventType == 'decision'
                                ? Icons.how_to_reg_rounded
                                : (evt.eventType == 'paper_lock' ? Icons.lock_clock_rounded : Icons.timeline_rounded)),
                        size: 16,
                        color: evt.badgeVariant == OrbitBadgeVariant.success ? OrbitColors.success : OrbitColors.blueHorizon,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(evt.title, style: OrbitTypography.bodySmall(fontWeight: FontWeight.w800)),
                              Text(evt.timestamp, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(evt.description, style: const TextStyle(fontSize: 11, color: OrbitColors.textPrimary)),
                          const SizedBox(height: 2),
                          Text('Actor: ${evt.actor}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
