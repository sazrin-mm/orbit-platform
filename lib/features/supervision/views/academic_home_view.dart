import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../../governance/data/mock_governance_repository.dart';
import '../../governance/models/governance_models.dart';
import '../../governance/view_models/governance_view_model.dart';
import '../models/academic_profile_models.dart';
import '../models/supervisee_models.dart';
import '../models/supervision_capacity_policy.dart';
import '../../../canonical/registries/organisational_assignment_resolver.dart';
import '../../../canonical/services/assessor_appointment_service.dart';
import '../../../canonical/services/supervision_handoff_execution_service.dart';
import '../../../shared/services/notifications/orbit_notification_service.dart';
import 'widgets/academic_profile_edit_modal.dart';
import 'widgets/academic_workspace_header.dart';
import 'widgets/dr_nusrah_academic_commitments_modal.dart';
import 'widgets/oum_cv_preview_modal.dart';

/// Authoritative Academic Home Operations Dashboard for ORBIT V1.
///
/// Answers: "What requires my attention today?"
/// Features:
/// - Academic identity and role summary
/// - Current Responsibilities cards (Supervisees, Assessor, Examiner, Actions)
/// - Requires My Action dynamic task feed
/// - Upcoming supervision meetings, defence hearings, and deadlines
/// - Recent Activity timeline
class AcademicHomeView extends StatelessWidget {
  const AcademicHomeView({
    super.key,
    required this.viewModel,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        viewModel,
        SupervisionHandoffExecutionService.instance,
        OrbitNotificationService.instance,
      ]),
      builder: (context, _) {
        final profile = InstitutionConfig.activeProfile;
        final supervisees = viewModel.getDynamicSupervisees(profile.displayName);
        final pendingActions = supervisees
            .where((s) => s.pendingActionDescription != null)
            .toList();
        final mainCount = supervisees.where((s) => s.isMainSupervisor).length;
        final coCount = supervisees.where((s) => !s.isMainSupervisor).length;
        final academicProfile = AcademicProfileRepository.getProfileByName(profile.displayName);
        final capReport = SupervisionCapacityPolicy.evaluate(
          rankOrName: academicProfile.academicRank,
          activeCount: supervisees.length,
        );
        final resolvedAcademicId =
            OrganisationalAssignmentResolver.resolveAcademicId(
                  academicId: profile.academicId ?? profile.id,
                  name: profile.displayName,
                ) ??
                (profile.academicId ?? profile.id);
        final activeAssessorCount =
            AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic(
          resolvedAcademicId,
        ).length;
        final isClassicExaminerPersona = profile.id == 'supervisor_hamzah' ||
            profile.id == 'co_supervisor_noraini' ||
            profile.id == 'pd_nusrah';
        final activeExaminerCount =
            (profile.isExaminer && isClassicExaminerPersona) ? 1 : 0;
        final unreadCount = OrbitNotificationService.instance
            .getUnreadCount(profile.academicId ?? profile.id);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Navy Academic Workspace Header
              AcademicWorkspaceHeader(
                title: 'Academic Operations Command Centre',
                subtitle:
                    'Welcome back, ${profile.displayName}. Here are your active candidatures, appointments, and pending governance decisions.',
                portalModeBadge:
                    '${profile.displayName} (${profile.roleTitle})',
                unreadNotificationsCount: unreadCount,
                onNotificationsPressed: () {
                  onNavigateToRoute?.call('notifications');
                },
                onProfilePressed: () => onNavigateToRoute?.call('academic_profile'),
                actions: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.view_timeline_rounded, size: 16),
                    label: const Text('Academic Commitments Tracker'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => DrNusrahAcademicCommitmentsModal.show(
                      context,
                      activeProfile: profile,
                      viewModel: viewModel,
                      onNavigateToRoute: onNavigateToRoute,
                    ),
                  ),
                ],
                statusMetrics: [
                  HeaderMetricItem(
                    label: 'Supervision Load',
                    value: (capReport.maxCapacity ?? academicProfile.maxDoctoralCapacity) != null
                        ? '${supervisees.length} / ${capReport.maxCapacity ?? academicProfile.maxDoctoralCapacity} Active'
                        : '${supervisees.length} Active (Verification Required)',
                    valueColor: const Color(0xFF00C7B5),
                    dotColor: const Color(0xFF00C7B5),
                  ),
                  HeaderMetricItem(
                    label: 'Available Capacity',
                    value: (capReport.availableCapacity ?? academicProfile.availableDoctoralCapacity) != null
                        ? '${capReport.availableCapacity ?? academicProfile.availableDoctoralCapacity} Places'
                        : 'Verification Required',
                    valueColor: const Color(0xFF38BDF8),
                    dotColor: const Color(0xFF38BDF8),
                  ),
                  HeaderMetricItem(
                    label: 'Active Appointments',
                    value:
                        'Main SV ($mainCount) · Co-SV ($coCount) · Assessor ($activeAssessorCount) · Examiner ($activeExaminerCount)',
                  ),
                  HeaderMetricItem(
                    label: 'Pending Tasks',
                    value: '${pendingActions.length} Action Items',
                    valueColor: pendingActions.isNotEmpty ? const Color(0xFFFBBF24) : const Color(0xFF00C7B5),
                    dotColor: pendingActions.isNotEmpty ? const Color(0xFFFBBF24) : const Color(0xFF00C7B5),
                  ),
                ],
              ),

              // 1b. Relocated ORBIT Standard Academic CV Prompt Banner
              _buildOrbitUniformCvPromptBanner(context, academicProfile),

              // 1c. PGC Circular Resolution Action Banner for PGC Members
              if (profile.isPgcMember) ...[
                const SizedBox(height: OrbitSpacing.md),
                _buildPgcCircularActionBanner(context, profile),
              ],

              const SizedBox(height: OrbitSpacing.xl),

              // 2. Current Responsibilities Metric Cards (4 Cards)
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 900;
                  final double cardWidth = isWide
                      ? (constraints.maxWidth - (OrbitSpacing.md * 3)) / 4
                      : (constraints.maxWidth - OrbitSpacing.md) / 2;

                  return Wrap(
                    spacing: OrbitSpacing.md,
                    runSpacing: OrbitSpacing.md,
                    children: [
                      _buildResponsibilityCard(
                        context: context,
                        width: cardWidth,
                        title: 'Active Supervisees',
                        count: '${supervisees.length}',
                        subtitle: '$mainCount Main · $coCount Co-Supervisor',
                        icon: Icons.people_alt_outlined,
                        color: OrbitColors.blueHorizon,
                        badgeText: 'Active: ${supervisees.length}',
                        badgeVariant: supervisees.isNotEmpty ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
                        onTap: () => onNavigateToRoute?.call('supervisor_workspace'),
                      ),
                      _buildResponsibilityCard(
                        context: context,
                        width: cardWidth,
                        title: 'PD Assessments',
                        count: '$activeAssessorCount',
                        subtitle: activeAssessorCount > 0 ? '1 Month Clock · PGR11-1' : 'No Active Assessments',
                        icon: Icons.assignment_outlined,
                        color: const Color(0xFF0284C7),
                        badgeText: activeAssessorCount > 0 ? 'PGR11-1 Active' : 'None',
                        badgeVariant: activeAssessorCount > 0 ? OrbitBadgeVariant.primary : OrbitBadgeVariant.neutral,
                        onTap: () => onNavigateToRoute?.call('assessor_workspace'),
                      ),
                      _buildResponsibilityCard(
                        context: context,
                        width: cardWidth,
                        title: 'Viva Examinations',
                        count: '$activeExaminerCount',
                        subtitle: activeExaminerCount > 0 ? '1 Month Clock · PGR09' : 'No Active Examinations',
                        icon: Icons.gavel_rounded,
                        color: const Color(0xFF7C3AED),
                        badgeText: activeExaminerCount > 0 ? 'PGR09-1 Active' : 'None',
                        badgeVariant: activeExaminerCount > 0 ? OrbitBadgeVariant.info : OrbitBadgeVariant.neutral,
                        onTap: () => onNavigateToRoute?.call('examiner_workspace'),
                      ),
                      _buildResponsibilityCard(
                        context: context,
                        width: cardWidth,
                        title: 'Requires My Action',
                        count: '${pendingActions.length}',
                        subtitle: pendingActions.isNotEmpty ? 'Awaiting Endorsement' : 'All Clear',
                        icon: Icons.pending_actions_rounded,
                        color: pendingActions.isNotEmpty ? OrbitColors.critical : OrbitColors.success,
                        badgeText: pendingActions.isNotEmpty ? 'Action Required' : 'Up to Date',
                        badgeVariant: pendingActions.isNotEmpty ? OrbitBadgeVariant.critical : OrbitBadgeVariant.success,
                        onTap: () => onNavigateToRoute?.call('supervisor_workspace'),
                      ),
                    ],
                  );
                },
              ),

              // 3. Consolidated Personal Honorarium Summary (External Academics Only)
              if (InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(
                  AcademicProfileRepository.getProfileByName(profile.displayName).academicCategory)) ...[
                _buildPersonalHonorariumSummarySection(context),
                const SizedBox(height: OrbitSpacing.xl),
              ],

              // 4. Middle Section: Left "Requires My Action" + Right "Upcoming Schedule"
              LayoutBuilder(
                builder: (context, constraints) {
                  final isDesktop = constraints.maxWidth >= 960;

                  if (!isDesktop) {
                    return Column(
                      children: [
                        _buildActionRequiredSection(context, pendingActions),
                        const SizedBox(height: OrbitSpacing.lg),
                        _buildUpcomingScheduleSection(context),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left Column: Requires My Action
                      Expanded(
                        flex: 6,
                        child: _buildActionRequiredSection(context, pendingActions),
                      ),
                      const SizedBox(width: OrbitSpacing.lg),
                      // Right Column: Upcoming Schedule & Reminders
                      Expanded(
                        flex: 4,
                        child: _buildUpcomingScheduleSection(context),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: OrbitSpacing.xl),

              // 5. Recent Activity Timeline
              _buildRecentActivitySection(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildResponsibilityCard({
    required BuildContext context,
    required double width,
    required String title,
    required String count,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String badgeText,
    required OrbitBadgeVariant badgeVariant,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: OrbitSpacing.borderRadiusLg,
      child: Container(
        width: width,
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        decoration: BoxDecoration(
          color: OrbitColors.surface,
          borderRadius: OrbitSpacing.borderRadiusLg,
          border: Border.all(color: OrbitColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                OrbitBadge(label: badgeText, variant: badgeVariant),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              count,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: OrbitColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionRequiredSection(
      BuildContext context, List<dynamic> pendingActions) {
    final profile = InstitutionConfig.activeProfile;
    final isHamzah = profile.id == 'supervisor_hamzah';

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flash_on_rounded, color: OrbitColors.critical, size: 20),
              const SizedBox(width: 8),
              Text('REQUIRES MY ACTION', style: OrbitTypography.sectionTitle()),
              const Spacer(),
              OrbitBadge(
                label: '${pendingActions.length} Pending Items',
                variant: pendingActions.isNotEmpty ? OrbitBadgeVariant.critical : OrbitBadgeVariant.success,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'High-priority academic governance decisions, readiness endorsements, and correction verifications.',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
          ),
          const SizedBox(height: OrbitSpacing.lg),

          if (!isHamzah) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: OrbitColors.border),
              ),
              child: Text(
                'No pending academic governance actions required for ${profile.displayName}.',
                style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
              ),
            ),
          ] else ...[
            // Action Item 1: Proposal Defence Readiness Endorsement (Ahmad Razak)
            _buildActionItemTile(
              context: context,
              title: 'PGR12-1 Proposal Defence Readiness Endorsement',
              candidate: 'Ahmad Razak Bin Ismail (CGS-2023-8819)',
              programme: 'PhD in Education · Faculty of Education',
              detail: 'Candidate has completed Chapters 1–3 (65% progress). Awaiting supervisor verification and Assessor nomination.',
              badgeText: 'PGR12-1 Endorsement',
              badgeVariant: OrbitBadgeVariant.primary,
              actionLabel: 'Review & Endorse PGR12-1',
              onAction: () => onNavigateToRoute?.call('supervisor_workspace'),
            ),

            const SizedBox(height: 12),

            // Action Item 2: PGR11-3 Post-PD Correction Verification (Chong Mei Ling)
            _buildActionItemTile(
              context: context,
              title: 'PGR11-3 Proposal Defence Correction Verification',
              candidate: 'Chong Mei Ling (CAND-8821)',
              programme: 'PhD in Education · Faculty of Education',
              detail: 'Amended proposal uploaded. Supervisor verification required on 2 matrix items before PGC endorsement.',
              badgeText: 'PGR11-3 Verification',
              badgeVariant: OrbitBadgeVariant.warning,
              actionLabel: 'Verify Corrections',
              onAction: () => onNavigateToRoute?.call('supervisor_workspace'),
            ),

            if (isHamzah) ...[
              const SizedBox(height: 12),

              // Action Item 3: Assessor Nomination Acceptance (David Tan)
              _buildActionItemTile(
                context: context,
                title: 'Proposal Defence Assessor Appointment Offer',
                candidate: 'David Tan Wei Lun (CGS-2022-7741)',
                programme: 'DBA · Faculty of Business and Management',
                detail: 'Nominated as Proposal Defence Assessor (RM300). Review research abstract and accept appointment.',
                badgeText: 'Assessor Offer',
                badgeVariant: OrbitBadgeVariant.info,
                actionLabel: 'Accept Assessor Appointment',
                onAction: () => onNavigateToRoute?.call('assessor_workspace'),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildActionItemTile({
    required BuildContext context,
    required String title,
    required String candidate,
    required String programme,
    required String detail,
    required String badgeText,
    required OrbitBadgeVariant badgeVariant,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: OrbitColors.textPrimary,
                  ),
                ),
              ),
              OrbitBadge(label: badgeText, variant: badgeVariant),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$candidate · $programme',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: OrbitColors.blueHorizon,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.arrow_forward_rounded, size: 15),
              label: Text(actionLabel),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF091E42),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingScheduleSection(BuildContext context) {
    final profile = InstitutionConfig.activeProfile;
    final isHamzah = profile.id == 'supervisor_hamzah';

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_month_outlined, color: OrbitColors.blueHorizon, size: 20),
              const SizedBox(width: 8),
              Text('UPCOMING SCHEDULE', style: OrbitTypography.sectionTitle()),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Supervision sessions, hearings & deadlines',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
          ),
          const SizedBox(height: OrbitSpacing.md),

          if (!isHamzah) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: OrbitColors.border),
              ),
              child: Text(
                'No upcoming supervision meetings or examination sessions scheduled for ${profile.displayName}.',
                style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
              ),
            ),
          ] else ...[
            // Event 1
            _buildScheduleTile(
              date: '24 SEP',
              time: '10:00 AM',
              title: 'Supervision Meeting: Ahmad Razak',
              type: 'Online (MS Teams)',
              status: 'Confirmed',
              statusVariant: OrbitBadgeVariant.success,
            ),
            if (AssessorAppointmentService.hasScheduledDefenceSession(candidateId: 'CGS-2026-PROP')) ...[
              _buildScheduleTile(
                date: '28 SEP',
                time: '02:30 PM',
                title: 'Proposal Defence: Sazrin bin Mohd',
                type: 'Virtual Hearing Room A',
                status: 'Scheduled',
                statusVariant: OrbitBadgeVariant.primary,
              ),
              const Divider(height: 16),
            ],
            // Event 3
            _buildScheduleTile(
              date: '30 SEP',
              time: '05:00 PM',
              title: 'Assessor Reading Clock Deadline',
              type: 'Dossier ASM-2026-001 (1 Month)',
              status: '14 Days Left',
              statusVariant: OrbitBadgeVariant.warning,
            ),
            const Divider(height: 16),
            // Event 4
            _buildScheduleTile(
              date: '05 OCT',
              time: '09:00 AM',
              title: 'Viva Voce Examination Hearing',
              type: 'Board Room C / Google Meet',
              status: 'Upcoming',
              statusVariant: OrbitBadgeVariant.neutral,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScheduleTile({
    required String date,
    required String time,
    required String title,
    required String type,
    required String status,
    required OrbitBadgeVariant statusVariant,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 54,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF091E42).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
          ),
          alignment: Alignment.center,
          child: Column(
            children: [
              Text(
                date.split(' ').first,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF091E42)),
              ),
              Text(
                date.split(' ').last,
                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: OrbitColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                '$time · $type',
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
            ],
          ),
        ),
        OrbitBadge(label: status, variant: statusVariant),
      ],
    );
  }

  Widget _buildRecentActivitySection() {
    final profile = InstitutionConfig.activeProfile;
    final isHamzah = profile.id == 'supervisor_hamzah';

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history_rounded, color: OrbitColors.textSecondary, size: 20),
              const SizedBox(width: 8),
              Text('RECENT ACADEMIC ACTIVITY & AUDIT TRAIL', style: OrbitTypography.sectionTitle()),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          if (!isHamzah) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: OrbitColors.border),
              ),
              child: Text(
                'No recent academic activity recorded for ${profile.displayName}.',
                style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary),
              ),
            ),
          ] else ...[
            _buildActivityLog(
              'Verified PGR03 Research Progress for Siti Hajar binti Osman (Overall: 90%)',
              '18 Sep 2026 · Supervisor Progress Verification',
            ),
            const Divider(height: 14),
            _buildActivityLog(
              'Accepted PGR01 Nomination for Nur Aisyah Binti Rahman (PhD BA)',
              '15 Sep 2026 · Faculty Nomination Intake',
            ),
            const Divider(height: 14),
            _buildActivityLog(
              'Completed Post-Viva Thesis Amendments Review for Kavitha a/p Rajan',
              '12 Sep 2026 · PGR09-2 Verification Desk',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPersonalHonorariumSummarySection(BuildContext context) {
    final profile = InstitutionConfig.activeProfile;
    final allClaims = viewModel.getHonorariumClaimsForUser(profile.displayName);
    final configuredClaims = allClaims.where((c) => c.isPayableEntitlementConfigured).toList();
    final submittedClaims = allClaims.where((c) => c.workflowStatus == SupervisorPaymentWorkflowStatus.submittedToFinance).toList();
    final reviewClaims = allClaims.where((c) => c.workflowStatus != SupervisorPaymentWorkflowStatus.paid && c.workflowStatus != SupervisorPaymentWorkflowStatus.submittedToFinance && c.workflowStatus != SupervisorPaymentWorkflowStatus.notInitiated).toList();
    final paidClaims = allClaims.where((c) => c.workflowStatus == SupervisorPaymentWorkflowStatus.paid).toList();

    final supervisorClaims = allClaims.where((c) =>
        c.milestoneStage == AcademicMilestoneStage.doctoralSupervision ||
        c.milestoneStage == AcademicMilestoneStage.proposalDefenceSupervisor ||
        c.milestoneStage == AcademicMilestoneStage.vivaVoceSupervisor).toList();
    final assessorClaims = allClaims.where((c) => c.milestoneStage == AcademicMilestoneStage.proposalDefenceAssessor).toList();
    final examinerClaims = allClaims.where((c) => c.milestoneStage == AcademicMilestoneStage.vivaVoceExaminer).toList();

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F2A4A).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF0F2A4A), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CONSOLIDATED ACADEMIC REMUNERATION & HONORARIUM', style: OrbitTypography.sectionTitle()),
                    const SizedBox(height: 2),
                    Text(
                      'Personal honorarium and payment tracking across Supervisor, Assessor, and Examiner appointments.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              const OrbitBadge(
                label: 'Payment Entitlements',
                variant: OrbitBadgeVariant.primary,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.lg),

          // 4 Metric Summary Boxes (System-Generated Payment Records)
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 760;
              final itemWidth = isWide
                  ? (constraints.maxWidth - (OrbitSpacing.sm * 3)) / 4
                  : (constraints.maxWidth - OrbitSpacing.sm) / 2;

              return Wrap(
                spacing: OrbitSpacing.sm,
                runSpacing: OrbitSpacing.sm,
                children: [
                  _buildHonorariumMetricCard(
                    label: 'Registered Entitlements',
                    value: OrbitGrammarHelper.formatRecords(configuredClaims.length),
                    subtitle: '${allClaims.length} Total Appointments',
                    color: const Color(0xFF0F2A4A),
                    width: itemWidth,
                  ),
                  _buildHonorariumMetricCard(
                    label: 'Submitted to Finance',
                    value: OrbitGrammarHelper.formatRecords(submittedClaims.length),
                    subtitle: 'Transmitted to Finance Desk',
                    color: const Color(0xFF0284C7),
                    width: itemWidth,
                  ),
                  _buildHonorariumMetricCard(
                    label: 'In Governance Review',
                    value: OrbitGrammarHelper.formatRecords(reviewClaims.length),
                    subtitle: 'OUMGC / Faculty Stages',
                    color: const Color(0xFFD97706),
                    width: itemWidth,
                  ),
                  _buildHonorariumMetricCard(
                    label: 'Reconciled & Paid',
                    value: OrbitGrammarHelper.formatRecords(paidClaims.length),
                    subtitle: 'Finance Reconciled',
                    color: const Color(0xFF059669),
                    width: itemWidth,
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Breakdown by Academic Role (Milestone Triggers, Configured Rates)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildRoleHonorariumRow(
                  role: 'Doctoral Supervision (${OrbitGrammarHelper.formatCandidatures(supervisorClaims.length)})',
                  rates: 'Milestone-Based: Phase 1 PGR11-3 + PGR11-04 (RM2,000 / RM1,000) · Phase 2 PGR09-2 + PGR09-4 (RM5,500 / RM2,750)',
                  amount: 'Max RM7,500 / candidate',
                  status: '${paidClaims.where((c) => supervisorClaims.contains(c)).length} Paid · ${submittedClaims.where((c) => supervisorClaims.contains(c)).length} Sent to Finance',
                  statusVariant: OrbitBadgeVariant.success,
                ),
                const Divider(height: 16),
                _buildRoleHonorariumRow(
                  role: 'Proposal Defence Assessor (${OrbitGrammarHelper.formatAppointments(assessorClaims.length)})',
                  rates: 'PGR11-1 Assessor Evaluation & Session Conducted',
                  amount: 'Configured: RM300.00',
                  status: assessorClaims.isNotEmpty ? assessorClaims.first.workflowStatus.label : 'Pending Trigger',
                  statusVariant: OrbitBadgeVariant.warning,
                ),
                const Divider(height: 16),
                _buildRoleHonorariumRow(
                  role: 'Doctoral External Examiner (${OrbitGrammarHelper.formatAppointments(examinerClaims.length)})',
                  rates: 'PGR09 Thesis Report & Viva Voce Hearing',
                  amount: 'Configured: RM700.00',
                  status: examinerClaims.isNotEmpty ? examinerClaims.first.workflowStatus.label : 'Pending Trigger',
                  statusVariant: OrbitBadgeVariant.primary,
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Footer Note & Action Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: const [
                    Icon(Icons.info_outline, size: 15, color: Color(0xFF64748B)),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Governance Notice: Honoraria are milestone-contingent and require completion of verified academic deliverables before disbursement. Rates are governed strictly by institutional policy.',
                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => onNavigateToRoute?.call('supervisor_workspace:honorarium'),
                icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                label: const Text('Open Honorarium & Payment Desk', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF0F2A4A)),
                  foregroundColor: const Color(0xFF0F2A4A),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHonorariumMetricCard({
    required String label,
    required String value,
    required String subtitle,
    required Color color,
    required double width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color),
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 9.5, color: Color(0xFF94A3B8))),
        ],
      ),
    );
  }

  Widget _buildRoleHonorariumRow({
    required String role,
    required String rates,
    required String amount,
    required String status,
    required OrbitBadgeVariant statusVariant,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(role, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
              const SizedBox(height: 2),
              Text(rates, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(amount, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
            const SizedBox(height: 2),
            OrbitBadge(label: status, variant: statusVariant),
          ],
        ),
      ],
    );
  }

  Widget _buildActivityLog(String title, String subtitle) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: OrbitColors.blueHorizon,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOrbitUniformCvPromptBanner(BuildContext context, SupervisorAcademicProfile academicProfile) {
    final isStandardized = academicProfile.publications.isNotEmpty ||
        academicProfile.externalSupervisionRecords.isNotEmpty ||
        !academicProfile.isExternal;

    return Container(
      margin: const EdgeInsets.only(top: OrbitSpacing.md),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF86EFAC), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.assignment_ind_rounded, size: 24, color: Color(0xFF166534)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Action Required: Standardize ORBIT Academic Curriculum Vitae (CV)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF14532D),
                      ),
                    ),
                    OrbitBadge(
                      label: isStandardized ? 'PROFILE ACTIVE' : 'UNIFORM FORMAT REQUIRED',
                      variant: isStandardized ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'As an appointed Academic, Supervisor, Assessor, or Examiner in ORBIT, all academic CVs are standardized into the official institutional ORBIT format. This ensures seamless governance review across Programme Director, MJPAU/PGC papers, and presentation decks.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF166534), height: 1.4),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.edit_document, size: 15),
                      label: const Text('Complete / Update ORBIT Standard CV Now'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF15803D),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        AcademicProfileEditModal.show(
                          context,
                          profile: academicProfile,
                          onSaved: (updated) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('ORBIT Standard Academic CV successfully updated and synchronized!'),
                                backgroundColor: Color(0xFF15803D),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.visibility_outlined, size: 15),
                      label: const Text('Preview Standard Form CV'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF166534),
                        side: const BorderSide(color: Color(0xFF86EFAC)),
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () {
                        OumCvPreviewModal.show(context, profile: academicProfile.toAdminView());
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPgcCircularActionBanner(
    BuildContext context,
    OrbitUserProfile profile,
  ) {
    final allCases = GovernanceViewModel.currentInstance?.cases ??
        MockGovernanceRepository().getCases();
    final facultyName = profile.faculty ?? '';
    final openCircularCases = allCases.where((c) {
      if (!c.isCircularResolution) return false;
      if (facultyName.isNotEmpty &&
          !OrbitFaculty.matches(c.faculty, facultyName) &&
          !OrbitFaculty.matches(c.facultyShort, facultyName)) {
        return false;
      }
      final cr = c.circularResolution;
      return cr != null &&
          !cr.isClosed &&
          c.stage != GovernanceStage.readyForPgc;
    }).toList();

    if (openCircularCases.isEmpty) {
      return const SizedBox.shrink();
    }

    final pendingForMember = openCircularCases.where((c) {
      final cr = c.circularResolution!;
      final memberLower = profile.displayName.trim().toLowerCase();
      final myVote = cr.votes.where((v) {
        final vn = v.memberName.trim().toLowerCase();
        return v.memberId == (profile.academicId ?? profile.id) ||
            vn == memberLower ||
            (vn.contains('hazalina') && memberLower.contains('hazalina'));
      }).firstOrNull;
      return myVote == null || (!myVote.isRecused && !myVote.hasVoted);
    }).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC4B5FD)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF6D28D9).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.how_to_vote_rounded,
              color: Color(0xFF6D28D9),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PGC Circular Resolution Open — Action Required',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF4C1D95),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${openCircularCases.length} circulated PGC application(s) are open for ${OrbitFaculty.shortName(facultyName.isEmpty ? "FCA" : facultyName)} ($pendingForMember awaiting ${profile.displayName}\'s vote & comments).',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF5B21B6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: () => onNavigateToRoute?.call('pgc_papers'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6D28D9),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            icon: const Icon(Icons.menu_book_rounded, size: 16),
            label: const Text(
              'Open PGC Paper & Vote',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
