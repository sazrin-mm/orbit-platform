import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/dashboard_data.dart';

/// Interactive management preview card for Session Scheduling & Appointment Readiness (FLM-001 / DEC-404).
class SessionSchedulingCard extends StatelessWidget {
  const SessionSchedulingCard({
    super.key,
    required this.items,
    required this.activeFilter,
    required this.onFilterChanged,
    required this.onAssignOwner,
    required this.onLaunchWorkspace,
  });

  final List<SessionSchedulingItem> items;
  final String activeFilter;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<SessionSchedulingItem> onAssignOwner;
  final ValueChanged<SessionSchedulingItem> onLaunchWorkspace;

  @override
  Widget build(BuildContext context) {
    final totalCount = items.length;
    final clashCount = items.where((i) => i.hasClash).length;
    final notStarted = items.where((i) => i.schedulingStatus.contains('Not Started')).length;
    final assigned = items.where((i) => i.primaryOwner != 'Unassigned').length;
    final dateProposed = items.where((i) => i.tentativeDate != null).length;
    final panelPending = items.where((i) => i.schedulingStatus.contains('Panel')).length;
    final altDatesReceived = items.where((i) => i.alternativeDatesReceived > 0).length;
    final reschedulingReq = items.where((i) => i.schedulingStatus.contains('Rescheduling')).length;
    final dateAgreed = items.where((i) => i.schedulingStatus.contains('Agreed')).length;
    final packageReady = items.where((i) => i.appointmentPackageReleased).length;
    final apptReleased = items.where((i) => i.appointmentPackageReleased).length;
    final acceptancePending = items.where((i) => i.acceptanceStatus.contains('Pending')).length;
    final apptAccepted = items.where((i) => i.acceptanceStatus.contains('Accepted')).length;

    return OrbitCard(
      title: 'Session Scheduling & Appointment Readiness',
      subtitle: 'FLM-001 / DEC-404: Tentative date coordination, panel clashes & appointment acceptance',
      titleIcon: Icons.calendar_month_rounded,
      headerAction: OrbitBadge(
        label: '$totalCount Scheduling Cases',
        variant: clashCount > 0 ? OrbitBadgeVariant.critical : OrbitBadgeVariant.primary,
        showDot: clashCount > 0,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 11-Stage Status Counts Horizontal Stream
          _buildSchedulingStatusDeck(
            notStarted: notStarted,
            assigned: assigned,
            dateProposed: dateProposed,
            panelPending: panelPending,
            altDates: altDatesReceived,
            reschedulingReq: reschedulingReq,
            dateAgreed: dateAgreed,
            packageReady: packageReady,
            apptReleased: apptReleased,
            acceptancePending: acceptancePending,
            apptAccepted: apptAccepted,
          ),

          const SizedBox(height: OrbitSpacing.sm),

          // Action bar & filter chips
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: OrbitSpacing.xs,
            runSpacing: 4,
            children: [
              _buildFilterChips(context, clashCount, altDatesReceived),
              TextButton.icon(
                onPressed: () {
                  if (items.isNotEmpty) {
                    onLaunchWorkspace(items.first);
                  }
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  visualDensity: VisualDensity.compact,
                  foregroundColor: OrbitColors.blueHorizon,
                ),
                icon: const Icon(Icons.event_available_rounded, size: 13),
                label: const Text('Open Scheduling Workspace', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.sm),

          // Priority / Upcoming Scheduling Cases Preview
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusMd,
              ),
              child: Text(
                'No scheduling cases matching "$activeFilter".',
                style: OrbitTypography.body(color: OrbitColors.textMuted),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length > 3 ? 3 : items.length, // top priority preview
              separatorBuilder: (context, index) => const SizedBox(height: OrbitSpacing.xs + 2),
              itemBuilder: (context, index) {
                final item = items[index];
                return _SessionPriorityCaseTile(
                  item: item,
                  onAssign: () => onAssignOwner(item),
                  onLaunch: () => onLaunchWorkspace(item),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSchedulingStatusDeck({
    required int notStarted,
    required int assigned,
    required int dateProposed,
    required int panelPending,
    required int altDates,
    required int reschedulingReq,
    required int dateAgreed,
    required int packageReady,
    required int apptReleased,
    required int acceptancePending,
    required int apptAccepted,
  }) {
    final statusList = [
      _StatusChip(label: 'Not Started', count: notStarted, color: OrbitColors.textMuted),
      _StatusChip(label: 'Assigned', count: assigned, color: OrbitColors.blueHorizon),
      _StatusChip(label: 'Date Proposed', count: dateProposed, color: OrbitColors.tealIlluminate),
      _StatusChip(label: 'Panel Pending', count: panelPending, color: OrbitColors.warning),
      _StatusChip(label: 'Alt Dates', count: altDates, color: altDates > 0 ? OrbitColors.sky : OrbitColors.textMuted),
      _StatusChip(label: 'Rescheduling Required', count: reschedulingReq, color: reschedulingReq > 0 ? OrbitColors.critical : OrbitColors.textMuted),
      _StatusChip(label: 'Date Agreed', count: dateAgreed, color: OrbitColors.success),
      _StatusChip(label: 'Package Ready', count: packageReady, color: OrbitColors.blueHorizon),
      _StatusChip(label: 'Appt Released', count: apptReleased, color: OrbitColors.tealIlluminate),
      _StatusChip(label: 'Acceptance Pending', count: acceptancePending, color: acceptancePending > 0 ? OrbitColors.warning : OrbitColors.textMuted),
      _StatusChip(label: 'Appt Accepted', count: apptAccepted, color: OrbitColors.success),
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: statusList.map((s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
        decoration: BoxDecoration(
          color: s.color.withValues(alpha: 0.08),
          borderRadius: OrbitSpacing.borderRadiusSm,
          border: Border.all(color: s.color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${s.count}',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: s.color),
            ),
            const SizedBox(width: 4),
            Text(
              s.label,
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary),
            ),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildFilterChips(BuildContext context, int clashCount, int altDatesCount) {
    final filters = ['All', 'Action Required', 'Date Agreed', 'Alternative Dates'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = activeFilter == filter;
          String label = filter;
          if (filter == 'Action Required' && clashCount > 0) {
            label = 'Action Required ($clashCount)';
          } else if (filter == 'Alternative Dates' && altDatesCount > 0) {
            label = 'Alt Dates ($altDatesCount)';
          }

          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilterChip(
              label: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                  color: isSelected
                      ? (filter == 'Action Required' ? OrbitColors.critical : OrbitColors.blueHorizon)
                      : OrbitColors.textSecondary,
                ),
              ),
              selected: isSelected,
              onSelected: (_) => onFilterChanged(filter),
              selectedColor: filter == 'Action Required'
                  ? OrbitColors.critical.withValues(alpha: 0.15)
                  : OrbitColors.blueHorizon.withValues(alpha: 0.12),
              checkmarkColor: filter == 'Action Required' ? OrbitColors.critical : OrbitColors.blueHorizon,
              backgroundColor: OrbitColors.surfaceSubdued,
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: OrbitSpacing.borderRadiusFull,
                side: BorderSide(
                  color: isSelected
                      ? (filter == 'Action Required' ? OrbitColors.critical : OrbitColors.blueHorizon)
                      : OrbitColors.border,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StatusChip {
  const _StatusChip({required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;
}

class _SessionPriorityCaseTile extends StatelessWidget {
  const _SessionPriorityCaseTile({
    required this.item,
    required this.onAssign,
    required this.onLaunch,
  });

  final SessionSchedulingItem item;
  final VoidCallback onAssign;
  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: item.hasClash
              ? OrbitColors.critical.withValues(alpha: 0.4)
              : OrbitColors.border,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Candidate Name & PD/Viva Tag
          Row(
            children: [
              Expanded(
                flex: 6,
                child: Text(
                  '${item.candidateName} • ${item.candidateId}',
                  style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: item.sessionType.contains('Viva')
                        ? OrbitColors.muniraViolet.withValues(alpha: 0.15)
                        : OrbitColors.blueHorizon.withValues(alpha: 0.15),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                  ),
                  child: Text(
                    item.sessionType,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: item.sessionType.contains('Viva')
                          ? OrbitColors.muniraViolet
                          : OrbitColors.blueHorizon,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 2),

          // Row 2: Programme
          Text(
            item.programme,
            style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 4),

          // Row 3: Tentative Date, Status Badge & Primary Owner
          Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 12,
                color: item.tentativeDate != null ? OrbitColors.textPrimary : OrbitColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${item.tentativeDate ?? "Date not proposed"} • ${item.primaryOwner}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: item.tentativeDate != null ? FontWeight.w600 : FontWeight.normal,
                    color: item.tentativeDate != null ? OrbitColors.textPrimary : OrbitColors.textMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: OrbitBadge(
                  label: item.schedulingStatus,
                  variant: item.schedulingStatusVariant,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                ),
              ),
            ],
          ),

          // Clash / Alternative Date Alerts
          if (item.hasClash || item.alternativeDatesReceived > 0) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: item.hasClash
                    ? OrbitColors.critical.withValues(alpha: 0.08)
                    : OrbitColors.blueHorizon.withValues(alpha: 0.08),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(
                  color: item.hasClash
                      ? OrbitColors.critical.withValues(alpha: 0.25)
                      : OrbitColors.blueHorizon.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    item.hasClash ? Icons.error_outline_rounded : Icons.date_range_rounded,
                    size: 12,
                    color: item.hasClash ? OrbitColors.critical : OrbitColors.blueHorizon,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      item.hasClash
                          ? (item.clashDetails ?? 'Schedule clash detected')
                          : '${item.alternativeDatesReceived} alt date(s) received',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: item.hasClash ? OrbitColors.critical : OrbitColors.blueHorizon,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: onLaunch,
                    child: Text(
                      'Resolve →',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: item.hasClash ? OrbitColors.critical : OrbitColors.blueHorizon,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 4),

          // Row 4: Panel / Appointment Status & Action Row
          Row(
            children: [
              Expanded(
                child: Text(
                  'Panel / Appt: ${item.acceptanceStatus}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: item.acceptanceStatusVariant == OrbitBadgeVariant.success
                        ? OrbitColors.success
                        : (item.acceptanceStatusVariant == OrbitBadgeVariant.warning
                            ? OrbitColors.warning
                            : OrbitColors.textSecondary),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: onAssign,
                child: const Text('Assign', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon)),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: onLaunch,
                child: const Text('Workspace →', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
