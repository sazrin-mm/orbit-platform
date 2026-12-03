import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';
import '../../view_models/applications_view_model.dart';
import 'assign_case_modal.dart';
import 'case_academic_review_tab.dart';
import 'case_application_tab.dart';
import 'case_committee_decisions_tab.dart';
import 'case_communications_tab.dart';
import 'case_documents_tab.dart';
import 'case_overview_tab.dart';
import 'case_panel_nominees_tab.dart';
import 'case_timeline_tab.dart';
import 'case_verification_tab.dart';

/// Full-width interactive Case Workspace overlay for reviewing, verifying, and managing an application case.
class ApplicationCaseWorkspace extends StatefulWidget {
  const ApplicationCaseWorkspace({
    super.key,
    required this.application,
    required this.viewModel,
    required this.onClose,
    this.onOpenCommitteeCentre,
  });

  final ApplicationCase application;
  final ApplicationsViewModel viewModel;
  final VoidCallback onClose;
  final VoidCallback? onOpenCommitteeCentre;

  @override
  State<ApplicationCaseWorkspace> createState() => _ApplicationCaseWorkspaceState();
}

class _ApplicationCaseWorkspaceState extends State<ApplicationCaseWorkspace>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const List<String> tabKeys = [
    'overview',
    'application',
    'academic_review',
    'documents',
    'panel_nominees',
    'verification',
    'committee_decisions',
    'communications',
    'timeline',
  ];

  @override
  void initState() {
    super.initState();
    final initialIdx = tabKeys.indexOf(widget.viewModel.activeCaseTab);
    _tabController = TabController(
      length: tabKeys.length,
      initialIndex: initialIdx != -1 ? initialIdx : 0,
      vsync: this,
    );
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_tabController.index < 0 || _tabController.index >= tabKeys.length) return;
    final key = tabKeys[_tabController.index];
    if (widget.viewModel.activeCaseTab != key) {
      widget.viewModel.setActiveCaseTab(key);
    }
  }

  @override
  void didUpdateWidget(covariant ApplicationCaseWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targetIdx = tabKeys.indexOf(widget.viewModel.activeCaseTab);
    if (targetIdx != -1 && _tabController.index != targetIdx) {
      _tabController.animateTo(targetIdx);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = (widget.viewModel.selectedCase?.id == widget.application.id)
        ? widget.viewModel.selectedCase!
        : widget.application;
    final vm = widget.viewModel;

    if (app.isHistorical ||
        app.id == 'APP-2026-SAZRIN-PGR01' ||
        app.id.contains('PGR01')) {
      return _buildHistoricalWorkspace(context, app, vm);
    }

    return Scaffold(
      backgroundColor: OrbitColors.background,
      body: Column(
        children: [
          // Workspace Header
          _buildWorkspaceHeader(context, app, vm),
          const Divider(height: 1, color: OrbitColors.border),

          // Workspace Tab Bar
          _buildTabBar(app),
          const Divider(height: 1, color: OrbitColors.border),

          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Overview
                CaseOverviewTab(
                  application: app,
                  onUpdateProposedTitle: (newTitle) {
                    vm.updateProposedTitle(app.id, newTitle);
                  },
                  onReassignCase: () => _showReassignDialog(context, app),
                ),

                // 2. Application Form Details
                CaseApplicationTab(application: app),

                // 3. Academic Review & Conflict Routing
                CaseAcademicReviewTab(application: app),

                // 4. Documents
                CaseDocumentsTab(application: app),

                // 5. Panel / Nominees
                CasePanelNomineesTab(application: app),

                // 6. Verification
                CaseVerificationTab(
                  application: app,
                  viewModel: vm,
                  onToggleChecklistItem: (itemId, isCompleted) {
                    vm.toggleChecklistItem(app.id, itemId, isCompleted);
                  },
                  onUpdateVerificationNotes: (notes) {
                    vm.updateVerificationNotes(app.id, notes);
                  },
                  onVerifyAndMarkReady: (pgcCycle) {
                    vm.verifyAndMarkReadyForPgc(app.id, pgcCycle: pgcCycle);
                  },
                  onReturnForAction: (reason, responsibleParty) {
                    vm.returnForAction(app.id, reason: reason, responsibleParty: responsibleParty);
                  },
                  onMarkBlocked: (blockerReason, responsibleParty) {
                    vm.markBlocked(app.id, blockerReason: blockerReason, responsibleParty: responsibleParty);
                  },
                  onSendFollowUp: (recipient, message) {
                    vm.sendFollowUpReminder(app.id, recipient: recipient, message: message);
                  },
                ),

                // 7. Committee & Decisions
                CaseCommitteeDecisionsTab(
                  application: app,
                  onOpenCommitteeCentre: widget.onOpenCommitteeCentre,
                ),

                // 8. Communications
                CaseCommunicationsTab(
                  application: app,
                  onSendFollowUp: (recipient, message, [attachment]) {
                    vm.sendFollowUpReminder(app.id, recipient: recipient, message: message, attachment: attachment);
                  },
                ),

                // 9. Timeline
                CaseTimelineTab(application: app),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkspaceHeader(
    BuildContext context,
    ApplicationCase app,
    ApplicationsViewModel vm,
  ) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: OrbitSpacing.xl,
        vertical: OrbitSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Breadcrumbs & Close Action
          Row(
            children: [
              InkWell(
                onTap: widget.onClose,
                child: Row(
                  children: [
                    const Icon(Icons.arrow_back_rounded, size: 16, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 4),
                    Text(
                      'Applications Queue',
                      style: OrbitTypography.bodySmall(color: OrbitColors.blueHorizon).copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Text('·', style: TextStyle(color: OrbitColors.textMuted)),
              const SizedBox(width: 8),
              Text(
                app.orbitCaseRef,
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
              const Spacer(),

              // Continuous Autosave Status (DEC-403)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: OrbitColors.successLight,
                  borderRadius: OrbitSpacing.borderRadiusFull,
                  border: Border.all(color: OrbitColors.successBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline_rounded, size: 12, color: OrbitColors.success),
                    const SizedBox(width: 4),
                    Text(
                      'All changes saved',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: OrbitColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),

              // Close Button
              IconButton(
                icon: const Icon(Icons.close_rounded),
                splashRadius: 18,
                onPressed: widget.onClose,
              ),
            ],
          ),

          // Informational Banner for Historical or Proposal Defence
          if (app.isHistorical)
            Container(
              margin: const EdgeInsets.symmetric(vertical: OrbitSpacing.xs),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.archive_outlined, size: 16, color: OrbitColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'HISTORICAL ARCHIVED APPLICATION — COMPLETED ON ${app.submittedDate}. Read-only record preserved for candidate dossier and audit history.',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: OrbitColors.textSecondary,
                      ),
                    ),
                  ),
                  const OrbitBadge(
                    label: 'Read-Only / Completed',
                    variant: OrbitBadgeVariant.secondary,
                  ),
                ],
              ),
            )
          else if (app.applicationType == ApplicationType.pgr12_1ProposalDefence && app.stage == ApplicationStage.readyForPgc)
            Container(
              margin: const EdgeInsets.symmetric(vertical: OrbitSpacing.xs),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: OrbitColors.successLight,
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.successBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_outlined, size: 16, color: OrbitColors.success),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'PROPOSAL DEFENCE APPLICATION (PGR12-1) — READY FOR PGC · OUMGC VERIFIED',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: OrbitColors.success,
                      ),
                    ),
                  ),
                  const OrbitBadge(
                    label: 'Ready for PGC',
                    variant: OrbitBadgeVariant.success,
                  ),
                ],
              ),
            ),

          const SizedBox(height: OrbitSpacing.xs),

          // Main Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              OrbitBadge(
                label: app.isHistorical ? 'PGR01' : app.formCode,
                variant: app.isHistorical ? OrbitBadgeVariant.secondary : app.applicationType.badgeVariant,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: Row(
                  children: [
                    Text(
                      app.candidateName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: OrbitColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '(${app.candidateId})',
                      style: OrbitTypography.body(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              // Single Authoritative Lifecycle Status Badge
              OrbitBadge(
                label: app.stage.label,
                variant: app.stage.badgeVariant,
              ),
            ],
          ),

          const SizedBox(height: 4),

          // Secondary Context Tags
          Wrap(
            spacing: OrbitSpacing.md,
            children: [
              _buildContextTag(Icons.school_outlined, app.programme),
              _buildContextTag(Icons.domain_outlined, app.faculty),
              _buildContextTag(
                Icons.person_pin_outlined,
                'Primary Owner: ${app.ownership.primaryOwner}',
              ),
              _buildContextTag(
                Icons.schedule_outlined,
                'Waiting with: ${app.waitingWith.label}',
              ),
              _buildContextTag(
                Icons.event_available_outlined,
                'Target Cycle: ${app.targetPgcCycle}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(ApplicationCase app) {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: OrbitColors.blueHorizon,
        unselectedLabelColor: OrbitColors.textSecondary,
        labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
        indicatorColor: OrbitColors.blueHorizon,
        indicatorWeight: 3,
        tabs: [
          const Tab(text: 'Overview'),
          Tab(text: 'Application (${app.formCode})'),
          const Tab(text: 'Academic Review'),
          Tab(text: 'Documents (${app.documents.length})'),
          Tab(
            text: () {
              final isDefenceOrViva = app.applicationType == ApplicationType.pgr12_1ProposalDefence ||
                  app.applicationType == ApplicationType.pgr12_2VivaVoce ||
                  app.formCode.contains('PGR12');
              if (isDefenceOrViva) {
                final isSazrinPgr12 = app.id == 'APP-2026-SAZRIN-PGR12-1' ||
                    (app.candidateId == 'CGS-2026-PROP' &&
                        app.applicationType == ApplicationType.pgr12_1ProposalDefence);
                final nomineeCount = isSazrinPgr12
                    ? (app.nominees.length >= 2 ? app.nominees.length : 2)
                    : app.nominees.length;
                return 'Panel / Nominees ($nomineeCount)';
              }
              return 'Panel / Nominees (${app.nominees.isNotEmpty ? app.nominees.length : app.supervisors.length})';
            }(),
          ),
          Tab(text: 'Verification (${app.verification.completedCount}/${app.verification.totalCount})'),
          const Tab(text: 'Committee & Decisions'),
          Tab(text: 'Communications (${app.communications.length})'),
          Tab(text: 'Timeline (${app.timeline.length})'),
        ],
      ),
    );
  }

  Widget _buildContextTag(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: OrbitColors.textMuted),
        const SizedBox(width: 4),
        Text(
          text,
          style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary).copyWith(
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _buildHistoricalWorkspace(
    BuildContext context,
    ApplicationCase app,
    ApplicationsViewModel vm,
  ) {
    return Scaffold(
      backgroundColor: OrbitColors.background,
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.xl,
              vertical: OrbitSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: widget.onClose,
                      child: Row(
                        children: [
                          const Icon(Icons.arrow_back_rounded, size: 16, color: OrbitColors.blueHorizon),
                          const SizedBox(width: 4),
                          Text(
                            'Historical / Archived Applications',
                            style: OrbitTypography.bodySmall(color: OrbitColors.blueHorizon).copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('·', style: TextStyle(color: OrbitColors.textMuted)),
                    const SizedBox(width: 8),
                    Text(
                      app.orbitCaseRef,
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                    const Spacer(),
                    const OrbitBadge(
                      label: 'Historical Record',
                      variant: OrbitBadgeVariant.secondary,
                    ),
                    const SizedBox(width: OrbitSpacing.md),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20, color: OrbitColors.textSecondary),
                      onPressed: widget.onClose,
                      tooltip: 'Close workspace',
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.archive_outlined, size: 18, color: OrbitColors.textSecondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ARCHIVED & HISTORICAL RECORD — SUPERVISOR NOMINATION (PGR01)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: OrbitColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'This application was formally approved on ${app.completedDate ?? "18 January 2026"}. Supervisory appointment is confirmed under reference SVN-AHMAD-ZAIDI-SAZRIN. Record is permanently preserved for audit and historical continuity.',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: OrbitColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const OrbitBadge(
                        label: 'Completed / Historical',
                        variant: OrbitBadgeVariant.secondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: OrbitSpacing.xs),
                Row(
                  children: [
                    const OrbitBadge(
                      label: 'PGR01',
                      variant: OrbitBadgeVariant.secondary,
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                    const SizedBox(width: OrbitSpacing.sm),
                    Expanded(
                      child: Row(
                        children: [
                          Text(
                            app.candidateName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: OrbitColors.textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '(${app.candidateId})',
                            style: OrbitTypography.body(color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const OrbitBadge(
                      label: 'Completed / Historical',
                      variant: OrbitBadgeVariant.secondary,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: OrbitSpacing.md,
                  children: [
                    _buildContextTag(Icons.school_outlined, app.programme),
                    _buildContextTag(Icons.domain_outlined, app.faculty),
                    _buildContextTag(Icons.person_pin_outlined, 'Primary Owner: —'),
                    _buildContextTag(Icons.schedule_outlined, 'Waiting with: None'),
                    _buildContextTag(Icons.event_available_outlined, 'Completed: ${app.completedDate ?? "18 January 2026"}'),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: OrbitColors.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OrbitCard(
                    title: 'Appointed Academic Supervisor',
                    subtitle: 'Nominated and formally confirmed supervisor appointment',
                    titleIcon: Icons.badge_outlined,
                    headerAction: const OrbitBadge(
                      label: 'Confirmed & Active',
                      variant: OrbitBadgeVariant.success,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildHistoricalInfoTile(
                                'APPOINTED SUPERVISOR',
                                'Prof. Dr. Ahmad Zaidi',
                                Icons.person_outline,
                                OrbitColors.blueHorizon,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.md),
                            Expanded(
                              child: _buildHistoricalInfoTile(
                                'SUPERVISORY ROLE',
                                'Main Supervisor',
                                Icons.stars_outlined,
                                OrbitColors.blueHorizon,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.md),
                            Expanded(
                              child: _buildHistoricalInfoTile(
                                'APPOINTMENT REFERENCE',
                                'SVN-AHMAD-ZAIDI-SAZRIN',
                                Icons.bookmark_outline,
                                OrbitColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _buildHistoricalInfoTile(
                                'FACULTY / AFFILIATION',
                                'Faculty of Business and Management (Internal Academic)',
                                Icons.domain_outlined,
                                OrbitColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.md),
                            Expanded(
                              child: _buildHistoricalInfoTile(
                                'CONFIRMATION DATE',
                                app.completedDate ?? '18 January 2026',
                                Icons.event_available_outlined,
                                OrbitColors.success,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.lg),
                  OrbitCard(
                    title: 'Supervisor Nomination & Approval History',
                    subtitle: 'Audit record of PGR01 submission, faculty endorsement, and PGC approval',
                    titleIcon: Icons.fact_check_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHistoricalTimelineEntry(
                          date: '10 January 2026',
                          title: 'PGR01 Application Submitted',
                          description: 'Candidate Sazrin bin Mohd submitted supervisor nomination form PGR01 proposing Prof. Dr. Ahmad Zaidi as Main Supervisor for Doctor of Business Administration (DBA).',
                          badgeLabel: 'Submitted',
                          badgeVariant: OrbitBadgeVariant.info,
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                        _buildHistoricalTimelineEntry(
                          date: '15 January 2026',
                          title: 'Faculty Endorsement & Workload Verification',
                          description: 'Faculty of Business and Management endorsed the nomination. Supervisor capacity and academic domain alignment confirmed.',
                          badgeLabel: 'Endorsed',
                          badgeVariant: OrbitBadgeVariant.info,
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                        _buildHistoricalTimelineEntry(
                          date: '18 January 2026',
                          title: 'Postgraduate Committee (PGC) Formal Approval',
                          description: 'Postgraduate Committee approved the appointment of Prof. Dr. Ahmad Zaidi under reference SVN-AHMAD-ZAIDI-SAZRIN. Nomination cycle successfully concluded.',
                          badgeLabel: 'Approved',
                          badgeVariant: OrbitBadgeVariant.success,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.lg),
                  OrbitCard(
                    title: 'Audit Timeline',
                    subtitle: 'Immutable system event log for application ${app.id}',
                    titleIcon: Icons.history_rounded,
                    child: CaseTimelineTab(application: app),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoricalInfoTile(
    String label,
    String value,
    IconData icon,
    Color accentColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accentColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: OrbitColors.textMuted,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoricalTimelineEntry({
    required String date,
    required String title,
    required String description,
    required String badgeLabel,
    required OrbitBadgeVariant badgeVariant,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 3),
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: OrbitColors.blueHorizon,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: OrbitSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    title,
                    style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  OrbitBadge(label: badgeLabel, variant: badgeVariant),
                  const SizedBox(width: 8),
                  Text(
                    date,
                    style: OrbitTypography.caption(color: OrbitColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showReassignDialog(BuildContext context, ApplicationCase app) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AssignCaseModal(
          application: app,
          onReassign: (primaryOwner, backupOwner, reason) {
            widget.viewModel.reassignCase(
              app.id,
              primaryOwner: primaryOwner,
              backupOwner: backupOwner,
              reason: reason,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Case reassigned to Primary: $primaryOwner (Backup: $backupOwner)',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          },
        );
      },
    );
  }
}
