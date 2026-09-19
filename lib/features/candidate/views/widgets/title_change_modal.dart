import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../models/candidate_models.dart';

/// Modal for Candidate to apply for Research Title Change.
class TitleChangeModal extends StatefulWidget {
  const TitleChangeModal({
    super.key,
    required this.viewModel,
    required this.candidateId,
    required this.candidateName,
    required this.currentApprovedTitle,
    this.onTitleSubmitted,
  });

  final ApplicationsViewModel viewModel;
  final String candidateId;
  final String candidateName;
  final String currentApprovedTitle;
  final ValueChanged<String>? onTitleSubmitted;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String candidateId,
    required String candidateName,
    required String currentApprovedTitle,
    ValueChanged<String>? onTitleSubmitted,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => TitleChangeModal(
        viewModel: viewModel,
        candidateId: candidateId,
        candidateName: candidateName,
        currentApprovedTitle: currentApprovedTitle,
        onTitleSubmitted: onTitleSubmitted,
      ),
    );
  }

  @override
  State<TitleChangeModal> createState() => _TitleChangeModalState();
}

class _TitleChangeModalState extends State<TitleChangeModal> {
  late final TextEditingController _proposedTitleController;
  late final TextEditingController _justificationController;
  String? _errorMessage;
  bool _isSubmitting = false;

  final List<ResearchTitleRecord> _titleHistory = [
    ResearchTitleRecord(
      id: 'TC-2025-01',
      currentApprovedTitle:
          'Transformational Leadership in Virtual Distance Learning Environments',
      proposedTitle:
          'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
      justification:
          'Updated scope to focus explicitly on Malaysian secondary school digital classroom transformations.',
      status: 'Approved',
      submittedAt: DateTime(2025, 11, 10),
      approvedAt: DateTime(2025, 11, 24),
      supervisorRemarks:
          'Endorsed by Prof. Dr. Hamzah Ibrahim and approved by PGC.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _proposedTitleController =
        TextEditingController(text: widget.currentApprovedTitle);
    _justificationController = TextEditingController();
  }

  @override
  void dispose() {
    _proposedTitleController.dispose();
    _justificationController.dispose();
    super.dispose();
  }

  int get _wordCount {
    final t = _proposedTitleController.text.trim();
    if (t.isEmpty) return 0;
    return t.split(RegExp(r'\s+')).length;
  }

  void _submit() {
    final proposed = _proposedTitleController.text.trim();
    final reason = _justificationController.text.trim();

    if (proposed.isEmpty) {
      setState(() => _errorMessage = 'Proposed research title cannot be empty.');
      return;
    }
    if (proposed == widget.currentApprovedTitle) {
      setState(() => _errorMessage =
          'Proposed title must be different from the currently approved title.');
      return;
    }
    if (_wordCount > 16) {
      setState(() => _errorMessage =
          'Title exceeds maximum allowed length of 16 words (currently $_wordCount words).');
      return;
    }
    if (reason.isEmpty) {
      setState(() => _errorMessage =
          'Please provide a brief justification for the requested title change.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    widget.onTitleSubmitted?.call(proposed);

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Title change application submitted. Forwarded to Main Supervisor for verification.',
        ),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
        title: 'Apply for Research Title Change',
        subtitle: '${widget.candidateName} (${widget.candidateId}) · Main Supervisor Verification Workflow',
        titleIcon: Icons.edit_note_rounded,
        statusBadge: 'Workflow Tracked',
        statusBadgeVariant: OrbitBadgeVariant.info,
        normalMaxWidth: 820,
        normalMaxHeight: 780,
        body: SelectionArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: OrbitColors.critical.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(
                            color: OrbitColors.critical.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              color: OrbitColors.critical, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                  color: OrbitColors.critical, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                  ],

                  // Current Approved Title Card
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.verified_rounded,
                                size: 16, color: OrbitColors.success),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'CURRENT APPROVED RESEARCH TITLE',
                                style: OrbitTypography.tableHeader(
                                    color: OrbitColors.textMuted),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const OrbitBadge(
                              label: 'Authoritative',
                              variant: OrbitBadgeVariant.success,
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(OrbitSpacing.md),
                          decoration: BoxDecoration(
                            color: OrbitColors.surfaceSubdued,
                            borderRadius: OrbitSpacing.borderRadiusMd,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Text(
                            widget.currentApprovedTitle,
                            style: OrbitTypography.body(
                              color: OrbitColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ).copyWith(fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // Proposed Title Card
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'PROPOSED NEW RESEARCH TITLE (MAX 16 WORDS)',
                                style: OrbitTypography.subsectionTitle(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: _wordCount <= 16
                                    ? OrbitColors.success.withValues(alpha: 0.1)
                                    : OrbitColors.warning.withValues(alpha: 0.1),
                                borderRadius: OrbitSpacing.borderRadiusSm,
                              ),
                              child: Text(
                                '$_wordCount/16 words',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: _wordCount <= 16
                                      ? OrbitColors.success
                                      : OrbitColors.warning,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        TextField(
                          controller: _proposedTitleController,
                          maxLines: 2,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Enter proposed research title...',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                        Text(
                          'ACADEMIC JUSTIFICATION / REASON FOR CHANGE',
                          style: OrbitTypography.subsectionTitle(),
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        TextField(
                          controller: _justificationController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText:
                                'Explain how this change aligns with your research scope, methodology, or supervisor recommendations...',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // Workflow Information Alert
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.05),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(
                          color: OrbitColors.blueHorizon.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline_rounded,
                            size: 18, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Workflow note: Submitting this request will not immediately overwrite your current approved title. '
                            'It will be routed to your Main Supervisor (Prof. Dr. Hamzah Ibrahim) for academic verification, followed by administrative endorsement.',
                            style: OrbitTypography.bodySmall(
                              color: OrbitColors.textSecondary,
                            ).copyWith(height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // Title History Section
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('TITLE CHANGE HISTORY',
                            style: OrbitTypography.subsectionTitle()),
                        const SizedBox(height: OrbitSpacing.sm),
                        ..._titleHistory.map((item) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(OrbitSpacing.sm),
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
                                      const OrbitBadge(
                                        label: 'Approved Change',
                                        variant: OrbitBadgeVariant.success,
                                      ),
                                      const Spacer(),
                                      Text(
                                        '24 Nov 2025',
                                        style: OrbitTypography.bodySmall(
                                            color: OrbitColors.textMuted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.proposedTitle,
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Reason: ${item.justification}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: OrbitColors.textSecondary),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        footer: Container(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: OrbitColors.border)),
            color: OrbitColors.surfaceSubdued,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: OrbitSpacing.md),
              ElevatedButton.icon(
                key: const Key('title_change_submit_button'),
                onPressed: _isSubmitting ? null : _submit,
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Submit for Supervisor Verification'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
