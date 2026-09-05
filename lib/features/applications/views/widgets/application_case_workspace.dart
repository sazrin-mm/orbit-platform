import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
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
    _tabController = TabController(length: tabKeys.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.application;
    final vm = widget.viewModel;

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
                  onSendFollowUp: (recipient, message) {
                    vm.sendFollowUpReminder(app.id, recipient: recipient, message: message);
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

          const SizedBox(height: OrbitSpacing.xs),

          // Main Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              OrbitBadge(
                label: app.formCode,
                variant: app.applicationType.badgeVariant,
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
          Tab(text: 'Panel / Nominees (${app.supervisors.length + app.nominees.length})'),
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
