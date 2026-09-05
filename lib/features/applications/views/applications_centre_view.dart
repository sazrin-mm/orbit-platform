import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../models/application_models.dart';
import '../view_models/applications_view_model.dart';
import 'widgets/application_case_workspace.dart';
import 'widgets/application_queue_table.dart';
import 'widgets/assign_case_modal.dart';
import 'widgets/ready_for_pgc_view.dart';

/// Main operational view for ORB-UI-M02: Applications Management Centre.
class ApplicationsCentreView extends StatefulWidget {
  const ApplicationsCentreView({
    super.key,
    required this.viewModel,
    this.initialTab = 'all',
    this.onTabChanged,
    this.onNavigateBack,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final String initialTab;
  final ValueChanged<String>? onTabChanged;
  final VoidCallback? onNavigateBack;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<ApplicationsCentreView> createState() => _ApplicationsCentreViewState();
}

class _ApplicationsCentreViewState extends State<ApplicationsCentreView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.viewModel.activeTab != widget.initialTab) {
      widget.viewModel.setActiveTab(widget.initialTab, resetQuickFilter: true);
    }
  }

  @override
  void didUpdateWidget(covariant ApplicationsCentreView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab ||
        widget.viewModel.activeTab != widget.initialTab) {
      widget.viewModel.setActiveTab(widget.initialTab, resetQuickFilter: true);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const config = InstitutionConfig.current;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        // If a case is selected, show the full Case Workspace view
        if (vm.selectedCase != null) {
          return ApplicationCaseWorkspace(
            application: vm.selectedCase!,
            viewModel: vm,
            onClose: () => vm.closeCaseWorkspace(),
            onOpenCommitteeCentre: () => widget.onNavigateToRoute?.call('governance_pgc'),
          );
        }

        return Scaffold(
          backgroundColor: OrbitColors.background,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                    // 1. Page Header
                    _buildPageHeader(context, config, vm),

                    const SizedBox(height: OrbitSpacing.xl),

                    // 2. Summary Metrics Deck (Interactive)
                    _buildSummaryMetricsDeck(vm),

                    const SizedBox(height: OrbitSpacing.xl),

                    // 3. Main Applications Queue Card
                    OrbitCard(
                      title: 'Cross-Faculty Application Dockets & Governance Workflow',
                      subtitle:
                          'Operational queue for postgraduate supervisor nominations, proposal defence and viva voce dockets',
                      titleIcon: Icons.assignment_turned_in_outlined,
                      padding: EdgeInsets.zero,
                      headerAction: OrbitBadge(
                        label: '${vm.filteredApplications.length} Displayed',
                        variant: OrbitBadgeVariant.primary,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Tab Bar
                          _buildTabBar(vm),
                          const Divider(height: 1, color: OrbitColors.border),

                          // Search and Filters Toolbar
                          _buildFilterToolbar(vm),
                          const Divider(height: 1, color: OrbitColors.border),

                          // View Content
                          if (vm.activeTab == 'ready_for_pgc')
                            Padding(
                              padding: const EdgeInsets.all(OrbitSpacing.lg),
                              child: ReadyForPgcView(
                                readyApplications: vm.filteredApplications,
                                onOpenCase: (app) => vm.selectCase(app.id),
                                onOpenCommitteeCentre: () => widget.onNavigateToRoute?.call('governance_pgc'),
                              ),
                            )
                          else
                            ApplicationQueueTable(
                              applications: vm.filteredApplications,
                              onSelectCase: (app) => vm.selectCase(app.id),
                              onReassignCase: (app) => _showReassignModal(context, app, vm),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }

  Widget _buildPageHeader(
    BuildContext context,
    InstitutionConfig config,
    ApplicationsViewModel vm,
  ) {
    return Row(
      children: [
        if (widget.onNavigateBack != null) ...[
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: OrbitColors.blueHorizon),
            tooltip: 'Back to Command Centre',
            onPressed: widget.onNavigateBack,
          ),
          const SizedBox(width: OrbitSpacing.xs),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'RESEARCH MANAGEMENT',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: OrbitColors.blueHorizon,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('·', style: TextStyle(color: OrbitColors.textMuted)),
                  const SizedBox(width: 6),
                  Text(
                    '${config.graduateCentreShortName} Cross-Faculty Operations',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Applications Management Centre',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: OrbitColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Cross-faculty verification, supervisory nomination, proposal defence, viva voce dockets and committee paper staging',
                style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
              ),
            ],
          ),
        ),
        // Continuous Autosave Status indicator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: OrbitColors.successLight,
            borderRadius: OrbitSpacing.borderRadiusFull,
            border: Border.all(color: OrbitColors.successBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline_rounded, size: 14, color: OrbitColors.success),
              const SizedBox(width: 6),
              Text(
                'All changes saved',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: OrbitColors.success,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryMetricsDeck(ApplicationsViewModel vm) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1000;

        if (isDesktop) {
          return Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  title: 'Active Applications',
                  count: vm.activeApplicationsCount,
                  subtitle: 'In verification pipeline',
                  icon: Icons.assignment_outlined,
                  color: OrbitColors.blueHorizon,
                  isSelected: vm.activeQuickFilter == 'All' && vm.activeTab == 'all',
                  onTap: () {
                    vm.setActiveTab('all');
                    vm.setActiveQuickFilter('All');
                  },
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'OUMGC Action Required',
                  count: vm.oumgcActionRequiredCount,
                  subtitle: 'Pending intake clearance',
                  icon: Icons.pending_actions_rounded,
                  color: OrbitColors.sunset,
                  isSelected: vm.activeQuickFilter == 'Action Required',
                  onTap: () {
                    vm.setActiveQuickFilter('Action Required');
                  },
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'Waiting External / Faculty',
                  count: vm.waitingExternalFacultyCount,
                  subtitle: 'Dean or Supervisor review',
                  icon: Icons.hourglass_top_rounded,
                  color: OrbitColors.tealIlluminate,
                  isSelected: vm.activeQuickFilter == 'Waiting',
                  onTap: () {
                    vm.setActiveQuickFilter('Waiting');
                  },
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'Blocked / Incomplete',
                  count: vm.blockedIncompleteCount,
                  subtitle: 'Requires follow-up notice',
                  icon: Icons.block_rounded,
                  color: OrbitColors.crimson,
                  isSelected: vm.activeQuickFilter == 'Blocked',
                  onTap: () {
                    vm.setActiveQuickFilter('Blocked');
                  },
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricCard(
                  title: 'Ready for PGC',
                  count: vm.readyForPgcCount,
                  subtitle: 'Staged for Cycle 09/2026',
                  icon: Icons.verified_rounded,
                  color: OrbitColors.success,
                  isSelected: vm.activeTab == 'ready_for_pgc',
                  onTap: () {
                    vm.setActiveTab('ready_for_pgc');
                    widget.onTabChanged?.call('ready_for_pgc');
                  },
                ),
              ),
            ],
          );
        }

        // Wrap layout for smaller screens
        return Wrap(
          spacing: OrbitSpacing.md,
          runSpacing: OrbitSpacing.md,
          children: [
            _buildMetricCard(
              title: 'Active Applications',
              count: vm.activeApplicationsCount,
              subtitle: 'In pipeline',
              icon: Icons.assignment_outlined,
              color: OrbitColors.blueHorizon,
              isSelected: vm.activeQuickFilter == 'All' && vm.activeTab == 'all',
              onTap: () {
                vm.setActiveTab('all');
                vm.setActiveQuickFilter('All');
                widget.onTabChanged?.call('all');
              },
            ),
            _buildMetricCard(
              title: 'OUMGC Action Required',
              count: vm.oumgcActionRequiredCount,
              subtitle: 'Intake clearance',
              icon: Icons.pending_actions_rounded,
              color: OrbitColors.sunset,
              isSelected: vm.activeQuickFilter == 'Action Required',
              onTap: () => vm.setActiveQuickFilter('Action Required'),
            ),
            _buildMetricCard(
              title: 'Ready for PGC',
              count: vm.readyForPgcCount,
              subtitle: 'Cycle 09/2026',
              icon: Icons.verified_rounded,
              color: OrbitColors.success,
              isSelected: vm.activeTab == 'ready_for_pgc',
              onTap: () {
                vm.setActiveTab('ready_for_pgc');
                widget.onTabChanged?.call('ready_for_pgc');
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildMetricCard({
    required String title,
    required int count,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: OrbitSpacing.borderRadiusMd,
      child: Container(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.08) : Colors.white,
          borderRadius: OrbitSpacing.borderRadiusMd,
          border: Border.all(
            color: isSelected ? color : OrbitColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const Spacer(),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: OrbitColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar(ApplicationsViewModel vm) {
    final tabs = [
      {'id': 'all', 'label': 'All Applications'},
      {'id': 'pgr01_pgr02', 'label': 'Supervisor Nomination / Change (PGR01 · PGR02)'},
      {'id': 'pgr12_1', 'label': 'Proposal Defence (PGR12-1)'},
      {'id': 'pgr12_2', 'label': 'Viva Voce (PGR12-2)'},
      {'id': 'returned_incomplete', 'label': 'Returned / Incomplete'},
      {'id': 'ready_for_pgc', 'label': 'Ready for PGC'},
    ];

    return Container(
      color: OrbitColors.surfaceSubdued,
      padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: tabs.map((t) {
            final isSelected = vm.activeTab == t['id'];
            return InkWell(
              onTap: () {
                vm.setActiveTab(t['id']!, resetQuickFilter: false);
                widget.onTabChanged?.call(t['id']!);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.lg,
                  vertical: OrbitSpacing.md,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected ? OrbitColors.blueHorizon : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  t['label']!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textSecondary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildFilterToolbar(ApplicationsViewModel vm) {
    final quickFilters = [
      'All',
      'My Cases',
      'Unassigned',
      'Action Required',
      'Waiting',
      'Blocked',
      'Ready for PGC',
    ];

    return Padding(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick Filter Chips
          Wrap(
            spacing: OrbitSpacing.xs,
            runSpacing: OrbitSpacing.xs,
            children: quickFilters.map((qf) {
              final isSelected = vm.activeQuickFilter == qf;
              return ChoiceChip(
                label: Text(
                  qf,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : OrbitColors.textSecondary,
                  ),
                ),
                selected: isSelected,
                selectedColor: OrbitColors.blueHorizon,
                backgroundColor: OrbitColors.surfaceSubdued,
                shape: RoundedRectangleBorder(
                  borderRadius: OrbitSpacing.borderRadiusFull,
                  side: BorderSide(
                    color: isSelected ? OrbitColors.blueHorizon : OrbitColors.border,
                  ),
                ),
                onSelected: (_) => vm.setActiveQuickFilter(qf),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              );
            }).toList(),
          ),

          const SizedBox(height: OrbitSpacing.sm),

          // Search Field & Dropdown Selectors
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;

              if (isWide) {
                return Row(
                  children: [
                    // Search Input
                    Expanded(
                      flex: 35,
                      child: TextField(
                        controller: _searchController,
                        style: OrbitTypography.bodySmall(),
                        decoration: InputDecoration(
                          hintText: 'Search candidate name, ID, or ORBIT case ref...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 18),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 16),
                                  onPressed: () {
                                    _searchController.clear();
                                    vm.setSearchQuery('');
                                  },
                                )
                              : null,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            borderSide: const BorderSide(color: OrbitColors.border),
                          ),
                        ),
                        onChanged: vm.setSearchQuery,
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.sm),

                    // Faculty Dropdown
                    Expanded(
                      flex: 25,
                      child: DropdownButtonFormField<String>(
                        initialValue: vm.selectedFaculty,
                        isExpanded: true,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            borderSide: const BorderSide(color: OrbitColors.border),
                          ),
                        ),
                        items: vm.availableFaculties
                            .map((f) => DropdownMenuItem(
                                  value: f,
                                  child: Text(
                                    f,
                                    style: const TextStyle(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) vm.setSelectedFaculty(val);
                        },
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.sm),

                    // Target Cycle Dropdown
                    Expanded(
                      flex: 20,
                      child: DropdownButtonFormField<String>(
                        initialValue: vm.selectedPgcCycle,
                        isExpanded: true,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            borderSide: const BorderSide(color: OrbitColors.border),
                          ),
                        ),
                        items: vm.availablePgcCycles
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c,
                                    style: const TextStyle(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) vm.setSelectedPgcCycle(val);
                        },
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  TextField(
                    controller: _searchController,
                    style: OrbitTypography.bodySmall(),
                    decoration: InputDecoration(
                      hintText: 'Search candidate or case ref...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: OrbitSpacing.borderRadiusSm,
                      ),
                    ),
                    onChanged: vm.setSearchQuery,
                  ),
                  const SizedBox(height: OrbitSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: vm.selectedFaculty,
                          isExpanded: true,
                          decoration: InputDecoration(
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: OrbitSpacing.borderRadiusSm,
                            ),
                          ),
                          items: vm.availableFaculties
                              .map((f) => DropdownMenuItem(
                                    value: f,
                                    child: Text(f, style: const TextStyle(fontSize: 12)),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) vm.setSelectedFaculty(val);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _showReassignModal(
    BuildContext context,
    ApplicationCase app,
    ApplicationsViewModel vm,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AssignCaseModal(
          application: app,
          onReassign: (primaryOwner, backupOwner, reason) {
            vm.reassignCase(
              app.id,
              primaryOwner: primaryOwner,
              backupOwner: backupOwner,
              reason: reason,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Case reassigned to $primaryOwner'),
                duration: const Duration(seconds: 2),
              ),
            );
          },
        );
      },
    );
  }
}
