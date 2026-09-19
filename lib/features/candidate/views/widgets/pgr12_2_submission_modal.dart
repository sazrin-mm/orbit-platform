import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';

/// Modal for Candidate submitting PGR12-2 - Viva Voce Application.
/// Strictly enforces that Proposal Defence stage must be complete.
class Pgr122SubmissionModal extends StatefulWidget {
  const Pgr122SubmissionModal({
    super.key,
    required this.viewModel,
    required this.candidateId,
    required this.candidateName,
    required this.candidateEmail,
    required this.programme,
    required this.faculty,
    required this.thesisTitle,
    required this.supervisors,
    required this.isProposalDefenceCompleted,
  });

  final ApplicationsViewModel viewModel;
  final String candidateId;
  final String candidateName;
  final String candidateEmail;
  final String programme;
  final String faculty;
  final String thesisTitle;
  final List<AcademicSupervisor> supervisors;
  final bool isProposalDefenceCompleted;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String programme,
    required String faculty,
    required String thesisTitle,
    required List<AcademicSupervisor> supervisors,
    required bool isProposalDefenceCompleted,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Pgr122SubmissionModal(
        viewModel: viewModel,
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        programme: programme,
        faculty: faculty,
        thesisTitle: thesisTitle,
        supervisors: supervisors,
        isProposalDefenceCompleted: isProposalDefenceCompleted,
      ),
    );
  }

  @override
  State<Pgr122SubmissionModal> createState() => _Pgr122SubmissionModalState();
}

class _Pgr122SubmissionModalState extends State<Pgr122SubmissionModal> {
  late final TextEditingController _titleController;
  late final TextEditingController _turnitinController;

  OrbitPlatformFile? _thesisFile = OrbitPlatformFile(
    name: 'Doctoral_Thesis_Ahmad_Razak.pdf',
    size: 13002342,
    extension: 'pdf',
  );
  OrbitPlatformFile? _checklistFile = OrbitPlatformFile(
    name: 'Thesis_Formatting_Checklist.pdf',
    size: 634880,
    extension: 'pdf',
  );
  OrbitPlatformFile? _turnitinFile = OrbitPlatformFile(
    name: 'Turnitin_Originality_Report.pdf',
    size: 1204880,
    extension: 'pdf',
  );

  bool _candidateDeclared = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.thesisTitle);
    _turnitinController = TextEditingController(text: '11.8');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _turnitinController.dispose();
    super.dispose();
  }

  int get _wordCount {
    final t = _titleController.text.trim();
    if (t.isEmpty) return 0;
    return t.split(RegExp(r'\s+')).length;
  }

  Future<void> _pickThesisFile() async {
    final res = await OrbitFileService.pickDocument(allowedExtensions: ['pdf', 'doc', 'docx']);
    if (res.isSuccess && res.file != null) {
      setState(() => _thesisFile = res.file);
    }
  }

  Future<void> _pickChecklistFile() async {
    final res = await OrbitFileService.pickDocument(allowedExtensions: ['pdf', 'doc', 'docx']);
    if (res.isSuccess && res.file != null) {
      setState(() => _checklistFile = res.file);
    }
  }

  Future<void> _pickTurnitinFile() async {
    final res = await OrbitFileService.pickDocument(allowedExtensions: ['pdf']);
    if (res.isSuccess && res.file != null) {
      setState(() => _turnitinFile = res.file);
    }
  }

  void _submit() {
    if (!widget.isProposalDefenceCompleted) {
      setState(() => _errorMessage =
          'Progression Gate: Proposal Defence stage must be completed and officially endorsed before applying for Viva Voce.');
      return;
    }

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = 'Thesis title is required.');
      return;
    }
    final turnitinVal = double.tryParse(_turnitinController.text.trim()) ?? 0.0;
    if (turnitinVal >= 30.0) {
      setState(() => _errorMessage = 'Turnitin Similarity Index must be strictly below 30% (< 30%).');
      return;
    }
    if (_thesisFile == null || _checklistFile == null || _turnitinFile == null) {
      setState(() => _errorMessage = 'All 3 required dossier documents (Thesis, Formatting Checklist, Turnitin) are mandatory.');
      return;
    }
    if (!_candidateDeclared) {
      setState(() => _errorMessage = 'Please complete the declaration before submitting.');
      return;
    }

    try {
      widget.viewModel.submitPgr12_2VivaVoce(
        candidateId: widget.candidateId,
        candidateName: widget.candidateName,
        candidateEmail: widget.candidateEmail,
        faculty: widget.faculty,
        programme: widget.programme,
        thesisTitle: title,
        supervisors: widget.supervisors,
        isProposalDefenceCompleted: widget.isProposalDefenceCompleted,
        turnitinSimilarity: turnitinVal,
      );

      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGR12-2 Viva Voce Application successfully submitted to Main Supervisor for thesis verification.'),
          backgroundColor: OrbitColors.success,
        ),
      );
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
      title: 'PGR12-2 — Viva Voce Application',
      subtitle: '${widget.candidateName} (${widget.candidateId}) · ${widget.programme}',
      titleIcon: Icons.gavel_outlined,
      versionBadge: 'Doctoral V1',
      statusBadge: 'Viva Stage',
      statusBadgeVariant: OrbitBadgeVariant.violet,
      normalMaxWidth: 820,
      normalMaxHeight: 860,
      body: ListView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        children: [
          // Progression Gate Alert (if Proposal Stage incomplete)
          if (!widget.isProposalDefenceCompleted) ...[
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.critical.withValues(alpha: 0.1),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_clock, color: OrbitColors.critical, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'PROGRESSION GATE: PROPOSAL DEFENCE REQUIRED',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: OrbitColors.critical,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Under OUM doctoral governance, Viva Voce (PGR12-2) application can only be submitted after successful completion and official endorsement of the Proposal Defence (PGR12-1) stage.',
                          style: TextStyle(fontSize: 12, color: OrbitColors.textPrimary, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],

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

          // 1. Examination Thesis Title
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('1. EXAMINATION THESIS TITLE', style: OrbitTypography.subsectionTitle()),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _wordCount <= 16
                            ? OrbitColors.success.withValues(alpha: 0.1)
                            : OrbitColors.warning.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        'Word Count: $_wordCount words (Max 16)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _wordCount <= 16 ? OrbitColors.success : OrbitColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.sm),
                TextField(
                  controller: _titleController,
                  maxLines: 2,
                  enabled: widget.isProposalDefenceCompleted,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 2. Supervisory Committee
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('2. SUPERVISORY COMMITTEE', style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),
                ...widget.supervisors.map((s) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          OrbitBadge(
                            label: s.role,
                            variant: s.role.contains('Main')
                                ? OrbitBadgeVariant.primary
                                : OrbitBadgeVariant.secondary,
                          ),
                          const SizedBox(width: 8),
                          Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(width: 6),
                          Text('(${s.institutionName})',
                              style: const TextStyle(color: OrbitColors.textMuted, fontSize: 12)),
                        ],
                      ),
                    )),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 3. Final Examination Dossier
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('3. EXAMINATION DOSSIER & TURNITIN ORIGINALITY',
                    style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),

                // File 1: Final Thesis Manuscript
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.sm),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.picture_as_pdf_outlined, color: OrbitColors.critical, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_thesisFile?.name ?? 'Examination Thesis Manuscript (PDF)',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            Text(_thesisFile != null ? '${_thesisFile!.formattedSize} · Attached' : 'Not attached',
                                style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                          ],
                        ),
                      ),
                      if (_thesisFile != null) ...[
                        TextButton(
                          onPressed: () => OrbitFilePreviewModal.show(context, file: _thesisFile!),
                          child: const Text('View'),
                        ),
                        TextButton(
                          onPressed: widget.isProposalDefenceCompleted ? _pickThesisFile : null,
                          child: const Text('Replace'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: OrbitColors.critical),
                          tooltip: 'Remove Thesis file',
                          onPressed: widget.isProposalDefenceCompleted ? () => setState(() => _thesisFile = null) : null,
                        ),
                      ] else ...[
                        ElevatedButton(
                          onPressed: widget.isProposalDefenceCompleted ? _pickThesisFile : null,
                          child: const Text('Attach File'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: OrbitSpacing.sm),

                // File 2: Formatting Checklist
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.sm),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.fact_check_outlined, color: OrbitColors.blueHorizon, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_checklistFile?.name ?? 'Thesis Formatting Checklist',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            Text(_checklistFile != null ? '${_checklistFile!.formattedSize} · Attached' : 'Not attached',
                                style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                          ],
                        ),
                      ),
                      if (_checklistFile != null) ...[
                        TextButton(
                          onPressed: () => OrbitFilePreviewModal.show(context, file: _checklistFile!),
                          child: const Text('View'),
                        ),
                        TextButton(
                          onPressed: widget.isProposalDefenceCompleted ? _pickChecklistFile : null,
                          child: const Text('Replace'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: OrbitColors.critical),
                          tooltip: 'Remove Checklist file',
                          onPressed: widget.isProposalDefenceCompleted ? () => setState(() => _checklistFile = null) : null,
                        ),
                      ] else ...[
                        ElevatedButton(
                          onPressed: widget.isProposalDefenceCompleted ? _pickChecklistFile : null,
                          child: const Text('Attach File'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: OrbitSpacing.sm),

                // File 3: Turnitin Similarity Report
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.sm),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_user_outlined, color: OrbitColors.success, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_turnitinFile?.name ?? 'Turnitin Similarity Report',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            Text(_turnitinFile != null ? '${_turnitinFile!.formattedSize} · Attached' : 'Not attached',
                                style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 80,
                        child: TextField(
                          controller: _turnitinController,
                          enabled: widget.isProposalDefenceCompleted,
                          decoration: const InputDecoration(
                            suffixText: '%',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_turnitinFile != null) ...[
                        TextButton(
                          onPressed: () => OrbitFilePreviewModal.show(context, file: _turnitinFile!),
                          child: const Text('View'),
                        ),
                        TextButton(
                          onPressed: widget.isProposalDefenceCompleted ? _pickTurnitinFile : null,
                          child: const Text('Replace'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: OrbitColors.critical),
                          tooltip: 'Remove Turnitin report',
                          onPressed: widget.isProposalDefenceCompleted ? () => setState(() => _turnitinFile = null) : null,
                        ),
                      ] else ...[
                        ElevatedButton(
                          onPressed: widget.isProposalDefenceCompleted ? _pickTurnitinFile : null,
                          child: const Text('Attach File'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Declaration
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              children: [
                Checkbox(
                  value: _candidateDeclared,
                  onChanged: widget.isProposalDefenceCompleted
                      ? (v) => setState(() => _candidateDeclared = v ?? false)
                      : null,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'I declare that this thesis manuscript represents my original doctoral research work and is submitted for Viva Voce readiness certification.',
                    style: TextStyle(fontSize: 12, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: OrbitSpacing.md),
          ElevatedButton.icon(
            onPressed: widget.isProposalDefenceCompleted ? _submit : null,
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Submit for Viva Voce Verification'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.violet,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
