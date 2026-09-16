import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import 'oumgc_verification_modal.dart';
import 'pd_endorsement_modal.dart';

/// Faculty-First Landing View for PGC Cycles with 5 Faculty Cards & Management Overview
class FacultyPgcLandingView extends StatefulWidget {
  const FacultyPgcLandingView({
    super.key,
    required this.viewModel,
    required this.onSelectFaculty,
    required this.onNavigateToApplications,
  });

  final GovernanceViewModel viewModel;
  final ValueChanged<String> onSelectFaculty;
  final VoidCallback onNavigateToApplications;

  @override
  State<FacultyPgcLandingView> createState() => _FacultyPgcLandingViewState();
}

class _FacultyPgcLandingViewState extends State<FacultyPgcLandingView> {
  String _pipelineFacultyFilter = 'All';
  String _pipelineStageFilter = 'All';
  String _pipelineSearch = '';

  @override
  Widget build(BuildContext context) {
    final summaries = widget.viewModel.allFacultySummaries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Banner / Intro
        _buildWorkspaceHero(),

        const SizedBox(height: OrbitSpacing.lg),

        // 5 Faculty Landing Cards Grid
        _buildFacultyCardsGrid(summaries),

        const SizedBox(height: OrbitSpacing.xl),

        // Cross-Faculty Management Overview Pipeline
        _buildCrossFacultyPipeline(),
      ],
    );
  }

  Widget _buildWorkspaceHero() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: OrbitColors.primary.withValues(alpha: 0.12),
              borderRadius: OrbitSpacing.borderRadiusMd,
            ),
            child: const Icon(Icons.account_balance_outlined, color: OrbitColors.primary, size: 28),
          ),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Postgraduate Committee (PGC) — Faculty Workspaces',
                  style: OrbitTypography.pageTitle(color: OrbitColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  'Select a Faculty workspace to process Program Director endorsements, OUMGC verifications, PGC staging, and committee deliberations.',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFacultyCardsGrid(List<FacultyPgcSummary> summaries) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1500
            ? 4
            : (constraints.maxWidth > 1050
                ? 3
                : (constraints.maxWidth > 700 ? 2 : 1));

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: OrbitSpacing.md,
            mainAxisSpacing: OrbitSpacing.md,
            mainAxisExtent: 295,
          ),
          itemCount: summaries.length,
          itemBuilder: (context, index) {
            return _buildFacultyCard(summaries[index]);
          },
        );
      },
    );
  }

  Widget _buildFacultyCard(FacultyPgcSummary summary) {
    final isCircular = summary.decisionMethod == PgcDecisionMethod.circularResolution;

    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: InkWell(
        borderRadius: OrbitSpacing.borderRadiusLg,
        onTap: () => widget.onSelectFaculty(summary.faculty),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Faculty name, abbreviation, decision method badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    OrbitBadge(
                      label: summary.facultyShort,
                      variant: isCircular ? OrbitBadgeVariant.violet : OrbitBadgeVariant.primary,
                    ),
                    OrbitBadge(
                      label: isCircular ? 'Circular Mode' : 'Meeting Mode',
                      variant: isCircular ? OrbitBadgeVariant.violet : OrbitBadgeVariant.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  summary.faculty,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  summary.cycleCode,
                  style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                ),
              ],
            ),

            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),

            // Stage Metric Counters - Reconciled 7 Canonical Lifecycle Stages
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(child: _buildMetricLabel('Prog. Director:', summary.awaitingPdEndorsementCount, OrbitColors.warning)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildMetricLabel('OUMGC Verify:', summary.awaitingOumgcVerificationCount, OrbitColors.info)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(child: _buildMetricLabel('Ready for Staging:', summary.readyForStagingCount, OrbitColors.success)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildMetricLabel(isCircular ? 'Circulated:' : 'Pre-Read:', summary.publishedOrCirculatedCount, isCircular ? OrbitColors.violet : OrbitColors.primary)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(child: _buildMetricLabel('In Progress:', summary.decisionInProgressCount, OrbitColors.accent)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildMetricLabel('Decision Recorded:', summary.decisionRecordedCount, OrbitColors.success)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(child: _buildMetricLabel('Ready for MJPAU:', summary.readyForMjpauCount, OrbitColors.primary)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildMetricLabel('Total Cases:', summary.totalOperationalCases, OrbitColors.textPrimary)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Action Button
            SizedBox(
              width: double.infinity,
              height: 34,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isCircular ? OrbitColors.violet : OrbitColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () => widget.onSelectFaculty(summary.faculty),
                icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                label: const Text('Open Faculty Workspace', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricLabel(String label, int count, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
          ),
        ),
      ],
    );
  }

  Widget _buildCrossFacultyPipeline() {
    var list = widget.viewModel.cases;

    if (_pipelineFacultyFilter != 'All') {
      final short = OrbitFaculty.shortName(_pipelineFacultyFilter).toUpperCase();
      list = list.where((c) => c.facultyShort.toUpperCase() == short || c.faculty == _pipelineFacultyFilter).toList();
    }

    if (_pipelineStageFilter != 'All') {
      switch (_pipelineStageFilter) {
        case 'Awaiting Program Director Endorsement':
          list = list.where((c) => !c.isPdEndorsed && !c.isGrandfatheredLegacyCase).toList();
          break;
        case 'Awaiting OUMGC Verification':
          list = list.where((c) => c.isPdEndorsed && !c.isOumgcVerified && !c.isGrandfatheredLegacyCase).toList();
          break;
        case 'Ready for Staging':
        case 'Ready for PGC Staging':
          list = list.where((c) => c.isReadyForPgcStaging).toList();
          break;
        case 'Decided':
          list = list.where((c) => c.pgcOutcome != PgcDeliberationOutcome.pending).toList();
          break;
      }
    }

    if (_pipelineSearch.isNotEmpty) {
      final q = _pipelineSearch.toLowerCase();
      list = list.where((c) =>
        c.candidateName.toLowerCase().contains(q) ||
        c.candidateId.toLowerCase().contains(q) ||
        c.programme.toLowerCase().contains(q) ||
        c.orbitCaseRef.toLowerCase().contains(q)
      ).toList();
    }

    return OrbitCard(
      title: 'Cross-Faculty Management Overview Pipeline',
      subtitle: 'Authoritative cross-faculty monitoring of upstream endorsement gates, OUMGC verifications, and PGC staging',
      titleIcon: Icons.table_chart_outlined,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Toolbar
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 220,
                height: 36,
                child: TextField(
                  style: const TextStyle(fontSize: 12),
                  onChanged: (val) => setState(() => _pipelineSearch = val),
                  decoration: const InputDecoration(
                    hintText: 'Search candidate or ref...',
                    prefixIcon: Icon(Icons.search, size: 16),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    isDense: true,
                  ),
                ),
              ),
              DropdownButton<String>(
                value: _pipelineFacultyFilter,
                style: const TextStyle(fontSize: 12, color: OrbitColors.text),
                items: ['All', ...OrbitFaculty.allFaculties].map((f) => DropdownMenuItem(
                  value: f,
                  child: Text(f == 'All' ? 'All Faculties' : OrbitFaculty.shortName(f)),
                )).toList(),
                onChanged: (val) => setState(() => _pipelineFacultyFilter = val ?? 'All'),
              ),
              DropdownButton<String>(
                value: _pipelineStageFilter,
                style: const TextStyle(fontSize: 12, color: OrbitColors.text),
                items: const [
                  DropdownMenuItem(value: 'All', child: Text('All Stages')),
                  DropdownMenuItem(value: 'Awaiting Program Director Endorsement', child: Text('Awaiting Program Director Endorsement')),
                  DropdownMenuItem(value: 'Awaiting OUMGC Verification', child: Text('Awaiting OUMGC Verification')),
                  DropdownMenuItem(value: 'Ready for Staging', child: Text('Ready for Staging')),
                  DropdownMenuItem(value: 'Decided', child: Text('Decided in PGC')),
                ],
                onChanged: (val) => setState(() => _pipelineStageFilter = val ?? 'All'),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Overview Table
          LayoutBuilder(
            builder: (context, constraints) {
              const tableMinWidth = 1060.0;
              final effectiveWidth = constraints.maxWidth < tableMinWidth ? tableMinWidth : constraints.maxWidth;

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: effectiveWidth,
                  child: Table(
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    columnWidths: const {
                      0: FlexColumnWidth(2.4), // Ref / Candidate
                      1: FlexColumnWidth(2.2), // Faculty / Programme
                      2: FlexColumnWidth(1.2), // Application
                      3: FlexColumnWidth(2.0), // Program Director Endorsement
                      4: FlexColumnWidth(2.0), // OUMGC Verification Gate
                      5: FlexColumnWidth(1.6), // PGC Readiness
                      6: FlexColumnWidth(1.6), // Actions
                    },
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          border: Border(bottom: BorderSide(color: OrbitColors.border, width: 1.0)),
                        ),
                        children: [
                          _buildTableHeaderCell('Ref / Candidate'),
                          _buildTableHeaderCell('Faculty / Programme'),
                          _buildTableHeaderCell('Application'),
                          _buildTableHeaderCell('Program Director Endorsement'),
                          _buildTableHeaderCell('OUMGC Verification Gate'),
                          _buildTableHeaderCell('PGC Readiness'),
                          _buildTableHeaderCell('Actions'),
                        ],
                      ),
                      ...list.take(15).map((c) {
                        final isPdDone = c.isPdEndorsed;
                        final isOumgcDone = c.isOumgcVerified;
                        final isReadyForStaging = c.isReadyForPgcStaging;
                        final isGrandfathered = c.isGrandfatheredLegacyCase;

                        return TableRow(
                          decoration: const BoxDecoration(
                            border: Border(bottom: BorderSide(color: OrbitColors.border, width: 0.5)),
                          ),
                          children: [
                            // Ref / Candidate
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.candidateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  Text('${c.orbitCaseRef} • ${c.candidateId}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                                ],
                              ),
                            ),
                            // Faculty / Programme
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.facultyShort, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  Text(c.programme, style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted), maxLines: 1),
                                ],
                              ),
                            ),
                            // Application
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              child: OrbitBadge(label: c.applicationType, variant: OrbitBadgeVariant.primary),
                            ),
                            // Program Director Endorsement
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              child: Tooltip(
                                message: c.isPdConflicted
                                    ? 'Alternate Endorsement Required (${c.pdConflictReason ?? "Conflict Detected"})'
                                    : (isPdDone
                                        ? 'Program Director Endorsed'
                                        : (isGrandfathered ? 'Grandfathered: Legitimate historical entry in legacy PGC workflow' : 'Awaiting Program Director Endorsement')),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      c.isPdConflicted
                                          ? Icons.warning_amber_rounded
                                          : (isPdDone
                                              ? Icons.check_circle
                                              : (isGrandfathered ? Icons.history_edu_outlined : Icons.hourglass_top)),
                                      color: c.isPdConflicted
                                          ? OrbitColors.danger
                                          : (isPdDone
                                              ? OrbitColors.success
                                              : (isGrandfathered ? OrbitColors.info : OrbitColors.warning)),
                                      size: 16,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        c.isPdConflicted
                                            ? 'Program Director COI'
                                            : (isPdDone
                                                ? 'Endorsed'
                                                : (isGrandfathered ? 'Grandfathered (Legacy PGC)' : 'Awaiting Program Director')),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: c.isPdConflicted
                                              ? OrbitColors.danger
                                              : (isPdDone
                                                  ? OrbitColors.success
                                                  : (isGrandfathered ? OrbitColors.info : OrbitColors.warning)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // OUMGC Verification Gate
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isOumgcDone
                                        ? Icons.verified
                                        : (isGrandfathered
                                            ? Icons.verified_outlined
                                            : (!isPdDone ? Icons.lock_clock : Icons.pending_actions)),
                                    color: isOumgcDone
                                        ? OrbitColors.success
                                        : (isGrandfathered
                                            ? OrbitColors.info
                                            : (!isPdDone ? OrbitColors.textMuted : OrbitColors.info)),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      isOumgcDone
                                          ? 'Verified'
                                          : (isGrandfathered
                                              ? 'Legacy M02 Verified'
                                              : (!isPdDone ? 'Pending Program Director Endorsement' : 'Awaiting OUMGC Verification')),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isOumgcDone
                                            ? OrbitColors.success
                                            : (isGrandfathered
                                                ? OrbitColors.info
                                                : (!isPdDone ? OrbitColors.textMuted : OrbitColors.info)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // PGC Readiness
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              child: OrbitBadge(
                                label: isGrandfathered
                                    ? 'Legacy PGC'
                                    : (isReadyForStaging ? 'Ready for Staging ✅' : 'Upstream Gates Pending ⏳'),
                                variant: isGrandfathered
                                    ? OrbitBadgeVariant.info
                                    : (isReadyForStaging ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning),
                              ),
                            ),
                            // Actions
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (c.isPdConflicted)
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: OrbitColors.danger,
                                        side: const BorderSide(color: OrbitColors.danger),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () => PdEndorsementModal.show(
                                        context,
                                        governanceCase: c,
                                        viewModel: widget.viewModel,
                                      ),
                                      icon: const Icon(Icons.alt_route, size: 14),
                                      label: const Text('View Routing', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                    )
                                  else if (!isPdDone && !isGrandfathered)
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: OrbitColors.warning,
                                        side: const BorderSide(color: OrbitColors.warning),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () => PdEndorsementModal.show(
                                        context,
                                        governanceCase: c,
                                        viewModel: widget.viewModel,
                                      ),
                                      icon: const Icon(Icons.rate_review_outlined, size: 14),
                                      label: const Text('View Status', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                    )
                                  else if (!isOumgcDone && !isGrandfathered)
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: OrbitColors.info,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () => OumgcVerificationModal.show(
                                        context,
                                        governanceCase: c,
                                        viewModel: widget.viewModel,
                                      ),
                                      icon: const Icon(Icons.rule_folder_outlined, size: 14),
                                      label: const Text('Verify Application', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                    )
                                  else
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: OrbitColors.success,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () => PdEndorsementModal.show(
                                        context,
                                        governanceCase: c,
                                        viewModel: widget.viewModel,
                                      ),
                                      icon: const Icon(Icons.open_in_new_rounded, size: 14),
                                      label: const Text('Open Case', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                    ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(Icons.visibility_outlined, size: 16, color: OrbitColors.textMuted),
                                    tooltip: 'Preview Committee Paper',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                    onPressed: () => PdEndorsementModal.show(
                                      context,
                                      governanceCase: c,
                                      viewModel: widget.viewModel,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: OrbitColors.textPrimary),
      ),
    );
  }
}
