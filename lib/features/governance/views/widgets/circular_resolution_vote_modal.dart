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
                  if ((c.isProposalDefense || c.isViva) && c.paper.supervisors.isNotEmpty) ...[
                    const SizedBox(height: OrbitSpacing.xs),
                    _buildSupervisoryContextBlock(c),
                  ],
                  const SizedBox(height: OrbitSpacing.md),

                  _buildSectionHeader(_getDeliberationSectionHeader(c)),
                  const SizedBox(height: OrbitSpacing.xs),
                  _buildDeliberationContent(c),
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
                    _buildSectionHeader(_getVotingSectionHeader(c)),
                    const SizedBox(height: OrbitSpacing.xs),
                    Text(
                      _getVotingInstruction(c),
                      style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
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
                                  ? _getDisagreeHint(c)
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

  String _getDeliberationSectionHeader(GovernanceCase c) {
    if (c.isProposalDefense) {
      return 'Proposed Proposal Defence Assessor(s) for PGC Endorsement';
    } else if (c.isViva) {
      return 'Proposed Viva Voce Examiner(s) for PGC Endorsement';
    } else if (c.isPgr01) {
      return 'Proposed Supervisory Panel for PGC Endorsement';
    } else if (c.isPgr02) {
      return 'Proposed Incoming Supervisor(s) for PGC Endorsement';
    }
    return 'Supervisory Panel & Examiner/Assessor Nominees';
  }

  String _getVotingSectionHeader(GovernanceCase c) {
    if (c.isProposalDefense) {
      return 'PGC Decision on Proposed Assessor Appointment(s)';
    } else if (c.isViva) {
      return 'PGC Decision on Proposed Viva Examiner Appointment(s)';
    } else if (c.isPgr01) {
      return 'PGC Decision on Proposed Supervisor Appointment';
    } else if (c.isPgr02) {
      return 'PGC Decision on Proposed Supervisor Change';
    }
    return 'Official Circular Vote Option';
  }

  String _getVotingInstruction(GovernanceCase c) {
    if (c.isProposalDefense) {
      return 'Please indicate your decision on the proposed assessor appointment(s) for this Proposal Defence application.';
    } else if (c.isViva) {
      return 'Please indicate your decision on the proposed examination panel for this Viva Voce application.';
    } else if (c.isPgr01) {
      return 'Please indicate your decision on the proposed supervisory appointment for this candidature.';
    } else if (c.isPgr02) {
      return 'Please indicate your decision on the proposed change of supervisor for this candidature.';
    }
    return 'Select one of the four official voting options approved under PGC Circular Governance:';
  }

  String _getDisagreeHint(GovernanceCase c) {
    if (c.isProposalDefense) {
      return 'e.g. Nominated assessor expertise does not sufficiently align with proposal scope...';
    } else if (c.isViva) {
      return 'e.g. Nominated examiner expertise does not sufficiently align with thesis domain...';
    } else if (c.isPgr01 || c.isPgr02) {
      return 'e.g. Nominated supervisor workload / domain alignment concern...';
    }
    return 'e.g. Detailed reason for disagreement with nomination...';
  }

  Widget _buildSupervisoryContextBlock(GovernanceCase c) {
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
              const Icon(Icons.school_outlined, size: 14, color: OrbitColors.blueHorizon),
              const SizedBox(width: 6),
              const Text(
                'SUPERVISORY INFORMATION (EXISTING CONTEXT)',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: OrbitColors.blueHorizon,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < c.paper.supervisors.length; i++) ...[
            if (i > 0) const Divider(height: 10, color: OrbitColors.border),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OrbitBadge(
                  label: i == 0 ? 'Main Supervisor' : 'Co-Supervisor',
                  variant: i == 0 ? OrbitBadgeVariant.primary : OrbitBadgeVariant.neutral,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.paper.supervisors[i].name,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${c.paper.supervisors[i].institutionName} (${c.paper.supervisors[i].affiliation}) • ${c.paper.supervisors[i].qualification}',
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                      ),
                      if (c.paper.supervisors[i].expertise.isNotEmpty)
                        Text(
                          'Expertise: ${c.paper.supervisors[i].expertise}',
                          style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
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

  Widget _buildDeliberationContent(GovernanceCase c) {
    if (c.isProposalDefense) {
      return _buildPdAssessorsCard(c);
    } else if (c.isViva) {
      return _buildVivaExaminersCard(c);
    } else if (c.isPgr02) {
      return _buildPgr02SupervisorsCard(c);
    }
    return _buildSupervisorsCard(c);
  }

  Widget _buildPdAssessorsCard(GovernanceCase c) {
    final active = c.activeExaminers;
    if (active.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.sm),
        decoration: BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: OrbitColors.border),
        ),
        child: const Text(
          'No assessor nominees recorded',
          style: TextStyle(fontSize: 12, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
        ),
      );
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
          for (int i = 0; i < active.length; i++) ...[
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
                            label: active[i].isExternal ? 'External Assessor' : 'Internal Assessor',
                            variant: active[i].isExternal ? OrbitBadgeVariant.violet : OrbitBadgeVariant.secondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              active[i].name,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${active[i].institution} • ${active[i].designation}',
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                      ),
                      if (active[i].qualification.isNotEmpty || active[i].expertise.isNotEmpty)
                        Text(
                          '${active[i].qualification}${active[i].expertise.isNotEmpty ? " • Expertise: ${active[i].expertise}" : ""}',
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

  Widget _buildVivaExaminersCard(GovernanceCase c) {
    // Filter out chairperson from the examiners being voted upon
    final examiners = c.activeExaminers
        .where((e) => !e.role.toLowerCase().contains('chair') && !e.role.toLowerCase().contains('pengerusi'))
        .toList();

    if (examiners.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.sm),
        decoration: BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: OrbitColors.border),
        ),
        child: const Text(
          'No examiner nominees recorded',
          style: TextStyle(fontSize: 12, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
        ),
      );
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
                            label: examiners[i].isExternal ? 'External Examiner' : 'Internal Examiner',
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
                      if (examiners[i].qualification.isNotEmpty || examiners[i].expertise.isNotEmpty)
                        Text(
                          '${examiners[i].qualification}${examiners[i].expertise.isNotEmpty ? " • Expertise: ${examiners[i].expertise}" : ""}',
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

  Widget _buildPgr02SupervisorsCard(GovernanceCase c) {
    final prevSup = c.paper.previousSupervisor ?? c.previousSupervisor ?? 'Prof. Dr. Ismail bin Zakaria, OUM';
    final prevRole = c.paper.previousSupervisorRole ?? c.previousSupervisorRole ?? 'Previous Main Supervisor';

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
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: OrbitSpacing.xs),
            padding: const EdgeInsets.all(OrbitSpacing.xs + 2),
            decoration: BoxDecoration(
              color: OrbitColors.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const OrbitBadge(label: 'PREVIOUS SUPERVISOR', variant: OrbitBadgeVariant.secondary),
                    const SizedBox(width: 6),
                    Text(
                      prevRole,
                      style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  prevSup,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                ),
              ],
            ),
          ),
          const Text(
            'PROPOSED NEW SUPERVISOR(S):',
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon, letterSpacing: 0.3),
          ),
          const SizedBox(height: 4),
          _buildSupervisorsCard(c),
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
                            label: i == 0 ? 'Main Supervisor' : 'Co-Supervisor',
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
      (CircularVoteOption.agree, 'Agree', Icons.check_circle_outline, OrbitColors.success),
      (CircularVoteOption.agreeWithAmendment, 'Agree with Amendment', Icons.edit_note, OrbitColors.warning),
      (CircularVoteOption.disagree, 'Disagree', Icons.highlight_off, OrbitColors.critical),
      (CircularVoteOption.abstain, 'Abstain', Icons.remove_circle_outline, OrbitColors.textMuted),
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
                color: isSelected ? opt.$4.withValues(alpha: 0.08) : OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected ? opt.$4 : OrbitColors.border,
                  width: isSelected ? 1.8 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                    size: 18,
                    color: isSelected ? opt.$4 : OrbitColors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Icon(opt.$3, size: 18, color: isSelected ? opt.$4 : OrbitColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      opt.$2,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected ? opt.$4 : OrbitColors.textPrimary,
                      ),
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
