import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/dashboard_data.dart';

/// Interactive management preview card for Post-MJPAU Approved Operational Handoffs (Revision 06A).
class MjpauApprovedHandoffCard extends StatelessWidget {
  const MjpauApprovedHandoffCard({
    super.key,
    required this.items,
    required this.activeFilter,
    required this.onFilterChanged,
    required this.onAssignItem,
    required this.onLaunchCase,
    required this.onViewFullQueue,
  });

  final List<MjpauApprovedHandoffItem> items;
  final String activeFilter;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<MjpauApprovedHandoffItem> onAssignItem;
  final ValueChanged<MjpauApprovedHandoffItem> onLaunchCase;
  final VoidCallback onViewFullQueue;

  @override
  Widget build(BuildContext context) {
    final totalCount = items.length;
    final unassignedCount = items.where((i) => i.primaryOwner == 'Unassigned').length;
    final assignedCount = items.where((i) => i.primaryOwner != 'Unassigned').length;
    final schedulingReqCount = items.where((i) => i.schedulingRequired).length;
    final packageReadyCount = items.where((i) => i.packageReady).length;
    final overdueCount = items.where((i) => i.isOverdue).length;

    return OrbitCard(
      title: 'MJPAU Approved — Operational Handoff',
      subtitle: 'Postgraduate committee endorsements awaiting OUMGC operational execution & issuance',
      titleIcon: Icons.verified_user_rounded,
      headerAction: OrbitBadge(
        label: '$totalCount Approved Cases',
        variant: overdueCount > 0 ? OrbitBadgeVariant.critical : OrbitBadgeVariant.success,
        showDot: overdueCount > 0,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Management Metrics Counters Deck
          _buildMetricsDeck(
            total: totalCount,
            unassigned: unassignedCount,
            assigned: assignedCount,
            schedulingReq: schedulingReqCount,
            packageReady: packageReadyCount,
            overdue: overdueCount,
          ),

          const SizedBox(height: OrbitSpacing.sm),

          // Action bar & filter chips
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: OrbitSpacing.xs,
            runSpacing: 4,
            children: [
              _buildFilterChips(context, overdueCount),
              TextButton.icon(
                onPressed: onViewFullQueue,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  visualDensity: VisualDensity.compact,
                  foregroundColor: OrbitColors.blueHorizon,
                ),
                icon: const Icon(Icons.list_alt_rounded, size: 13),
                label: const Text('View Approved Work Queue', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.sm),

          // Priority Cases Preview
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
                'No approved cases matching "$activeFilter".',
                style: OrbitTypography.body(color: OrbitColors.textMuted),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length > 3 ? 3 : items.length, // priority preview of top cases
              separatorBuilder: (context, index) => const SizedBox(height: OrbitSpacing.xs + 2),
              itemBuilder: (context, index) {
                final item = items[index];
                return _MjpauPriorityCaseTile(
                  item: item,
                  onAssign: () => onAssignItem(item),
                  onLaunch: () => onLaunchCase(item),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildMetricsDeck({
    required int total,
    required int unassigned,
    required int assigned,
    required int schedulingReq,
    required int packageReady,
    required int overdue,
  }) {
    final metrics = [
      _MetricChip(label: 'Total Awaiting', count: total, color: OrbitColors.blueHorizon),
      _MetricChip(label: 'Unassigned', count: unassigned, color: unassigned > 0 ? OrbitColors.warning : OrbitColors.textMuted),
      _MetricChip(label: 'Assigned', count: assigned, color: OrbitColors.tealIlluminate),
      _MetricChip(label: 'Scheduling Req', count: schedulingReq, color: OrbitColors.sky),
      _MetricChip(label: 'Package Ready', count: packageReady, color: OrbitColors.success),
      _MetricChip(label: 'Overdue / Escalation', count: overdue, color: overdue > 0 ? OrbitColors.critical : OrbitColors.textMuted),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: metrics.map((m) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: m.color.withValues(alpha: 0.08),
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: m.color.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${m.count}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: m.color),
                ),
                const SizedBox(width: 4),
                Text(
                  m.label,
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary),
                ),
              ],
            ),
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context, int overdueCount) {
    final filters = ['All', 'Unassigned', 'Scheduling Required', 'Package Ready', 'Overdue'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = activeFilter == filter;
          String label = filter;
          if (filter == 'Overdue' && overdueCount > 0) {
            label = 'Overdue ($overdueCount)';
          }

          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilterChip(
              label: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                  color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textSecondary,
                ),
              ),
              selected: isSelected,
              onSelected: (_) => onFilterChanged(filter),
              selectedColor: OrbitColors.blueHorizon.withValues(alpha: 0.12),
              checkmarkColor: OrbitColors.blueHorizon,
              backgroundColor: OrbitColors.surfaceSubdued,
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: OrbitSpacing.borderRadiusFull,
                side: BorderSide(
                  color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MetricChip {
  const _MetricChip({required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;
}

class _MjpauPriorityCaseTile extends StatelessWidget {
  const _MjpauPriorityCaseTile({
    required this.item,
    required this.onAssign,
    required this.onLaunch,
  });

  final MjpauApprovedHandoffItem item;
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
          color: item.isOverdue
              ? OrbitColors.critical.withValues(alpha: 0.35)
              : OrbitColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Candidate Name, ID, Approval Type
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
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: OrbitColors.blueHorizon.withValues(alpha: 0.12),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                  ),
                  child: Text(
                    item.approvalType,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 2),

          // Row 2: Programme & Faculty
          Text(
            '${item.programme} (${item.faculty})',
            style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 4),

          // Row 3: Stage, Waiting With, Age, and Owner
          Row(
            children: [
              Expanded(
                child: Text(
                  'Stage: ${item.operationalStage} • Age: ${item.elapsedDays}d • ${item.primaryOwner}',
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: OrbitColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (item.isOverdue) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: OrbitColors.critical.withValues(alpha: 0.15),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
                  ),
                  child: const Text(
                    'Overdue',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: OrbitColors.critical),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 4),

          // Row 4: Next Action & Action Links
          Row(
            children: [
              Expanded(
                child: Text(
                  'Next: ${item.nextAction}',
                  style: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: OrbitColors.textSecondary),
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
                child: const Text('Launch →', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
