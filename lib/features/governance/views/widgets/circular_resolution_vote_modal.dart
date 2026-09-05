import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';

/// Modal for eligible PGC members to review the committee paper and cast or revise their circular resolution vote.
class CircularResolutionVoteModal extends StatefulWidget {
  const CircularResolutionVoteModal({
    super.key,
    required this.governanceCase,
    required this.viewModel,
    this.initialMemberId,
  });

  final GovernanceCase governanceCase;
  final GovernanceViewModel viewModel;
  final String? initialMemberId;

  static void show(
    BuildContext context, {
    required GovernanceCase governanceCase,
    required GovernanceViewModel viewModel,
    String? initialMemberId,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CircularResolutionVoteModal(
        governanceCase: governanceCase,
        viewModel: viewModel,
        initialMemberId: initialMemberId,
      ),
    );
  }

  @override
  State<CircularResolutionVoteModal> createState() => _CircularResolutionVoteModalState();
}

class _CircularResolutionVoteModalState extends State<CircularResolutionVoteModal> {
  late String _selectedMemberId;
  CircularVoteOption? _selectedVoteOption;
  final TextEditingController _commentController = TextEditingController();
  bool _isRevising = false;

  @override
  void initState() {
    super.initState();
    final cr = widget.governanceCase.circularResolution;
    final defaultMember = cr?.votes.firstOrNull;
    _selectedMemberId = widget.initialMemberId ?? defaultMember?.memberId ?? 'MEM-001';
    _syncMemberVoteState();
  }

  void _syncMemberVoteState() {
    final cr = widget.governanceCase.circularResolution;
    final vote = cr?.votes.where((v) => v.memberId == _selectedMemberId).firstOrNull;
    if (vote != null && vote.hasVoted) {
      _selectedVoteOption = vote.voteOption;
      _commentController.text = vote.comment ?? '';
      _isRevising = false;
    } else {
      _selectedVoteOption = null;
      _commentController.clear();
      _isRevising = false;
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  bool get _isCommentValid {
    if (_selectedVoteOption == null) return false;
    if (_selectedVoteOption!.requiresComment) {
      return _commentController.text.trim().isNotEmpty;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.governanceCase;
    final cr = c.circularResolution;
    final currentVote = cr?.votes.where((v) => v.memberId == _selectedMemberId).firstOrNull;
    final isRecused = currentVote?.isRecused ?? false;
    final hasExistingVote = currentVote != null && currentVote.hasVoted;

    return OrbitWindowModal(
      title: 'PGC Circular Resolution — Member Voting',
      subtitle: '${c.candidateName} (${c.candidateId}) • ${c.orbitCaseRef} • ${c.faculty}',
      statusBadge: 'Deadline: ${cr?.votingDeadline ?? "10 Sep 2026, 05:00 PM"}',
      statusBadgeVariant: OrbitBadgeVariant.warning,
      normalMaxWidth: 1080,
      normalMaxHeight: 760,
      onClose: () => Navigator.of(context).pop(),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Panel: Case Summary & Committee Paper Details
          Expanded(
            flex: 11,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Candidate & Application Details'),
                  const SizedBox(height: OrbitSpacing.xs),
                  _buildInfoCard([
                    _buildInfoRow('Candidate Name', c.candidateName),
                    _buildInfoRow('Matric / Candidate ID', c.candidateId),
                    _buildInfoRow('Programme', c.programme),
                    _buildInfoRow('Faculty', c.faculty),
                    _buildInfoRow('Application Type', c.paper.applicationType),
                    _buildInfoRow('Committee Paper Title', c.canonicalPaperTitle),
                    _buildInfoRow('Approved Research Title', c.paper.approvedResearchTitle),
                    if (c.paper.hasTitleAmendment)
                      _buildInfoRow('Proposed Title (Amendment)', c.paper.proposedResearchTitle ?? '-', isHighlight: true),
                  ]),
                  const SizedBox(height: OrbitSpacing.md),

                  _buildSectionHeader('Supervisory Panel & Examiner/Assessor Nominees'),
                  const SizedBox(height: OrbitSpacing.xs),
                  _buildSupervisorsCard(c),
                  const SizedBox(height: OrbitSpacing.xs),
                  _buildExaminersCard(c),
                  const SizedBox(height: OrbitSpacing.md),

                  _buildSectionHeader('Faculty Recommendation & Verification'),
                  const SizedBox(height: OrbitSpacing.xs),
                  _buildInfoCard([
                    _buildInfoRow('Academic Justification', c.paper.academicJustification),
                    _buildInfoRow('Faculty Recommendation', c.paper.facultyRecommendation),
                    _buildInfoRow('Administrative Verification', c.paper.administrativeVerification),
                    _buildInfoRow('Governance Status', c.verificationStatus),
                  ]),
                ],
              ),
            ),
          ),

          Container(width: 1, color: OrbitColors.border),

          // Right Panel: Voting Controls
          Expanded(
            flex: 9,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Voting Member Profile (Prototype Switcher)'),
                  const SizedBox(height: OrbitSpacing.xs),
                  if (cr != null) _buildMemberSelector(cr),
                  const SizedBox(height: OrbitSpacing.md),

                  if (isRecused)
                    _buildRecusalBanner(currentVote!)
                  else ...[
                    _buildSectionHeader('Official Circular Vote Option'),
                    const SizedBox(height: OrbitSpacing.xs),
                    const Text(
                      'Select one of the four official voting options approved under PGC Circular Governance:',
                      style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.sm),
                    _buildVotingOptionCards(hasExistingVote),
                    const SizedBox(height: OrbitSpacing.md),

                    if (_selectedVoteOption != null) ...[
                      _buildSectionHeader(_selectedVoteOption!.commentFieldLabel + (_selectedVoteOption!.requiresComment ? ' *' : '')),
                      const SizedBox(height: OrbitSpacing.xs),
                      if (_selectedVoteOption!.requiresComment)
                        Container(
                          padding: const EdgeInsets.all(OrbitSpacing.xs),
                          margin: const EdgeInsets.only(bottom: OrbitSpacing.xs),
                          decoration: BoxDecoration(
                            color: OrbitColors.warningLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: OrbitColors.warningBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline, size: 14, color: OrbitColors.warning),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _selectedVoteOption == CircularVoteOption.agreeWithAmendment
                                      ? 'Mandatory: Specific amendments or conditions must be clearly stated for Chair review.'
                                      : 'Mandatory: Detailed reason for disagreement must be stated for the record.',
                                  style: const TextStyle(fontSize: 11, color: OrbitColors.warning),
                                ),
                              ),
                            ],
                          ),
                        ),
                      TextField(
                        controller: _commentController,
                        maxLines: 4,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: _selectedVoteOption == CircularVoteOption.agreeWithAmendment
                              ? 'e.g. Approved subject to external co-supervisor institutional consent letter...'
                              : (_selectedVoteOption == CircularVoteOption.disagree
                                  ? 'e.g. Nominated examiner expertise does not sufficiently align with thesis domain...'
                                  : 'Optional observations or comments...'),
                          hintStyle: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: OrbitColors.blueHorizon, width: 1.5),
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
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
                hasExistingVote && !_isRevising
                    ? 'Vote recorded: ${currentVote.voteOption?.label} on ${currentVote.timestamp ?? "recently"}. Revisions permitted prior to deadline.'
                    : 'Your vote and any stated amendments/reasons will be logged into the permanent Circular Resolution audit register.',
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
                const SizedBox(width: OrbitSpacing.sm),
                if (!isRecused)
                  ElevatedButton.icon(
                    onPressed: _isCommentValid
                        ? () {
                            widget.viewModel.submitCircularVote(
                              caseId: widget.governanceCase.id,
                              memberId: _selectedMemberId,
                              memberName: currentVote?.memberName ?? 'PGC Member',
                              memberRole: currentVote?.memberRole ?? 'Internal Member',
                              voteOption: _selectedVoteOption!,
                              comment: _commentController.text.trim().isNotEmpty
                                  ? _commentController.text.trim()
                                  : null,
                            );
                            Navigator.of(context).pop();
                          }
                        : null,
                    icon: Icon(hasExistingVote ? Icons.update : Icons.how_to_vote, size: 16),
                    label: Text(hasExistingVote ? 'Update / Revise Vote' : 'Submit Circular Vote'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                    ),
                  ),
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

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isHighlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: isHighlight ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                fontWeight: isHighlight ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupervisorsCard(GovernanceCase c) {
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
          for (int i = 0; i < c.paper.supervisors.length; i++) ...[
            if (i > 0) const Divider(height: 12, color: OrbitColors.border),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          OrbitBadge(
                            label: c.resolveSupervisorMalayRole(c.paper.supervisors[i], i),
                            variant: i == 0 ? OrbitBadgeVariant.primary : OrbitBadgeVariant.info,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              c.paper.supervisors[i].name,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${c.paper.supervisors[i].institutionName} • ${c.paper.supervisors[i].qualification}',
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                      ),
                      if (c.paper.supervisors[i].expertise.isNotEmpty)
                        Text(
                          'Expertise: ${c.paper.supervisors[i].expertise}',
                          style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExaminersCard(GovernanceCase c) {
    final examiners = c.activeExaminers;
    if (examiners.isEmpty) {
      return const SizedBox.shrink();
    }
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
          for (int i = 0; i < examiners.length; i++) ...[
            if (i > 0) const Divider(height: 12, color: OrbitColors.border),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          OrbitBadge(
                            label: examiners[i].role,
                            variant: examiners[i].isExternal ? OrbitBadgeVariant.violet : OrbitBadgeVariant.secondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              examiners[i].name,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${examiners[i].institution} • ${examiners[i].designation}',
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMemberSelector(CircularResolutionState cr) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OrbitColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedMemberId,
          isExpanded: true,
          style: const TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
          items: cr.votes.map((v) {
            final statusStr = v.isRecused
                ? ' (Recused — COI)'
                : (v.hasVoted ? ' (Voted: ${v.voteOption?.label})' : ' (Pending Vote)');
            return DropdownMenuItem<String>(
              value: v.memberId,
              child: Text(
                '${v.memberName} — ${v.memberRole}$statusStr',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _selectedMemberId = val;
                _syncMemberVoteState();
              });
            }
          },
        ),
      ),
    );
  }

  Widget _buildRecusalBanner(CircularVoteRecord vote) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.warningLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OrbitColors.warningBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.gavel, size: 18, color: OrbitColors.warning),
              SizedBox(width: 8),
              Text(
                'Recused — Conflict of Interest',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.warning),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${vote.memberName} is recused from voting on this application.\nReason: "${vote.recusalReason ?? "Conflict of interest declared."}".',
            style: const TextStyle(fontSize: 12, color: OrbitColors.warning),
          ),
          const SizedBox(height: 8),
          const Text(
            'Notice: Recused members cannot cast votes and are excluded from the eligible voter denominator for quorum and support calculations.',
            style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: OrbitColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildVotingOptionCards(bool hasExistingVote) {
    final options = [
      (CircularVoteOption.agree, 'Agree', 'Setuju', Icons.check_circle_outline, OrbitColors.success),
      (CircularVoteOption.agreeWithAmendment, 'Agree with Amendment', 'Setuju dengan Pindaan', Icons.edit_note, OrbitColors.warning),
      (CircularVoteOption.disagree, 'Disagree', 'Tidak Setuju', Icons.highlight_off, OrbitColors.critical),
      (CircularVoteOption.abstain, 'Abstain', 'Berkecuali', Icons.remove_circle_outline, OrbitColors.textMuted),
    ];

    return Column(
      children: options.map((opt) {
        final isSelected = _selectedVoteOption == opt.$1;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: InkWell(
            onTap: () {
              setState(() {
                _selectedVoteOption = opt.$1;
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sm, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? opt.$5.withValues(alpha: 0.08) : OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected ? opt.$5 : OrbitColors.border,
                  width: isSelected ? 1.8 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                    size: 18,
                    color: isSelected ? opt.$5 : OrbitColors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Icon(opt.$4, size: 18, color: isSelected ? opt.$5 : OrbitColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          opt.$2,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected ? opt.$5 : OrbitColors.textPrimary,
                          ),
                        ),
                        Text(
                          opt.$3,
                          style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    OrbitBadge(
                      label: 'Selected',
                      variant: opt.$1 == CircularVoteOption.agree
                          ? OrbitBadgeVariant.success
                          : (opt.$1 == CircularVoteOption.agreeWithAmendment
                              ? OrbitBadgeVariant.warning
                              : (opt.$1 == CircularVoteOption.disagree
                                  ? OrbitBadgeVariant.critical
                                  : OrbitBadgeVariant.secondary)),
                    ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
