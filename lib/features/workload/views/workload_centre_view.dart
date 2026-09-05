import 'package:flutter/material.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../view_models/workload_view_model.dart';
import 'widgets/costing_efficiency_tab.dart';
import 'widgets/man_hours_tab.dart';
import 'widgets/task_board_tab.dart';
import 'widgets/team_overview_tab.dart';

/// Flagship Team Workload & Assignment Centre screen.
class WorkloadCentreView extends StatefulWidget {
  const WorkloadCentreView({
    super.key,
    required this.viewModel,
    this.initialTab = 0,
    this.onNavigateBack,
  });

  final WorkloadViewModel viewModel;
  final int initialTab;
  final VoidCallback? onNavigateBack;

  @override
  State<WorkloadCentreView> createState() => _WorkloadCentreViewState();
}

class _WorkloadCentreViewState extends State<WorkloadCentreView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const List<Tab> tabs = [
    Tab(
      icon: Icon(Icons.groups_outlined, size: 18),
      text: 'Overview',
    ),
    Tab(
      icon: Icon(Icons.view_kanban_outlined, size: 18),
      text: 'Task Board',
    ),
    Tab(
      icon: Icon(Icons.access_time_outlined, size: 18),
      text: 'Man-Hours',
    ),
    Tab(
      icon: Icon(Icons.calculate_outlined, size: 18),
      text: 'Costing & Efficiency',
    ),
  ];

  @override
  void initState() {
    super.initState();
    widget.viewModel.reloadTasks();
    _tabController = TabController(
      length: tabs.length,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, tabs.length - 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: OrbitColors.background,
          body: Column(
            children: [
              // Screen Header with Navigation & TabBar
              Container(
                color: OrbitColors.surface,
                padding: const EdgeInsets.fromLTRB(
                  OrbitSpacing.xl,
                  OrbitSpacing.lg,
                  OrbitSpacing.xl,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Breadcrumb & Back action
                    Row(
                      children: [
                        if (widget.onNavigateBack != null) ...[
                          InkWell(
                            onTap: widget.onNavigateBack,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 16,
                                  color: OrbitColors.blueHorizon,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Command Centre',
                                  style: TextStyle(
                                    color: OrbitColors.blueHorizon,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: OrbitSpacing.xs),
                          const Text(
                            ' / ',
                            style: TextStyle(color: OrbitColors.textMuted),
                          ),
                          const SizedBox(width: OrbitSpacing.xs),
                        ],
                        Text(
                          'MY WORK',
                          style: TextStyle(
                            color: OrbitColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: OrbitSpacing.xs),

                    // Title & Description
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Team Workload & Assignment Centre',
                                style: OrbitTypography.pageTitle(),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Team capacity, task distribution, effort and operational workload',
                                style: OrbitTypography.body(
                                  color: OrbitColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: OrbitSpacing.md),

                    // TabBar
                    TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      labelColor: OrbitColors.blueHorizon,
                      unselectedLabelColor: OrbitColors.textSecondary,
                      indicatorColor: OrbitColors.blueHorizon,
                      indicatorWeight: 3,
                      labelStyle: OrbitTypography.body(fontWeight: FontWeight.w600),
                      unselectedLabelStyle: OrbitTypography.body(),
                      tabs: tabs,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: OrbitColors.border),

              // TabBarView Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    TeamOverviewTab(viewModel: widget.viewModel),
                    TaskBoardTab(viewModel: widget.viewModel),
                    ManHoursTab(viewModel: widget.viewModel),
                    CostingEfficiencyTab(viewModel: widget.viewModel),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
