import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import 'committee_cycle_selector.dart';

/// Overview tab: 7-stage Governance Command View, Cycle Selector, and Governance Exception alerts.
class GovernanceCommandOverview extends StatelessWidget {
  const GovernanceCommandOverview({
    super.key,
    required this.viewModel,
    required this.onNavigateToTab,
  });

  final GovernanceViewModel viewModel;
  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 7-Stage Governance Lifecycle Pipeline Summary (Matches M01 100%)
        _buildLifecyclePipelineMatrix(context),

        const SizedBox(height: OrbitSpacing.lg),

        // Prominent Committee Cycle Selector
        CommitteeCycleSelector(
          cycles: viewModel.cycles,
          selectedCycleId: viewModel.selectedCycleId,
          onCycleSelected: viewModel.selectCycle,
          onOpenPgcWorkspace: () => onNavigateToTab(1),
          onOpenMjpauWorkspace: () => onNavigateToTab(2),
        ),

        const SizedBox(height: OrbitSpacing.lg),

        // Governance Operational Alerts & Quick Insights Grid
        _buildGovernanceAlertsRow(context),
      ],
    );
  }

  Widget _buildLifecyclePipelineMatrix(BuildContext context) {
    final stageCounts = viewModel.stageCounts;

    final stages = [
      _StageData(GovernanceStage.readyForPgc, stageCounts[GovernanceStage.readyForPgc] ?? 0, 'From M02 verification', 1),
      _StageData(GovernanceStage.pgcScheduled, stageCounts[GovernanceStage.pgcScheduled] ?? 0, 'Active agenda bundle', 1),
      _StageData(GovernanceStage.pgcDecisionPending, stageCounts[GovernanceStage.pgcDecisionPending] ?? 0, 'Post-meeting record', 1),
      _StageData(GovernanceStage.readyForMjpau, stageCounts[GovernanceStage.readyForMjpau] ?? 0, 'PGC snapshot locked', 2),
      _StageData(GovernanceStage.mjpauScheduled, stageCounts[GovernanceStage.mjpauScheduled] ?? 0, 'MJPAU submission cycle staged', 2),
      _StageData(GovernanceStage.mjpauDecisionPending, stageCounts[GovernanceStage.mjpauDecisionPending] ?? 0, 'Deliberation complete', 2),
      _StageData(GovernanceStage.mjpauApprovedAwaitingExecution, stageCounts[GovernanceStage.mjpauApprovedAwaitingExecution] ?? 0, 'M01 handoff queue', 4),
    ];

    return OrbitCard(
      title: 'Governance & Execution Pipeline Overview',
      subtitle: 'Postgraduate progression lifecycle from verified application to committee decision & operational handoff',
      titleIcon: Icons.account_tree_outlined,
      headerAction: OrbitBadge(
        label: '${viewModel.totalCasesCount} Total Governance Cases',
        variant: OrbitBadgeVariant.primary,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Horizontal or Wrap stage matrix
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: stages.asMap().entries.map((entry) {
                    final index = entry.key;
                    final stage = entry.value;
                    final isSelected = viewModel.selectedStageFilter == stage.stage;

                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () {
                            viewModel.filterByStage(stage.stage);
                            onNavigateToTab(stage.targetTab);
                          },
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 135, maxWidth: 155),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? OrbitColors.blueHorizon.withValues(alpha: 0.12)
                                  : OrbitColors.surfaceSubdued,
                              borderRadius: OrbitSpacing.borderRadiusMd,
                              border: Border.all(
                                color: isSelected
                                    ? OrbitColors.blueHorizon
                                    : OrbitColors.border,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: stage.stage.badgeVariant == OrbitBadgeVariant.success
                                            ? OrbitColors.success.withValues(alpha: 0.12)
                                            : OrbitColors.blueHorizon.withValues(alpha: 0.12),
                                        borderRadius: OrbitSpacing.borderRadiusSm,
                                      ),
                                      child: Icon(stage.stage.icon, size: 14, color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textSecondary),
                                    ),
                                    Text(
                                      '${stage.count}',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: stage.count > 0 ? OrbitColors.textPrimary : OrbitColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  stage.stage.label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                    color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  stage.subtitle,
                                  style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (index < stages.length - 1)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: isWide ? OrbitColors.textMuted : OrbitColors.border,
                            ),
                          ),
                      ],
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: OrbitSpacing.sm),

              // Sub-caption
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  const Text(
                    'Click any stage above to filter and navigate directly to its dedicated cycle workspace.',
                    style: TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
                  ),
                  if (viewModel.selectedStageFilter != null)
                    TextButton.icon(
                      onPressed: () => viewModel.filterByStage(null),
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero),
                      icon: const Icon(Icons.clear_rounded, size: 12),
                      label: const Text('Clear Filter', style: TextStyle(fontSize: 11)),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGovernanceAlertsRow(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1050;

        final alertCards = [
          _AlertCard(
            title: 'No-Retyping Committee Engine',
            subtitle: 'Verified M02 application data automatically transforms into formatted papers with 16-word research title check and supervisor load authentication.',
            icon: Icons.auto_awesome_rounded,
            badge: 'Active & Verified',
            badgeVariant: OrbitBadgeVariant.success,
            actionLabel: 'Preview Master Bundle →',
            onAction: () => onNavigateToTab(3),
          ),
          _AlertCard(
            title: 'Locked Snapshots & Past Papers Archive',
            subtitle: 'Concluded PGC & MJPAU papers automatically lock and transfer into the Past Papers & Archive workspace (with historic PDF upload by year & faculty).',
            icon: Icons.lock_outline_rounded,
            badge: 'DEC-403 Compliant',
            badgeVariant: OrbitBadgeVariant.info,
            actionLabel: 'Open Past Papers & Archive →',
            onAction: () => onNavigateToTab(5),
          ),
          _AlertCard(
            title: 'Downstream Operational Handoffs',
            subtitle: 'Approved MJPAU decisions generate execution packages routed directly into Manager Command Centre operational execution queues.',
            icon: Icons.output_rounded,
            badge: '${viewModel.countMjpauApproved} Ready for Execution',
            badgeVariant: OrbitBadgeVariant.primary,
            actionLabel: 'View Decisions & Handoffs →',
            onAction: () => onNavigateToTab(4),
          ),
        ];

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: alertCards.map((card) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: card,
              ),
            )).toList(),
          );
        }

        return Column(
          children: alertCards.map((card) => Padding(
            padding: const EdgeInsets.only(bottom: OrbitSpacing.sm),
            child: card,
          )).toList(),
        );
      },
    );
  }
}

class _StageData {
  const _StageData(this.stage, this.count, this.subtitle, this.targetTab);
  final GovernanceStage stage;
  final int count;
  final String subtitle;
  final int targetTab;
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badge,
    required this.badgeVariant,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String badge;
  final OrbitBadgeVariant badgeVariant;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 6),
              Flexible(
                child: OrbitBadge(
                  label: badge,
                  variant: badgeVariant,
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          Text(title, style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, height: 1.35),
          ),
          const SizedBox(height: OrbitSpacing.sm),
          InkWell(
            onTap: onAction,
            child: Text(
              actionLabel,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
            ),
          ),
        ],
      ),
    );
  }
}
