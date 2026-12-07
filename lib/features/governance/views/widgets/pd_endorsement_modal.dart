import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../models/governance_models.dart';
import '../../view_models/governance_view_model.dart';

/// Modal dialog for Program Director Review & Endorsement (Academic Gate)
class PdEndorsementModal extends StatefulWidget {
  const PdEndorsementModal({
    super.key,
    required this.governanceCase,
    required this.viewModel,
    this.onEndorsementCompleted,
  });

  final GovernanceCase governanceCase;
  final GovernanceViewModel viewModel;
  final VoidCallback? onEndorsementCompleted;

  static Future<void> show(
    BuildContext context, {
    required GovernanceCase governanceCase,
    required GovernanceViewModel viewModel,
    VoidCallback? onEndorsementCompleted,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PdEndorsementModal(
        governanceCase: governanceCase,
        viewModel: viewModel,
        onEndorsementCompleted: onEndorsementCompleted,
      ),
    );
  }

  @override
  State<PdEndorsementModal> createState() => _PdEndorsementModalState();
}

class _PdEndorsementModalState extends State<PdEndorsementModal> {
  final _commentsController = TextEditingController();
  final _alternateEndorserController = TextEditingController(text: 'Prof. Dr. Ahmad Zakaria (Dean / Delegate)');
  bool _isAlternate = false;

  @override
  void initState() {
    super.initState();
    _isAlternate = widget.governanceCase.isPdConflicted;
  }

  @override
  void dispose() {
    _commentsController.dispose();
    _alternateEndorserController.dispose();
    super.dispose();
  }

  void _submitEndorsement(PdEndorsementStatus status) {
    final c = widget.governanceCase;
    final comments = _commentsController.text.trim();
    final endorserName = _isAlternate
        ? _alternateEndorserController.text.trim()
        : (c.assignedProgramDirector ?? 'Assoc. Prof. Dr. Siti Hawa (Program Director)');

    if (status == PdEndorsementStatus.returnedForAmendment && comments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please provide specific reasons when returning for amendment.'),
          backgroundColor: OrbitColors.critical,
        ),
      );
      return;
    }

    if (status == PdEndorsementStatus.notEndorsed && comments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please provide academic justification when rejecting endorsement.'),
          backgroundColor: OrbitColors.critical,
        ),
      );
      return;
    }

    if (status == PdEndorsementStatus.pdEndorsed || status == PdEndorsementStatus.pdEndorsedWithComments) {
      widget.viewModel.endorseByProgramDirector(
        caseId: c.id,
        endorserName: endorserName,
        comments: comments.isNotEmpty ? comments : null,
        isAlternate: _isAlternate,
        originalProgramDirector: c.assignedProgramDirector,
        conflictReason: _isAlternate ? (c.pdConflictReason ?? 'Program Director Conflict Detected') : null,
        alternateAuthority: _isAlternate ? endorserName : null,
        status: status,
      );
    } else if (status == PdEndorsementStatus.returnedForAmendment) {
      widget.viewModel.returnPdForAmendment(
        caseId: c.id,
        endorserName: endorserName,
        reason: comments,
      );
    } else if (status == PdEndorsementStatus.notEndorsed) {
      widget.viewModel.rejectPdEndorsement(
        caseId: c.id,
        endorserName: endorserName,
        reason: comments,
      );
    }

    Navigator.of(context).pop();
    widget.onEndorsementCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.governanceCase;
    final paper = c.paper;
    final hasUpstreamPanelBlocker = !c.isGrandfatheredLegacyCase &&
        (paper.supervisors.isEmpty ||
            !c.hasSufficientAssessorNominees ||
            c.hasMissingPanelNominees);
    final wordCount = paper.approvedResearchTitle.trim().split(RegExp(r'\s+')).length;
    final isConflicted = c.isPdConflicted;

    return Dialog(
      backgroundColor: OrbitColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: OrbitSpacing.borderRadiusLg,
        side: const BorderSide(color: OrbitColors.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 780),
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.verified_user_outlined, color: OrbitColors.primary, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              'Program Director Endorsement',
                              style: OrbitTypography.pageTitle(color: OrbitColors.textPrimary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Academic suitability, supervisory/examiner panel alignment, and programme compliance review.',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),

              const SizedBox(height: OrbitSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: OrbitSpacing.md),

              // Body Content
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Conflict of Interest Alert if applicable
                      if (isConflicted) ...[
                        Container(
                          padding: const EdgeInsets.all(OrbitSpacing.md),
                          decoration: BoxDecoration(
                            color: OrbitColors.critical.withValues(alpha: 0.08),
                            borderRadius: OrbitSpacing.borderRadiusMd,
                            border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.warning_amber_rounded, color: OrbitColors.critical, size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Program Director Conflict Detected — Alternate Endorsement Required',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: OrbitColors.critical,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      c.pdConflictReason ??
                                          'Assigned Program Director is part of the supervisory/examination panel. Under ORBIT governance integrity rules, self-endorsement is prohibited. Routed to Dean / Authorised Delegate.',
                                      style: const TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Text('Alternate Endorser: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                        Expanded(
                                          child: SizedBox(
                                            height: 32,
                                            child: TextField(
                                              controller: _alternateEndorserController,
                                              style: const TextStyle(fontSize: 12),
                                              decoration: const InputDecoration(
                                                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                border: OutlineInputBorder(),
                                                isDense: true,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                      ],

                      if (hasUpstreamPanelBlocker) ...[
                        Container(
                          padding: const EdgeInsets.all(OrbitSpacing.md),
                          decoration: BoxDecoration(
                            color: OrbitColors.critical.withValues(alpha: 0.08),
                            borderRadius: OrbitSpacing.borderRadiusMd,
                            border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.45)),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.block_rounded, color: OrbitColors.critical, size: 22),
                              SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'UPSTREAM GATE INCOMPLETE — CANNOT ENDORSE',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: OrbitColors.critical,
                                        fontSize: 13,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Supervisor recommendation cannot pass without a linked Main Supervisor and the required Nominated External Assessors (at least 3 for PhD, 2 for Professional Doctorates). Return this application to Supervisor / Faculty for panel completion before Program Director endorsement.',
                                      style: TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                      ],

                      // Candidate Summary Card
                      Container(
                        padding: const EdgeInsets.all(OrbitSpacing.md),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Candidate', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                                      Text(
                                        '${c.candidateName} (${c.candidateId})',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Programme & Faculty', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                                      Text(
                                        '${c.programme} • ${c.facultyShort}',
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('Application', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                                    OrbitBadge(label: c.applicationType, variant: OrbitBadgeVariant.primary),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Divider(height: 1),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text('Proposed Research Title', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                                          const SizedBox(width: 8),
                                          OrbitBadge(
                                            label: c.isTitleRuleApplicable
                                                ? '$wordCount Words ${wordCount <= 16 ? "✅ (≤16)" : "⚠️ (>16)"}'
                                                : '$wordCount Words (Existing Approved Title)',
                                            variant: c.isTitleRuleApplicable
                                                ? (wordCount <= 16 ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning)
                                                : OrbitBadgeVariant.neutral,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        paper.approvedResearchTitle,
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontStyle: FontStyle.italic),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: OrbitSpacing.md),

                      // Application-Specific Review Criteria Section
                      _buildApplicationSpecificCriteria(c),

                      const SizedBox(height: OrbitSpacing.md),

                      // Academic Justification / Panel Review Section
                      Text('Academic Suitability Assessment', style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary)),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(OrbitSpacing.sm),
                        decoration: BoxDecoration(
                          color: OrbitColors.surface,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.border),
                        ),
                        child: Text(
                          paper.academicJustification.isNotEmpty
                              ? paper.academicJustification
                              : 'Candidate topic, methodological rigor, and nominated supervisory/examination panel verified against faculty academic standards.',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),

                      const SizedBox(height: OrbitSpacing.md),

                      // Supervisory / Examiner Panel Details
                      if (paper.supervisors.isNotEmpty) ...[
                        Text('Nominated Supervisory Team', style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary)),
                        const SizedBox(height: 6),
                        ...paper.supervisors.map((s) => Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: OrbitColors.surfaceSubdued,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.person_outline, size: 16, color: OrbitColors.primary),
                                  const SizedBox(width: 6),
                                  Text(s.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                  const SizedBox(width: 8),
                                  Text('(${s.affiliation})', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                                ],
                              ),
                              OrbitBadge(label: s.role, variant: OrbitBadgeVariant.secondary),
                            ],
                          ),
                        )),
                        const SizedBox(height: OrbitSpacing.sm),
                      ],

                      if (paper.examinerNominees.isNotEmpty) ...[
                        Text('Nominated Assessor / Examiner Panel', style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary)),
                        const SizedBox(height: 6),
                        ...paper.examinerNominees.map((e) => Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: OrbitColors.surfaceSubdued,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.school_outlined, size: 16, color: OrbitColors.primary),
                                  const SizedBox(width: 6),
                                  Text(e.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                  const SizedBox(width: 6),
                                  Text('• ${e.institution}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                                ],
                              ),
                              OrbitBadge(label: e.role, variant: OrbitBadgeVariant.info),
                            ],
                          ),
                        )),
                        const SizedBox(height: OrbitSpacing.sm),
                      ],

                      // Endorsement Comments / Remediation Notes
                      Text('Program Director Deliberation Notes / Conditions', style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _commentsController,
                        maxLines: 3,
                        style: const TextStyle(fontSize: 12),
                        decoration: const InputDecoration(
                          hintText: 'Enter endorsement remarks, academic recommendations, or amendment instructions (mandatory for return/rejection)...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: OrbitSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: OrbitSpacing.md),

              // Action Toolbar with 4 Official Actions
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: OrbitColors.critical,
                          side: const BorderSide(color: OrbitColors.critical),
                        ),
                        onPressed: () => _submitEndorsement(PdEndorsementStatus.returnedForAmendment),
                        icon: const Icon(Icons.assignment_return_outlined, size: 16),
                        label: const Text('Return for Amendment'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: OrbitColors.critical,
                          side: const BorderSide(color: OrbitColors.critical),
                        ),
                        onPressed: () => _submitEndorsement(PdEndorsementStatus.notEndorsed),
                        icon: const Icon(Icons.cancel_outlined, size: 16),
                        label: const Text('Not Endorsed'),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.info,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: hasUpstreamPanelBlocker
                            ? null
                            : () => _submitEndorsement(PdEndorsementStatus.pdEndorsedWithComments),
                        icon: const Icon(Icons.rate_review_outlined, size: 16),
                        label: const Text('Endorse with Comments'),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.success,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: hasUpstreamPanelBlocker
                            ? null
                            : () => _submitEndorsement(PdEndorsementStatus.pdEndorsed),
                        icon: const Icon(Icons.check_circle_outline, size: 16),
                        label: Text(hasUpstreamPanelBlocker ? 'Endorse Blocked' : 'Endorse for PGC'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildApplicationSpecificCriteria(GovernanceCase c) {
    final criteria = PdReviewCriteriaHelper.getCriteriaForApplication(c.applicationType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Application-Specific Review Scope (${c.applicationType})',
          style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary),
        ),
        const SizedBox(height: 6),
        ...criteria.map((item) => Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: OrbitColors.surfaceSubdued,
            borderRadius: OrbitSpacing.borderRadiusSm,
            border: Border.all(color: OrbitColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check_circle_outline, size: 16, color: OrbitColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(item.description, style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }
}
