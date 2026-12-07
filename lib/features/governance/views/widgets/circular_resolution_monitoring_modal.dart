import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';

/// Modal for Secretariat and Dean/Chair to monitor live Circular Resolution metrics,
/// audit individual member votes, classify amendments, and confirm or re-circulate.
class CircularResolutionMonitoringModal extends StatefulWidget {
  const CircularResolutionMonitoringModal({
    super.key,
    required this.governanceCase,
    required this.viewModel,
  });

  final GovernanceCase governanceCase;
  final GovernanceViewModel viewModel;

  static void show(
    BuildContext context, {
    required GovernanceCase governanceCase,
    required GovernanceViewModel viewModel,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CircularResolutionMonitoringModal(
        governanceCase: governanceCase,
        viewModel: viewModel,
      ),
    );
  }

  @override
  State<CircularResolutionMonitoringModal> createState() => _CircularResolutionMonitoringModalState();
}

class _CircularResolutionMonitoringModalState extends State<CircularResolutionMonitoringModal> {
  final TextEditingController _chairNotesController = TextEditingController();
  AmendmentClassification _amendmentClassification = AmendmentClassification.minor;
  String _chairName = 'Prof. Dr. Mansor Fadzil (Dean / Chair)';

  @override
  void initState() {
    super.initState();
    final cr = widget.governanceCase.circularResolution;
    if (cr?.amendmentClassification != null) {
      _amendmentClassification = cr!.amendmentClassification!;
    }
    if (cr?.chairNotes != null) {
      _chairNotesController.text = cr!.chairNotes!;
    } else {
      _chairNotesController.text = 'Resolusi Pekeliling PGC (Circular Resolution) diperakukan dan disahkan oleh Dekan/Pengerusi.';
    }
    if (cr?.chairConfirmedBy != null) {
      _chairName = cr!.chairConfirmedBy!;
    } else {
      final chairMember = widget.viewModel
          .getFacultyPgcMembers(widget.governanceCase.faculty)
          .where((m) => m.isChairperson)
          .firstOrNull;
      if (chairMember != null) {
        _chairName = '${chairMember.name} (Dean / Chair)';
      }
    }
  }

  @override
  void dispose() {
    _chairNotesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.governanceCase;
    final cr = c.circularResolution;
    if (cr == null) {
      return OrbitWindowModal(
        title: 'PGC Circular Resolution — Monitoring',
        subtitle: c.orbitCaseRef,
        normalMaxWidth: 800,
        normalMaxHeight: 400,
        onClose: () => Navigator.of(context).pop(),
        body: const Center(child: Text('No active Circular Resolution state found.')),
      );
    }

    final isConfirmed = cr.chairConfirmedAt != null || cr.computedStatus == CircularResolutionStatus.confirmed;
    final canConfirm = cr.isParticipationThresholdMet &&
        cr.isSupportThresholdMet &&
        _amendmentClassification != AmendmentClassification.material &&
        !isConfirmed;

    return OrbitWindowModal(
      title: 'PGC Circular Resolution — Monitoring & Decision Confirmation',
      subtitle: '${c.candidateName} (${c.candidateId}) • ${c.orbitCaseRef} • ${c.faculty}',
      statusBadge: cr.computedStatus.label,
      statusBadgeVariant: cr.computedStatus.badgeVariant,
      normalMaxWidth: 1140,
      normalMaxHeight: 780,
      onClose: () => Navigator.of(context).pop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Quorum & Support Metrics Dashboard Cards
            _buildMetricsOverview(cr),
            const SizedBox(height: OrbitSpacing.md),

            // 2. Individual Member Votes & Audit Table
            _buildSectionHeader('Individual Member Responses & Revision History'),
            const SizedBox(height: OrbitSpacing.xs),
            _buildVotesTable(cr),
            const SizedBox(height: OrbitSpacing.md),

            // 3. Amendments Review & Classification Section (if amendments present)
            if (cr.agreeWithAmendmentCount > 0) ...[
              _buildSectionHeader('Proposed Amendments & Conditions Review'),
              const SizedBox(height: OrbitSpacing.xs),
              _buildAmendmentsCard(cr, isConfirmed),
              const SizedBox(height: OrbitSpacing.md),
            ],

            // 4. Dean / Chair Confirmation Controls
            _buildSectionHeader('PGC Chair Confirmation & Deliberation Record'),
            const SizedBox(height: OrbitSpacing.xs),
            _buildChairConfirmationSection(cr, isConfirmed, canConfirm),
          ],
        ),
      ),
      footer: Container(
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.md, vertical: OrbitSpacing.sm),
        decoration: const BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isConfirmed
                    ? 'Confirmed on ${cr.chairConfirmedAt} by ${cr.chairConfirmedBy}. Canonical decision snapshot locked for downstream MJPAU.'
                    : (canConfirm
                        ? 'Thresholds achieved (Quorum >=75%, Support >50%). Ready for Dean / Chair confirmation.'
                        : 'Awaiting minimum participation (>=75%) and support (>50%) thresholds before resolution can be confirmed.'),
                style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
              ),
            ),
            const SizedBox(width: OrbitSpacing.md),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
                if (!isConfirmed) ...[
                  if (!canConfirm) ...[
                    const SizedBox(width: OrbitSpacing.xs),
                    OutlinedButton.icon(
                      onPressed: () {
                        for (final v in cr.votes.where((v) => !v.isRecused && !v.hasVoted)) {
                          widget.viewModel.submitCircularVote(
                            caseId: widget.governanceCase.id,
                            memberId: v.memberId,
                            memberName: v.memberName,
                            memberRole: v.memberRole,
                            voteOption: CircularVoteOption.agree,
                            comment: 'Supported via Circular Resolution quorum simulation.',
                          );
                        }
                        Navigator.of(context).pop();
                        final refreshed = widget.viewModel.cases.firstWhere((x) => x.id == widget.governanceCase.id);
                        CircularResolutionMonitoringModal.show(
                          context,
                          governanceCase: refreshed,
                          viewModel: widget.viewModel,
                        );
                      },
                      icon: const Icon(Icons.fast_forward_rounded, size: 15, color: OrbitColors.violet),
                      label: const Text('Simulate Quorum Votes', style: TextStyle(color: OrbitColors.violet)),
                    ),
                  ],
                  const SizedBox(width: OrbitSpacing.xs),
                  OutlinedButton.icon(
                    onPressed: () => _showReCirculateDialog(context),
                    icon: const Icon(Icons.replay, size: 15, color: OrbitColors.critical),
                    label: const Text('Require Re-Circulation', style: TextStyle(color: OrbitColors.critical)),
                  ),
                  const SizedBox(width: OrbitSpacing.xs),
                  OutlinedButton.icon(
                    onPressed: () => _showReferMeetingDialog(context),
                    icon: const Icon(Icons.groups, size: 15, color: OrbitColors.warning),
                    label: const Text('Refer to PGC Meeting', style: TextStyle(color: OrbitColors.warning)),
                  ),
                  const SizedBox(width: OrbitSpacing.sm),
                  ElevatedButton.icon(
                    onPressed: canConfirm
                        ? () {
                            widget.viewModel.confirmCircularResolution(
                              caseId: widget.governanceCase.id,
                              chairName: _chairName,
                              chairNotes: _chairNotesController.text.trim().isNotEmpty
                                  ? _chairNotesController.text.trim()
                                  : null,
                              amendmentClassification: cr.agreeWithAmendmentCount > 0 ? _amendmentClassification : null,
                            );
                            Navigator.of(context).pop();
                          }
                        : null,
                    icon: const Icon(Icons.verified, size: 16),
                    label: const Text('Confirm PGC Circular Resolution'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.success,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
    );
  }

  Widget _buildMetricsOverview(CircularResolutionState cr) {
    return Row(
      children: [
        // Quorum / Participation Card
        Expanded(
          flex: 5,
          child: Container(
            padding: const EdgeInsets.all(OrbitSpacing.sm),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'PARTICIPATION / QUORUM',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary),
                    ),
                    OrbitBadge(
                      label: cr.isParticipationThresholdMet
                          ? 'Threshold Met (>= 75%)'
                          : 'Pending (${cr.responseCount}/${cr.requiredResponsesCount} min)',
                      variant: cr.isParticipationThresholdMet ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${cr.participationPercentage.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: cr.isParticipationThresholdMet ? OrbitColors.success : OrbitColors.warning,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '(${cr.responseCount} of ${cr.eligibleVoterCount} eligible responded)',
                        style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Total Committee: ${cr.totalMembersCount} • Recused (COI): ${cr.recusedCount} • Eligible Denominator: ${cr.eligibleVoterCount}',
                  style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: OrbitSpacing.sm),

        // Support Level Card
        Expanded(
          flex: 6,
          child: Container(
            padding: const EdgeInsets.all(OrbitSpacing.sm),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SUPPORT THRESHOLD (> 50% OF ALL ELIGIBLE)',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary),
                    ),
                    OrbitBadge(
                      label: cr.isSupportThresholdMet
                          ? 'Support Met (> 50%)'
                          : 'Pending (${cr.supportCount}/${cr.requiredSupportCount} required)',
                      variant: cr.isSupportThresholdMet ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${cr.supportPercentage.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: cr.isSupportThresholdMet ? OrbitColors.success : OrbitColors.warning,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '(${cr.supportCount} support of ${cr.eligibleVoterCount} eligible)',
                        style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Agree: ${cr.agreeCount} • Agree with Amendment: ${cr.agreeWithAmendmentCount} • Disagree: ${cr.disagreeCount} • Abstain: ${cr.abstainCount}',
                  style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVotesTable(CircularResolutionState cr) {
    return Container(
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OrbitColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(3.0),
            1: FlexColumnWidth(2.0),
            2: FlexColumnWidth(4.5),
            3: FlexColumnWidth(2.5),
          },
          children: [
            TableRow(
              decoration: const BoxDecoration(color: OrbitColors.surfaceSubdued),
              children: const [
                Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('PGC MEMBER / ROLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                ),
                Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('VOTE OPTION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                ),
                Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('COMMENTS / AMENDMENT DETAILS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                ),
                Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('TIMESTAMP & AUDIT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
                ),
              ],
            ),
            for (final v in cr.votes) ...[
              TableRow(
                decoration: BoxDecoration(
                  border: const Border(top: BorderSide(color: OrbitColors.border)),
                  color: v.isRecused ? OrbitColors.warningLight.withValues(alpha: 0.3) : null,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.memberName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        Text(v.memberRole, style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: _buildVoteBadge(v),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      v.isRecused
                          ? 'Recusal Reason: "${v.recusalReason ?? "Conflict of interest"}"'
                          : (v.comment ?? (v.hasVoted ? '—' : 'Awaiting vote...')),
                      style: TextStyle(
                        fontSize: 12,
                        color: v.isRecused ? OrbitColors.warning : OrbitColors.textPrimary,
                        fontStyle: v.comment == null ? FontStyle.italic : FontStyle.normal,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.timestamp ?? '—', style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary)),
                        if (cr.revisionHistory.any((r) => r.memberId == v.memberId))
                          const OrbitBadge(
                            label: 'Vote Revised',
                            variant: OrbitBadgeVariant.secondary,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVoteBadge(CircularVoteRecord v) {
    if (v.isRecused) {
      return const OrbitBadge(
        label: 'Recused (COI)',
        variant: OrbitBadgeVariant.warning,
      );
    }
    if (!v.hasVoted) {
      return const OrbitBadge(
        label: 'Pending Vote',
        variant: OrbitBadgeVariant.secondary,
      );
    }
    switch (v.voteOption!) {
      case CircularVoteOption.agree:
        return const OrbitBadge(label: 'Agree', variant: OrbitBadgeVariant.success);
      case CircularVoteOption.agreeWithAmendment:
        return const OrbitBadge(label: 'Agree with Amendment', variant: OrbitBadgeVariant.warning);
      case CircularVoteOption.disagree:
        return const OrbitBadge(label: 'Disagree', variant: OrbitBadgeVariant.critical);
      case CircularVoteOption.abstain:
        return const OrbitBadge(label: 'Abstain', variant: OrbitBadgeVariant.secondary);
    }
  }

  Widget _buildAmendmentsCard(CircularResolutionState cr, bool isConfirmed) {
    final amendmentVotes = cr.votes.where((v) => v.voteOption == CircularVoteOption.agreeWithAmendment && v.comment != null && v.comment!.isNotEmpty).toList();

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: OrbitColors.warningLight.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OrbitColors.warningBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final a in amendmentVotes) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.edit_note, size: 16, color: OrbitColors.warning),
                const SizedBox(width: 6),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
                      children: [
                        TextSpan(text: '${a.memberName} (${a.memberRole}): ', style: const TextStyle(fontWeight: FontWeight.w700)),
                        TextSpan(text: '"${a.comment}"'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          const Divider(height: 12, color: OrbitColors.warningBorder),
          Row(
            children: [
              const Text(
                'Chair Amendment Classification:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: isConfirmed
                    ? null
                    : () => setState(() => _amendmentClassification = AmendmentClassification.minor),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _amendmentClassification == AmendmentClassification.minor
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 16,
                        color: _amendmentClassification == AmendmentClassification.minor
                            ? OrbitColors.blueHorizon
                            : OrbitColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      const Text('Minor / Administrative (Proceed to Confirm)', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              InkWell(
                onTap: isConfirmed
                    ? null
                    : () => setState(() => _amendmentClassification = AmendmentClassification.material),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _amendmentClassification == AmendmentClassification.material
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 16,
                        color: _amendmentClassification == AmendmentClassification.material
                            ? OrbitColors.critical
                            : OrbitColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      const Text('Material Amendment (Requires Re-Circulation)', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChairConfirmationSection(CircularResolutionState cr, bool isConfirmed, bool canConfirm) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 180,
                child: Text('PGC Chair / Dean:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
              Expanded(
                child: isConfirmed
                    ? Text(cr.chairConfirmedBy ?? _chairName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))
                    : DropdownButton<String>(
                        value: _chairName,
                        isDense: true,
                        style: const TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
                        items: const [
                          DropdownMenuItem(value: 'Prof. Dr. Mansor Fadzil (Dean / Chair)', child: Text('Prof. Dr. Mansor Fadzil (Dean / Chair)')),
                          DropdownMenuItem(value: 'Prof. Dr. Ahmad Zakaria (Dean)', child: Text('Prof. Dr. Ahmad Zakaria (Dean)')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _chairName = val);
                        },
                      ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Chair Deliberation Notes / Decision Summary:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          TextField(
            controller: _chairNotesController,
            enabled: !isConfirmed,
            maxLines: 2,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Enter formal decision notes...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
        ],
      ),
    );
  }

  void _showReCirculateDialog(BuildContext context) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Require Re-Circulation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Specify reason for requiring re-circulation of this Circular Resolution paper (e.g. material amendment or lack of consensus):',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              maxLines: 3,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(
                hintText: 'Enter reason for re-circulation...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                widget.viewModel.requireCircularReCirculation(
                  caseId: widget.governanceCase.id,
                  reason: reasonController.text.trim(),
                  chairName: _chairName,
                );
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.critical, foregroundColor: Colors.white),
            child: const Text('Submit Re-Circulation'),
          ),
        ],
      ),
    );
  }

  void _showReferMeetingDialog(BuildContext context) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Refer to Formal PGC Meeting'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Specify reason for referring this case from Circular Resolution to a formal PGC Meeting:',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              maxLines: 3,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(
                hintText: 'Enter reason for referral to meeting...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                widget.viewModel.referCircularToPgcMeeting(
                  caseId: widget.governanceCase.id,
                  reason: reasonController.text.trim(),
                  chairName: _chairName,
                );
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.warning, foregroundColor: Colors.white),
            child: const Text('Refer to Meeting'),
          ),
        ],
      ),
    );
  }
}
