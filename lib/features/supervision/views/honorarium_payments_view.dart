import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../models/academic_profile_models.dart';
import '../models/supervisee_models.dart';
import 'widgets/academic_workspace_header.dart';

/// Dedicated top-level view for "My Honorarium & Payments".
///
/// Route: `honorarium_payments`
///
/// Accessible exclusively to eligible external academics (e.g. Prof. Dr. Hamzah Ibrahim).
/// Internal academics are blocked at the route guard and hidden from sidebar navigation.
class HonorariumPaymentsView extends StatefulWidget {
  const HonorariumPaymentsView({
    super.key,
    required this.viewModel,
    this.supervisorName,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final String? supervisorName;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<HonorariumPaymentsView> createState() => _HonorariumPaymentsViewState();
}

class _HonorariumPaymentsViewState extends State<HonorariumPaymentsView> {
  String get _activeSupervisorName =>
      widget.supervisorName ?? InstitutionConfig.activeProfile.displayName;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final profile = AcademicProfileRepository.getProfileByName(_activeSupervisorName);
        final isEligible =
            InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(profile.academicCategory);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Workspace Header
              AcademicWorkspaceHeader(
                title: 'My Honorarium & Payments',
                subtitle:
                    'Authoritative payment governance lifecycle tracking & audit desk. System-generated payment records derived from accepted appointments and verified academic milestones.',
                portalModeBadge: 'External Academic Honorarium Portal',
              ),
              const SizedBox(height: OrbitSpacing.lg),

              if (!isEligible)
                _buildIneligibleBanner()
              else
                _buildHonorariumDesk(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIneligibleBanner() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: Color(0xFF16A34A), size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Personal Academic Honorarium Ineligible: Regular salaried OUM academic duties are remunerated through standard monthly payroll. Personal honorarium tracking applies only to external academics.',
              style: TextStyle(
                fontSize: 12.5,
                color: Color(0xFF166534),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHonorariumDesk() {
    final claims = widget.viewModel.getHonorariumClaimsForUser(_activeSupervisorName);
    final inReviewCount = claims.where((c) =>
        c.workflowStatus == SupervisorPaymentWorkflowStatus.oumgcProcessing ||
        c.workflowStatus == SupervisorPaymentWorkflowStatus.facultyBudgetEndorsed ||
        c.workflowStatus == SupervisorPaymentWorkflowStatus.directorOumgcApproved ||
        c.workflowStatus == SupervisorPaymentWorkflowStatus.readyForOumgcProcessing).length;
    final submittedCount = claims.where((c) =>
        c.workflowStatus == SupervisorPaymentWorkflowStatus.submittedToFinance ||
        c.workflowStatus == SupervisorPaymentWorkflowStatus.awaitingFinanceConfirmation).length;
    final paidCount = claims.where((c) => c.workflowStatus == SupervisorPaymentWorkflowStatus.paid).length;

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Honorarium & Payments Status Desk',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      'Authoritative 9-stage payment governance lifecycle tracking. System-generated payment records derived from accepted appointments and verified academic milestones.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),

          // Lifecycle 9-Stage Stepper Overview Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'INSTITUTIONAL PAYMENT GOVERNANCE LIFECYCLE (9 STAGES):',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: Color(0xFF0F2A4A),
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: const [
                      Text('1. Not Initiated', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('2. Academic Task Completed', style: TextStyle(fontSize: 11, color: Color(0xFF0284C7), fontWeight: FontWeight.bold)),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('3. Ready for OUMGC Processing', style: TextStyle(fontSize: 11, color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('4. OUMGC Processing', style: TextStyle(fontSize: 11, color: Color(0xFFD97706))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('5. Faculty Endorsement', style: TextStyle(fontSize: 11, color: Color(0xFF0F2A4A))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('6. Director Approval', style: TextStyle(fontSize: 11, color: Color(0xFF0F2A4A))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('7. Submitted to Finance', style: TextStyle(fontSize: 11, color: Color(0xFF7C3AED), fontWeight: FontWeight.bold)),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('8. Awaiting Confirmation', style: TextStyle(fontSize: 11, color: Color(0xFF7C3AED))),
                      Text(' → ', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                      Text('9. Paid', style: TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Summary Metrics Cards
          Row(
            children: [
              _buildHonorariumMetricCard('Registered Records', OrbitGrammarHelper.formatRecords(claims.length), const Color(0xFF0F2A4A)),
              const SizedBox(width: 12),
              _buildHonorariumMetricCard('In Governance Review', OrbitGrammarHelper.formatRecords(inReviewCount), const Color(0xFFD97706)),
              const SizedBox(width: 12),
              _buildHonorariumMetricCard('Submitted to Finance', OrbitGrammarHelper.formatRecords(submittedCount), const Color(0xFF7C3AED)),
              const SizedBox(width: 12),
              _buildHonorariumMetricCard('Reconciled & Paid', OrbitGrammarHelper.formatRecords(paidCount), const Color(0xFF16A34A)),
            ],
          ),
          const SizedBox(height: 20),

          // Claims Table
          if (claims.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: const Text('No payment records registered for this academic profile.', style: TextStyle(color: Color(0xFF64748B))),
            )
          else
            Table(
              columnWidths: const {
                0: FlexColumnWidth(1.8),
                1: FlexColumnWidth(2.5),
                2: FlexColumnWidth(2.2),
                3: FlexColumnWidth(2.2),
                4: FlexColumnWidth(1.8),
                5: FlexColumnWidth(1.5),
              },
              children: [
                TableRow(
                  decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                  children: [
                    _buildTableHeaderCell('Record Ref / Role'),
                    _buildTableHeaderCell('Candidate & Programme'),
                    _buildTableHeaderCell('Milestone & Trigger'),
                    _buildTableHeaderCell('Governance Status'),
                    _buildTableHeaderCell('Rate / Amount'),
                    _buildTableHeaderCell('Audit Actions'),
                  ],
                ),
                ...claims.map((claim) {
                  return TableRow(
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(claim.claimId, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF0F2A4A))),
                            Text(claim.payeeRole, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(claim.candidateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                            Text('${claim.candidateId} · ${claim.programme}', style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(claim.milestoneStage.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text('Configured Trigger / Payment Condition: ${claim.triggerEventDescription}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B), fontStyle: FontStyle.italic)),
                            if (claim.phase1 != null || claim.phase2 != null) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (claim.phase1 != null) ...[
                                      Text(
                                        '• ${claim.phase1!.phaseName}: RM${claim.phase1!.configuredAmount.toStringAsFixed(0)} · Status: ${claim.phase1!.workflowStatus.label}',
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                      ),
                                    ],
                                    if (claim.phase2 != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        '• ${claim.phase2!.phaseName}: RM${claim.phase2!.configuredAmount.toStringAsFixed(0)} · Status: ${claim.phase2!.workflowStatus.label}',
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                      ),
                                    ],
                                    const SizedBox(height: 3),
                                    const Text(
                                      '*"No corrections" readiness subject to OUM confirmation',
                                      style: TextStyle(fontSize: 9, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OrbitBadge(label: claim.workflowStatus.label, variant: claim.workflowStatus.badgeVariant),
                            if (claim.financeAgeingDisplay != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                claim.financeAgeingDisplay!,
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF7C3AED)),
                              ),
                            ],
                            if (claim.paymentVoucherNumber != null) ...[
                              const SizedBox(height: 2),
                              Text('Ref: ${claim.paymentVoucherNumber}', style: const TextStyle(fontSize: 10, color: Color(0xFF16A34A))),
                            ],
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              claim.formattedAmount,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                            ),
                            if (claim.phase1 != null || claim.phase2 != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Phase 1: RM${claim.phase1?.configuredAmount.toStringAsFixed(0) ?? "0"} + Phase 2: RM${claim.phase2?.configuredAmount.toStringAsFixed(0) ?? "0"}',
                                style: const TextStyle(fontSize: 9.5, color: Color(0xFF64748B)),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        child: OutlinedButton(
                          onPressed: () {
                            _showClaimAuditModal(claim);
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            textStyle: const TextStyle(fontSize: 11),
                          ),
                          child: const Text('View Audit'),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
        ],
      ),
    );
  }

  void _showClaimAuditModal(HonorariumClaimRecord claim) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.history_rounded, color: Color(0xFF0F2A4A)),
            const SizedBox(width: 8),
            Text('Claim Audit Trail: ${claim.claimId}'),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Payee: ${claim.payeeName} (${claim.payeeRole})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text('Candidate: ${claim.candidateName} (${claim.candidateId})', style: const TextStyle(fontSize: 12)),
              Text('Current Status: ${claim.workflowStatus.label}', style: const TextStyle(fontSize: 12, color: Color(0xFF0F2A4A), fontWeight: FontWeight.w600)),
              if (claim.phase1 != null || claim.phase2 != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('SUPERVISOR PAYMENT PHASE BREAKDOWN:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10.5, color: Color(0xFF0F2A4A))),
                      const SizedBox(height: 6),
                      if (claim.phase1 != null) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${claim.phase1!.phaseName}: RM${claim.phase1!.configuredAmount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                            OrbitBadge(label: claim.phase1!.workflowStatus.label, variant: claim.phase1!.workflowStatus.badgeVariant),
                          ],
                        ),
                        Text('Milestone: ${claim.phase1!.requiredMilestoneDescription}', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                      ],
                      if (claim.phase2 != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${claim.phase2!.phaseName}: RM${claim.phase2!.configuredAmount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                            OrbitBadge(label: claim.phase2!.workflowStatus.label, variant: claim.phase2!.workflowStatus.badgeVariant),
                          ],
                        ),
                        Text('Milestone: ${claim.phase2!.requiredMilestoneDescription}', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                      ],
                      const SizedBox(height: 6),
                      const Text(
                        '• "No corrections" payment readiness remains subject to official OUM confirmation.',
                        style: TextStyle(fontSize: 9.5, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(height: 20),
              const Text('STATUS TRANSITION HISTORY:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
              const SizedBox(height: 8),
              if (claim.statusHistory.isEmpty)
                const Text('No status transitions recorded yet.', style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)))
              else
                ...claim.statusHistory.map((h) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline, size: 14, color: Color(0xFF16A34A)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${h.timestamp.day}/${h.timestamp.month}/${h.timestamp.year} ${h.timestamp.hour}:${h.timestamp.minute.toString().padLeft(2, '0')} — ${h.fromStatus.label} → ${h.toStatus.label}\nActor: ${h.actor}${h.remarks != null ? ' (${h.remarks})' : ''}',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildHonorariumMetricCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildTableHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      child: Text(text, style: OrbitTypography.tableHeader()),
    );
  }
}
