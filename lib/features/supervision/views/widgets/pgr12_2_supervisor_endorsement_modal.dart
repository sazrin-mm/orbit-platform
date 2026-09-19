import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';

/// Modal for Main Supervisor endorsing PGR12-2 Viva Voce Thesis readiness.
class Pgr122SupervisorEndorsementModal extends StatefulWidget {
  const Pgr122SupervisorEndorsementModal({
    super.key,
    required this.viewModel,
    required this.applicationCase,
    required this.supervisorName,
  });

  final ApplicationsViewModel viewModel;
  final ApplicationCase applicationCase;
  final String supervisorName;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required ApplicationCase applicationCase,
    required String supervisorName,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Pgr122SupervisorEndorsementModal(
        viewModel: viewModel,
        applicationCase: applicationCase,
        supervisorName: supervisorName,
      ),
    );
  }

  @override
  State<Pgr122SupervisorEndorsementModal> createState() =>
      _Pgr122SupervisorEndorsementModalState();
}

class _Pgr122SupervisorEndorsementModalState
    extends State<Pgr122SupervisorEndorsementModal> {
  late final TextEditingController _remarksController;
  late final TextEditingController _extExaminerNameController;
  late final TextEditingController _extExaminerInstController;
  late final TextEditingController _extExaminerQualController;
  late final TextEditingController _extExaminerExpertiseController;

  bool _isThesisVerified = true;
  bool _isOriginalityVerified = true;
  bool _isReadinessCertified = true;
  bool _isPriorPdAssessorContinuity = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _remarksController = TextEditingController(
      text:
          'Candidate has completed the final doctoral thesis manuscript. Similarity index of ${widget.applicationCase.turnitinSimilarity ?? 11.8}% verified compliant. Viva Voce readiness certified.',
    );
    _extExaminerNameController = TextEditingController(text: 'Prof. Dr. Sulaiman bin Hassan');
    _extExaminerInstController = TextEditingController(text: 'Universiti Malaya (UM)');
    _extExaminerQualController = TextEditingController(text: 'PhD in Educational Leadership');
    _extExaminerExpertiseController =
        TextEditingController(text: 'Educational Leadership & Governance');
  }

  @override
  void dispose() {
    _remarksController.dispose();
    _extExaminerNameController.dispose();
    _extExaminerInstController.dispose();
    _extExaminerQualController.dispose();
    _extExaminerExpertiseController.dispose();
    super.dispose();
  }

  void _endorse() {
    if (_remarksController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Supervisor thesis certification remarks are required.');
      return;
    }
    if (!_isReadinessCertified) {
      setState(() => _errorMessage = 'Readiness certification check is required.');
      return;
    }

    final nominees = <ExaminerNominee>[];
    if (_extExaminerNameController.text.trim().isNotEmpty) {
      nominees.add(
        ExaminerNominee(
          name: _extExaminerNameController.text.trim(),
          role: 'External Examiner',
          institution: _extExaminerInstController.text.trim(),
          designation: 'Professor',
          qualification: _extExaminerQualController.text.trim(),
          expertise: _extExaminerExpertiseController.text.trim(),
          isCvAttached: true,
          cvFileName: 'CV_${_extExaminerNameController.text.replaceAll(' ', '_')}.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          isPriorPdAssessor: _isPriorPdAssessorContinuity,
          continuityRationale: _isPriorPdAssessorContinuity ? 'Prior PD Assessor — Recommended for continuity' : null,
          nominationSource: 'Main Supervisor',
        ),
      );
    }

    widget.viewModel.endorseSupervisorReadiness(
      widget.applicationCase.id,
      supervisorName: widget.supervisorName,
      remarks: _remarksController.text.trim(),
      nominees: nominees,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Viva Voce readiness endorsed for ${widget.applicationCase.candidateName}. Advanced to Programme Director review.',
        ),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _returnForRevision() {
    if (_remarksController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Please provide revision feedback in remarks.');
      return;
    }

    widget.viewModel.returnBySupervisor(
      widget.applicationCase.id,
      supervisorName: widget.supervisorName,
      reason: _remarksController.text.trim(),
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Thesis returned to ${widget.applicationCase.candidateName} for revision.',
        ),
        backgroundColor: OrbitColors.warning,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.applicationCase;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        width: 820,
        constraints: const BoxConstraints(maxHeight: 840),
        decoration: BoxDecoration(
          color: OrbitColors.surface,
          borderRadius: OrbitSpacing.borderRadiusLg,
          border: Border.all(color: OrbitColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            // Modal Header
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: OrbitColors.border)),
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: OrbitColors.violet.withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                    ),
                    child: const Icon(Icons.gavel_outlined, color: OrbitColors.violet, size: 22),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'PGR12-2 — Viva Voce Thesis Readiness Endorsement',
                              style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary)
                                  .copyWith(fontSize: 17, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 8),
                            const OrbitBadge(label: 'Supervisor Action', variant: OrbitBadgeVariant.violet),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${app.candidateName} (${app.candidateId}) · ${app.programme}',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Modal Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                children: [
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: OrbitColors.critical.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: OrbitColors.critical, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: OrbitColors.critical, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                  ],

                  // 1. Examination Thesis Dossier Context
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('1. SUBMITTED EXAMINATION THESIS & SIMILARITY',
                            style: OrbitTypography.subsectionTitle()),
                        const SizedBox(height: OrbitSpacing.sm),
                        Text(
                          app.titleControl.activeTitle,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.violet),
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            OrbitBadge(
                              label: 'Turnitin: ${app.turnitinSimilarity ?? 11.8}% (<30% Compliant)',
                              variant: OrbitBadgeVariant.success,
                            ),
                            OrbitBadge(
                              label: 'Word Count: ${app.titleControl.wordCount} words',
                              variant: OrbitBadgeVariant.primary,
                            ),
                            const OrbitBadge(
                              label: 'Proposal Defence: Completed & Approved',
                              variant: OrbitBadgeVariant.success,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // 2. Proposed External Examiner Panel Nominee
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('2. PROPOSED EXTERNAL EXAMINER PANEL NOMINEE',
                                style: OrbitTypography.subsectionTitle()),
                            const Spacer(),
                            const OrbitBadge(label: 'Main Supervisor Role', variant: OrbitBadgeVariant.primary),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: _extExaminerNameController,
                                decoration: const InputDecoration(
                                  labelText: 'Proposed External Examiner Name',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.sm),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _extExaminerInstController,
                                decoration: const InputDecoration(
                                  labelText: 'Institution (External)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _extExaminerQualController,
                                decoration: const InputDecoration(
                                  labelText: 'Doctoral Qualification',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.sm),
                            Expanded(
                              child: TextField(
                                controller: _extExaminerExpertiseController,
                                decoration: const InputDecoration(
                                  labelText: 'Domain Expertise',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Prior Proposal Defence Assessor (Continuity Recommended)', style: TextStyle(fontSize: 12)),
                          value: _isPriorPdAssessorContinuity,
                          onChanged: (v) => setState(() => _isPriorPdAssessorContinuity = v ?? true),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.md),

                  // 3. Supervisor Thesis Readiness Remarks
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('3. THESIS READINESS CERTIFICATION & REMARKS',
                            style: OrbitTypography.subsectionTitle()),
                        const SizedBox(height: OrbitSpacing.sm),
                        TextField(
                          controller: _remarksController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Academic Remarks / Thesis Certification Note',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Complete thesis manuscript verified academically sound and fully formatted', style: TextStyle(fontSize: 12)),
                          value: _isThesisVerified,
                          onChanged: (v) => setState(() => _isThesisVerified = v ?? true),
                        ),
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Turnitin report verified compliant (<30%)', style: TextStyle(fontSize: 12)),
                          value: _isOriginalityVerified,
                          onChanged: (v) => setState(() => _isOriginalityVerified = v ?? true),
                        ),
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('I certify that the candidate is ready for formal Viva Voce oral examination',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          value: _isReadinessCertified,
                          onChanged: (v) => setState(() => _isReadinessCertified = v ?? true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Modal Footer
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: OrbitColors.border)),
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    onPressed: _returnForRevision,
                    icon: const Icon(Icons.replay_rounded, size: 16, color: OrbitColors.warning),
                    label: const Text('Return for Revision', style: TextStyle(color: OrbitColors.warning)),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: OrbitSpacing.md),
                      ElevatedButton.icon(
                        onPressed: _endorse,
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                        label: const Text('Endorse for Viva Voce'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.violet,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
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
    );
  }
}
