import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/presentation_window_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import 'circular_resolution_vote_modal.dart';
import 'committee_paper_preview_modal.dart';
import 'oumgc_verification_modal.dart';
import 'pd_endorsement_modal.dart';
import 'record_decision_modal.dart';

/// Faculty-Scoped PGC Workspace with 7 Sub-tabs & Mode-Specific Publication Controls
class FacultyPgcWorkspaceView extends StatefulWidget {
  const FacultyPgcWorkspaceView({
    super.key,
    required this.faculty,
    required this.viewModel,
    required this.onBackToLanding,
    required this.onNavigateToApplications,
  });

  final String faculty;
  final GovernanceViewModel viewModel;
  final VoidCallback onBackToLanding;
  final VoidCallback onNavigateToApplications;

  @override
  State<FacultyPgcWorkspaceView> createState() => _FacultyPgcWorkspaceViewState();
}

class _FacultyPgcWorkspaceViewState extends State<FacultyPgcWorkspaceView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Set<String> _selectedCaseIds = {};
  int _selectedTabIndex = 0;

  static const List<String> _subTabs = [
    'Awaiting Program Director',
    'OUMGC Verification',
    'Ready for Staging',
    'Published / Circulated',
    'Decision in Progress',
    'Decision Recorded',
    'Ready for MJPAU',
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

  void _openPaperPreview(BuildContext context, GovernanceCase c) {
    CommitteePaperPreviewModal.show(
      context,
      governanceCase: c,
      viewModel: widget.viewModel,
      onFinalisePaper: (caseId) {
        widget.viewModel.finalisePaper(caseId, 'Prof. Dr. Ahmad Zakaria (Dean/Chair)');
      },
    );
  }

  void _openRecordDecisionModal(BuildContext context, GovernanceCase c, String cycleCode) {
    RecordDecisionModal.show(
      context,
      governanceCase: c,
      committee: CommitteeType.pgc,
      cycleCode: cycleCode,
      viewModel: widget.viewModel,
      onDecisionRecorded: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PGC Decision for ${c.candidateName} recorded and synchronized.'),
            duration: const Duration(seconds: 3),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.viewModel.getFacultySummary(widget.faculty);
    final isCircular = summary.decisionMethod == PgcDecisionMethod.circularResolution;
    final activeCycle = widget.viewModel.activeCycle;
    final cycleCode = activeCycle?.cycleCode ?? 'PGC Cycle 09/2026';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Breadcrumbs & Back Navigation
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

        // Workspace Header Tile with Mode Indicators and Actions
        _buildWorkspaceHeaderCard(summary, isCircular, cycleCode),

        const SizedBox(height: OrbitSpacing.lg),

        // 7 Sub-Tabs Navigation Bar
        _buildTabBar(),

        const SizedBox(height: OrbitSpacing.md),

        // Tab Content
        _buildTabContent(summary, isCircular, cycleCode),
      ],
    );
  }

  Widget _buildWorkspaceHeaderCard(FacultyPgcSummary summary, bool isCircular, String cycleCode) {
    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (isCircular ? OrbitColors.violet : OrbitColors.primary).withValues(alpha: 0.12),
              borderRadius: OrbitSpacing.borderRadiusMd,
            ),
            child: Icon(
              isCircular ? Icons.mark_email_read_outlined : Icons.groups_outlined,
              color: isCircular ? OrbitColors.violet : OrbitColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      widget.faculty,
                      style: OrbitTypography.pageTitle(color: OrbitColors.textPrimary),
                    ),
                    OrbitBadge(
                      label: isCircular ? 'Circular Resolution Mode' : 'Meeting Mode',
                      variant: isCircular ? OrbitBadgeVariant.violet : OrbitBadgeVariant.primary,
                    ),
                    OrbitBadge(
                      label: cycleCode,
                      variant: OrbitBadgeVariant.secondary,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  isCircular
                      ? 'Decisions for ${summary.facultyShort} are deliberated and decided via PGC Circular Resolution with formal quorum & voting thresholds.'
                      : 'Decisions for ${summary.facultyShort} are published for member pre-read and deliberated live in formal PGC Meeting Mode.',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
              ],
            ),
          ),
          // Action Buttons
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (!isCircular) ...[
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    widget.viewModel.publishToPgcMembers(
                      faculty: widget.faculty,
                      cycleCode: cycleCode,
                      publishedBy: 'Encik Hafiz bin Yusof (Secretariat Officer)',
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('PGC Master Paper for ${summary.facultyShort} published for PGC Pre-Read.'),
                        backgroundColor: OrbitColors.success,
                      ),
                    );
                  },
                  icon: const Icon(Icons.send_outlined, size: 16),
                  label: const Text('Publish to PGC Members'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.accent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    PresentationWindowService.openPresentationWindow(
                      context,
                      type: 'master_paper',
                      documentId: 'pgc_${summary.facultyShort}_09_2026',
                      cycleCode: cycleCode,
                    );
                  },
                  icon: const Icon(Icons.tv_rounded, size: 16),
                  label: const Text('Present PGC Master Paper'),
                ),
              ] else ...[
                Builder(
                  builder: (context) {
                    final selectedCount = _selectedCaseIds.length;
                    return ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.violet,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: OrbitColors.surfaceSubdued,
                        disabledForegroundColor: OrbitColors.textMuted,
                      ),
                      onPressed: selectedCount == 0
                          ? null
                          : () {
                              final idsToCirculate = _selectedCaseIds.toList();
                              widget.viewModel.sendForCircularResolution(
                                caseIds: idsToCirculate,
                                faculty: widget.faculty,
                                cycleCode: cycleCode,
                                openedBy: 'Secretariat Officer (Encik Hafiz bin Yusof)',
                              );
                              setState(() => _selectedCaseIds.clear());
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'PGC Paper for ${summary.facultyShort} sent for Circular Resolution ($selectedCount selected case${selectedCount > 1 ? "s" : ""}).',
                                  ),
                                  backgroundColor: OrbitColors.violet,
                                ),
                              );
                            },
                      icon: const Icon(Icons.forward_to_inbox_rounded, size: 16),
                      label: Text(
                        selectedCount > 0
                            ? 'Send $selectedCount Selected Case${selectedCount > 1 ? "s" : ""} for Circular Resolution'
                            : 'Send 0 Selected Cases for Circular Resolution',
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        onTap: (index) {
          setState(() {
            _selectedTabIndex = index;
            _selectedCaseIds.clear();
          });
        },
        indicatorColor: OrbitColors.primary,
        indicatorWeight: 3,
        labelColor: OrbitColors.primary,
        unselectedLabelColor: OrbitColors.textMuted,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        tabs: _subTabs.map((title) {
          final count = widget.viewModel.getFacultyCases(widget.faculty, subTab: title).length;
          return Tab(
            key: ValueKey('workspace_tab_$title'),
            text: count > 0 ? '$title ($count)' : title,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTabContent(FacultyPgcSummary summary, bool isCircular, String cycleCode) {
    final currentSubTab = _subTabs[_selectedTabIndex];
    final cases = widget.viewModel.getFacultyCases(widget.faculty, subTab: currentSubTab);

    return OrbitCard(
      title: '$currentSubTab (${cases.length} Cases)',
      subtitle: 'Processing pipeline for ${summary.facultyShort} postgraduate candidates',
      titleIcon: Icons.folder_open_outlined,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: cases.isEmpty
          ? _buildEmptyState(currentSubTab)
          : _buildCasesTable(cases, currentSubTab, isCircular, cycleCode),
    );
  }

  Widget _buildEmptyState(String subTab) {
    return Container(
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      child: Column(
        children: [
          const Icon(Icons.inbox_outlined, size: 40, color: OrbitColors.textMuted),
          const SizedBox(height: 8),
          Text(
            'No cases currently in "$subTab"',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: OrbitColors.textMuted),
          ),
          const SizedBox(height: 4),
          const Text(
            'Cases will appear here as upstream gates and deliberations advance.',
            style: TextStyle(fontSize: 11, color: OrbitColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildCasesTable(List<GovernanceCase> cases, String subTab, bool isCircular, String cycleCode) {
    final isStagingTab = subTab == 'Ready for Staging';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isStagingTab) ...[
          // Batch Staging Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Checkbox(
                      value: cases.isNotEmpty && _selectedCaseIds.length == cases.length,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedCaseIds.addAll(cases.map((c) => c.id));
                          } else {
                            _selectedCaseIds.clear();
                          }
                        });
                      },
                    ),
                    Text(
                      'Select All (${_selectedCaseIds.length} / ${cases.length} selected)',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCircular ? OrbitColors.violet : OrbitColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _selectedCaseIds.isEmpty
                      ? null
                      : () {
                          final count = _selectedCaseIds.length;
                          widget.viewModel.addCasesToPgcCycle(
                            _selectedCaseIds.toList(),
                            cycleCode,
                          );
                          setState(() => _selectedCaseIds.clear());
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added $count case(s) to $cycleCode agenda.'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                  icon: const Icon(Icons.playlist_add_check, size: 16),
                  label: Text('Stage Selected into $cycleCode'),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.md),
        ],

        // Liquid Responsive Table
        LayoutBuilder(
          builder: (context, constraints) {
            final tableMinWidth = isStagingTab ? 1100.0 : 1060.0;
            final effectiveWidth = constraints.maxWidth < tableMinWidth ? tableMinWidth : constraints.maxWidth;

            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: effectiveWidth,
                child: Table(
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  columnWidths: {
                    if (isStagingTab) 0: const FixedColumnWidth(44),
                    (isStagingTab ? 1 : 0): const FlexColumnWidth(2.6),
                    (isStagingTab ? 2 : 1): const FlexColumnWidth(1.2),
                    (isStagingTab ? 3 : 2): const FlexColumnWidth(2.2),
                    (isStagingTab ? 4 : 3): const FlexColumnWidth(2.0),
                    (isStagingTab ? 5 : 4): const FlexColumnWidth(2.0),
                    (isStagingTab ? 6 : 5): const FlexColumnWidth(1.6),
                    (isStagingTab ? 7 : 6): const FlexColumnWidth(1.6),
                  },
                  children: [
                    TableRow(
                      decoration: const BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        border: Border(bottom: BorderSide(color: OrbitColors.border, width: 1.0)),
                      ),
                      children: [
                        if (isStagingTab)
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Checkbox(
                              value: cases.isNotEmpty && _selectedCaseIds.length == cases.length,
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedCaseIds.addAll(cases.map((c) => c.id));
                                  } else {
                                    _selectedCaseIds.clear();
                                  }
                                });
                              },
                            ),
                          ),
                        _buildTableHeaderCell('Candidate'),
                        _buildTableHeaderCell('Application'),
                        _buildTableHeaderCell('Programme'),
                        _buildTableHeaderCell('Program Director Endorsement'),
                        _buildTableHeaderCell('OUMGC Verification'),
                        _buildTableHeaderCell('PGC Status'),
                        _buildTableHeaderCell('Actions'),
                      ],
                    ),
                    ...cases.map((c) {
                      final isSelected = _selectedCaseIds.contains(c.id);

                      return TableRow(
                        decoration: BoxDecoration(
                          border: const Border(bottom: BorderSide(color: OrbitColors.border, width: 0.5)),
                          color: isSelected ? OrbitColors.blueHorizon.withValues(alpha: 0.04) : null,
                        ),
                        children: [
                          if (isStagingTab)
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Checkbox(
                                value: isSelected,
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      _selectedCaseIds.add(c.id);
                                    } else {
                                      _selectedCaseIds.remove(c.id);
                                    }
                                  });
                                },
                              ),
                            ),
                          // Candidate
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.candidateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                Text('${c.candidateId} • ${c.orbitCaseRef}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                              ],
                            ),
                          ),
                          // Application
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                            child: OrbitBadge(label: c.applicationType, variant: OrbitBadgeVariant.primary),
                          ),
                          // Programme
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                            child: Text(c.programme, style: const TextStyle(fontSize: 12)),
                          ),
                          // Program Director Endorsement
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                            child: Tooltip(
                              message: c.isPdConflicted
                                  ? 'Alternate Endorsement Required (${c.pdConflictReason ?? "Conflict Detected"})'
                                  : (c.isPdEndorsed
                                      ? 'Program Director Endorsed'
                                      : (c.isGrandfatheredLegacyCase ? 'Grandfathered: Scheduled in legacy PGC workflow' : 'Awaiting Program Director Endorsement')),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    c.isPdConflicted
                                        ? Icons.warning_amber_rounded
                                        : (c.isPdEndorsed
                                            ? Icons.check_circle
                                            : (c.isGrandfatheredLegacyCase ? Icons.history_edu_outlined : Icons.hourglass_top)),
                                    color: c.isPdConflicted
                                        ? OrbitColors.danger
                                        : (c.isPdEndorsed
                                            ? OrbitColors.success
                                            : (c.isGrandfatheredLegacyCase ? OrbitColors.info : OrbitColors.warning)),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      c.isPdConflicted
                                          ? 'Program Director COI'
                                          : (c.isPdEndorsed
                                              ? 'Endorsed'
                                              : (c.isGrandfatheredLegacyCase ? 'Grandfathered (Legacy PGC)' : 'Awaiting Program Director')),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: c.isPdConflicted
                                            ? OrbitColors.danger
                                            : (c.isPdEndorsed
                                                ? OrbitColors.success
                                                : (c.isGrandfatheredLegacyCase ? OrbitColors.info : OrbitColors.warning)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // OUMGC Verification
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  c.isOumgcVerified
                                      ? Icons.verified
                                      : (c.isGrandfatheredLegacyCase
                                          ? Icons.verified_outlined
                                          : (!c.isPdEndorsed ? Icons.lock_clock : Icons.pending_actions)),
                                  color: c.isOumgcVerified
                                      ? OrbitColors.success
                                      : (c.isGrandfatheredLegacyCase
                                          ? OrbitColors.info
                                          : (!c.isPdEndorsed ? OrbitColors.textMuted : OrbitColors.info)),
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    c.isOumgcVerified
                                        ? 'Verified'
                                        : (c.isGrandfatheredLegacyCase
                                            ? 'Legacy M02 Verified'
                                            : (!c.isPdEndorsed ? 'Pending Program Director Endorsement' : 'Awaiting OUMGC Verification')),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: c.isOumgcVerified
                                          ? OrbitColors.success
                                          : (c.isGrandfatheredLegacyCase
                                              ? OrbitColors.info
                                              : (!c.isPdEndorsed ? OrbitColors.textMuted : OrbitColors.info)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // PGC Status
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                            child: OrbitBadge(
                              label: c.isPgcDecisionLocked
                                  ? c.pgcOutcome.label
                                  : (c.isGrandfatheredLegacyCase
                                      ? 'Legacy PGC'
                                      : (!c.isReadyForPgcStaging
                                          ? (!c.isPdEndorsed
                                              ? 'Awaiting Program Director'
                                              : 'Awaiting OUMGC Verification')
                                          : (c.isCircularResolution
                                              ? (c.circularResolution != null && !c.circularResolution!.isClosed
                                                  ? (c.circularResolution?.resolutionStatus?.label ?? 'Circular Open')
                                                  : c.readiness)
                                              : (c.paper.isPreReadPublished
                                                  ? 'Published for Pre-Read'
                                                  : c.readiness)))),
                              variant: c.isPgcDecisionLocked
                                  ? c.pgcOutcome.badgeVariant
                                  : (c.isGrandfatheredLegacyCase
                                      ? OrbitBadgeVariant.info
                                      : (!c.isReadyForPgcStaging
                                          ? (!c.isPdEndorsed ? OrbitBadgeVariant.warning : OrbitBadgeVariant.info)
                                          : (c.isCircularResolution
                                              ? (c.circularResolution != null && !c.circularResolution!.isClosed
                                                  ? OrbitBadgeVariant.violet
                                                  : OrbitBadgeVariant.success)
                                              : (c.paper.isPreReadPublished
                                                  ? OrbitBadgeVariant.primary
                                                  : OrbitBadgeVariant.success)))),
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
                                else if (!c.isPdEndorsed && !c.isGrandfatheredLegacyCase)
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
                                else if (!c.isOumgcVerified && !c.isGrandfatheredLegacyCase)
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
                                    onPressed: () => _openPaperPreview(context, c),
                                    icon: const Icon(Icons.open_in_new_rounded, size: 14),
                                    label: const Text('Open Case', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                  ),
                                IconButton(
                                  icon: const Icon(Icons.visibility_outlined, size: 16, color: OrbitColors.textMuted),
                                  tooltip: 'Preview Committee Paper',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                  onPressed: () => _openPaperPreview(context, c),
                                ),
                                if (c.isCircularResolution && (c.isReadyForPgcStaging || c.isGrandfatheredLegacyCase) && c.circularResolution != null && !c.circularResolution!.isClosed) ...[
                                  IconButton(
                                    icon: const Icon(Icons.how_to_vote_outlined, size: 16, color: OrbitColors.violet),
                                    tooltip: 'Review & Vote',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                    onPressed: () => CircularResolutionVoteModal.show(
                                      context,
                                      governanceCase: c,
                                      viewModel: widget.viewModel,
                                      initialMemberId: 'MBR-001',
                                    ),
                                  ),
                                ],
                                if (!c.isCircularResolution && !c.isPgcDecisionLocked && (c.isReadyForPgcStaging || c.isGrandfatheredLegacyCase) && (c.paper.isPreReadPublished || c.isGrandfatheredLegacyCase || c.stage == GovernanceStage.pgcDecisionPending)) ...[
                                  IconButton(
                                    icon: const Icon(Icons.gavel_outlined, size: 16, color: OrbitColors.accent),
                                    tooltip: 'Record Decision',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                    onPressed: () => _openRecordDecisionModal(context, c, cycleCode),
                                  ),
                                ],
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
