import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';

/// Prominent Committee Cycle Selector supporting PGC and MJPAU meeting cycles.
class CommitteeCycleSelector extends StatelessWidget {
  const CommitteeCycleSelector({
    super.key,
    required this.cycles,
    required this.selectedCycleId,
    required this.onCycleSelected,
    required this.onOpenPgcWorkspace,
    required this.onOpenMjpauWorkspace,
  });

  final List<CommitteeCycle> cycles;
  final String selectedCycleId;
  final ValueChanged<String> onCycleSelected;
  final VoidCallback onOpenPgcWorkspace;
  final VoidCallback onOpenMjpauWorkspace;

  @override
  Widget build(BuildContext context) {
    final activeCycle = cycles.firstWhere(
      (c) => c.id == selectedCycleId,
      orElse: () => cycles.first,
    );

    return OrbitCard(
      title: 'Committee Cycle Selector & Meeting Deck',
      subtitle: 'Official postgraduate governance meeting cycles, agenda readiness & deliberation status',
      titleIcon: Icons.calendar_month_rounded,
      headerAction: OrbitBadge(
        label: activeCycle.status.label,
        variant: activeCycle.status.badgeVariant,
        showDot: activeCycle.status == CycleLifecycleStatus.meetingScheduled,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cycle Selector Tabs / Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: cycles.map((cycle) {
                final isSelected = cycle.id == selectedCycleId;
                final isPgc = cycle.committee == CommitteeType.pgc;

                return Padding(
                  padding: const EdgeInsets.only(right: OrbitSpacing.sm),
                  child: ChoiceChip(
                    avatar: Icon(
                      isPgc ? Icons.account_balance_outlined : Icons.gavel_rounded,
                      size: 16,
                      color: isSelected
                          ? OrbitColors.blueHorizon
                          : (isPgc ? OrbitColors.blueHorizon : OrbitColors.muniraViolet),
                    ),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          GovernanceMeetingHelper.formatMeetingTitle(cycle.committee, cycle.cycleCode),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        OrbitBadge(
                          label: '${cycle.caseCount}',
                          variant: isSelected ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
                        ),
                      ],
                    ),
                    selected: isSelected,
                    onSelected: (_) => onCycleSelected(cycle.id),
                    selectedColor: OrbitColors.blueHorizon.withValues(alpha: 0.12),
                    backgroundColor: OrbitColors.surfaceSubdued,
                    side: BorderSide(
                      color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusMd),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Active Cycle Detail Metadata Grid
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 1150;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: Meeting Date, Time, Venue
                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  GovernanceMeetingHelper.formatMeetingTitle(activeCycle.committee, activeCycle.cycleCode),
                                  style: OrbitTypography.body(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  activeCycle.committee.label,
                                  style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 4,
                                  children: [
                                    const Icon(Icons.event_available_rounded, size: 13, color: OrbitColors.blueHorizon),
                                    Text(
                                      activeCycle.meetingDate,
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      '(${activeCycle.meetingTime})',
                                      style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_outlined, size: 13, color: OrbitColors.textMuted),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        activeCycle.venue,
                                        style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeCycle.cycleCode,
                            style: OrbitTypography.body(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            activeCycle.committee.label,
                            style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              const Icon(Icons.event_available_rounded, size: 13, color: OrbitColors.blueHorizon),
                              Text(
                                activeCycle.meetingDate,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '(${activeCycle.meetingTime})',
                                style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 13, color: OrbitColors.textMuted),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  activeCycle.venue,
                                  style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                    const Divider(height: OrbitSpacing.lg, color: OrbitColors.border),

                    // Row 2: Status metrics (Agenda, Bundle, Decisions, Owner)
                    if (isDesktop)
                      Row(
                        children: [
                          Expanded(child: _buildMetricBlock('Agenda Status', activeCycle.agendaStatus, Icons.view_headline_rounded, OrbitColors.blueHorizon)),
                          Expanded(child: _buildMetricBlock('Master Bundle', activeCycle.paperBundleStatus, Icons.folder_zip_outlined, OrbitColors.tealIlluminate)),
                          Expanded(child: _buildMetricBlock('Decision Progress', activeCycle.decisionCompletionStatus, Icons.how_to_reg_outlined, OrbitColors.warning)),
                          Expanded(child: _buildMetricBlock('Cycle Owner / Secretariat', activeCycle.secretariat, Icons.person_outline_rounded, OrbitColors.textPrimary)),
                        ],
                      )
                    else
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          _buildMetricBlock('Agenda Status', activeCycle.agendaStatus, Icons.view_headline_rounded, OrbitColors.blueHorizon),
                          _buildMetricBlock('Master Bundle', activeCycle.paperBundleStatus, Icons.folder_zip_outlined, OrbitColors.tealIlluminate),
                          _buildMetricBlock('Decision Progress', activeCycle.decisionCompletionStatus, Icons.how_to_reg_outlined, OrbitColors.warning),
                          _buildMetricBlock('Cycle Owner / Secretariat', activeCycle.secretariat, Icons.person_outline_rounded, OrbitColors.textPrimary),
                        ],
                      ),

                    const SizedBox(height: OrbitSpacing.md),

                    // Action buttons (Google Meet + Open Workspace)
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            if (activeCycle.committee == CommitteeType.pgc) {
                              onOpenPgcWorkspace();
                            } else {
                              onOpenMjpauWorkspace();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.blueHorizon,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: Icon(
                            activeCycle.committee == CommitteeType.pgc ? Icons.account_balance_outlined : Icons.gavel_rounded,
                            size: 14,
                          ),
                          label: Text(
                            activeCycle.committee == CommitteeType.pgc
                                ? 'Open PGC Cycle Workspace →'
                                : 'Open MJPAU Cycle Workspace →',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Google Meet Room (${activeCycle.googleMeetUrl}) simulated.'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            visualDensity: VisualDensity.compact,
                            foregroundColor: OrbitColors.blueHorizon,
                          ),
                          icon: const Icon(Icons.videocam_rounded, size: 14),
                          label: const Text('Launch Google Meet Room', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBlock(String label, String value, IconData icon, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: accent),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
