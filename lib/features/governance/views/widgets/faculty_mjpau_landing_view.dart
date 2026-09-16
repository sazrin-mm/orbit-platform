import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import 'master_paper_preview_modal.dart';
import 'record_mjpau_outcome_modal.dart';

/// Faculty-Based Landing View for MJPAU Meetings with 5 Faculty Workspaces
class FacultyMjpauLandingView extends StatefulWidget {
  const FacultyMjpauLandingView({
    super.key,
    required this.viewModel,
    required this.onSelectFaculty,
  });

  final GovernanceViewModel viewModel;
  final ValueChanged<String> onSelectFaculty;

  @override
  State<FacultyMjpauLandingView> createState() => _FacultyMjpauLandingViewState();
}

class _FacultyMjpauLandingViewState extends State<FacultyMjpauLandingView> {
  void _openFacultyPaperPreview(BuildContext context, String faculty, String cycleCode) {
    final summary = widget.viewModel.getFacultyMjpauSummary(faculty, cycleCode: cycleCode);
    if (summary.selectedCasesCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No cases selected for ${summary.facultyShort}. Empty paper will not be generated.'),
          backgroundColor: OrbitColors.warning,
        ),
      );
      return;
    }

    final paper = widget.viewModel.getFacultyMjpauMasterPaper(faculty, cycleCode: cycleCode);
    MasterPaperPreviewModal.show(
      context,
      paper: paper,
      viewModel: widget.viewModel,
      onFinalise: (p) {
        widget.viewModel.saveMasterPaper(p.copyWith(
          isLocked: true,
          status: 'Finalised',
          finalisedDate: '15 Okt 2026, 05:00 PM',
          finalisedBy: 'Puan Roslina binti Mansor (MJPAU Secretariat)',
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCycle = widget.viewModel.cycles.firstWhere(
      (c) => c.committee == CommitteeType.mjpau,
      orElse: () => widget.viewModel.cycles.last,
    );
    final cycleCode = activeCycle.cycleCode;
    final summaries = widget.viewModel.allFacultyMjpauSummaries;

    final activeMeetingRef = GovernanceMeetingHelper.formatMeetingNumber(cycleCode);
    final vmIdentity = identityHashCode(widget.viewModel);
    final totalCases = widget.viewModel.cases.length;
    final readyCases = widget.viewModel.readyForMjpauCases;
    final foeEligible = widget.viewModel.getFacultyMjpauEligibleCases(OrbitFaculty.foe, cycleCode: cycleCode);
    final fbmEligible = widget.viewModel.getFacultyMjpauEligibleCases(OrbitFaculty.fbm, cycleCode: cycleCode);
    final fsshEligible = widget.viewModel.getFacultyMjpauEligibleCases(OrbitFaculty.fssh, cycleCode: cycleCode);
    final ftasEligible = widget.viewModel.getFacultyMjpauEligibleCases(OrbitFaculty.ftas, cycleCode: cycleCode);
    final fcaEligible = widget.viewModel.getFacultyMjpauEligibleCases(OrbitFaculty.fca, cycleCode: cycleCode);

    debugPrint('=== [FacultyMjpauLandingView RUNTIME TRACE] ===');
    debugPrint('Active Meeting Ref: $activeMeetingRef (Cycle: $cycleCode)');
    debugPrint('ViewModel Identity Hash: $vmIdentity');
    debugPrint('Total Cases in ViewModel: $totalCases');
    debugPrint('Ready for MJPAU Cases Count: ${readyCases.length}');
    for (final c in readyCases) {
      debugPrint('  -> Case ID: ${c.id}, Candidate: ${c.candidateName} (${c.candidateId}), Faculty: ${c.faculty}, Stage: ${c.stage.name}, PGC Decision: ${c.pgcDecisionStatus}, PGC Ref: ${c.pgcMeetingRef}, MJPAU Ref: ${c.mjpauMeetingRef}, Assigned Cycle: ${c.assignedCycleCode}, Eligible Gateway: ${c.isEligibleForMjpauGateway}');
    }
    debugPrint('Eligible Cases by Faculty:');
    debugPrint('  FoE  Eligible: ${foeEligible.length} cases');
    debugPrint('  FBM  Eligible: ${fbmEligible.length} cases');
    debugPrint('  FSSH Eligible: ${fsshEligible.length} cases');
    debugPrint('  FTAS Eligible: ${ftasEligible.length} cases');
    debugPrint('  FCA  Eligible: ${fcaEligible.length} cases');
    debugPrint('==============================================');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Banner / Meeting Header
        _buildMeetingHeaderCard(activeCycle),

        const SizedBox(height: OrbitSpacing.lg),

        // 5 Faculty Cards Grid
        _buildFacultyCardsGrid(summaries, cycleCode),

        const SizedBox(height: OrbitSpacing.xl),

        // Institutional Faculty Progress Overview
        _buildFacultyProgressTable(summaries, cycleCode),
      ],
    );
  }

  Widget _buildMeetingHeaderCard(CommitteeCycle cycle) {
    final meetingTitle = GovernanceMeetingHelper.formatMeetingTitle(cycle.committee, cycle.cycleCode);

    return OrbitCard(
      title: '$meetingTitle Workspace',
      subtitle: 'Mesyuarat Jawatankuasa Pengurusan Akademik Universiti — Faculty Agenda Paper Architecture',
      titleIcon: Icons.account_balance_rounded,
      headerAction: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const OrbitBadge(
            label: 'Faculty-Scoped Governance',
            variant: OrbitBadgeVariant.violet,
          ),
          ElevatedButton.icon(
            onPressed: () {
              RecordMjpauOutcomeModal.show(
                context,
                viewModel: widget.viewModel,
                onRecorded: () => setState(() {}),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.success,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.fact_check_outlined, size: 14),
            label: const Text('Record Batch Minutes', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              spacing: 12,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.event_available_rounded, size: 16, color: OrbitColors.muniraViolet),
                    const SizedBox(width: 6),
                    Text('Meeting Date: ${cycle.meetingDate} (${cycle.meetingTime})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(Icons.person_pin_rounded, size: 16, color: OrbitColors.muniraViolet),
                    Text('Chair: ${cycle.chairPerson}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(Icons.assignment_ind_outlined, size: 16, color: OrbitColors.muniraViolet),
                    Text('Secretariat: ${cycle.secretariat}', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFacultyCardsGrid(List<FacultyMjpauSummary> summaries, String cycleCode) {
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
            mainAxisExtent: 330,
          ),
          itemCount: summaries.length,
          itemBuilder: (context, index) {
            return _buildFacultyCard(summaries[index], cycleCode);
          },
        );
      },
    );
  }

  Widget _buildFacultyCard(FacultyMjpauSummary summary, String cycleCode) {
    final isSubmitted = summary.isSubmitted;

    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Faculty Short Badge, Meeting Ref, Paper Ref
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OrbitBadge(
                label: summary.facultyShort,
                variant: OrbitBadgeVariant.violet,
              ),
              OrbitBadge(
                label: isSubmitted
                    ? 'Submitted'
                    : (summary.selectedCasesCount > 0 ? 'In Preparation' : 'No Cases'),
                variant: isSubmitted
                    ? OrbitBadgeVariant.info
                    : (summary.selectedCasesCount > 0 ? OrbitBadgeVariant.warning : OrbitBadgeVariant.secondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            summary.faculty,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            summary.paperReference,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.muniraViolet),
          ),

          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),

          // Core Metrics
          _buildMetricRow('Eligible from PGC:', '${summary.eligibleCasesCount} Cases',
              summary.eligibleCasesCount > 0 ? OrbitColors.primary : OrbitColors.textMuted),
          const SizedBox(height: 4),
          _buildMetricRow('Selected for MJPAU:', '${summary.selectedCasesCount} Cases',
              summary.selectedCasesCount > 0 ? OrbitColors.muniraViolet : OrbitColors.textMuted),
          const SizedBox(height: 4),
          _buildMetricRow('Paper Version:', summary.selectedCasesCount > 0 ? summary.paperVersion : 'N/A',
              OrbitColors.textPrimary),
          const SizedBox(height: 4),
          _buildMetricRow('Submission Status:', summary.submissionStatus,
              isSubmitted ? OrbitColors.success : OrbitColors.textMuted),

          const SizedBox(height: OrbitSpacing.md),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: summary.selectedCasesCount > 0
                      ? () => _openFacultyPaperPreview(context, summary.faculty, cycleCode)
                      : null,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.menu_book_rounded, size: 13),
                  label: const Text('Preview Paper', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => widget.onSelectFaculty(summary.faculty),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.muniraViolet,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.folder_open_rounded, size: 13),
                  label: const Text('Open Agenda', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, Color valueColor) {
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
        Text(value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: valueColor)),
      ],
    );
  }

  Widget _buildFacultyProgressTable(List<FacultyMjpauSummary> summaries, String cycleCode) {
    return OrbitCard(
      title: 'Institutional Faculty Submissions Overview',
      subtitle: 'Authoritative submission tracking per faculty stream for Meeting ${GovernanceMeetingHelper.formatMeetingNumber(cycleCode)}',
      titleIcon: Icons.table_chart_outlined,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const tableMinWidth = 850.0;
          final effectiveWidth = constraints.maxWidth < tableMinWidth ? tableMinWidth : constraints.maxWidth;

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: effectiveWidth,
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: const {
                  0: FlexColumnWidth(2.5),
                  1: FlexColumnWidth(1.2),
                  2: FlexColumnWidth(1.2),
                  3: FlexColumnWidth(1.0),
                  4: FlexColumnWidth(1.8),
                  5: FlexColumnWidth(1.5),
                },
                children: [
                  TableRow(
                    decoration: const BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      border: Border(bottom: BorderSide(color: OrbitColors.border, width: 1.0)),
                    ),
                    children: [
                      _buildTableHeaderCell('Faculty'),
                      _buildTableHeaderCell('PGC Eligible'),
                      _buildTableHeaderCell('In Meeting'),
                      _buildTableHeaderCell('Version'),
                      _buildTableHeaderCell('Submission Status'),
                      _buildTableHeaderCell('Action'),
                    ],
                  ),
                  ...summaries.map((s) {
                    return TableRow(
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: OrbitColors.border, width: 0.5)),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.faculty, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              Text(s.paperReference, style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: Text('${s.eligibleCasesCount}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: Text('${s.selectedCasesCount}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: OrbitBadge(
                            label: s.selectedCasesCount > 0 ? s.paperVersion : '—',
                            variant: OrbitBadgeVariant.secondary,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: OrbitBadge(
                            label: s.submissionStatus,
                            variant: s.isSubmitted ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                          child: TextButton.icon(
                            onPressed: () => widget.onSelectFaculty(s.faculty),
                            icon: const Icon(Icons.arrow_forward, size: 14),
                            label: const Text('Workspace', style: TextStyle(fontSize: 11)),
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
    );
  }

  Widget _buildTableHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
      ),
    );
  }
}
