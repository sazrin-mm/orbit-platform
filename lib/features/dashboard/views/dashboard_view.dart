import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_calendar_modal.dart';
import '../../../shared/widgets/orbit_kpi_card.dart';
import '../../workload/view_models/workload_view_model.dart';
import '../models/dashboard_data.dart';
import '../view_models/dashboard_view_model.dart';
import 'widgets/attention_section.dart';
import 'widgets/candidate_pipeline_section.dart';
import 'widgets/efficiency_impact_section.dart';
import 'widgets/governance_pipeline_card.dart';
import 'widgets/mjpau_approved_handoff_card.dart';
import 'widgets/performance_snapshot_section.dart';
import 'widgets/quick_actions_section.dart';
import 'widgets/session_scheduling_card.dart';
import 'widgets/team_workload_preview_card.dart';
import 'widgets/upcoming_sessions_table.dart';

/// Flagship Manager Command Centre view for ORBIT (ORB-UI-M01 Revision 06A).
class DashboardView extends StatefulWidget {
  const DashboardView({
    super.key,
    required this.viewModel,
    this.workloadViewModel,
    this.onNavigateToWorkload,
    this.onNavigateToApplications,
    this.onNavigateToRoute,
  });

  final DashboardViewModel viewModel;
  final WorkloadViewModel? workloadViewModel;
  final VoidCallback? onNavigateToWorkload;
  final VoidCallback? onNavigateToApplications;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  late WorkloadViewModel _workloadViewModel;

  @override
  void initState() {
    super.initState();
    _workloadViewModel = widget.workloadViewModel ?? WorkloadViewModel();
  }

  void _handleNavigate(String route) {
    if (widget.onNavigateToRoute != null) {
      widget.onNavigateToRoute!(route);
    } else if (route == 'team_workload' && widget.onNavigateToWorkload != null) {
      widget.onNavigateToWorkload!();
    } else if (route.startsWith('applications') && widget.onNavigateToApplications != null) {
      widget.onNavigateToApplications!();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Navigating to $route...'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleAttentionItemTap(AttentionItem item) {
    widget.viewModel.selectAttentionItem(item.id);
    if (item.id.contains('overdue') || item.title.toLowerCase().contains('overdue')) {
      _handleNavigate('schedule_deadlines_overdue');
    } else if (item.id.contains('deadline') ||
        item.id.contains('due') ||
        item.title.toLowerCase().contains('due') ||
        item.title.toLowerCase().contains('clearing')) {
      _handleNavigate('schedule_deadlines_due_soon');
    } else if (item.id.contains('escalat') ||
        item.id.contains('unassigned') ||
        item.title.toLowerCase().contains('unassigned')) {
      _handleNavigate('my_tasks');
    } else {
      _handleNavigate('schedule_deadlines');
    }
  }

  void _showM03HandoffDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: OrbitColors.muniraViolet.withValues(alpha: 0.15),
                borderRadius: OrbitSpacing.borderRadiusSm,
              ),
              child: const Icon(Icons.account_balance_rounded, color: OrbitColors.muniraViolet, size: 20),
            ),
            const SizedBox(width: OrbitSpacing.sm),
            const Expanded(
              child: Text(
                'Governance & Committee Centre',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: OrbitColors.muniraViolet.withValues(alpha: 0.12),
                borderRadius: OrbitSpacing.borderRadiusSm,
              ),
              child: const Text(
                'ORB-UI-M03 PROTOTYPE BOUNDARY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: OrbitColors.muniraViolet,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: OrbitSpacing.sm),
            const Text(
              'Detailed Postgraduate Committee (PGC) and Majlis Pengajian Akademik Universiti (MJPAU) meeting creation, docket compilation, quorum tracking, and governance approval workflows will be implemented in Milestone 03 (ORB-UI-M03).',
              style: TextStyle(fontSize: 13, height: 1.45, color: OrbitColors.textPrimary),
            ),
            const SizedBox(height: OrbitSpacing.sm),
            const Text(
              'Verified cases from M02 currently stage into "Ready for PGC" and transition to "MJPAU Approved" once endorsed.',
              style: TextStyle(fontSize: 12, color: OrbitColors.textMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Acknowledge & Close', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              _handleNavigate('applications_ready_pgc');
            },
            icon: const Icon(Icons.checklist_rtl_rounded, size: 16),
            label: const Text('View Ready for PGC Queue'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showAssignHandoffModal(MjpauApprovedHandoffItem item) {
    String selectedPrimary = item.primaryOwner == 'Unassigned' ? 'Prototype Staff A' : item.primaryOwner;
    String selectedBackup = item.backupOwner == 'Unassigned' ? 'Prototype Staff B' : item.backupOwner;

    final staffOptions = [
      'Prototype Staff A (Admissions & PGC)',
      'Prototype Staff B (Candidature & Progression)',
      'Prototype Staff C (Examinations & Viva)',
      'Prototype Staff D (Faculty Operations)',
      'Prototype Senior Officer E (Delegated Operational Authority)',
      'Prototype Manager (OUMGC Oversight)',
    ];

    // Normalize match
    String matchOption(String val) {
      return staffOptions.firstWhere(
        (opt) => opt.startsWith(val),
        orElse: () => staffOptions.first,
      );
    }

    String activePrimary = matchOption(selectedPrimary);
    String activeBackup = matchOption(selectedBackup);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: OrbitColors.blueHorizon.withValues(alpha: 0.12),
                  borderRadius: OrbitSpacing.borderRadiusSm,
                ),
                child: const Icon(Icons.person_add_alt_1_rounded, color: OrbitColors.blueHorizon, size: 20),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              const Expanded(
                child: Text('Assign Operational Ownership', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Case Summary
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.sm),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.candidateName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      Text('${item.candidateId} • ${item.programme}', style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted)),
                      const SizedBox(height: 2),
                      Text('Approval: ${item.approvalType} • MJPAU Date: ${item.mjpauApprovalDate}',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon)),
                    ],
                  ),
                ),
                const SizedBox(height: OrbitSpacing.sm),

                // 4-Tier Ownership Governance Note
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: OrbitColors.tealIlluminate.withValues(alpha: 0.1),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.tealIlluminate.withValues(alpha: 0.3)),
                  ),
                  child: const Text(
                    '4-Tier Governance Model (DEC-403): Team Ownership + Primary Owner + Backup Owner + Manager / Delegated Authority Oversight',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: OrbitColors.tealIlluminate),
                  ),
                ),
                const SizedBox(height: OrbitSpacing.md),

                // Primary Owner
                const Text('Primary Operational Owner (Tier 2)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: activePrimary,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  items: staffOptions.map((staff) => DropdownMenuItem(value: staff, child: Text(staff, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => activePrimary = val);
                  },
                ),
                const SizedBox(height: OrbitSpacing.sm),

                // Backup Owner
                const Text('Backup Operational Owner (Tier 3)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: activeBackup,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  items: staffOptions.map((staff) => DropdownMenuItem(value: staff, child: Text(staff, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => activeBackup = val);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final shortPrimary = activePrimary.split(' (').first;
                final shortBackup = activeBackup.split(' (').first;
                widget.viewModel.assignHandoffCase(item.id, shortPrimary, shortBackup);
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Ownership assigned: Primary $shortPrimary, Backup $shortBackup'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.blueHorizon, foregroundColor: Colors.white),
              child: const Text('Confirm Ownership'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAssignSchedulingModal(SessionSchedulingItem item) {
    String selectedPrimary = item.primaryOwner == 'Unassigned' ? 'Prototype Staff A' : item.primaryOwner;

    final staffOptions = [
      'Prototype Staff A (Admissions & PGC)',
      'Prototype Staff B (Candidature & Progression)',
      'Prototype Staff C (Examinations & Viva)',
      'Prototype Staff D (Faculty Operations)',
      'Prototype Senior Officer E (Delegated Operational Authority)',
      'Prototype Manager (OUMGC Oversight)',
    ];

    String activePrimary = staffOptions.firstWhere(
      (opt) => opt.startsWith(selectedPrimary),
      orElse: () => staffOptions.first,
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: OrbitColors.blueHorizon.withValues(alpha: 0.12),
                  borderRadius: OrbitSpacing.borderRadiusSm,
                ),
                child: const Icon(Icons.event_seat_rounded, color: OrbitColors.blueHorizon, size: 20),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              const Expanded(
                child: Text('Assign Scheduling Officer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.sm),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${item.candidateName} — ${item.sessionType}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      Text('${item.candidateId} • ${item.programme}', style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted)),
                      if (item.tentativeDate != null) ...[
                        const SizedBox(height: 2),
                        Text('Tentative Date: ${item.tentativeDate}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: OrbitSpacing.md),
                const Text('Lead Scheduling Officer', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: activePrimary,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  items: staffOptions.map((staff) => DropdownMenuItem(value: staff, child: Text(staff, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => activePrimary = val);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final shortPrimary = activePrimary.split(' (').first;
                widget.viewModel.assignSchedulingOwner(item.id, shortPrimary);
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Scheduling officer assigned: $shortPrimary'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.blueHorizon, foregroundColor: Colors.white),
              child: const Text('Confirm Assignment'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const config = InstitutionConfig.current;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: OrbitColors.background,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dashboard Page Header
                _buildPageHeader(context, config),

                const SizedBox(height: OrbitSpacing.xl),

                // 4 Top-Level KPI Cards Grid
                _buildKpiDeck(context),

                const SizedBox(height: OrbitSpacing.xl),

                // Main Operational Layout (62/38 Fluid Desktop Split)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 1024;

                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left Primary Operational Column (Flex 62)
                          Expanded(
                            flex: 62,
                            child: Column(
                              children: [
                                // Upcoming PD & Viva Sessions
                                UpcomingSessionsTable(
                                  sessions: widget.viewModel.filteredUpcomingSessions,
                                  activeFilter: widget.viewModel.sessionFilter,
                                  onFilterChanged: widget.viewModel.setSessionFilter,
                                  onOpenCalendar: () => _handleNavigate('schedule_deadlines_calendar'),
                                  onLaunchSessionWorkspace: (session) => _handleNavigate('session_scheduling'),
                                ),
                                const SizedBox(height: OrbitSpacing.xl),

                                // Candidate Progression Pipeline
                                CandidatePipelineSection(
                                  stages: widget.viewModel.pipelineStages,
                                  totalCohort: widget.viewModel.totalCohort,
                                ),
                                const SizedBox(height: OrbitSpacing.xl),

                                // 1. Governance & Execution Pipeline (Placed immediately after Candidate Pipeline)
                                GovernancePipelineCard(
                                  stages: widget.viewModel.governancePipeline,
                                  onNavigateToRoute: _handleNavigate,
                                  onShowM03Handoff: () => _handleNavigate('pgc'),
                                ),
                                const SizedBox(height: OrbitSpacing.xl),

                                // 2. Operational Handoff Management Row (Responsive side-by-side management cards)
                                LayoutBuilder(
                                  builder: (context, rowConstraints) {
                                    final isRowWide = rowConstraints.maxWidth >= 720;

                                    if (isRowWide) {
                                      return Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: MjpauApprovedHandoffCard(
                                              items: widget.viewModel.filteredMjpauHandoffItems,
                                              activeFilter: widget.viewModel.mjpauFilter,
                                              onFilterChanged: widget.viewModel.setMjpauFilter,
                                              onAssignItem: _showAssignHandoffModal,
                                              onLaunchCase: (item) => _handleNavigate('applications'),
                                              onViewFullQueue: () => _handleNavigate('governance_decisions'),
                                            ),
                                          ),
                                          const SizedBox(width: OrbitSpacing.md),
                                          Expanded(
                                            child: SessionSchedulingCard(
                                              items: widget.viewModel.filteredSchedulingItems,
                                              activeFilter: widget.viewModel.schedulingFilter,
                                              onFilterChanged: widget.viewModel.setSchedulingFilter,
                                              onAssignOwner: _showAssignSchedulingModal,
                                              onLaunchWorkspace: (item) => _handleNavigate('session_scheduling'),
                                            ),
                                          ),
                                        ],
                                      );
                                    }

                                    return Column(
                                      children: [
                                        MjpauApprovedHandoffCard(
                                          items: widget.viewModel.filteredMjpauHandoffItems,
                                          activeFilter: widget.viewModel.mjpauFilter,
                                          onFilterChanged: widget.viewModel.setMjpauFilter,
                                          onAssignItem: _showAssignHandoffModal,
                                          onLaunchCase: (item) => _handleNavigate('applications'),
                                          onViewFullQueue: () => _handleNavigate('applications'),
                                        ),
                                        const SizedBox(height: OrbitSpacing.md),
                                        SessionSchedulingCard(
                                          items: widget.viewModel.filteredSchedulingItems,
                                          activeFilter: widget.viewModel.schedulingFilter,
                                          onFilterChanged: widget.viewModel.setSchedulingFilter,
                                          onAssignOwner: _showAssignSchedulingModal,
                                          onLaunchWorkspace: (item) => _handleNavigate('session_scheduling'),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: OrbitSpacing.xl),

                                // Quick Actions & Case Workflows (8 Operational Launches)
                                QuickActionsSection(
                                  onActionTap: (action) {
                                    if (action.isM03Handoff) {
                                      _showM03HandoffDialog();
                                    } else if (action.id == 'calendar_meet') {
                                      OrbitCalendarModal.show(context);
                                    } else if (action.id == 'team_workload') {
                                      _handleNavigate('team_workload');
                                    } else if (action.id == 'ready_pgc') {
                                      _handleNavigate('applications_ready_pgc');
                                    } else if (action.id == 'applications_centre') {
                                      _handleNavigate('applications');
                                    } else {
                                      _handleNavigate(action.id);
                                    }
                                  },
                                ),
                                const SizedBox(height: OrbitSpacing.xl),

                                // Institutional Efficiency Impact
                                EfficiencyImpactSection(
                                  impactData: widget.viewModel.efficiencyImpact,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: OrbitSpacing.lg),

                          // Right Triage & Capacity Column (Flex 38)
                          Expanded(
                            flex: 38,
                            child: Column(
                              children: [
                                // Actionable Attention Required + Embedded Reminder & Escalation Monitor
                                AttentionSection(
                                  items: widget.viewModel.attentionItems,
                                  reminderStreams: widget.viewModel.reminderStreams,
                                  onItemTap: _handleAttentionItemTap,
                                  onInterveneStream: (stream) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Opening triage queue for ${stream.streamTitle} (${stream.escalationsCount} escalations)'),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: OrbitSpacing.xl),

                                // Team Workload & Capacity Management Card
                                TeamWorkloadPreviewCard(
                                  viewModel: _workloadViewModel,
                                  onViewWorkloadCentre: () {
                                    if (widget.onNavigateToWorkload != null) {
                                      widget.onNavigateToWorkload!();
                                    } else {
                                      _handleNavigate('team_workload');
                                    }
                                  },
                                ),
                                const SizedBox(height: OrbitSpacing.xl),

                                // Performance Snapshot Section
                                PerformanceSnapshotSection(
                                  metrics: widget.viewModel.performanceMetrics,
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }

                    // Stacked layout for Tablet / Mobile
                    return Column(
                      children: [
                        AttentionSection(
                          items: widget.viewModel.attentionItems,
                          reminderStreams: widget.viewModel.reminderStreams,
                          onItemTap: _handleAttentionItemTap,
                        ),
                        const SizedBox(height: OrbitSpacing.xl),
                        UpcomingSessionsTable(
                          sessions: widget.viewModel.filteredUpcomingSessions,
                          activeFilter: widget.viewModel.sessionFilter,
                          onFilterChanged: widget.viewModel.setSessionFilter,
                          onOpenCalendar: () => _handleNavigate('schedule_deadlines_calendar'),
                          onLaunchSessionWorkspace: (session) => _handleNavigate('session_scheduling'),
                        ),
                        const SizedBox(height: OrbitSpacing.xl),
                        CandidatePipelineSection(
                          stages: widget.viewModel.pipelineStages,
                          totalCohort: widget.viewModel.totalCohort,
                        ),
                        const SizedBox(height: OrbitSpacing.xl),
                        GovernancePipelineCard(
                          stages: widget.viewModel.governancePipeline,
                          onNavigateToRoute: _handleNavigate,
                          onShowM03Handoff: () => _handleNavigate('pgc'),
                        ),
                        const SizedBox(height: OrbitSpacing.xl),
                        MjpauApprovedHandoffCard(
                          items: widget.viewModel.filteredMjpauHandoffItems,
                          activeFilter: widget.viewModel.mjpauFilter,
                          onFilterChanged: widget.viewModel.setMjpauFilter,
                          onAssignItem: _showAssignHandoffModal,
                          onLaunchCase: (item) => _handleNavigate('applications'),
                          onViewFullQueue: () => _handleNavigate('governance_decisions'),
                        ),
                        const SizedBox(height: OrbitSpacing.xl),
                        SessionSchedulingCard(
                          items: widget.viewModel.filteredSchedulingItems,
                          activeFilter: widget.viewModel.schedulingFilter,
                          onFilterChanged: widget.viewModel.setSchedulingFilter,
                          onAssignOwner: _showAssignSchedulingModal,
                          onLaunchWorkspace: (item) => _handleNavigate('session_scheduling'),
                        ),
                        const SizedBox(height: OrbitSpacing.xl),
                        TeamWorkloadPreviewCard(
                          viewModel: _workloadViewModel,
                          onViewWorkloadCentre: () {
                            if (widget.onNavigateToWorkload != null) {
                              widget.onNavigateToWorkload!();
                            } else {
                              _handleNavigate('team_workload');
                            }
                          },
                        ),
                        const SizedBox(height: OrbitSpacing.xl),
                        QuickActionsSection(
                          onActionTap: (action) {
                            if (action.isM03Handoff) {
                              _handleNavigate('pgc');
                            } else if (action.id == 'calendar_meet') {
                              OrbitCalendarModal.show(context);
                            } else if (action.id == 'team_workload') {
                              _handleNavigate('team_workload');
                            } else if (action.id == 'ready_pgc') {
                              _handleNavigate('applications_ready_pgc');
                            } else if (action.id == 'applications_centre') {
                              _handleNavigate('applications');
                            } else {
                              _handleNavigate(action.id);
                            }
                          },
                        ),
                        const SizedBox(height: OrbitSpacing.xl),
                        PerformanceSnapshotSection(
                          metrics: widget.viewModel.performanceMetrics,
                        ),
                        const SizedBox(height: OrbitSpacing.xl),
                        EfficiencyImpactSection(
                          impactData: widget.viewModel.efficiencyImpact,
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: OrbitSpacing.xxxl),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPageHeader(BuildContext context, InstitutionConfig config) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Manager Command Centre',
                style: OrbitTypography.pageTitle(),
              ),
              const SizedBox(height: 4),
              Text(
                'Operational command deck: Cross-faculty governance pipeline, approved execution handoff & automated cadence monitoring',
                style: OrbitTypography.body(
                  color: OrbitColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        // Header Actions
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton.icon(
              onPressed: () => OrbitCalendarModal.show(context),
              icon: const Icon(Icons.calendar_month_rounded, size: 16),
              label: const Text('Calendar & Schedule'),
              style: OutlinedButton.styleFrom(
                foregroundColor: OrbitColors.blueHorizon,
                side: const BorderSide(color: OrbitColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: OrbitSpacing.borderRadiusMd,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.md,
                  vertical: OrbitSpacing.sm,
                ),
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => widget.viewModel.refreshData(),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
              style: OutlinedButton.styleFrom(
                foregroundColor: OrbitColors.textSecondary,
                side: const BorderSide(color: OrbitColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: OrbitSpacing.borderRadiusMd,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.md,
                  vertical: OrbitSpacing.sm,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKpiDeck(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1024;
        final isMedium = constraints.maxWidth >= 540 && !isWide;
        final crossAxisCount = isWide ? 4 : (isMedium ? 2 : 1);

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: OrbitSpacing.md,
            mainAxisSpacing: OrbitSpacing.md,
            mainAxisExtent: 152,
          ),
          itemCount: widget.viewModel.kpis.length,
          itemBuilder: (context, index) {
            final kpi = widget.viewModel.kpis[index];
            return OrbitKpiCard(
              title: kpi.title,
              value: kpi.value,
              subtitle: kpi.subtitle,
              badgeLabel: kpi.badgeLabel,
              badgeVariant: kpi.badgeVariant,
              icon: kpi.icon,
              accentColor: kpi.accentColor ?? OrbitColors.blueHorizon,
              highlightTop: kpi.highlightTop,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Drilling down into ${kpi.title}...'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
