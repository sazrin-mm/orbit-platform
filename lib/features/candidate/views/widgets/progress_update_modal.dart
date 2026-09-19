import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/candidate_models.dart';

/// Modal for Candidate to update PGR03 Research Writing Progress.
///
/// Follows authoritative ORBIT V1 Proposal Progress Weighting:
/// - Chapter 1: 30%
/// - Chapter 2: 30%
/// - Chapter 3: 30%
/// - Formatting / References / Final Preparation: 10%
/// TOTAL = 100%
class ProgressUpdateModal extends StatefulWidget {
  const ProgressUpdateModal({
    super.key,
    required this.currentProgress,
    this.onProgressUpdated,
  });

  final ResearchWritingProgress currentProgress;
  final ValueChanged<ResearchWritingProgress>? onProgressUpdated;

  static Future<void> show(
    BuildContext context, {
    required ResearchWritingProgress currentProgress,
    ValueChanged<ResearchWritingProgress>? onProgressUpdated,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ProgressUpdateModal(
        currentProgress: currentProgress,
        onProgressUpdated: onProgressUpdated,
      ),
    );
  }

  @override
  State<ProgressUpdateModal> createState() => _ProgressUpdateModalState();
}

class _ProgressUpdateModalState extends State<ProgressUpdateModal> {
  late int _ch1Percent;
  late int _ch2Percent;
  late int _ch3Percent;
  late int _formattingPercent;
  late int _thesisPercent;
  late final TextEditingController _noteController;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _ch1Percent = widget.currentProgress.chapter1CompletionPercent;
    _ch2Percent = widget.currentProgress.chapter2CompletionPercent;
    _ch3Percent = widget.currentProgress.chapter3CompletionPercent;
    _formattingPercent = widget.currentProgress.formattingReferenceCompletionPercent;
    _thesisPercent = widget.currentProgress.progressPercent;
    _noteController = TextEditingController(text: widget.currentProgress.progressNote);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  double get _ch1Contribution => _ch1Percent * 0.30;
  double get _ch2Contribution => _ch2Percent * 0.30;
  double get _ch3Contribution => _ch3Percent * 0.30;
  double get _formattingContribution => _formattingPercent * 0.10;

  int get _calculatedOverall {
    final isProposal = widget.currentProgress.stageTitle.contains('PROPOSAL');
    if (!isProposal) return _thesisPercent;
    final total = _ch1Contribution + _ch2Contribution + _ch3Contribution + _formattingContribution;
    return total.round().clamp(0, 100);
  }

  void _save() {
    final note = _noteController.text.trim();
    if (note.isEmpty) {
      setState(() => _errorMessage = 'Please provide a brief progress update note for your supervisory committee.');
      return;
    }

    final isProposal = widget.currentProgress.stageTitle.contains('PROPOSAL');
    final updated = widget.currentProgress.copyWith(
      chapter1CompletionPercent: _ch1Percent,
      chapter2CompletionPercent: _ch2Percent,
      chapter3CompletionPercent: _ch3Percent,
      formattingReferenceCompletionPercent: _formattingPercent,
      progressPercent: isProposal ? _calculatedOverall : _thesisPercent,
      progressNote: note,
      updatedBy: 'Ahmad Razak Bin Ismail',
      updatedAt: DateTime.now(),
      supervisorVerificationStatus: 'Candidate Reported',
    );

    ResearchWritingProgress.currentSessionProgress = updated;
    widget.onProgressUpdated?.call(updated);

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Research writing progress updated to ${updated.progressPercent}% (Candidate Reported).'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isProposal = widget.currentProgress.stageTitle.contains('PROPOSAL');

    return OrbitWindowModal(
        title: 'Update Research Writing Progress',
        subtitle: isProposal
            ? 'Proposal Development Stage (Standard 30/30/30/10 Weighting)'
            : 'Thesis / Dissertation Stage',
        titleIcon: Icons.trending_up_rounded,
        statusBadge: 'PGR03 Tracked',
        statusBadgeVariant: OrbitBadgeVariant.primary,
        normalMaxWidth: 820,
        normalMaxHeight: 840,
        body: SelectionArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: OrbitColors.critical.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: OrbitColors.critical, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_errorMessage!, style: const TextStyle(color: OrbitColors.critical, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                  ],

                  if (isProposal) ...[
                    // Weighting Guidance Banner
                    Container(
                      padding: const EdgeInsets.all(OrbitSpacing.md),
                      decoration: BoxDecoration(
                        color: OrbitColors.blueHorizon.withValues(alpha: 0.05),
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.info_outline_rounded, size: 16, color: OrbitColors.blueHorizon),
                              const SizedBox(width: 6),
                              Text('PROPOSAL PROGRESS WEIGHTING', style: OrbitTypography.tableHeader(color: OrbitColors.blueHorizon)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _buildWeightBadge('Chapter 1', '30%'),
                              _buildWeightBadge('Chapter 2', '30%'),
                              _buildWeightBadge('Chapter 3', '30%'),
                              _buildWeightBadge('Formatting / References / Final Preparation', '10%'),
                              const OrbitBadge(label: 'TOTAL 100%', variant: OrbitBadgeVariant.primary),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: OrbitSpacing.md),

                    // Component 1: Chapter 1
                    _buildComponentSliderCard(
                      title: 'Chapter 1: Introduction & Problem Statement',
                      weightText: '30% Weight',
                      percent: _ch1Percent,
                      contribution: _ch1Contribution,
                      maxContribution: 30,
                      onChanged: (val) => setState(() => _ch1Percent = val),
                    ),

                    const SizedBox(height: OrbitSpacing.sm),

                    // Component 2: Chapter 2
                    _buildComponentSliderCard(
                      title: 'Chapter 2: Literature Review & Conceptual Framework',
                      weightText: '30% Weight',
                      percent: _ch2Percent,
                      contribution: _ch2Contribution,
                      maxContribution: 30,
                      onChanged: (val) => setState(() => _ch2Percent = val),
                    ),

                    const SizedBox(height: OrbitSpacing.sm),

                    // Component 3: Chapter 3
                    _buildComponentSliderCard(
                      title: 'Chapter 3: Research Methodology & Instrument Design',
                      weightText: '30% Weight',
                      percent: _ch3Percent,
                      contribution: _ch3Contribution,
                      maxContribution: 30,
                      onChanged: (val) => setState(() => _ch3Percent = val),
                    ),

                    const SizedBox(height: OrbitSpacing.sm),

                    // Component 4: Formatting & References
                    _buildComponentSliderCard(
                      title: 'Formatting / References / Final Preparation',
                      weightText: '10% Weight',
                      percent: _formattingPercent,
                      contribution: _formattingContribution,
                      maxContribution: 10,
                      onChanged: (val) => setState(() => _formattingPercent = val),
                    ),

                    const SizedBox(height: OrbitSpacing.md),

                    // Calculated Overall Progress Summary Card
                    OrbitCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('CALCULATED OVERALL PROPOSAL PROGRESS', style: OrbitTypography.tableHeader()),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Calculated from weighted contributions (${_ch1Contribution.toStringAsFixed(1)} + ${_ch2Contribution.toStringAsFixed(1)} + ${_ch3Contribution.toStringAsFixed(1)} + ${_formattingContribution.toStringAsFixed(1)})',
                                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                                  borderRadius: OrbitSpacing.borderRadiusSm,
                                ),
                                child: Text(
                                  '$_calculatedOverall%',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: OrbitColors.blueHorizon,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: _calculatedOverall / 100.0,
                              minHeight: 10,
                              backgroundColor: OrbitColors.surfaceSubdued,
                              valueColor: const AlwaysStoppedAnimation<Color>(OrbitColors.blueHorizon),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Thesis Stage Unstructured Slider Card
                    OrbitCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('THESIS WRITING PROGRESS (%)', style: OrbitTypography.tableHeader()),
                              Text(
                                '$_thesisPercent%',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: OrbitColors.blueHorizon,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Slider(
                            value: _thesisPercent.toDouble(),
                            min: 0,
                            max: 100,
                            divisions: 20,
                            label: '$_thesisPercent%',
                            onChanged: (val) => setState(() => _thesisPercent = val.round()),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: OrbitSpacing.md),

                  // Progress Notes / Details
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PROGRESS SUMMARY & RESEARCH NOTES', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        Text(
                          'Describe completed draft sections, instrument revisions, or supervisor consultation items:',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _noteController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: 'e.g., Completed literature review matrix and refined Chapter 3 sampling frame...',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // Verification Governance Note
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 16, color: OrbitColors.textMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Status Note: Updated progress will be saved as "Candidate Reported". It will remain distinct until verified by your Main Supervisor during the formal PGR03 review cycle.',
                            style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary).copyWith(height: 1.35),
                          ),
                        ),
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
            color: OrbitColors.surfaceSubdued,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
            border: Border(top: BorderSide(color: OrbitColors.border)),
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
                key: const Key('progress_update_save_button'),
                onPressed: _save,
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text('Save Progress Update'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildWeightBadge(String label, String weight) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Text(
        '$label: $weight',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
      ),
    );
  }

  Widget _buildComponentSliderCard({
    required String title,
    required String weightText,
    required int percent,
    required double contribution,
    required int maxContribution,
    required ValueChanged<int> onChanged,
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
                child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: OrbitColors.surface,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Text(
                  'Contribution: ${contribution.toStringAsFixed(1)} / $maxContribution%',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: OrbitColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: OrbitColors.blueHorizon,
              inactiveTrackColor: OrbitColors.border,
              thumbColor: OrbitColors.blueHorizon,
              trackHeight: 4,
            ),
            child: Slider(
              value: percent.toDouble(),
              min: 0,
              max: 100,
              divisions: 20,
              label: '$percent%',
              onChanged: (val) => onChanged(val.round()),
            ),
          ),
        ],
      ),
    );
  }
}
