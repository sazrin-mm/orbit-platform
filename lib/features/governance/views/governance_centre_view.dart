import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../models/governance_models.dart';
import '../services/archived_committee_paper_service.dart';
import '../view_models/governance_view_model.dart';
import 'widgets/decisions_and_handoffs_view.dart';
import 'widgets/governance_command_overview.dart';
import 'widgets/meeting_records_view.dart';
import 'widgets/mjpau_cycle_workspace.dart';
import 'widgets/papers_and_agenda_view.dart';
import 'widgets/pgc_cycle_workspace.dart';
import 'widgets/timeline_and_audit_view.dart';

/// Top-level responsive workspace view for ORB-UI-M03 Governance & Committee Centre.
class GovernanceCentreView extends StatefulWidget {
  const GovernanceCentreView({
    super.key,
    required this.viewModel,
    this.initialTab = 0,
    required this.onNavigateToDashboard,
    required this.onNavigateToApplications,
  });

  final GovernanceViewModel viewModel;
  final int initialTab;
  final VoidCallback onNavigateToDashboard;
  final VoidCallback onNavigateToApplications;

  @override
  State<GovernanceCentreView> createState() => _GovernanceCentreViewState();
}

class _GovernanceCentreViewState extends State<GovernanceCentreView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const List<String> _tabLabels = [
    'Overview',
    'PGC Meeting',
    'MJPAU Meeting',
    'Papers & Agenda',
    'Decisions & Handoffs',
    'Past Papers & Archive',
    'Timeline & Audit',
  ];

  @override
  void initState() {
    super.initState();
    final initialIndex = widget.initialTab.clamp(0, _tabLabels.length - 1);
    _tabController = TabController(
      length: _tabLabels.length,
      vsync: this,
      initialIndex: initialIndex,
    );
    if (widget.initialTab != 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.viewModel.selectTab(initialIndex);
      });
    }
    _tabController.addListener(() {
      if (_tabController.index != widget.viewModel.selectedTabIndex) {
        widget.viewModel.selectTab(_tabController.index);
      }
    });
  }

  @override
  void didUpdateWidget(covariant GovernanceCentreView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      final newIndex = widget.initialTab.clamp(0, _tabLabels.length - 1);
      _tabController.animateTo(newIndex);
      widget.viewModel.selectTab(newIndex);
    } else if (widget.viewModel.selectedTabIndex != _tabController.index) {
      _tabController.animateTo(widget.viewModel.selectedTabIndex);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.viewModel,
        ArchivedCommitteePaperService.instance,
      ]),
      builder: (context, _) {
        final targetTab = widget.viewModel.selectedTabIndex.clamp(0, _tabLabels.length - 1);
        if (_tabController.index != targetTab && !_tabController.indexIsChanging) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _tabController.index != targetTab) {
              _tabController.animateTo(targetTab);
            }
          });
        }
        return Scaffold(
          backgroundColor: OrbitColors.background,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header & Breadcrumbs
                _buildHeader(context),

                const SizedBox(height: OrbitSpacing.lg),

                // Responsive Tab Navigation Bar
                _buildTabBar(context),

                const SizedBox(height: OrbitSpacing.lg),

                // Tab Content Body
                _buildActiveTabContent(context),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final activeCycle = widget.viewModel.activeCycle;
    final isMjpau = widget.viewModel.selectedTabIndex == 2 || _tabController.index == 2;
    final activeMjpauCycle = widget.viewModel.cycles.firstWhere(
      (c) => c.committee == CommitteeType.mjpau,
      orElse: () => widget.viewModel.cycles.last,
    );

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Breadcrumb Navigation
          Row(
            children: [
              InkWell(
                onTap: widget.onNavigateToDashboard,
                child: const Text('Home', style: TextStyle(fontSize: 11, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600)),
              ),
              const Text(' / ', style: TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
              const Text('Governance', style: TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
              const Text(' / ', style: TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
              const Text('PGC / MJPAU Centre', style: TextStyle(fontSize: 11, color: OrbitColors.textPrimary, fontWeight: FontWeight.w700)),
            ],
          ),

          const SizedBox(height: OrbitSpacing.sm),

          // Title & Status
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 750;

              final titleContent = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text('Governance & Committee Centre', style: OrbitTypography.pageTitle()),
                      const OrbitBadge(
                        label: 'ORB-UI-M03',
                        variant: OrbitBadgeVariant.primary,
                      ),
                      OrbitBadge(
                        label: isMjpau
                            ? GovernanceMeetingHelper.formatMeetingTitle(CommitteeType.mjpau, activeMjpauCycle.cycleCode)
                            : (activeCycle != null
                                ? GovernanceMeetingHelper.formatMeetingTitle(activeCycle.committee, activeCycle.cycleCode)
                                : 'PGC Meeting Bil. 09/2026'),
                        variant: isMjpau ? OrbitBadgeVariant.violet : OrbitBadgeVariant.info,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Postgraduate progression lifecycle: Stage → Prepare → Schedule → Deliberate → Record → Operational Handoff',
                    style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                  ),
                ],
              );

              final actionContent = Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_done_outlined, size: 13, color: OrbitColors.success),
                        const SizedBox(width: 4),
                        Text(
                          widget.viewModel.lastSavedStatus,
                          style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: widget.onNavigateToDashboard,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      visualDensity: VisualDensity.compact,
                      foregroundColor: OrbitColors.blueHorizon,
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 14),
                    label: const Text('Return to Command Centre', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  ),
                ],
              );

              if (isWide) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: titleContent),
                    const SizedBox(width: 12),
                    actionContent,
                  ],
                );
              } else {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleContent,
                    const SizedBox(height: OrbitSpacing.md),
                    actionContent,
                  ],
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: TabBar(
        controller: _tabController,
        onTap: (index) {
          widget.viewModel.selectTab(index);
        },
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelColor: OrbitColors.blueHorizon,
        unselectedLabelColor: OrbitColors.textSecondary,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, fontFamily: 'Outfit'),
        unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, fontFamily: 'Outfit'),
        indicatorColor: OrbitColors.blueHorizon,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab,
        tabs: [
          const Tab(text: 'Overview'),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('PGC Meeting'),
                const SizedBox(width: 6),
                _buildTabBadge(widget.viewModel.activePgcTabBadgeCount),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('MJPAU Meeting'),
                const SizedBox(width: 6),
                _buildTabBadge(widget.viewModel.activeMjpauTabBadgeCount),
              ],
            ),
          ),
          const Tab(text: 'Papers & Agenda'),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Decisions & Handoffs'),
                const SizedBox(width: 6),
                _buildTabBadge(widget.viewModel.countMjpauApproved),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Past Papers & Archive'),
                const SizedBox(width: 6),
                _buildTabBadge(ArchivedCommitteePaperService.instance.entries.length),
              ],
            ),
          ),
          const Tab(text: 'Timeline & Audit'),
        ],
      ),
    );
  }

  Widget _buildTabBadge(int count) {
    if (count == 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: OrbitColors.blueHorizon.withValues(alpha: 0.12),
        borderRadius: OrbitSpacing.borderRadiusSm,
      ),
      child: Text(
        '$count',
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
      ),
    );
  }

  Widget _buildActiveTabContent(BuildContext context) {
    switch (widget.viewModel.selectedTabIndex) {
      case 0:
        return GovernanceCommandOverview(
          viewModel: widget.viewModel,
          onNavigateToTab: (tabIndex) {
            _tabController.animateTo(tabIndex);
            widget.viewModel.selectTab(tabIndex);
          },
        );
      case 1:
        return PgcCycleWorkspace(
          viewModel: widget.viewModel,
          onNavigateToApplications: widget.onNavigateToApplications,
        );
      case 2:
        return MjpauCycleWorkspace(
          viewModel: widget.viewModel,
        );
      case 3:
        return PapersAndAgendaView(
          viewModel: widget.viewModel,
        );
      case 4:
        return DecisionsAndHandoffsView(
          viewModel: widget.viewModel,
          onNavigateToDashboard: widget.onNavigateToDashboard,
        );
      case 5:
        return MeetingRecordsView(
          viewModel: widget.viewModel,
        );
      case 6:
        return TimelineAndAuditView(
          viewModel: widget.viewModel,
        );
      default:
        return GovernanceCommandOverview(
          viewModel: widget.viewModel,
          onNavigateToTab: (tabIndex) => _tabController.animateTo(tabIndex),
        );
    }
  }
}
