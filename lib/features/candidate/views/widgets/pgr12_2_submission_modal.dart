import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_ai_word_count_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../../supervision/models/academic_report_forms.dart';
import '../../../../canonical/services/proposal_payload_repository.dart';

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
    this.intake,
    this.initialActualWordCount,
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
  final String? intake;
  final int? initialActualWordCount;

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
    String? intake,
    int? initialActualWordCount,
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
        intake: intake,
        initialActualWordCount: initialActualWordCount,
      ),
    );
  }

  @override
  State<Pgr122SubmissionModal> createState() => _Pgr122SubmissionModalState();
}

class _Pgr122SubmissionModalState extends State<Pgr122SubmissionModal> {
  late final TextEditingController _titleController;
  late final TextEditingController _turnitinController;
  late final TextEditingController _actualWordCountController;

  OrbitPlatformFile? _thesisFile;
  OrbitPlatformFile? _checklistFile;
  OrbitPlatformFile? _turnitinFile;

  late List<ThesisFormattingChecklistItem> _checklistItems;

  bool _candidateDeclared = false;
  String? _errorMessage;
  String? _wordCountError;
  final GlobalKey _wordCountKey = GlobalKey();

  static OrbitPlatformFile _documentToPlatformFile(VersionedDocument doc) {
    int bytes = 0;
    final s = doc.sizeBytesString.trim().toUpperCase();
    if (s.endsWith('MB')) {
      final n = double.tryParse(s.replaceAll('MB', '').trim()) ?? 0;
      bytes = (n * 1024 * 1024).round();
    } else if (s.endsWith('KB')) {
      final n = double.tryParse(s.replaceAll('KB', '').trim()) ?? 0;
      bytes = (n * 1024).round();
    } else if (s.endsWith('B')) {
      bytes = int.tryParse(s.replaceAll('B', '').trim()) ?? 0;
    }
    return OrbitPlatformFile(
      name: doc.name,
      size: bytes,
      extension: doc.fileType.toLowerCase(),
    );
  }

  String _generatePreviewText(OrbitPlatformFile file) {
    return 'UNIVERSITI TERBUKA MALAYSIA (OUM)\n'
        'OUM GRADUATE CENTRE (OUMGC)\n\n'
        'Document: ${file.name}\n'
        'Candidate: ${widget.candidateName} (${widget.candidateId})\n'
        'Programme: ${widget.programme}\n'
        'Title: ${widget.thesisTitle}\n\n'
        '--- EXAMINATION DOSSIER PAYLOAD ---\n'
        'Verified academic payload bound from active candidature record stored in ORBIT.\n';
  }

  void _scrollToWordCountField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _wordCountKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: 0.3,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.thesisTitle);

    final existingApp = widget.viewModel.applications.where(
      (a) => a.candidateId == widget.candidateId && a.applicationType == ApplicationType.pgr12_2VivaVoce,
    ).firstOrNull;

    final existingSimilarity = existingApp?.turnitinSimilarity;
    _turnitinController = TextEditingController(
      text: existingSimilarity != null ? existingSimilarity.toString() : '',
    );

    if (existingApp != null && existingApp.documents.isNotEmpty) {
      final thesisDoc = existingApp.documents.where(
        (d) => d.id.endsWith('-1') ||
            d.name.toLowerCase().contains('thesis') ||
            d.name.toLowerCase().contains('dissertation') ||
            d.name.toLowerCase().contains('manuscript'),
      ).firstOrNull;
      if (thesisDoc != null) {
        _thesisFile = _documentToPlatformFile(thesisDoc);
      }

      final turnitinDoc = existingApp.documents.where(
        (d) => d.id.endsWith('-2') ||
            d.name.toLowerCase().contains('turnitin') ||
            d.name.toLowerCase().contains('originality') ||
            d.name.toLowerCase().contains('similarity'),
      ).firstOrNull;
      if (turnitinDoc != null) {
        _turnitinFile = _documentToPlatformFile(turnitinDoc);
      }

      final checklistDoc = existingApp.documents.where(
        (d) => d.id.endsWith('-3') ||
            d.name.toLowerCase().contains('checklist') ||
            d.name.toLowerCase().contains('formatting'),
      ).firstOrNull;
      if (checklistDoc != null) {
        _checklistFile = _documentToPlatformFile(checklistDoc);
      }
    }

    final draftCount = widget.viewModel.getCandidateDraftWordCount(widget.candidateId, ApplicationType.pgr12_2VivaVoce);
    final initialCount = widget.initialActualWordCount ?? existingApp?.actualWordCount ?? draftCount;
    _actualWordCountController = TextEditingController(
      text: initialCount != null ? initialCount.toString() : '',
    );
    _actualWordCountController.addListener(() {
      if (_wordCountError != null) {
        final val = _actualWordCountController.text.trim();
        if (val.isNotEmpty && (int.tryParse(val) ?? 0) > 0) {
          _wordCountError = null;
          if (_errorMessage == 'Actual Word Count is required for submission.' ||
              _errorMessage == 'Please enter a valid numeric Actual Word Count.') {
            _errorMessage = null;
          }
        }
      }
      if (mounted) setState(() {});
    });

    final initialChecklist = existingApp?.thesisChecklist ??
        widget.viewModel.getThesisChecklist(widget.candidateId);
    _checklistItems = initialChecklist.map((i) => i.copyWith()).toList();
  }

  void _toggleChecklistItem(int index, bool? val) {
    setState(() {
      _checklistItems[index] = _checklistItems[index].copyWith(
        isCandidateCompliant: val ?? false,
      );
      _errorMessage = null;
    });
    widget.viewModel.saveCandidateThesisChecklist(widget.candidateId, _checklistItems);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _turnitinController.dispose();
    _actualWordCountController.dispose();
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

  void _saveDraft() {
    final rawText = _actualWordCountController.text.trim();
    final count = rawText.isNotEmpty ? int.tryParse(rawText) : null;
    widget.viewModel.saveCandidateDraftWordCount(
      widget.candidateId,
      ApplicationType.pgr12_2VivaVoce,
      count,
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Viva Voce draft saved successfully.'),
        backgroundColor: OrbitColors.success,
      ),
    );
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
    final rawWordCount = _actualWordCountController.text.trim();
    if (rawWordCount.isEmpty) {
      setState(() {
        _errorMessage = 'Actual Word Count is required for submission.';
        _wordCountError = 'Actual Word Count is required for submission.';
      });
      _scrollToWordCountField();
      return;
    }
    final actualWordCount = int.tryParse(rawWordCount);
    if (actualWordCount == null || actualWordCount <= 0) {
      setState(() {
        _errorMessage = 'Please enter a valid numeric Actual Word Count.';
        _wordCountError = 'Please enter a valid numeric Actual Word Count.';
      });
      _scrollToWordCountField();
      return;
    }
    final turnitinVal = double.tryParse(_turnitinController.text.trim()) ?? 0.0;
    if (turnitinVal >= 30.0) {
      setState(() => _errorMessage = 'Turnitin Similarity Index must be strictly below 30% (< 30%).');
      return;
    }
    if (_thesisFile == null || _turnitinFile == null) {
      setState(() => _errorMessage = 'Thesis manuscript and Turnitin Similarity report are mandatory.');
      return;
    }
    final incompleteItems = _checklistItems.where((i) => !i.isCandidateCompliant).toList();
    if (incompleteItems.isNotEmpty) {
      setState(() => _errorMessage = 'Please declare compliance for all 15 thesis formatting items (${incompleteItems.length} remaining).');
      return;
    }
    if (!_candidateDeclared) {
      setState(() => _errorMessage = 'Please complete the declaration before submitting.');
      return;
    }

    try {
      final List<VersionedDocument> docs = [];
      if (_thesisFile != null) {
        docs.add(
          VersionedDocument(
            id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-1',
            name: _thesisFile!.name,
            version: 'v1.0',
            fileType: _thesisFile!.extension?.toUpperCase() ?? 'PDF',
            uploadedBy: '${widget.candidateName} (Candidate)',
            uploadedDate: 'Today',
            sizeBytesString: _thesisFile!.formattedSize,
            status: DocumentStatus.pendingReview,
          ),
        );
        if (_thesisFile!.bytes != null && _thesisFile!.bytes!.isNotEmpty) {
          ProposalPayloadRepository.persistScopedProposalSync(
            candidateId: widget.candidateId,
            applicationId: 'APP-${widget.candidateId}-PGR12-2',
            file: _thesisFile!,
            provenance: 'candidate_viva_submission',
          );
        }
      }
      if (_turnitinFile != null) {
        docs.add(
          VersionedDocument(
            id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-2',
            name: _turnitinFile!.name,
            version: 'v1.0',
            fileType: _turnitinFile!.extension?.toUpperCase() ?? 'PDF',
            uploadedBy: '${widget.candidateName} (Candidate)',
            uploadedDate: 'Today',
            sizeBytesString: _turnitinFile!.formattedSize,
            status: DocumentStatus.pendingReview,
          ),
        );
      }
      if (_checklistFile != null) {
        docs.add(
          VersionedDocument(
            id: 'DOC-${DateTime.now().millisecondsSinceEpoch}-3',
            name: _checklistFile!.name,
            version: 'v1.0',
            fileType: _checklistFile!.extension?.toUpperCase() ?? 'PDF',
            uploadedBy: '${widget.candidateName} (Candidate)',
            uploadedDate: 'Today',
            sizeBytesString: _checklistFile!.formattedSize,
            status: DocumentStatus.pendingReview,
          ),
        );
      }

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
        actualWordCount: actualWordCount,
        thesisChecklist: _checklistItems,
        documents: docs,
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
      keyPrefix: 'pgr12_2',
      normalMaxWidth: 880,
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
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: OrbitSpacing.sm,
                  runSpacing: OrbitSpacing.xs,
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
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: const TextStyle(fontSize: 13, color: Colors.black87),
                                children: [
                                  TextSpan(
                                    text: s.name,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  const TextSpan(text: ' '),
                                  TextSpan(
                                    text: s.institutionName != null
                                        ? '(${s.displayCategory} · ${s.institutionName})'
                                        : '(${s.displayCategory})',
                                    style: const TextStyle(color: OrbitColors.textMuted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ),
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
                          onPressed: () => OrbitFilePreviewModal.show(
                            context,
                            file: _thesisFile!,
                            customPreviewText: _generatePreviewText(_thesisFile!),
                          ),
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

                // File 2: Turnitin Similarity Report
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
                          onPressed: () => OrbitFilePreviewModal.show(
                            context,
                            file: _turnitinFile!,
                            customPreviewText: _generatePreviewText(_turnitinFile!),
                          ),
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

          // 4. Authoritative Digital Thesis Formatting Checklist (15 Items)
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
                    const Expanded(
                      child: Text(
                        'Digital Thesis Formatting Checklist (15 Authoritative Items)',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                    OrbitBadge(
                      label:
                          'Candidate Declaration: ${_checklistItems.where((i) => i.isCandidateCompliant).length}/15',
                      variant: _checklistItems.every((i) => i.isCandidateCompliant)
                          ? OrbitBadgeVariant.success
                          : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Digitally verify compliance with OUM Thesis / Dissertation Guidelines (Chapters 1–5). Declaration Page, Abstract & Abstrak, and Word Count are mandatory.',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
                const SizedBox(height: 12),
                ..._checklistItems.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  final isResearchLength = item.number == 10 || item.number == 13 || item.item.toLowerCase().contains('word count') || item.item.toLowerCase().contains('research length');
                  final policy = ResearchLengthPolicy.getRequirement(programme: widget.programme, stage: AcademicStage.thesis);
                  final rawCount = _actualWordCountController.text.trim();

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: item.isCandidateCompliant ? OrbitColors.surface : Colors.grey.shade50,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(
                        color: item.isCandidateCompliant ? OrbitColors.blueHorizon.withValues(alpha: 0.3) : OrbitColors.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: item.isCandidateCompliant,
                              activeColor: OrbitColors.blueHorizon,
                              onChanged: widget.isProposalDefenceCompleted
                                  ? (val) => _toggleChecklistItem(idx, val)
                                  : null,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item.number}. ${item.item}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: item.isCandidateCompliant ? const Color(0xFF0F2A4A) : Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.specification,
                                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                                  ),
                                  if (isResearchLength) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.speed_rounded, size: 14, color: OrbitColors.blueHorizon),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              'Candidate Actual Word Count: ${rawCount.isEmpty ? "Actual Word Count Required" : "$rawCount words"} · Policy Limit: ${policy.formattedRange}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: rawCount.isEmpty ? OrbitColors.critical : OrbitColors.blueHorizon,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 8),
                // Optional Supplemental Document (Legacy Attachment Support)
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
                        const Icon(Icons.attach_file_rounded, size: 16, color: OrbitColors.textMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Supplemental Checklist: ${_checklistFile!.name}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                              Text('${_checklistFile!.formattedSize} · Legacy / Optional Attachment', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => OrbitFilePreviewModal.show(
                            context,
                            file: _checklistFile!,
                            customPreviewText: _generatePreviewText(_checklistFile!),
                          ),
                          child: const Text('View', style: TextStyle(fontSize: 12)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 16, color: OrbitColors.critical),
                          tooltip: 'Remove supplemental file',
                          onPressed: widget.isProposalDefenceCompleted ? () => setState(() => _checklistFile = null) : null,
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  OutlinedButton.icon(
                    onPressed: widget.isProposalDefenceCompleted ? _pickChecklistFile : null,
                    icon: const Icon(Icons.attach_file_rounded, size: 16),
                    label: const Text('Attach Legacy / Signed Checklist PDF (Optional)'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OrbitColors.textMuted,
                      side: const BorderSide(color: OrbitColors.border),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 4. Thesis Manuscript Length & Actual Word Count
          Builder(
            builder: (context) {
              final req = ResearchLengthPolicy.getRequirement(
                programme: widget.programme,
                stage: AcademicStage.thesis,
                intake: widget.intake,
              );
              final rawCount = _actualWordCountController.text.trim();
              final enteredVal = rawCount.isNotEmpty ? int.tryParse(rawCount) : null;
              final assessment = req.assess(enteredVal);

              return OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text('4. THESIS MANUSCRIPT WORD COUNT', style: OrbitTypography.subsectionTitle()),
                        ),
                        if (enteredVal != null && enteredVal > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: assessment.isCompliant
                                  ? OrbitColors.success.withValues(alpha: 0.1)
                                  : OrbitColors.warning.withValues(alpha: 0.1),
                              borderRadius: OrbitSpacing.borderRadiusSm,
                            ),
                            child: Text(
                              assessment.isCompliant
                                  ? 'Within Required Range'
                                  : 'Policy Mismatch: ${assessment.label}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: assessment.isCompliant ? OrbitColors.success : OrbitColors.warning,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: OrbitSpacing.sm),
                    OrbitAiWordCountCard(
                      isProposal: false,
                      initialWordCount: enteredVal ?? 78000,
                      programme: widget.programme,
                      showApplyButton: widget.isProposalDefenceCompleted,
                      applyButtonLabel: 'Use AI Word Count (Chapters 1â€“5)',
                      onApplyWordCount: (count) {
                        setState(() {
                          _actualWordCountController.text = count.toString();
                          _wordCountError = null;
                          if (_errorMessage == 'Actual Word Count is required for submission.' ||
                              _errorMessage == 'Please enter a valid numeric Actual Word Count.') {
                            _errorMessage = null;
                          }
                        });
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.all(OrbitSpacing.sm),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: OrbitSpacing.borderRadiusSm,
                        border: Border.all(color: OrbitColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 18, color: OrbitColors.blueHorizon),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Required research length: ${req.formattedRange}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  req.inclusionExclusionBasis,
                                  style: const TextStyle(color: OrbitColors.textMuted, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.sm),
                    Text('Actual Word Count *', style: OrbitTypography.tableHeader()),
                    const SizedBox(height: 4),
                    TextField(
                      key: _wordCountKey,
                      controller: _actualWordCountController,
                      keyboardType: TextInputType.number,
                      enabled: widget.isProposalDefenceCompleted,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (_) {
                        if (_wordCountError != null) {
                          final val = _actualWordCountController.text.trim();
                          if (val.isNotEmpty && (int.tryParse(val) ?? 0) > 0) {
                            setState(() {
                              _wordCountError = null;
                              if (_errorMessage == 'Actual Word Count is required for submission.' ||
                                  _errorMessage == 'Please enter a valid numeric Actual Word Count.') {
                                _errorMessage = null;
                              }
                            });
                          }
                        }
                      },
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        isDense: true,
                        hintText: 'Enter actual thesis manuscript word count (e.g. 85000)',
                        suffixText: 'words',
                        errorText: _wordCountError,
                      ),
                    ),
                    if (enteredVal != null && enteredVal > 0 && assessment.isNonCompliant) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, size: 16, color: OrbitColors.warning),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Policy Mismatch: Manuscript length is ${assessment.label.toLowerCase()} (${req.formattedRange}). Factual value will be preserved and flagged for supervisor review.',
                              style: const TextStyle(color: OrbitColors.warning, fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ] else if (enteredVal != null && enteredVal > 0 && assessment.isCompliant) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 16, color: OrbitColors.success),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Compliant: Actual word count is within required research length (${req.formattedRange}).',
                              style: const TextStyle(color: OrbitColors.success, fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Submission Requirements Summary (Informational)
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.sm),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Submission Requirements Status',
                  style: OrbitTypography.bodySmall().copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                const Text(
                  'All mandatory gates must be satisfied for final submission',
                  style: TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                ),
                const SizedBox(height: 8),
                _buildRequirementItem(
                  label: 'Actual Word Count recorded',
                  isMet: _actualWordCountController.text.trim().isNotEmpty &&
                      (int.tryParse(_actualWordCountController.text.trim()) ?? 0) > 0,
                  statusText: _actualWordCountController.text.trim().isNotEmpty &&
                          (int.tryParse(_actualWordCountController.text.trim()) ?? 0) > 0
                      ? '${_actualWordCountController.text.trim()} words'
                      : 'Missing (Mandatory)',
                ),
                _buildRequirementItem(
                  label: 'Examination Thesis Manuscript (PDF)',
                  isMet: _thesisFile != null,
                  statusText: _thesisFile != null ? 'Attached' : 'Not attached',
                ),
                _buildRequirementItem(
                  label: 'Turnitin Originality Report (< 30%)',
                  isMet: _turnitinFile != null &&
                      (double.tryParse(_turnitinController.text.trim()) ?? 100.0) < 30.0,
                  statusText: _turnitinFile != null ? '${_turnitinController.text.trim()}%' : 'Not attached',
                ),
                _buildRequirementItem(
                  label: 'Formatting Checklist (Candidate Declaration)',
                  isMet: _checklistItems.every((i) => i.isCandidateCompliant),
                  statusText:
                      'Candidate Declaration: ${_checklistItems.where((i) => i.isCandidateCompliant).length}/15',
                ),
                _buildRequirementItem(
                  label: 'Candidate Final Originality Declaration',
                  isMet: _candidateDeclared,
                  statusText: _candidateDeclared ? 'Confirmed' : 'Pending checkbox',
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
      footer: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: OrbitSpacing.sm,
        runSpacing: OrbitSpacing.xs,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          OutlinedButton.icon(
            onPressed: widget.isProposalDefenceCompleted ? _saveDraft : null,
            icon: const Icon(Icons.save_outlined, size: 16),
            label: const Text('Save Draft'),
          ),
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

  Widget _buildRequirementItem({
    required String label,
    required bool isMet,
    required String statusText,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle_outline_rounded : Icons.radio_button_unchecked_rounded,
            size: 15,
            color: isMet ? OrbitColors.success : OrbitColors.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: isMet ? OrbitColors.textPrimary : OrbitColors.textSecondary,
                fontWeight: isMet ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 10.5,
              color: isMet ? OrbitColors.success : OrbitColors.warning,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
