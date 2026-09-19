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

/// Modal for Candidate submitting PGR12-1 - Proposal Defence Application.
///
/// LOCKED BUSINESS RULE:
/// TURNITIN IS NOT REQUIRED FOR PROPOSAL DEFENCE / PGR12-1.
class Pgr121SubmissionModal extends StatefulWidget {
  const Pgr121SubmissionModal({
    super.key,
    required this.viewModel,
    required this.candidateId,
    required this.candidateName,
    required this.candidateEmail,
    required this.programme,
    required this.faculty,
    required this.researchTitle,
    required this.supervisors,
  });

  final ApplicationsViewModel viewModel;
  final String candidateId;
  final String candidateName;
  final String candidateEmail;
  final String programme;
  final String faculty;
  final String researchTitle;
  final List<AcademicSupervisor> supervisors;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String programme,
    required String faculty,
    required String researchTitle,
    required List<AcademicSupervisor> supervisors,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Pgr121SubmissionModal(
        viewModel: viewModel,
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        programme: programme,
        faculty: faculty,
        researchTitle: researchTitle,
        supervisors: supervisors,
      ),
    );
  }

  @override
  State<Pgr121SubmissionModal> createState() => _Pgr121SubmissionModalState();
}

class _Pgr121SubmissionModalState extends State<Pgr121SubmissionModal> {
  late final TextEditingController _titleController;

  OrbitPlatformFile? _proposalFile = OrbitPlatformFile(
    name: 'Proposal_Ahmad_Razak.pdf',
    size: 3565158,
    extension: 'pdf',
  );
  String? _proposalLinkUrl;

  OrbitPlatformFile? _checklistFile = OrbitPlatformFile(
    name: 'Formatting_Checklist_Ahmad_Razak.pdf',
    size: 552960,
    extension: 'pdf',
  );

  bool _candidateDeclared = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.researchTitle);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  int get _wordCount {
    final t = _titleController.text.trim();
    if (t.isEmpty) return 0;
    return t.split(RegExp(r'\s+')).length;
  }

  bool get _hasProposalManuscript =>
      _proposalFile != null || (_proposalLinkUrl != null && _proposalLinkUrl!.isNotEmpty);

  Future<void> _pickProposalFile() async {
    final res = await OrbitFileService.pickDocument(
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );
    if (res.isSuccess && res.file != null) {
      setState(() {
        _proposalFile = res.file;
        _proposalLinkUrl = null;
        _errorMessage = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Research Proposal attached: ${res.file!.name} (${res.file!.formattedSize})'),
            backgroundColor: OrbitColors.success,
          ),
        );
      }
    }
  }

  Future<void> _pickChecklistFile() async {
    final res = await OrbitFileService.pickDocument(
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );
    if (res.isSuccess && res.file != null) {
      setState(() {
        _checklistFile = res.file;
        _errorMessage = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Formatting Checklist attached: ${res.file!.name} (${res.file!.formattedSize})'),
            backgroundColor: OrbitColors.success,
          ),
        );
      }
    }
  }

  void _addGoogleDriveLinkDialog() {
    final urlCtrl = TextEditingController(text: 'https://drive.google.com/file/d/oum-proposal-manuscript-2026');
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 480,
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          decoration: BoxDecoration(
            color: OrbitColors.surface,
            borderRadius: OrbitSpacing.borderRadiusLg,
            border: Border.all(color: OrbitColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Google Drive / Document Link', style: OrbitTypography.sectionTitle()),
              const Divider(),
              const SizedBox(height: 8),
              Text('DOCUMENT LINK URL', style: OrbitTypography.tableHeader()),
              const SizedBox(height: 4),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
              ),
              const SizedBox(height: OrbitSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  ElevatedButton(
                    onPressed: () {
                      if (urlCtrl.text.trim().isNotEmpty) {
                        setState(() {
                          _proposalLinkUrl = urlCtrl.text.trim();
                          _proposalFile = OrbitPlatformFile(
                            name: 'Google Drive Proposal Document',
                            size: 0,
                            extension: 'gdoc',
                          );
                          _errorMessage = null;
                        });
                      }
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Attach Link'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = 'Research proposal title is required.');
      return;
    }
    if (_wordCount > 16) {
      setState(() => _errorMessage = 'Research title exceeds 16 words limit (currently $_wordCount words).');
      return;
    }
    if (!_hasProposalManuscript) {
      setState(() => _errorMessage = 'Research Proposal Manuscript must be uploaded or linked.');
      return;
    }
    if (_checklistFile == null) {
      setState(() => _errorMessage = 'Proposal Formatting Checklist must be attached.');
      return;
    }
    if (!_candidateDeclared) {
      setState(() => _errorMessage = 'Please complete the candidate declaration before submitting.');
      return;
    }

    widget.viewModel.submitPgr12_1ProposalDefence(
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      candidateEmail: widget.candidateEmail,
      faculty: widget.faculty,
      programme: widget.programme,
      researchTitle: title,
      supervisors: widget.supervisors,
      turnitinSimilarity: 0.0,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PGR12-1 Proposal Defence Application successfully submitted to Main Supervisor for readiness endorsement.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
      title: 'PGR12-1 — Proposal Defence Application',
      subtitle: '${widget.candidateName} (${widget.candidateId}) · ${widget.programme}',
      titleIcon: Icons.assignment_outlined,
      versionBadge: 'Doctoral V1',
      statusBadge: 'Proposal Stage',
      statusBadgeVariant: OrbitBadgeVariant.info,
      normalMaxWidth: 820,
      normalMaxHeight: 860,
      body: ListView(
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

          // 1. Research Proposal Title
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('1. RESEARCH PROPOSAL TITLE', style: OrbitTypography.subsectionTitle()),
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
                          Expanded(
                            child: Text(
                              '${s.name} (${s.institutionName})',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 3. Required Evidence Dossier
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('3. PROPOSAL EVIDENCE DOSSIER', style: OrbitTypography.subsectionTitle()),
                    ),
                    const SizedBox(width: 8),
                    const OrbitBadge(
                      label: 'Proposal Stage',
                      variant: OrbitBadgeVariant.secondary,
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.sm),

                // File 1: Research Proposal Manuscript
                Container(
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
                          const Icon(Icons.picture_as_pdf_rounded, color: OrbitColors.critical, size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Research Proposal Manuscript (PDF)',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_hasProposalManuscript)
                            const OrbitBadge(label: 'Attached', variant: OrbitBadgeVariant.success)
                          else
                            const OrbitBadge(label: 'Required', variant: OrbitBadgeVariant.critical),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Complete Chapters 1-3 with References formatted to APA 7th edition.',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      if (_hasProposalManuscript) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: OrbitColors.surface,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _proposalFile?.name ?? 'Proposal_Manuscript.pdf',
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                                    ),
                                    Text(
                                      _proposalLinkUrl != null
                                          ? _proposalLinkUrl!
                                          : '${_proposalFile?.formattedSize ?? "3.4 MB"} · PDF Document',
                                      style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              if (_proposalFile != null)
                                TextButton.icon(
                                  onPressed: () => OrbitFilePreviewModal.show(
                                    context,
                                    file: _proposalFile!,
                                  ),
                                  icon: const Icon(Icons.visibility_outlined, size: 16),
                                  label: const Text('View'),
                                ),
                              TextButton.icon(
                                onPressed: _pickProposalFile,
                                icon: const Icon(Icons.change_circle_outlined, size: 16),
                                label: const Text('Replace'),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: OrbitColors.critical),
                                tooltip: 'Remove file',
                                onPressed: () {
                                  setState(() {
                                    _proposalFile = null;
                                    _proposalLinkUrl = null;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: _pickProposalFile,
                              icon: const Icon(Icons.upload_file_rounded, size: 16),
                              label: const Text('Upload Proposal (PDF)'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: OrbitColors.blueHorizon,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.sm),
                            OutlinedButton.icon(
                              onPressed: _addGoogleDriveLinkDialog,
                              icon: const Icon(Icons.add_link_rounded, size: 16),
                              label: const Text('Add Google Drive / Document Link'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.md),

                // File 2: Proposal Formatting Checklist
                Container(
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
                          const Icon(Icons.fact_check_outlined, color: OrbitColors.blueHorizon, size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            'Proposal Formatting Checklist',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          if (_checklistFile != null)
                            const OrbitBadge(label: 'Attached', variant: OrbitBadgeVariant.success)
                          else
                            const OrbitBadge(label: 'Required', variant: OrbitBadgeVariant.critical),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Signed checklist matching OUM Thesis/Proposal Formatting Guide.',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      if (_checklistFile != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: OrbitColors.surface,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_checklistFile!.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                                    Text('${_checklistFile!.formattedSize} · Verified', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                                  ],
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => OrbitFilePreviewModal.show(
                                  context,
                                  file: _checklistFile!,
                                ),
                                icon: const Icon(Icons.visibility_outlined, size: 16),
                                label: const Text('View'),
                              ),
                              TextButton.icon(
                                onPressed: _pickChecklistFile,
                                icon: const Icon(Icons.change_circle_outlined, size: 16),
                                label: const Text('Replace'),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: OrbitColors.critical),
                                tooltip: 'Remove file',
                                onPressed: () {
                                  setState(() => _checklistFile = null);
                                },
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        ElevatedButton.icon(
                          onPressed: _pickChecklistFile,
                          icon: const Icon(Icons.upload_file_rounded, size: 16),
                          label: const Text('Upload Formatting Checklist'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.blueHorizon,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Candidate Declaration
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
                  onChanged: (v) => setState(() => _candidateDeclared = v ?? false),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'I hereby declare that the research proposal manuscript is my original work and submitted to my Main Supervisor for Proposal Defence readiness verification.',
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
            onPressed: _submit,
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Submit for Supervisor Endorsement'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
