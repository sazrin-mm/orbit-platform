import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_attention_tile.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/dashboard_data.dart';

/// Actionable Attention Required section enhanced with the Reminder & Escalation Monitor (Revision 06A).
class AttentionSection extends StatefulWidget {
  const AttentionSection({
    super.key,
    required this.items,
    this.reminderStreams = const [],
    this.onItemTap,
    this.onInterveneStream,
  });

  final List<AttentionItem> items;
  final List<ReminderStreamItem> reminderStreams;
  final ValueChanged<AttentionItem>? onItemTap;
  final ValueChanged<ReminderStreamItem>? onInterveneStream;

  @override
  State<AttentionSection> createState() => _AttentionSectionState();
}

class _AttentionSectionState extends State<AttentionSection> {
  bool _isReminderExpanded = true;

  @override
  Widget build(BuildContext context) {
    final totalActionableCases = widget.items.fold(0, (sum, item) => sum + item.count);
    final totalEscalations = widget.reminderStreams.fold(0, (sum, s) => sum + s.escalationsCount);
    final totalActiveReminders = widget.reminderStreams.fold(0, (sum, s) => sum + s.activeCount);

    return OrbitCard(
      title: 'Attention Required',
      subtitle: 'Critical blockers, overdue reports and candidate risks',
      titleIcon: Icons.warning_amber_rounded,
      headerAction: OrbitBadge(
        label: '$totalActionableCases Actionable Cases',
        variant: OrbitBadgeVariant.critical,
        showDot: true,
      ),
      highlightTopBorder: true,
      highlightColor: OrbitColors.critical,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Actionable Attention Tiles Grid / List
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 550;

              if (isWide) {
                return Wrap(
                  spacing: OrbitSpacing.md,
                  runSpacing: OrbitSpacing.sm,
                  children: widget.items.map((item) {
                    final itemWidth = (constraints.maxWidth - OrbitSpacing.md) / 2 - 1;
                    return SizedBox(
                      width: itemWidth,
                      child: OrbitAttentionTile(
                        title: item.title,
                        count: item.count,
                        badgeVariant: item.badgeVariant,
                        icon: item.icon,
                        onTap: () {
                          if (widget.onItemTap != null) {
                            widget.onItemTap!(item);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Opening triage queue for ${item.title} (${item.count} cases)'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),
                    );
                  }).toList(),
                );
              }

              return Column(
                children: widget.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: OrbitSpacing.xs + 2),
                    child: OrbitAttentionTile(
                      title: item.title,
                      count: item.count,
                      badgeVariant: item.badgeVariant,
                      icon: item.icon,
                      onTap: () {
                        if (widget.onItemTap != null) {
                          widget.onItemTap!(item);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Opening triage queue for ${item.title} (${item.count} cases)'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),

          if (widget.reminderStreams.isNotEmpty) ...[
            const SizedBox(height: OrbitSpacing.md),
            const Divider(color: OrbitColors.border, height: 1),
            const SizedBox(height: OrbitSpacing.sm),

            // Secondary Subsection Header / Expandable Control: Reminder & Escalation Monitor
            InkWell(
              onTap: () => setState(() => _isReminderExpanded = !_isReminderExpanded),
              borderRadius: OrbitSpacing.borderRadiusSm,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: OrbitColors.blueHorizon.withValues(alpha: 0.12),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                      ),
                      child: const Icon(Icons.notifications_active_rounded, size: 14, color: OrbitColors.blueHorizon),
                    ),
                    const SizedBox(width: OrbitSpacing.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 2,
                            children: [
                              Text(
                                'Reminder & Escalation Monitor',
                                style: OrbitTypography.bodySmall(
                                  color: OrbitColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: totalEscalations > 0
                                      ? OrbitColors.warning.withValues(alpha: 0.15)
                                      : OrbitColors.surfaceSubdued,
                                  borderRadius: OrbitSpacing.borderRadiusFull,
                                ),
                                child: Text(
                                  '$totalEscalations Escalations • $totalActiveReminders Active',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: totalEscalations > 0 ? OrbitColors.warning : OrbitColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Autonomous cadence engine (T-14d, T-7d, T-3d) — Manager intervenes on escalations only',
                            style: TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _isReminderExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: OrbitColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),

            // Expanded Reminder Streams
            if (_isReminderExpanded) ...[
              const SizedBox(height: OrbitSpacing.xs),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.reminderStreams.length,
                separatorBuilder: (context, index) => const SizedBox(height: 4),
                itemBuilder: (context, index) {
                  final stream = widget.reminderStreams[index];
                  return _ReminderStreamTile(
                    stream: stream,
                    onIntervene: () {
                      if (widget.onInterveneStream != null) {
                        widget.onInterveneStream!(stream);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Opening escalation triage for ${stream.streamTitle}'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ],
          ],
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
    final hasEscalation = stream.escalationsCount > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sm, vertical: 6),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(
          color: hasEscalation ? OrbitColors.warning.withValues(alpha: 0.35) : OrbitColors.border,
        ),
      ),
      child: Row(
        children: [
          // Left: Stream Title and Next Due
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${stream.streamTitle} (${stream.activeCount} active)',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  stream.nextDueText,
                  style: const TextStyle(fontSize: 9.5, color: OrbitColors.textMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // Right: Status Badge & Optional Escalation Trigger
          if (hasEscalation)
            InkWell(
              onTap: onIntervene,
              borderRadius: OrbitSpacing.borderRadiusSm,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: OrbitColors.warning.withValues(alpha: 0.15),
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.warning.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.priority_high_rounded, size: 10, color: OrbitColors.warning),
                    const SizedBox(width: 2),
                    Text(
                      '${stream.escalationsCount} Escalation${stream.escalationsCount > 1 ? 's' : ''}',
                      style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: OrbitColors.warning),
                    ),
                  ],
                ),
              ),
            )
          else
            OrbitBadge(
              label: stream.statusLabel,
              variant: stream.statusVariant,
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            ),
        ],
      ),
    );
  }
}
