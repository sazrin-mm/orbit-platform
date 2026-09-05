import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import 'committee_paper_preview_modal.dart';
import 'record_mjpau_outcome_modal.dart';

/// Decisions & Handoffs View: Consolidated decisions archive and downstream operational handoffs to M01.
class DecisionsAndHandoffsView extends StatefulWidget {
  const DecisionsAndHandoffsView({
    super.key,
    required this.viewModel,
    required this.onNavigateToDashboard,
  });

  final GovernanceViewModel viewModel;
  final VoidCallback onNavigateToDashboard;

  @override
  State<DecisionsAndHandoffsView> createState() => _DecisionsAndHandoffsViewState();
}

class _DecisionsAndHandoffsViewState extends State<DecisionsAndHandoffsView> {
  String _selectedCommitteeFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final decisionRecords = widget.viewModel.decisionRecords.where((d) {
      if (_selectedCommitteeFilter == 'PGC') return d.committee == CommitteeType.pgc;
      if (_selectedCommitteeFilter == 'MJPAU') return d.committee == CommitteeType.mjpau;
      return true;
    }).toList();

    final handoffCases = widget.viewModel.cases.where((c) => c.operationalHandoff != null).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // SECTION 1: Downstream Operational Handoffs (M01 Integration)
        _buildDownstreamHandoffsSection(context, handoffCases),

        const SizedBox(height: OrbitSpacing.xl),

        // SECTION 2: Consolidated Governance Decisions & Minutes Archive
        _buildDecisionsArchiveSection(context, decisionRecords),
      ],
    );
  }

  Widget _buildDecisionsArchiveSection(BuildContext context, List<DecisionRecord> records) {
    return OrbitCard(
      title: 'Consolidated Governance Decisions & Minutes Archive',
      subtitle: 'Authoritative register of all formal committee outcomes across PGC and MJPAU cycles',
      titleIcon: Icons.menu_book_rounded,
      headerAction: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton.icon(
            onPressed: () {
              RecordMjpauOutcomeModal.show(
                context,
                viewModel: widget.viewModel,
                onRecorded: () => setState(() {}),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.note_add_rounded, size: 13),
            label: const Text('Record MJPAU Outcome', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('All Committees', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            selected: _selectedCommitteeFilter == 'All',
            onSelected: (_) => setState(() => _selectedCommitteeFilter = 'All'),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 4),
          ChoiceChip(
            label: const Text('PGC Decisions', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            selected: _selectedCommitteeFilter == 'PGC',
            onSelected: (_) => setState(() => _selectedCommitteeFilter = 'PGC'),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 4),
          ChoiceChip(
            label: const Text('MJPAU Decisions', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            selected: _selectedCommitteeFilter == 'MJPAU',
            onSelected: (_) => setState(() => _selectedCommitteeFilter = 'MJPAU'),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (records.isEmpty)
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.xl),
              alignment: Alignment.center,
              child: const Text('No decisions recorded for selected filter.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: records.length,
              separatorBuilder: (_, _) => const SizedBox(height: OrbitSpacing.sm),
              itemBuilder: (context, index) {
                final record = records[index];
                final isApproved = record.decisionOutcome.contains('Approved');

                return Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.surface,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth >= 950;

                      final committeeTag = Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: record.committee == CommitteeType.pgc
                              ? OrbitColors.blueHorizon.withValues(alpha: 0.12)
                              : OrbitColors.muniraViolet.withValues(alpha: 0.12),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                        ),
                        child: Text(
                          record.committee.shortLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: record.committee == CommitteeType.pgc
                                ? OrbitColors.blueHorizon
                                : OrbitColors.muniraViolet,
                          ),
                        ),
                      );

                      final candidateWidget = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 2,
                            children: [
                              Text(
                                '${record.candidateName} • ${record.candidateId}',
                                style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700),
                              ),
                              OrbitBadge(label: record.applicationType, variant: OrbitBadgeVariant.secondary),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Cycle: ${record.cycleCode} • Decision Date: ${record.decisionDate}',
                            style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                          ),
                        ],
                      );

                      final outcomeWidget = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 2,
                            children: [
                              OrbitBadge(
                                label: record.decisionOutcome,
                                variant: isApproved ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                              ),
                              Text(
                                'Recorded by: ${record.recordedBy}',
                                style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            record.decisionNotes,
                            style: const TextStyle(fontSize: 11, color: OrbitColors.textPrimary),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (record.conditions != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Conditions: ${record.conditions}',
                              style: const TextStyle(fontSize: 10.5, color: OrbitColors.warning, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ],
                      );

                      final actionsWidget = Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              final match = widget.viewModel.cases.where((c) => c.id == record.caseId);
                              if (match.isNotEmpty) {
                                CommitteePaperPreviewModal.show(
                                  context,
                                  governanceCase: match.first,
                                  viewModel: widget.viewModel,
                                  onFinalisePaper: (_) {},
                                );
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              visualDensity: VisualDensity.compact,
                              foregroundColor: OrbitColors.blueHorizon,
                            ),
                            icon: const Icon(Icons.description_outlined, size: 12),
                            label: const Text('View Paper', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      );

                      if (isDesktop) {
                        return Row(
                          children: [
                            committeeTag,
                            const SizedBox(width: 8),
                            Expanded(flex: 3, child: candidateWidget),
                            Expanded(flex: 4, child: outcomeWidget),
                            actionsWidget,
                          ],
                        );
                      } else {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                committeeTag,
                                const SizedBox(width: 8),
                                Expanded(child: candidateWidget),
                              ],
                            ),
                            const SizedBox(height: 6),
                            outcomeWidget,
                            const SizedBox(height: 8),
                            actionsWidget,
                          ],
                        );
                      }
                    },
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildDownstreamHandoffsSection(BuildContext context, List<GovernanceCase> handoffCases) {
    return OrbitCard(
      title: 'Downstream Operational Handoffs (M01 Integration)',
      subtitle: 'Cases approved by MJPAU routed automatically to Manager Command Centre execution queue with 4-Tier ownership',
      titleIcon: Icons.forward_to_inbox_rounded,
      headerAction: OrbitBadge(
        label: '${handoffCases.length} Packages Ready for Execution',
        variant: OrbitBadgeVariant.success,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner explanation
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.sm),
            decoration: BoxDecoration(
              color: OrbitColors.success.withValues(alpha: 0.08),
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.success.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.sync_alt_rounded, size: 16, color: OrbitColors.success),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Operational handoff packages contain complete verified records, appointed supervisory load declarations, and immutable MJPAU meeting minute citations.',
                    style: TextStyle(fontSize: 11, color: OrbitColors.textPrimary, fontWeight: FontWeight.w600),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: widget.onNavigateToDashboard,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    visualDensity: VisualDensity.compact,
                    foregroundColor: OrbitColors.blueHorizon,
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 12),
                  label: const Text('Open M01 Handoff Queue', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Handoffs list
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: handoffCases.length,
            separatorBuilder: (_, _) => const SizedBox(height: OrbitSpacing.sm),
            itemBuilder: (context, index) {
              final c = handoffCases[index];
              final handoff = c.operationalHandoff!;

              return Container(
                padding: const EdgeInsets.all(OrbitSpacing.md),
                decoration: BoxDecoration(
                  color: OrbitColors.surface,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 950;

                    final iconWidget = const Icon(Icons.check_circle_outline_rounded, size: 16, color: OrbitColors.success);

                    final candidateWidget = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${handoff.candidateName} • ${handoff.candidateId}',
                          style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${handoff.applicationType} • Approved: ${handoff.approvalDate}',
                          style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                        ),
                      ],
                    );

                    final actionDetailsWidget = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Next Action: ${handoff.nextRequiredAction}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                        ),
                        Text(
                          'Team: ${handoff.operationalTeam} • Primary: ${handoff.primaryOwner}',
                          style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary),
                        ),
                      ],
                    );

                    final statusWidget = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        OrbitBadge(label: handoff.executionStatus, variant: OrbitBadgeVariant.warning),
                        const SizedBox(height: 2),
                        Text('Handoff: ${handoff.handoffDate}', style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted)),
                      ],
                    );

                    final viewButton = TextButton(
                      onPressed: () {
                        CommitteePaperPreviewModal.show(
                          context,
                          governanceCase: c,
                          viewModel: widget.viewModel,
                          onFinalisePaper: (_) {},
                        );
                      },
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: OrbitColors.blueHorizon),
                      child: const Text('View Record', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    );

                    if (isDesktop) {
                      return Row(
                        children: [
                          iconWidget,
                          const SizedBox(width: 8),
                          Expanded(flex: 3, child: candidateWidget),
                          Expanded(flex: 4, child: actionDetailsWidget),
                          Expanded(flex: 2, child: statusWidget),
                          viewButton,
                        ],
                      );
                    } else {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              iconWidget,
                              const SizedBox(width: 8),
                              Expanded(child: candidateWidget),
                            ],
                          ),
                          const SizedBox(height: 6),
                          actionDetailsWidget,
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              statusWidget,
                              viewButton,
                            ],
                          ),
                        ],
                      );
                    }
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
