import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/dashboard_data.dart';

/// Concise management monitor for autonomous system reminders and human-intervention escalations.
class ReminderEscalationMonitorCard extends StatelessWidget {
  const ReminderEscalationMonitorCard({
    super.key,
    required this.streams,
    required this.onInterveneStream,
  });

  final List<ReminderStreamItem> streams;
  final ValueChanged<ReminderStreamItem> onInterveneStream;

  @override
  Widget build(BuildContext context) {
    final totalActiveReminders = streams.fold(0, (sum, s) => sum + s.activeCount);
    final totalEscalations = streams.fold(0, (sum, s) => sum + s.escalationsCount);

    return OrbitCard(
      title: 'Reminder & Escalation Monitor',
      subtitle: 'System-automated cadence engines running autonomously — manual intervention for escalations only',
      titleIcon: Icons.notifications_active_rounded,
      headerAction: OrbitBadge(
        label: totalEscalations > 0
            ? '$totalEscalations Escalations • $totalActiveReminders Active'
            : '$totalActiveReminders Active Reminders',
        variant: totalEscalations > 0 ? OrbitBadgeVariant.warning : OrbitBadgeVariant.neutral,
        showDot: totalEscalations > 0,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner emphasizing automation principle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: OrbitSpacing.sm),
            decoration: BoxDecoration(
              color: OrbitColors.tealIlluminate.withValues(alpha: 0.08),
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.tealIlluminate.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Icon(Icons.bolt_rounded, size: 16, color: OrbitColors.tealIlluminate),
                const SizedBox(width: OrbitSpacing.xs),
                Expanded(
                  child: Text(
                    'Autonomous Cadence Active: ORBIT delivers routine reminders automatically. Staff intervention is triggered only for SLA breaches & escalations.',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Streams List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: streams.length,
            separatorBuilder: (context, index) => const SizedBox(height: OrbitSpacing.xs + 2),
            itemBuilder: (context, index) {
              final stream = streams[index];
              return _ReminderStreamTile(
                stream: stream,
                onIntervene: () => onInterveneStream(stream),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReminderStreamTile extends StatelessWidget {
  const _ReminderStreamTile({
    required this.stream,
    required this.onIntervene,
  });

  final ReminderStreamItem stream;
  final VoidCallback onIntervene;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: stream.requiresManualIntervention
              ? OrbitColors.warning.withValues(alpha: 0.35)
              : OrbitColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stream Icon & Badge
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: stream.requiresManualIntervention
                  ? OrbitColors.warning.withValues(alpha: 0.15)
                  : OrbitColors.blueHorizon.withValues(alpha: 0.12),
              borderRadius: OrbitSpacing.borderRadiusSm,
            ),
            child: Icon(
              stream.requiresManualIntervention ? Icons.error_outline_rounded : Icons.schedule_rounded,
              size: 15,
              color: stream.requiresManualIntervention ? OrbitColors.warning : OrbitColors.blueHorizon,
            ),
          ),
          const SizedBox(width: OrbitSpacing.sm),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Row 1: Stream title and count
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        stream.streamTitle,
                        style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: OrbitColors.surface,
                        borderRadius: OrbitSpacing.borderRadiusSm,
                        border: Border.all(color: OrbitColors.border),
                      ),
                      child: Text(
                        '${stream.activeCount} active',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                // Row 2: Status badge
                Align(
                  alignment: Alignment.centerLeft,
                  child: OrbitBadge(
                    label: stream.statusLabel,
                    variant: stream.statusVariant,
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  ),
                ),
                const SizedBox(height: 3),
                // Row 3: Next dispatch due and intervention button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        stream.nextDueText,
                        style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (stream.requiresManualIntervention) ...[
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: onIntervene,
                        child: Text(
                          'Triage (${stream.escalationsCount}) →',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: OrbitColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
