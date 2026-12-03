import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import 'committee_paper_preview_modal.dart';
import '../../../workload/views/widgets/governance_handoff_execution_modal.dart';
import 'pgr12/pgr12_operational_workspace_modal.dart';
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
  String _selectedExecutionFilter = 'All';
  final Set<String> _expandedHandoffCases = {};

  @override
  Widget build(BuildContext context) {
    final decisionRecords = widget.viewModel.decisionRecords.where((d) {
      if (_selectedCommitteeFilter == 'PGC') return d.committee == CommitteeType.pgc;
      if (_selectedCommitteeFilter == 'MJPAU') return d.committee == CommitteeType.mjpau;
      return true;
    }).toList();

    final handoffCases = widget.viewModel.cases.where((c) {
      if (c.operationalHandoff == null) return false;
      if (_selectedExecutionFilter == 'All') return true;
      if (_selectedExecutionFilter == 'Pending') {
        return c.operationalHandoff!.executionStatus.toLowerCase().contains('pending') ||
            c.operationalHandoff!.completedTasksCount < c.operationalHandoff!.totalTasksCount;
      }
      if (_selectedExecutionFilter == 'Completed') {
        return c.operationalHandoff!.executionStatus.toLowerCase().contains('completed') ||
            (c.operationalHandoff!.totalTasksCount > 0 &&
                c.operationalHandoff!.completedTasksCount == c.operationalHandoff!.totalTasksCount);
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
      headerAction: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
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
          const SizedBox(width: 4),
          ChoiceChip(
            label: const Text('All Committees', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            selected: _selectedCommitteeFilter == 'All',
            onSelected: (_) => setState(() => _selectedCommitteeFilter = 'All'),
            visualDensity: VisualDensity.compact,
          ),
          ChoiceChip(
            label: const Text('PGC Decisions', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            selected: _selectedCommitteeFilter == 'PGC',
            onSelected: (_) => setState(() => _selectedCommitteeFilter = 'PGC'),
            visualDensity: VisualDensity.compact,
          ),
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
      headerAction: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ChoiceChip(
            label: const Text('All Handoffs', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            selected: _selectedExecutionFilter == 'All',
            onSelected: (_) => setState(() => _selectedExecutionFilter = 'All'),
            visualDensity: VisualDensity.compact,
          ),
          ChoiceChip(
            label: const Text('Pending Tasks', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            selected: _selectedExecutionFilter == 'Pending',
            onSelected: (_) => setState(() => _selectedExecutionFilter = 'Pending'),
            visualDensity: VisualDensity.compact,
          ),
          ChoiceChip(
            label: const Text('Fully Executed', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            selected: _selectedExecutionFilter == 'Completed',
            onSelected: (_) => setState(() => _selectedExecutionFilter = 'Completed'),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 4),
          OrbitBadge(
            label: '${handoffCases.length} Packages Ready for Execution',
            variant: OrbitBadgeVariant.success,
          ),
        ],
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

          // Desktop column alignment header
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 980) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: 4),
                child: Row(
                  children: const [
                    SizedBox(width: 24), // icon offset
                    Expanded(
                      flex: 27,
                      child: Text(
                        'CASE',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: OrbitColors.textMuted, letterSpacing: 0.5),
                      ),
                    ),
                    SizedBox(width: OrbitSpacing.md),
                    Expanded(
                      flex: 33,
                      child: Text(
                        'NEXT ACTION / OWNERSHIP',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: OrbitColors.textMuted, letterSpacing: 0.5),
                      ),
                    ),
                    SizedBox(width: OrbitSpacing.md),
                    SizedBox(
                      width: 156,
                      child: Text(
                        'STATUS / HANDOFF DATE',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: OrbitColors.textMuted, letterSpacing: 0.5),
                      ),
                    ),
                    SizedBox(width: OrbitSpacing.sm),
                    SizedBox(
                      width: 348,
                      child: Text(
                        'ACTIONS',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: OrbitColors.textMuted, letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 4),

          // Handoffs list
          if (handoffCases.isEmpty)
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.xl),
              alignment: Alignment.center,
              child: const Text('No operational handoffs matching current filter.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: handoffCases.length,
              separatorBuilder: (_, _) => const SizedBox(height: OrbitSpacing.sm),
              itemBuilder: (context, index) {
                final c = handoffCases[index];
                final handoff = c.operationalHandoff!;
                final isExpanded = _expandedHandoffCases.contains(c.id);

                return Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.surface,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: isExpanded ? OrbitColors.blueHorizon.withValues(alpha: 0.5) : OrbitColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isDesktop = constraints.maxWidth >= 980;

                          final iconWidget = const Icon(Icons.check_circle_outline_rounded, size: 16, color: OrbitColors.success);

                          final candidateWidget = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${handoff.candidateName} • ${handoff.candidateId}',
                                style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700),
                              ),
                              Wrap(
                                spacing: 4,
                                runSpacing: 2,
                                children: [
                                  Text(
                                    '${handoff.applicationType} • Approved: ${handoff.approvalDate}',
                                    style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                                  ),
                                  if (handoff.minutesReference != null)
                                    OrbitBadge(label: handoff.minutesReference!, variant: OrbitBadgeVariant.secondary),
                                ],
                              ),
                            ],
                          );

                          final actionDetailsWidget = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Next Action: ${GovernanceViewModel.deriveDynamicNextAction(c)}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                              ),
                              Text(
                                'Team: ${handoff.operationalTeam} • Primary: ${handoff.primaryOwner}',
                                style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary),
                              ),
                              if (handoff.tasks.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(2),
                                        child: LinearProgressIndicator(
                                          value: handoff.taskProgressRatio,
                                          minHeight: 4,
                                          backgroundColor: OrbitColors.border,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            handoff.taskProgressRatio == 1.0 ? OrbitColors.success : OrbitColors.blueHorizon,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${handoff.completedTasksCount}/${handoff.totalTasksCount} tasks',
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: OrbitColors.textMuted),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          );

                          final statusWidget = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              OrbitBadge(
                                label: handoff.executionStatus,
                                variant: handoff.executionStatus.toLowerCase().contains('completed')
                                    ? OrbitBadgeVariant.success
                                    : OrbitBadgeVariant.warning,
                              ),
                              const SizedBox(height: 2),
                              Text('Handoff: ${handoff.handoffDate}', style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted)),
                            ],
                          );

                          final isPgr12 = c.applicationType.contains('PGR12') ||
                              c.applicationType.toLowerCase().contains('proposal') ||
                              c.applicationType.toLowerCase().contains('viva');

                          final checklistBtn = SizedBox(
                            width: 106,
                            height: 30,
                            child: handoff.tasks.isNotEmpty
                                ? OutlinedButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        if (isExpanded) {
                                          _expandedHandoffCases.remove(c.id);
                                        } else {
                                          _expandedHandoffCases.add(c.id);
                                        }
                                      });
                                    },
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      minimumSize: const Size(106, 30),
                                      fixedSize: const Size(106, 30),
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    icon: Icon(
                                      isExpanded ? Icons.expand_less_rounded : Icons.checklist_rounded,
                                      size: 12,
                                    ),
                                    label: Text(
                                      isExpanded
                                          ? 'Hide Checklist'
                                          : 'Tasks (${handoff.completedTasksCount}/${handoff.totalTasksCount})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          );

                          final primaryActionBtn = SizedBox(
                            width: 148,
                            height: 30,
                            child: ElevatedButton.icon(
                              key: isPgr12 ? null : ValueKey('handoffs_open_exec_${c.id}'),
                              onPressed: () {
                                if (isPgr12) {
                                  Pgr12OperationalWorkspaceModal.show(
                                    context,
                                    governanceCase: c,
                                    viewModel: widget.viewModel,
                                  );
                                } else {
                                  GovernanceHandoffExecutionModal.show(
                                    context,
                                    governanceCase: c,
                                    viewModel: widget.viewModel,
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: const Size(148, 30),
                                fixedSize: const Size(148, 30),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                backgroundColor: OrbitColors.blueHorizon,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.assignment_turned_in_rounded, size: 12),
                              label: Text(
                                isPgr12 ? 'Open Workspace' : 'Open Execution Desk',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                              ),
                            ),
                          );

                          final viewRecordBtn = SizedBox(
                            width: 78,
                            height: 30,
                            child: TextButton(
                              onPressed: () {
                                CommitteePaperPreviewModal.show(
                                  context,
                                  governanceCase: c,
                                  viewModel: widget.viewModel,
                                  onFinalisePaper: (_) {},
                                );
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                minimumSize: const Size(78, 30),
                                fixedSize: const Size(78, 30),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                foregroundColor: OrbitColors.blueHorizon,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                              ),
                              child: const Text(
                                'View Record',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ),
                          );

                          if (isDesktop) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                iconWidget,
                                const SizedBox(width: 8),
                                Expanded(flex: 27, child: candidateWidget),
                                const SizedBox(width: OrbitSpacing.md),
                                Expanded(flex: 33, child: actionDetailsWidget),
                                const SizedBox(width: OrbitSpacing.md),
                                SizedBox(width: 156, child: statusWidget),
                                const SizedBox(width: OrbitSpacing.sm),
                                SizedBox(
                                  width: 348,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      checklistBtn,
                                      const SizedBox(width: 6),
                                      primaryActionBtn,
                                      const SizedBox(width: 6),
                                      viewRecordBtn,
                                    ],
                                  ),
                                ),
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
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    statusWidget,
                                    Flexible(
                                      child: Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        alignment: WrapAlignment.end,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          if (handoff.tasks.isNotEmpty) checklistBtn,
                                          primaryActionBtn,
                                          viewRecordBtn,
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          }
                        },
                      ),
                      if (isExpanded && handoff.tasks.isNotEmpty) ...[
                        const SizedBox(height: OrbitSpacing.sm),
                        const Divider(height: 1),
                        const SizedBox(height: OrbitSpacing.xs),
                        Container(
                          padding: const EdgeInsets.all(OrbitSpacing.sm),
                          decoration: BoxDecoration(
                            color: OrbitColors.surfaceSubdued.withValues(alpha: 0.5),
                            borderRadius: OrbitSpacing.borderRadiusSm,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.assignment_turned_in_rounded, size: 14, color: OrbitColors.blueHorizon),
                                  const SizedBox(width: 6),
                                  const Text('Downstream Execution Checklist', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                  const Spacer(),
                                  Text(
                                    '${(handoff.taskProgressRatio * 100).toInt()}% Completed',
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ...handoff.tasks.map((task) {
                                return InkWell(
                                  onTap: () {
                                    widget.viewModel.updateHandoffTaskStatus(
                                      caseId: c.id,
                                      taskId: task.id,
                                      isCompleted: !task.isCompleted,
                                      actor: 'Manager Command Centre',
                                    );
                                    setState(() {});
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                      children: [
                                        Icon(
                                          task.isCompleted ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                          size: 15,
                                          color: task.isCompleted ? OrbitColors.success : OrbitColors.textMuted,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            task.title,
                                            style: TextStyle(
                                              fontSize: 11,
                                              decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                              color: task.isCompleted ? OrbitColors.textMuted : OrbitColors.textPrimary,
                                              fontWeight: task.isCompleted ? FontWeight.normal : FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                          decoration: BoxDecoration(
                                            color: OrbitColors.surface,
                                            borderRadius: BorderRadius.circular(3),
                                            border: Border.all(color: OrbitColors.border),
                                          ),
                                          child: Text(
                                            task.owner,
                                            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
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
