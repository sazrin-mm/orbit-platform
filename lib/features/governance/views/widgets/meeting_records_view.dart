import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/presentation_window_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';

/// Meeting Records Tab: Cycle-level meeting record archive, attendance & minutes status.
class MeetingRecordsView extends StatelessWidget {
  const MeetingRecordsView({
    super.key,
    required this.viewModel,
  });

  final GovernanceViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final records = viewModel.meetingRecords;

    return OrbitCard(
      title: 'Committee Meeting Records & Minutes Archive',
      subtitle: 'Official record of postgraduate governance meetings, finalised paper bundles, and secretariat recordings',
      titleIcon: Icons.folder_open_rounded,
      headerAction: OrbitBadge(
        label: '${records.length} Cycles Archived',
        variant: OrbitBadgeVariant.primary,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: records.length,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final record = records[index];
          final isCompleted = record.meetingStatus == 'Completed';

          return Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: record.committee == CommitteeType.pgc
                        ? OrbitColors.blueHorizon.withValues(alpha: 0.12)
                        : OrbitColors.muniraViolet.withValues(alpha: 0.12),
                    borderRadius: OrbitSpacing.borderRadiusMd,
                  ),
                  child: Icon(
                    record.committee == CommitteeType.pgc ? Icons.account_balance_outlined : Icons.gavel_rounded,
                    size: 22,
                    color: record.committee == CommitteeType.pgc ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                  ),
                ),
                const SizedBox(width: OrbitSpacing.md),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(record.cycleCode, style: OrbitTypography.bodySmall(fontWeight: FontWeight.w800)),
                          const SizedBox(width: 6),
                          OrbitBadge(
                            label: record.meetingStatus,
                            variant: isCompleted ? OrbitBadgeVariant.success : OrbitBadgeVariant.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.event_available_rounded, size: 12, color: OrbitColors.blueHorizon),
                          const SizedBox(width: 4),
                          Text('${record.meetingDate} (${record.meetingTime})', style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('Recorder: ${record.authorisedRecorder}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Agenda Version: ${record.agendaVersion} • Bundle Version: ${record.paperBundleVersion}',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Total Cases: ${record.totalCases} • Decisions Completed: ${record.decisionsCompleted}',
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Minutes Status: ${record.minutesStatus}',
                        style: const TextStyle(fontSize: 10.5, color: OrbitColors.tealIlluminate, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        PresentationWindowService.openPresentationWindow(
                          context,
                          type: 'minutes',
                          documentId: record.cycleId,
                          cycleCode: record.cycleCode,
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: OrbitColors.blueHorizon,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.tv_rounded, size: 13),
                      label: const Text('Present Record', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 6),
                    ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Opening meeting archive for ${record.cycleCode}')),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.description_outlined, size: 13),
                      label: const Text('View Archive', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
