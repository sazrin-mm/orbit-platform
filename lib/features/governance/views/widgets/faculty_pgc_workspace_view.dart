import 'package:flutter/material.dart';
import '../../../../config/institution_config.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/presentation_window_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';
import '../../../applications/models/application_models.dart' show ApplicationStage;
import '../../../applications/view_models/applications_view_model.dart';
import 'circular_resolution_monitoring_modal.dart';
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
    widget.viewModel.reconcileWithApplicationsViewModel();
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
    if (!widget.viewModel.isEligibleForPgc(c)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.'),
          backgroundColor: OrbitColors.warning,
        ),
      );
      return;
    }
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
    if (!widget.viewModel.isEligibleForPgc(c)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.'),
          backgroundColor: OrbitColors.warning,
        ),
      );
      return;
    }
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

        // Unsynchronized Ready for PGC Applications Banner
        Builder(
          builder: (context) {
            final appVm = ApplicationsViewModel.currentInstance ?? widget.viewModel.applicationsViewModel;
            final unsyncedReadyApps = (appVm?.applications ?? []).where((a) {
              if (a.stage != ApplicationStage.readyForPgc || !a.isActive) return false;
              if (!OrbitFaculty.matches(a.faculty, widget.faculty)) return false;
              return !widget.viewModel.cases.any((c) => c.id == a.id || c.candidateId == a.candidateId);
            }).toList();

            if (unsyncedReadyApps.isEmpty) return const SizedBox.shrink();

            return Container(
              margin: const EdgeInsets.only(top: OrbitSpacing.md),
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.warningLight,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.warningBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: OrbitColors.warning, size: 24),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Unsynchronized PGC Staging Records (${unsyncedReadyApps.length})',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'The following applications are verified and Ready for PGC but missing governance records: ${unsyncedReadyApps.map((a) => '${a.candidateName} (${a.id})').join(', ')}.',
                          style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.warning,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      widget.viewModel.reconcileWithApplicationsViewModel(appVm);
                      setState(() {});
                    },
                    icon: const Icon(Icons.sync_rounded, size: 16),
                    label: const Text('Synchronise to PGC staging'),
                  ),
                ],
              ),
            );
          },
        ),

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
          Builder(
            builder: (context) {
              final selectedId = widget.viewModel.selectedCaseId ?? (_selectedCaseIds.isNotEmpty ? _selectedCaseIds.first : null);
              final isCaseExplicitlySelected = selectedId != null;
              final isEligible = isCaseExplicitlySelected && widget.viewModel.isCaseIdEligibleForPgc(selectedId);
              final ineligibilityTooltip = !isCaseExplicitlySelected
                  ? 'No application is currently eligible for PGC publication.'
                  : 'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!isCircular) ...[
                        Tooltip(
                          message: isEligible ? 'Publish to PGC Members' : ineligibilityTooltip,
                          child: ElevatedButton.icon(
                            key: const ValueKey('publish_to_pgc_members_button'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isEligible ? OrbitColors.primary : OrbitColors.surfaceSubdued,
                              foregroundColor: isEligible ? Colors.white : OrbitColors.textMuted,
                              disabledBackgroundColor: OrbitColors.surfaceSubdued,
                              disabledForegroundColor: OrbitColors.textMuted,
                              elevation: isEligible ? 1 : 0,
                            ),
                            onPressed: isEligible
                                ? () {
                                    try {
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
                                    } catch (e) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(e is StateError ? e.message : 'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.'),
                                          backgroundColor: OrbitColors.warning,
                                        ),
                                      );
                                    }
                                  }
                                : null,
                            icon: const Icon(Icons.send_outlined, size: 16),
                            label: const Text('Publish to PGC Members'),
                          ),
                        ),
                        Tooltip(
                          message: isEligible ? 'Present PGC Master Paper' : ineligibilityTooltip,
                          child: ElevatedButton.icon(
                            key: const ValueKey('present_pgc_master_paper_button'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isEligible ? OrbitColors.accent : OrbitColors.surfaceSubdued,
                              foregroundColor: isEligible ? Colors.white : OrbitColors.textMuted,
                              disabledBackgroundColor: OrbitColors.surfaceSubdued,
                              disabledForegroundColor: OrbitColors.textMuted,
                              elevation: isEligible ? 1 : 0,
                            ),
                            onPressed: isEligible
                                ? () {
                                    PresentationWindowService.openPresentationWindow(
                                      context,
                                      type: 'master_paper',
                                      documentId: 'pgc_${summary.facultyShort}_09_2026',
                                      cycleCode: cycleCode,
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.tv_rounded, size: 16),
                            label: const Text('Present PGC Master Paper'),
                          ),
                        ),
                      ] else ...[
                        Builder(
                          builder: (context) {
                            final selectedCount = _selectedCaseIds.length;
                            final idsToCirculate = _selectedCaseIds.toList();
                            final allEligible = idsToCirculate.isNotEmpty &&
                                idsToCirculate.every((id) => widget.viewModel.isCaseIdEligibleForPgc(id));
                            final circularTooltip = selectedCount == 0
                                ? 'No application is currently eligible for PGC publication.'
                                : (!allEligible
                                    ? 'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.'
                                    : 'Send $selectedCount case(s) for Circular Resolution');

                            return Tooltip(
                              message: circularTooltip,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: allEligible ? OrbitColors.violet : OrbitColors.surfaceSubdued,
                                  foregroundColor: allEligible ? Colors.white : OrbitColors.textMuted,
                                  disabledBackgroundColor: OrbitColors.surfaceSubdued,
                                  disabledForegroundColor: OrbitColors.textMuted,
                                ),
                                onPressed: allEligible
                                    ? () {
                                        widget.viewModel.sendForCircularResolution(
                                          caseIds: idsToCirculate,
                                          faculty: widget.faculty,
                                          cycleCode: cycleCode,
                                          openedBy: 'Secretariat Officer (Encik Hafiz bin Yusof)',
                                        );
                                        setState(() {
                                          _selectedCaseIds.clear();
                                          widget.viewModel.selectCase(null);
                                        });
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'PGC Paper for ${summary.facultyShort} sent for Circular Resolution ($selectedCount selected case${selectedCount > 1 ? "s" : ""}).',
                                            ),
                                            backgroundColor: OrbitColors.violet,
                                          ),
                                        );
                                      }
                                    : null,
                                icon: const Icon(Icons.forward_to_inbox_rounded, size: 16),
                                label: Text(
                                  selectedCount > 0
                                      ? 'Send $selectedCount Selected Case${selectedCount > 1 ? "s" : ""} for Circular Resolution'
                                      : 'Send 0 Selected Cases for Circular Resolution',
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                  if (!isEligible)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        ineligibilityTooltip,
                        key: const ValueKey('pgc_publication_ineligibility_helper_text'),
                        style: const TextStyle(
                          fontSize: 11,
                          color: OrbitColors.textMuted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                ],
              );
            },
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
          : _buildCasesTable(cases, currentSubTab, isCircular, cycleCode, summary.facultyShort),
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

  Widget _buildCasesTable(List<GovernanceCase> cases, String subTab, bool isCircular, String cycleCode, String facultyShort) {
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
                  onPressed: (_selectedCaseIds.isEmpty ||
                          !_selectedCaseIds.every((id) => widget.viewModel.isCaseIdEligibleForPgc(id)))
                      ? null
                      : () {
                          final ids = _selectedCaseIds.toList();
                          final count = ids.length;
                          if (isCircular) {
                            widget.viewModel.sendForCircularResolution(
                              caseIds: ids,
                              faculty: widget.faculty,
                              cycleCode: cycleCode,
                              openedBy: InstitutionConfig.activeProfile.displayName,
                            );
                          } else {
                            widget.viewModel.addCasesToPgcCycle(ids, cycleCode);
                            widget.viewModel.publishToPgcMembers(
                              faculty: widget.faculty,
                              cycleCode: cycleCode,
                              publishedBy: InstitutionConfig.activeProfile.displayName,
                            );
                          }
                          setState(() {
                            _selectedCaseIds.clear();
                            widget.viewModel.selectCase(null);
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isCircular
                                    ? 'PGC Paper for $facultyShort sent for Circular Resolution ($count selected case${count > 1 ? "s" : ""}).'
                                    : 'Published $count case(s) for $cycleCode PGC Pre-Read.',
                              ),
                              backgroundColor: isCircular ? OrbitColors.violet : OrbitColors.success,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                  icon: Icon(
                    isCircular ? Icons.forward_to_inbox_rounded : Icons.playlist_add_check,
                    size: 16,
                  ),
                  label: Text(
                    isCircular
                        ? 'Circulate Selected to PGC Members ($cycleCode)'
                        : 'Stage & Publish to PGC ($cycleCode)',
                  ),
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
                  border: const TableBorder(
                    horizontalInside: BorderSide(color: OrbitColors.border, width: 0.5),
                    bottom: BorderSide(color: OrbitColors.border, width: 0.5),
                  ),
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
                                    if (cases.isNotEmpty) {
                                      widget.viewModel.selectCase(cases.first.id);
                                    }
                                  } else {
                                    _selectedCaseIds.clear();
                                    widget.viewModel.selectCase(null);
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
                      final isSelected = _selectedCaseIds.contains(c.id) || widget.viewModel.selectedCaseId == c.id;
                      final isRowEligible = widget.viewModel.isEligibleForPgc(c);

                      return TableRow(
                        decoration: BoxDecoration(
                          color: isSelected ? OrbitColors.blueHorizon.withValues(alpha: 0.08) : null,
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
                                      widget.viewModel.selectCase(c.id);
                                    } else {
                                      _selectedCaseIds.remove(c.id);
                                      if (widget.viewModel.selectedCaseId == c.id) {
                                        widget.viewModel.selectCase(_selectedCaseIds.isNotEmpty ? _selectedCaseIds.last : null);
                                      }
                                    }
                                  });
                                },
                              ),
                            ),
                          // Candidate
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  if (widget.viewModel.selectedCaseId == c.id) {
                                    _selectedCaseIds.remove(c.id);
                                    widget.viewModel.selectCase(null);
                                  } else {
                                    _selectedCaseIds.clear();
                                    _selectedCaseIds.add(c.id);
                                    widget.viewModel.selectCase(c.id);
                                  }
                                });
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.candidateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  Text('${c.candidateId} • ${c.orbitCaseRef}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                                ],
                              ),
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
                                  Expanded(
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
                                Expanded(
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
                              label: (c.isPgcDecisionLocked &&
                                      (c.isGrandfatheredLegacyCase ||
                                          (c.isPdEndorsed && c.isOumgcVerified)))
                                  ? c.pgcOutcome.label
                                  : (c.isGrandfatheredLegacyCase
                                      ? 'Legacy PGC'
                                      : (!c.isReadyForPgcStaging
                                          ? (!c.isPdEndorsed
                                              ? 'Awaiting Program Director'
                                              : (!c.isOumgcVerified
                                                  ? 'Awaiting OUMGC Verification'
                                                  : 'Pending Required Assessor Nominees'))
                                          : (c.isCircularResolution
                                              ? (c.circularResolution != null && !c.circularResolution!.isClosed
                                                  ? (c.circularResolution?.resolutionStatus?.label ??
                                                      'Circular Open · ${c.circularResolution!.responseCount}/${c.circularResolution!.eligibleVoterCount} Votes')
                                                  : c.readiness)
                                              : (c.paper.isPreReadPublished
                                                  ? 'Published for Pre-Read'
                                                  : c.readiness)))),
                              variant: (c.isPgcDecisionLocked &&
                                      (c.isGrandfatheredLegacyCase ||
                                          (c.isPdEndorsed && c.isOumgcVerified)))
                                  ? c.pgcOutcome.badgeVariant
                                  : (c.isGrandfatheredLegacyCase
                                      ? OrbitBadgeVariant.info
                                      : (!c.isReadyForPgcStaging
                                          ? (!c.isPdEndorsed
                                              ? OrbitBadgeVariant.warning
                                              : (!c.isOumgcVerified
                                                  ? OrbitBadgeVariant.info
                                                  : OrbitBadgeVariant.warning))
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
                                  Tooltip(
                                    message: isRowEligible
                                        ? 'Open Case'
                                        : 'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: isRowEligible ? OrbitColors.success : OrbitColors.surfaceSubdued,
                                        foregroundColor: isRowEligible ? Colors.white : OrbitColors.textMuted,
                                        disabledBackgroundColor: OrbitColors.surfaceSubdued,
                                        disabledForegroundColor: OrbitColors.textMuted,
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: isRowEligible ? () => _openPaperPreview(context, c) : null,
                                      icon: const Icon(Icons.open_in_new_rounded, size: 14),
                                      label: const Text('Open Case', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                                Tooltip(
                                  message: isRowEligible
                                      ? 'Preview Committee Paper'
                                      : 'PGC publication is unavailable. OUMGC verification must be completed before this application can be staged for PGC.',
                                  child: IconButton(
                                    icon: Icon(
                                      Icons.visibility_outlined,
                                      size: 16,
                                      color: isRowEligible ? OrbitColors.textMuted : OrbitColors.border,
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                    onPressed: isRowEligible ? () => _openPaperPreview(context, c) : null,
                                  ),
                                ),
                                if (c.isCircularResolution && (c.isReadyForPgcStaging || c.isGrandfatheredLegacyCase) && c.circularResolution != null) ...[
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: OrbitColors.violet,
                                      side: const BorderSide(color: OrbitColors.violet),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      minimumSize: const Size(0, 30),
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () => CircularResolutionMonitoringModal.show(
                                      context,
                                      governanceCase: c,
                                      viewModel: widget.viewModel,
                                    ),
                                    icon: const Icon(Icons.poll_outlined, size: 14),
                                    label: Text(
                                      'Monitor (${c.circularResolution!.responseCount}/${c.circularResolution!.eligibleVoterCount})',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  if (!c.circularResolution!.isClosed)
                                    IconButton(
                                      icon: const Icon(Icons.how_to_vote_outlined, size: 16, color: OrbitColors.violet),
                                      tooltip: 'Review & Vote',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                      onPressed: () => CircularResolutionVoteModal.show(
                                        context,
                                        governanceCase: c,
                                        viewModel: widget.viewModel,
                                        initialMemberId: c.circularResolution!.votes
                                                .where((v) => !v.isRecused)
                                                .firstOrNull
                                                ?.memberId ??
                                            'ACAD-HAZALINA-HASHIM',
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
