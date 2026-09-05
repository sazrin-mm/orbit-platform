import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import 'committee_paper_preview_modal.dart';
import 'master_paper_preview_modal.dart';
import 'record_decision_modal.dart';

/// MJPAU Cycle Workspace: Section A (Ready for MJPAU Staging Area) & Section B (Current MJPAU Submission Cycle).
class MjpauCycleWorkspace extends StatefulWidget {
  const MjpauCycleWorkspace({
    super.key,
    required this.viewModel,
  });

  final GovernanceViewModel viewModel;

  @override
  State<MjpauCycleWorkspace> createState() => _MjpauCycleWorkspaceState();
}

class _MjpauCycleWorkspaceState extends State<MjpauCycleWorkspace> {
  final Set<String> _selectedReadyCaseIds = {};

  void _openPaperPreview(BuildContext context, GovernanceCase c) {
    CommitteePaperPreviewModal.show(
      context,
      governanceCase: c,
      viewModel: widget.viewModel,
      onFinalisePaper: (caseId) {
        widget.viewModel.finalisePaper(caseId, 'Prof. Dato’ Dr. Mansor Fadzil (Chair)');
      },
    );
  }

  void _openMasterPaperPreview(BuildContext context, String cycleCode) {
    final paper = widget.viewModel.getMasterPaper(CommitteeType.mjpau, cycleCode: cycleCode);
    MasterPaperPreviewModal.show(
      context,
      paper: paper,
      viewModel: widget.viewModel,
      onFinalise: (p) {
        widget.viewModel.saveMasterPaper(p.copyWith(
          isLocked: true,
          status: 'Finalised',
          finalisedDate: '28 Sep 2026, 05:45 PM',
          finalisedBy: 'Encik Hafiz bin Yusof (PGC Secretariat)',
        ));
      },
    );
  }

  void _openRecordDecisionModal(BuildContext context, GovernanceCase c, String cycleCode) {
    RecordDecisionModal.show(
      context,
      governanceCase: c,
      committee: CommitteeType.mjpau,
      cycleCode: cycleCode,
      viewModel: widget.viewModel,
      onDecisionRecorded: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Official MJPAU minutes decision for ${c.candidateName} recorded & routed to Operational Handoff.'),
            duration: const Duration(seconds: 3),
          ),
        );
      },
    );
  }

  void _submitCycleToSecretariat(BuildContext context, String cycleCode) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Submit $cycleCode to MJPAU Secretariat?'),
        content: const Text(
          'This will formally submit the consolidated MJPAU Paper and verified Supporting Evidence Register to the University Secretariat. Case status will update to "Submitted — Awaiting MJPAU Decision".',
          style: TextStyle(fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              final success = widget.viewModel.submitToMjpauSecretariat(cycleCode);
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$cycleCode successfully submitted to MJPAU Secretariat.'),
                    duration: const Duration(seconds: 3),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Submission failed: ${widget.viewModel.lastSavedStatus}'),
                    backgroundColor: OrbitColors.critical,
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.muniraViolet,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Submission'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCycle = widget.viewModel.cycles.firstWhere(
      (c) => c.committee == CommitteeType.mjpau,
      orElse: () => widget.viewModel.cycles.last,
    );
    final cycleCode = activeCycle.cycleCode;
    final readyCases = widget.viewModel.readyForMjpauCases;
    final currentCycleCases = widget.viewModel.currentMjpauCycleCases;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // SECTION A: Ready for MJPAU (Staging Area with PGC Snapshots)
        _buildSectionAReadyForMjpau(context, readyCases, cycleCode),

        const SizedBox(height: OrbitSpacing.xl),

        // SECTION B: Current MJPAU Submission Cycle Working View
        _buildSectionBCurrentMjpauCycle(context, currentCycleCases, cycleCode),
      ],
    );
  }

  Widget _buildSectionAReadyForMjpau(BuildContext context, List<GovernanceCase> readyCases, String cycleCode) {
    final allSelected = readyCases.isNotEmpty && _selectedReadyCaseIds.length == readyCases.length;

    return OrbitCard(
      title: 'Ready for MJPAU — Staging Area',
      subtitle: 'Applications endorsed by PGC with locked decision snapshots attached automatically (No staff retyping required)',
      titleIcon: Icons.gavel_rounded,
      headerAction: OrbitBadge(
        label: '${readyCases.length} Cases with PGC Endorsement',
        variant: OrbitBadgeVariant.violet,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Batch staging toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: OrbitSpacing.sm),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: allSelected,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedReadyCaseIds.addAll(readyCases.map((c) => c.id));
                          } else {
                            _selectedReadyCaseIds.clear();
                          }
                        });
                      },
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Select All (${_selectedReadyCaseIds.length} / ${readyCases.length} selected)',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _selectedReadyCaseIds.isEmpty
                      ? null
                      : () {
                          final count = _selectedReadyCaseIds.length;
                          widget.viewModel.addCasesToMjpauCycle(
                            _selectedReadyCaseIds.toList(),
                            cycleCode,
                          );
                          setState(() => _selectedReadyCaseIds.clear());
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added $count case(s) to $cycleCode.'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.muniraViolet,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.add_to_photos_outlined, size: 14),
                  label: Text(
                    'Add Selected to $cycleCode',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // List of Ready for MJPAU Cases
          if (readyCases.isEmpty)
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.xl),
              alignment: Alignment.center,
              child: const Text('All PGC-endorsed cases have been tabled in MJPAU cycles.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: readyCases.length,
              separatorBuilder: (_, _) => const SizedBox(height: OrbitSpacing.sm),
              itemBuilder: (context, index) {
                final item = readyCases[index];
                final isSelected = _selectedReadyCaseIds.contains(item.id);
                final pgcSnap = item.pgcDecisionSnapshot;

                return Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: isSelected ? OrbitColors.muniraViolet.withValues(alpha: 0.05) : OrbitColors.surface,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(
                      color: isSelected ? OrbitColors.muniraViolet : OrbitColors.border,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth >= 950;

                      final checkboxWidget = Checkbox(
                        value: isSelected,
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedReadyCaseIds.add(item.id);
                            } else {
                              _selectedReadyCaseIds.remove(item.id);
                            }
                          });
                        },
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
                                '${item.candidateName} • ${item.candidateId}',
                                style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700),
                              ),
                              OrbitBadge(label: item.applicationType, variant: OrbitBadgeVariant.secondary),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.programme} • ${item.faculty}',
                            style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                          ),
                        ],
                      );

                      final snapshotWidget = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.paper.approvedResearchTitle,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.lock_rounded, size: 12, color: OrbitColors.blueHorizon),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  pgcSnap != null
                                      ? '${pgcSnap.cycleCode}: ${pgcSnap.decision} (${pgcSnap.decisionDate})'
                                      : 'PGC Endorsed',
                                  style: const TextStyle(fontSize: 10.5, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );

                      final metaWidget = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Owner: ${item.currentOwner}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textSecondary)),
                          Text('Age: ${item.ageDays} days', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                        ],
                      );

                      final actionsWidget = Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _openPaperPreview(context, item),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              visualDensity: VisualDensity.compact,
                              foregroundColor: OrbitColors.muniraViolet,
                            ),
                            icon: const Icon(Icons.description_outlined, size: 12),
                            label: const Text('Preview Paper', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 6),
                          ElevatedButton.icon(
                            onPressed: () {
                              widget.viewModel.addCasesToMjpauCycle([item.id], cycleCode);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Added ${item.candidateName} to $cycleCode.'),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: OrbitColors.muniraViolet,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.add, size: 12),
                            label: const Text('Add to Cycle', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      );

                      if (isDesktop) {
                        return Row(
                          children: [
                            checkboxWidget,
                            const SizedBox(width: 4),
                            Expanded(flex: 3, child: candidateWidget),
                            Expanded(flex: 3, child: snapshotWidget),
                            Expanded(flex: 2, child: metaWidget),
                            actionsWidget,
                          ],
                        );
                      } else {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                checkboxWidget,
                                const SizedBox(width: 4),
                                Expanded(child: candidateWidget),
                              ],
                            ),
                            const SizedBox(height: 6),
                            snapshotWidget,
                            const SizedBox(height: 4),
                            metaWidget,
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

  Widget _buildSectionBCurrentMjpauCycle(BuildContext context, List<GovernanceCase> cycleCases, String cycleCode) {
    return OrbitCard(
      title: 'Current MJPAU Submission Cycle ($cycleCode)',
      subtitle: 'Postgraduate governance approvals compiled and submitted for University Academic Management Committee (MJPAU) endorsement',
      titleIcon: Icons.account_balance_outlined,
      headerAction: OrbitBadge(
        label: '${cycleCases.length} Cases in Submission Cycle',
        variant: OrbitBadgeVariant.violet,
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Submission Cycle Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: OrbitSpacing.sm),
            margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.hub_outlined, size: 16, color: OrbitColors.muniraViolet),
                    const SizedBox(width: 6),
                    Text(
                      'Submission Batch: $cycleCode (${cycleCases.length} cases)',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _openMasterPaperPreview(context, cycleCode),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.menu_book_rounded, size: 14),
                      label: const Text('Consolidated Master Paper', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                    ElevatedButton.icon(
                      onPressed: cycleCases.isEmpty ? null : () => _submitCycleToSecretariat(context, cycleCode),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.muniraViolet,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.send_rounded, size: 14),
                      label: const Text('Submit to MJPAU Secretariat', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (cycleCases.isEmpty)
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.xl),
              alignment: Alignment.center,
              child: const Text('No cases scheduled in this MJPAU submission cycle yet. Select cases above to add.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cycleCases.length,
              separatorBuilder: (_, _) => const SizedBox(height: OrbitSpacing.sm),
              itemBuilder: (context, index) {
                final item = cycleCases[index];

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

                      final seqWidget = Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: OrbitColors.muniraViolet.withValues(alpha: 0.1),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                        ),
                        child: Text(
                          '#${item.agendaSequence ?? (index + 1)}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: OrbitColors.muniraViolet),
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
                                '${item.candidateName} • ${item.candidateId}',
                                style: OrbitTypography.bodySmall(fontWeight: FontWeight.w700),
                              ),
                              OrbitBadge(label: item.applicationType, variant: OrbitBadgeVariant.secondary),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.canonicalPaperTitle,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${item.programme} • ${item.faculty}',
                            style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                          ),
                        ],
                      );

                      final isSubmitted = item.stage == GovernanceStage.mjpauDecisionPending || item.readiness.contains('Submitted');
                      final isApproved = item.stage == GovernanceStage.mjpauApprovedAwaitingExecution;

                      final readinessWidget = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OrbitBadge(
                            label: isSubmitted
                                ? 'Submitted — Awaiting MJPAU Decision'
                                : (isApproved ? 'MJPAU Approved' : item.readiness),
                            variant: isSubmitted
                                ? OrbitBadgeVariant.info
                                : (isApproved ? OrbitBadgeVariant.success : OrbitBadgeVariant.primary),
                          ),
                          const SizedBox(height: 2),
                          Text('Owner: ${item.currentOwner}', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                        ],
                      );

                      final actionsWidget = Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => _openPaperPreview(context, item),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: OrbitColors.muniraViolet,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.description_outlined, size: 13),
                            label: const Text('Preview Case Paper', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _openRecordDecisionModal(context, item, cycleCode),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: OrbitColors.success,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.gavel_rounded, size: 13),
                            label: const Text('Record Decision', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      );

                      if (isDesktop) {
                        return Row(
                          children: [
                            seqWidget,
                            const SizedBox(width: 8),
                            Expanded(flex: 4, child: candidateWidget),
                            Expanded(flex: 2, child: readinessWidget),
                            actionsWidget,
                          ],
                        );
                      } else {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                seqWidget,
                                const SizedBox(width: 8),
                                Expanded(child: candidateWidget),
                              ],
                            ),
                            const SizedBox(height: 6),
                            readinessWidget,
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
}
