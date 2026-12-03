import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import 'committee_paper_preview_modal.dart';
import 'master_paper_preview_modal.dart';
import 'record_decision_modal.dart';
import 'record_mjpau_outcome_modal.dart';

/// Faculty-Scoped MJPAU Workspace with 8 Lifecycle Stages & Independent Paper Management
class FacultyMjpauWorkspaceView extends StatefulWidget {
  const FacultyMjpauWorkspaceView({
    super.key,
    required this.faculty,
    required this.viewModel,
    required this.onBackToLanding,
  });

  final String faculty;
  final GovernanceViewModel viewModel;
  final VoidCallback onBackToLanding;

  @override
  State<FacultyMjpauWorkspaceView> createState() => _FacultyMjpauWorkspaceViewState();
}

class _FacultyMjpauWorkspaceViewState extends State<FacultyMjpauWorkspaceView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Set<String> _selectedReadyCaseIds = {};
  int _selectedTabIndex = 0;
  String _searchQuery = '';

  static const List<String> _subTabs = [
    'Ready for MJPAU',
    'Paper Preparation',
    'Submitted',
    'Decision Pending',
    'Decision Recorded',
    'Awaiting Minutes',
    'Minutes Confirmed',
    'Operational Handoff',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _subTabs.length, vsync: this, initialIndex: 0);
    _tabController.addListener(() {
      if (_tabController.index != _selectedTabIndex) {
        setState(() {
          _selectedTabIndex = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openFacultyPaperPreview(BuildContext context, String cycleCode) {
    final summary = widget.viewModel.getFacultyMjpauSummary(widget.faculty, cycleCode: cycleCode);
    if (summary.selectedCasesCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No cases selected for this faculty paper. Empty paper will not be generated.'),
          backgroundColor: OrbitColors.warning,
        ),
      );
      return;
    }

    final paper = widget.viewModel.getFacultyMjpauMasterPaper(widget.faculty, cycleCode: cycleCode);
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

  void _openSingleCasePaperPreview(BuildContext context, GovernanceCase c) {
    CommitteePaperPreviewModal.show(
      context,
      governanceCase: c,
      viewModel: widget.viewModel,
      onFinalisePaper: (caseId) {
        widget.viewModel.finalisePaper(caseId, 'Prof. Dato’ Dr. Mansor Fadzil (Chair)');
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
            content: Text('MJPAU decision recorded for ${c.candidateName} • Awaiting Minutes.'),
            duration: const Duration(seconds: 3),
          ),
        );
      },
    );
  }

  void _showConfirmMinutesDialog(BuildContext context, GovernanceCase c, String cycleCode) {
    final refController = TextEditingController(text: 'MJPAU/MIN/2026/04-${c.id}');
    final excerptController = TextEditingController(
        text: c.mjpauDecisionSnapshot?.remarks ?? 'Decision confirmed in official meeting minutes.');
    String selectedOutcome = c.mjpauDecisionSnapshot?.decision ?? 'Diluluskan';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Confirm Minutes for ${c.candidateName}'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Application: ${c.applicationType} • Faculty: ${widget.faculty}',
                      style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
                  const SizedBox(height: 12),
                  const Text('Official Decision Outcome',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    initialValue: selectedOutcome,
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                    items: const [
                      DropdownMenuItem(value: 'Diluluskan', child: Text('Diluluskan / Approved')),
                      DropdownMenuItem(
                          value: 'Diluluskan dengan Syarat', child: Text('Diluluskan dengan Syarat / Conditional')),
                      DropdownMenuItem(value: 'Ditangguhkan', child: Text('Ditangguhkan / Deferred')),
                      DropdownMenuItem(value: 'Tidak Diluluskan', child: Text('Tidak Diluluskan / Rejected')),
                    ],
                    onChanged: (val) => setDialogState(() => selectedOutcome = val ?? selectedOutcome),
                  ),
                  const SizedBox(height: 12),
                  const Text('Minutes Reference', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: refController,
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 12),
                  const Text('Minutes Excerpt / Remarks',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: excerptController,
                    maxLines: 2,
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.viewModel.confirmMjpauMinutes(
                  caseId: c.id,
                  cycleCode: cycleCode,
                  meetingDate: '15 Oct 2026',
                  minutesReference: refController.text.trim(),
                  dateReceived: '18 Oct 2026',
                  officialDecision: selectedOutcome,
                  remarksConditions: excerptController.text.trim(),
                  confirmedBy: 'Puan Roslina binti Mansor (Secretariat)',
                  verifiedBy: 'Prof. Dato’ Dr. Mansor Fadzil (Chair)',
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Minutes confirmed for ${c.candidateName}. Operational handoff dispatched.'),
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.success,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm Minutes & Dispatch Handoff'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAuthorisedRevisionDialog(BuildContext context, String cycleCode) {
    final summary = widget.viewModel.getFacultyMjpauSummary(widget.faculty, cycleCode: cycleCode);
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Create Authorised Revision for ${summary.facultyShort}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Submitted version (${summary.paperVersion}) is immutable and preserved in audit history. Creating an authorised revision generates ${summary.paperVersion == "V01" ? "V02" : "next version"} for ${summary.facultyShort} only. Other faculty papers will remain unaffected.',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            const Text('Revision Justification / Authority',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            TextField(
              controller: reasonController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'e.g. Administrative amendment authorised by DVC / Dean...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) return;
              Navigator.of(ctx).pop();
              widget.viewModel.createFacultyMjpauPaperRevision(
                faculty: widget.faculty,
                cycleCode: cycleCode,
                reason: reason,
                authorisedOfficer: 'Puan Roslina (Senior Governance Officer)',
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Authorised revision created for ${summary.facultyShort}.'),
                  duration: const Duration(seconds: 3),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.warning,
              foregroundColor: Colors.white,
            ),
            child: const Text('Create Revision'),
          ),
        ],
      ),
    );
  }

  void _submitFacultyPaperToSecretariat(BuildContext context, String cycleCode) {
    final summary = widget.viewModel.getFacultyMjpauSummary(widget.faculty, cycleCode: cycleCode);
    if (summary.selectedCasesCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cannot submit ${summary.facultyShort} paper: No cases selected into this meeting.'),
          backgroundColor: OrbitColors.warning,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Submit ${summary.facultyShort} Paper to MJPAU Secretariat?'),
        content: Text(
          'This will formally submit ${summary.paperReference} with ${summary.selectedCasesCount} cases to the University Secretariat. Case status will update to "Submitted to Secretariat — Awaiting MJPAU Decision". Once submitted, paper versions become immutable.',
          style: const TextStyle(fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              final success = widget.viewModel.submitFacultyMjpauPaperToSecretariat(widget.faculty, cycleCode);
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${summary.facultyShort} paper successfully submitted to Secretariat.'),
                    duration: const Duration(seconds: 3),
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
    final summary = widget.viewModel.getFacultyMjpauSummary(widget.faculty, cycleCode: cycleCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Breadcrumbs & Navigation
        Row(
          children: [
            TextButton.icon(
              onPressed: widget.onBackToLanding,
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('All Faculties Overview'),
            ),
            const SizedBox(width: 8),
            const Text('›', style: TextStyle(color: OrbitColors.textMuted, fontSize: 16)),
            const SizedBox(width: 8),
            Text(
              widget.faculty,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ],
        ),

        const SizedBox(height: OrbitSpacing.md),

        // Workspace Header Card
        _buildWorkspaceHeaderCard(summary, cycleCode),

        const SizedBox(height: OrbitSpacing.lg),

        // 8 Lifecycle Stages Navigation Bar
        _buildTabBar(summary),

        const SizedBox(height: OrbitSpacing.md),

        // Tab Content
        _buildTabContent(summary, cycleCode),
      ],
    );
  }

  Widget _buildWorkspaceHeaderCard(FacultyMjpauSummary summary, String cycleCode) {
    final isConcluded = summary.isConcluded;
    final isSubmitted = summary.isSubmitted;
    final canPreview = summary.selectedCasesCount > 0;
    final canSubmit = !isSubmitted && !isConcluded && summary.selectedCasesCount > 0;

    return OrbitCard(
      title: 'MJPAU Workspace — ${summary.facultyShort} (${summary.mjpauMeetingRef})',
      subtitle: '${summary.faculty} • ${summary.paperReference}',
      titleIcon: Icons.account_balance_rounded,
      headerAction: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OrbitBadge(
            label: summary.paperVersion,
            variant: OrbitBadgeVariant.secondary,
          ),
          OrbitBadge(
            label: isConcluded
                ? 'Approved by MJPAU (${summary.mjpauMeetingRef}) · Locked'
                : (isSubmitted ? 'Submitted to Secretariat' : 'Draft / In Preparation'),
            variant: isConcluded
                ? OrbitBadgeVariant.success
                : (isSubmitted ? OrbitBadgeVariant.info : OrbitBadgeVariant.warning),
          ),
          Tooltip(
            message: canPreview
                ? 'Preview canonical MJPAU paper for ${summary.facultyShort}'
                : 'No cases selected — add eligible cases first',
            child: OutlinedButton.icon(
              onPressed: canPreview ? () => _openFacultyPaperPreview(context, cycleCode) : null,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.menu_book_rounded, size: 14),
              label: const Text('Preview Faculty Paper',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
          if (isConcluded)
            ElevatedButton.icon(
              key: ValueKey('view_past_papers_archive_${summary.facultyShort}'),
              onPressed: () => widget.viewModel.selectTab(5),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.success,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.inventory_2_rounded, size: 14),
              label: const Text('View in Past Papers Archive',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            )
          else if (!isSubmitted)
            Tooltip(
              message: canSubmit
                  ? 'Submit ${summary.facultyShort} paper to Secretariat'
                  : 'Add cases to paper before submitting',
              child: ElevatedButton.icon(
                onPressed: canSubmit ? () => _submitFacultyPaperToSecretariat(context, cycleCode) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.muniraViolet,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.send_rounded, size: 14),
                label: const Text('Submit Paper',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            )
          else ...[
            Tooltip(
              message: 'Record official MJPAU decisions for ${summary.facultyShort} submitted cases',
              child: ElevatedButton.icon(
                onPressed: () {
                  RecordMjpauOutcomeModal.show(
                    context,
                    viewModel: widget.viewModel,
                    initialCycleCode: cycleCode,
                    facultyFilter: widget.faculty,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.gavel_rounded, size: 14),
                label: const Text('Record Decisions',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _showAuthorisedRevisionDialog(context, cycleCode),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.warning,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.edit_note_rounded, size: 14),
              label: const Text('Create Revision',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ],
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
                    const Icon(Icons.description_outlined, size: 16, color: OrbitColors.muniraViolet),
                    const SizedBox(width: 6),
                    Text('Paper Reference: ${summary.paperReference}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.how_to_reg_outlined, size: 16, color: OrbitColors.muniraViolet),
                    const SizedBox(width: 6),
                    Text('Decision Status: ${summary.decisionStatus}',
                        style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.history_rounded, size: 16, color: OrbitColors.muniraViolet),
                    const SizedBox(width: 6),
                    Text('Last Updated: ${summary.lastUpdated}',
                        style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(FacultyMjpauSummary summary) {
    return Container(
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelColor: OrbitColors.muniraViolet,
        unselectedLabelColor: OrbitColors.textSecondary,
        labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, fontFamily: 'Outfit'),
        unselectedLabelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, fontFamily: 'Outfit'),
        indicatorColor: OrbitColors.muniraViolet,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab,
        tabs: _subTabs.map((tabName) {
          final count = summary.stageCounts[tabName] ?? 0;
          return Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tabName),
                const SizedBox(width: 6),
                _buildTabBadge(count),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTabBadge(int count) {
    if (count == 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: OrbitColors.muniraViolet.withValues(alpha: 0.12),
        borderRadius: OrbitSpacing.borderRadiusSm,
      ),
      child: Text(
        '$count',
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: OrbitColors.muniraViolet),
      ),
    );
  }

  Widget _buildTabContent(FacultyMjpauSummary summary, String cycleCode) {
    final activeTabName = _subTabs[_selectedTabIndex];
    final isReadyTab = activeTabName == 'Ready for MJPAU';

    final cases = isReadyTab
        ? widget.viewModel.getFacultyMjpauEligibleCases(widget.faculty, cycleCode: cycleCode)
        : widget.viewModel.getFacultyMjpauInMeetingCases(widget.faculty, cycleCode, stageTab: activeTabName);

    final filteredCases = cases.where((c) {
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      return c.candidateName.toLowerCase().contains(query) ||
          c.candidateId.toLowerCase().contains(query) ||
          c.programme.toLowerCase().contains(query) ||
          c.applicationType.toLowerCase().contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Controls Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Search Input
            SizedBox(
              width: 320,
              height: 36,
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: const InputDecoration(
                  hintText: 'Search candidate or programme...',
                  prefixIcon: Icon(Icons.search, size: 16),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),

            // Selection Action when in Ready for MJPAU Tab
            if (isReadyTab && filteredCases.isNotEmpty) ...[
              ElevatedButton.icon(
                onPressed: _selectedReadyCaseIds.isNotEmpty
                    ? () {
                        widget.viewModel.addCasesToFacultyMjpauMeeting(
                          _selectedReadyCaseIds.toList(),
                          widget.faculty,
                          cycleCode,
                        );
                        final addedCount = _selectedReadyCaseIds.length;
                        setState(() {
                          _selectedReadyCaseIds.clear();
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('$addedCount case(s) added to ${summary.facultyShort} Meeting ${summary.mjpauMeetingRef}.'),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.muniraViolet,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                icon: const Icon(Icons.playlist_add_check_rounded, size: 16),
                label: Text(
                  'Add Selected to MJPAU Meeting ${summary.mjpauMeetingRef}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),

        const SizedBox(height: OrbitSpacing.md),

        // Candidates Table
        _buildCandidatesTable(filteredCases, isReadyTab, cycleCode),
      ],
    );
  }

  Widget _buildCandidatesTable(List<GovernanceCase> cases, bool isReadyTab, String cycleCode) {
    if (cases.isEmpty) {
      return OrbitCard(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.inbox_outlined, size: 40, color: OrbitColors.textMuted),
              const SizedBox(height: 8),
              Text(
                isReadyTab ? 'No eligible cases waiting for MJPAU' : 'No cases in this stage',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                isReadyTab
                    ? 'Only candidates with valid PGC endorsement and locked evidence appear here.'
                    : 'Cases will appear here as they progress through the MJPAU meeting lifecycle.',
                style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    return OrbitCard(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tableMinWidth = isReadyTab ? 1080.0 : 1040.0;
          final effectiveWidth = constraints.maxWidth < tableMinWidth ? tableMinWidth : constraints.maxWidth;

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: effectiveWidth,
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: {
                  if (isReadyTab) 0: const FixedColumnWidth(44),
                  (isReadyTab ? 1 : 0): const FlexColumnWidth(2.6),
                  (isReadyTab ? 2 : 1): const FlexColumnWidth(2.2),
                  (isReadyTab ? 3 : 2): const FlexColumnWidth(1.2),
                  (isReadyTab ? 4 : 3): const FlexColumnWidth(1.8),
                  (isReadyTab ? 5 : 4): const FlexColumnWidth(1.6),
                  (isReadyTab ? 6 : 5): const FlexColumnWidth(1.6),
                  (isReadyTab ? 7 : 6): const FlexColumnWidth(1.4),
                },
                children: [
                  TableRow(
                    decoration: const BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      border: Border(bottom: BorderSide(color: OrbitColors.border, width: 1.0)),
                    ),
                    children: [
                      if (isReadyTab)
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Checkbox(
                            value: cases.isNotEmpty && cases.every((c) => _selectedReadyCaseIds.contains(c.id)),
                            onChanged: (val) {
                              setState(() {
                                if (val == true) {
                                  _selectedReadyCaseIds.addAll(cases.map((c) => c.id));
                                } else {
                                  _selectedReadyCaseIds.removeAll(cases.map((c) => c.id));
                                }
                              });
                            },
                          ),
                        ),
                      _buildTableHeaderCell('Candidate Details'),
                      _buildTableHeaderCell('Programme'),
                      _buildTableHeaderCell('Application'),
                      _buildTableHeaderCell('PGC Provenance'),
                      _buildTableHeaderCell('PGC Decision'),
                      _buildTableHeaderCell('MJPAU Status'),
                      _buildTableHeaderCell('Action'),
                    ],
                  ),
                  ...cases.map((c) {
                    final isChecked = _selectedReadyCaseIds.contains(c.id);

                    return TableRow(
                      decoration: BoxDecoration(
                        border: const Border(bottom: BorderSide(color: OrbitColors.border, width: 0.5)),
                        color: isChecked ? OrbitColors.muniraViolet.withValues(alpha: 0.04) : null,
                      ),
                      children: [
                        if (isReadyTab)
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Checkbox(
                              value: isChecked,
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedReadyCaseIds.add(c.id);
                                  } else {
                                    _selectedReadyCaseIds.remove(c.id);
                                  }
                                });
                              },
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.candidateName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              Text('${c.candidateId} • ${c.orbitCaseRef}',
                                  style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: Text(c.programme, style: const TextStyle(fontSize: 11.5)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: OrbitBadge(
                            label: c.applicationType,
                            variant: OrbitBadgeVariant.secondary,
                          ),
                        ),
                        // PGC Provenance
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.pgcSourceMeetingTitle,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon)),
                              Text(c.submissionDate,
                                  style: const TextStyle(fontSize: 10, color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        // PGC Decision
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: OrbitBadge(
                            label: c.pgcDecisionStatus,
                            variant: c.isReadyForMjpau ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                          ),
                        ),
                        // MJPAU Status
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          child: OrbitBadge(
                            label: MjpauWorkspaceStageHelper.resolveMjpauStatusLabel(c),
                            variant: MjpauWorkspaceStageHelper.resolveMjpauStatusVariant(c),
                          ),
                        ),
                        // Action Buttons
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              IconButton(
                                tooltip: 'View Candidate Dossier',
                                icon: const Icon(Icons.visibility_outlined, size: 16),
                                onPressed: () => _openSingleCasePaperPreview(context, c),
                              ),
                              if (_subTabs[_selectedTabIndex] == 'Decision Pending' ||
                                  _subTabs[_selectedTabIndex] == 'Submitted')
                                IconButton(
                                  tooltip: 'Record Decision',
                                  icon: const Icon(Icons.gavel_rounded, size: 16, color: OrbitColors.warning),
                                  onPressed: () => _openRecordDecisionModal(context, c, cycleCode),
                                ),
                              if (_subTabs[_selectedTabIndex] == 'Awaiting Minutes')
                                IconButton(
                                  tooltip: 'Confirm Minutes',
                                  icon: const Icon(Icons.verified_rounded, size: 16, color: OrbitColors.success),
                                  onPressed: () => _showConfirmMinutesDialog(context, c, cycleCode),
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
