import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../../candidate/models/candidate_models.dart' show ResearchWritingProgress;
import '../../models/supervisee_models.dart';

/// Modal for Main Supervisor reviewing, verifying, or returning candidate PGR03 progress
class SupervisorProgressVerificationModal extends StatefulWidget {
  const SupervisorProgressVerificationModal({
    super.key,
    required this.viewModel,
    required this.candidateId,
    required this.candidateName,
    required this.supervisorName,
    this.correctionProgress,
  });

  final ApplicationsViewModel viewModel;
  final String candidateId;
  final String candidateName;
  final String supervisorName;
  final CorrectionProgressRecord? correctionProgress;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String candidateId,
    required String candidateName,
    required String supervisorName,
    CorrectionProgressRecord? correctionProgress,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => SupervisorProgressVerificationModal(
        viewModel: viewModel,
        candidateId: candidateId,
        candidateName: candidateName,
        supervisorName: supervisorName,
        correctionProgress: correctionProgress,
      ),
    );
  }

  @override
  State<SupervisorProgressVerificationModal> createState() => _SupervisorProgressVerificationModalState();
}

class _SupervisorProgressVerificationModalState extends State<SupervisorProgressVerificationModal> {
  late double _ch1;
  late double _ch2;
  late double _ch3;
  late double _formatting;
  late double _correctionPercent;

  final TextEditingController _commentController = TextEditingController();
  final TextEditingController _returnReasonController = TextEditingController();
  bool _isReturning = false;

  @override
  void initState() {
    super.initState();
    final candidateProgress = ResearchWritingProgress.progressForCandidate(widget.candidateId);
    final existing = widget.viewModel.getProgressVerification(widget.candidateId);
    _ch1 = existing?.chapter1SupervisorPercent ?? candidateProgress.chapter1CompletionPercent.toDouble();
    _ch2 = existing?.chapter2SupervisorPercent ?? candidateProgress.chapter2CompletionPercent.toDouble();
    _ch3 = existing?.chapter3SupervisorPercent ?? candidateProgress.chapter3CompletionPercent.toDouble();
    _formatting = existing?.formattingSupervisorPercent ?? candidateProgress.formattingReferenceCompletionPercent.toDouble();
    _commentController.text = existing?.supervisorComment ?? '';

    _correctionPercent = widget.correctionProgress?.completionPercentage ?? 75.0;
  }

  @override
  void dispose() {
    _commentController.dispose();
    _returnReasonController.dispose();
    super.dispose();
  }

  double get _derivedOverall =>
      (_ch1 * 0.30) + (_ch2 * 0.30) + (_ch3 * 0.30) + (_formatting * 0.10);

  void _verifyProgress() {
    widget.viewModel.verifyCandidateProgress(
      candidateId: widget.candidateId,
      ch1: _ch1,
      ch2: _ch2,
      ch3: _ch3,
      formatting: _formatting,
      supervisorName: widget.supervisorName,
      comments: _commentController.text.trim(),
    );

    if (widget.correctionProgress != null) {
      widget.viewModel.updateCorrectionProgress(
        correction: widget.correctionProgress!.copyWith(
          completionPercentage: _correctionPercent,
          isSupervisorVerified: true,
          supervisorComments: _commentController.text.trim(),
          lastUpdated: DateTime.now(),
        ),
      );
    }

    Navigator.of(context).pop();
  }

  void _returnForCorrection() {
    if (_returnReasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a reason for returning the progress report.')),
      );
      return;
    }

    widget.viewModel.verifyCandidateProgress(
      candidateId: widget.candidateId,
      ch1: _ch1,
      ch2: _ch2,
      ch3: _ch3,
      formatting: _formatting,
      supervisorName: widget.supervisorName,
      comments: _commentController.text.trim(),
      isReturned: true,
      returnReason: _returnReasonController.text.trim(),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final candidateProgress = ResearchWritingProgress.progressForCandidate(widget.candidateId);
    final existing = widget.viewModel.getProgressVerification(widget.candidateId);

    return OrbitWindowModal(
      title: 'PGR03 OPERATIONAL RESEARCH PROGRESS MONITORING',
      subtitle: '${widget.candidateName} (${widget.candidateId}) · Verified by ${widget.supervisorName}',
      normalMaxWidth: 960,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (!_isReturning) ...[
            OutlinedButton.icon(
              onPressed: () => setState(() => _isReturning = true),
              icon: const Icon(Icons.undo, size: 16),
              label: const Text('Return for Revision'),
              style: OutlinedButton.styleFrom(foregroundColor: OrbitColors.warningText),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _verifyProgress,
              icon: const Icon(Icons.verified, size: 16),
              label: const Text('Certify & Verify Progress'),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
              ),
            ),
          ] else ...[
            OutlinedButton(
              onPressed: () => setState(() => _isReturning = false),
              child: const Text('Cancel Return'),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _returnForCorrection,
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Confirm Return to Candidate'),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.critical,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Overall Derived Summary Card
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SUPERVISOR-VERIFIED INDICATIVE PROPOSAL PROGRESS (30/30/30/10 MONITORING)', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 2),
                        const Text(
                          'Operational monitoring indicator for inactivity detection & supervision oversight',
                          style: TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_derivedOverall.toStringAsFixed(1)}%',
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: OrbitColors.surface,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Candidate Reported: ${existing?.overallCandidatePercent.toStringAsFixed(1) ?? candidateProgress.progressPercent.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        OrbitBadge(
                          label: existing?.verificationStatus.label ?? candidateProgress.supervisorVerificationStatus,
                          variant: existing?.verificationStatus.badgeVariant ?? (candidateProgress.isSupervisorVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // Separate Correction Progress Track (if applicable)
            if (widget.correctionProgress != null) ...[
              Container(
                padding: const EdgeInsets.all(OrbitSpacing.md),
                decoration: BoxDecoration(
                  color: OrbitColors.surface,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.rule_folder_outlined, size: 18, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 8),
                        Text('INDEPENDENT CORRECTION PROGRESS TRACK (${widget.correctionProgress!.correctionType.formCode})', style: OrbitTypography.tableHeader()),
                        const Spacer(),
                        OrbitBadge(
                          label: '${widget.correctionProgress!.remainingDays} Days Remaining',
                          variant: widget.correctionProgress!.isOverdue ? OrbitBadgeVariant.critical : OrbitBadgeVariant.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Stage: ${widget.correctionProgress!.correctionType.label} · Report: ${widget.correctionProgress!.correctionReportTitle}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('Correction Completion: ${_correctionPercent.toInt()}%', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        Expanded(
                          child: Slider(
                            value: _correctionPercent,
                            min: 0,
                            max: 100,
                            divisions: 20,
                            activeColor: OrbitColors.blueHorizon,
                            label: '${_correctionPercent.toInt()}%',
                            onChanged: (val) => setState(() => _correctionPercent = val),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Note: Correction progress tracks post-examination amendments separately and does not mutate base candidature milestones.',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: OrbitSpacing.lg),
            ],

            // 4 Components Breakdown
            Text('4-Component Research Writing Breakdown', style: OrbitTypography.sectionTitle()),
            const SizedBox(height: 8),

            _buildComponentSlider('Chapter 1: Introduction & Research Problem (30% Weight)', _ch1, (val) => setState(() => _ch1 = val)),
            _buildComponentSlider('Chapter 2: Literature Review & Conceptual Framework (30% Weight)', _ch2, (val) => setState(() => _ch2 = val)),
            _buildComponentSlider('Chapter 3: Methodology & Instrument Design (30% Weight)', _ch3, (val) => setState(() => _ch3 = val)),
            _buildComponentSlider('Formatting & Reference Integrity (10% Weight)', _formatting, (val) => setState(() => _formatting = val)),

            const SizedBox(height: OrbitSpacing.lg),

            if (!_isReturning) ...[
              Text('Supervisor Feedback & Guidance Remarks', style: OrbitTypography.sectionTitle()),
              const SizedBox(height: 6),
              TextField(
                controller: _commentController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Enter guidance feedback for the candidate regarding draft submissions...',
                  border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                ),
              ),
            ] else ...[
              Text('Reason for Returning to Candidate', style: OrbitTypography.sectionTitle().copyWith(color: OrbitColors.critical)),
              const SizedBox(height: 6),
              TextField(
                controller: _returnReasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Specify exact required revisions before this progress update can be verified...',
                  border: OutlineInputBorder(
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    borderSide: const BorderSide(color: OrbitColors.critical),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildComponentSlider(String label, double value, ValueChanged<double> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              Text('${value.toInt()}%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: OrbitColors.blueHorizon)),
            ],
          ),
          Slider(
            value: value,
            min: 0,
            max: 100,
            divisions: 20,
            activeColor: OrbitColors.blueHorizon,
            label: '${value.toInt()}%',
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
