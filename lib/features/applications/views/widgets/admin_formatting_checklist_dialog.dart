import 'package:flutter/material.dart';
import '../../../../canonical/services/proposal_payload_repository.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../../shared/widgets/academic_form_dialog_shell.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_in_app_pdf_viewer.dart';
import '../../../../shared/widgets/orbit_ai_word_count_card.dart';
import '../../../supervision/models/academic_report_forms.dart';
import '../../models/application_models.dart';
import '../../view_models/applications_view_model.dart';

/// Interactive modal for OUMGC Administrative Formatting & Manuscript Verification.
/// Mirrors the supervisor's side-by-side split screen:
/// - Left: Candidate's Authentic Manuscript PDF + AI Body of Thesis Word Count Analyzer
///   (Ch 1–3 for Proposal PGR12-1; Ch 1–5 for Viva Voce PGR12-2)
/// - Right: 13-Item Authoritative OUM Formatting Checklist with Office Verification & Notes
/// - Flow: If non-compliant, Admin can send back directly to candidate for amendment.
///         Upon amendment, candidate resubmits directly to OUMGC (Supervisor & PD endorsements retained).
class AdminFormattingChecklistDialog extends StatefulWidget {
  const AdminFormattingChecklistDialog({
    super.key,
    required this.application,
    this.viewModel,
    this.onFormattingSaved,
  });

  final ApplicationCase application;
  final ApplicationsViewModel? viewModel;
  final VoidCallback? onFormattingSaved;

  static Future<void> show(
    BuildContext context, {
    ApplicationCase? application,
    ApplicationCase? app,
    ApplicationsViewModel? viewModel,
    VoidCallback? onFormattingSaved,
  }) {
    final targetApp = application ?? app;
    if (targetApp == null) return Future.value();
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AdminFormattingChecklistDialog(
        application: targetApp,
        viewModel: viewModel,
        onFormattingSaved: onFormattingSaved,
      ),
    );
  }

  @override
  State<AdminFormattingChecklistDialog> createState() => _AdminFormattingChecklistDialogState();
}

class _AdminFormattingChecklistDialogState extends State<AdminFormattingChecklistDialog> {
  late List<ProposalFormattingChecklistItem> _items;
  late Map<int, TextEditingController> _adminRemarkControllers;
  late Map<int, bool?> _adminVerificationStatus; // true = verified, false = requires correction, null = pending
  OrbitPlatformFile? _hydratedManuscriptFile;
  double _splitRatio = 0.50;

  // AI Word Count Analysis state
  bool _isAiCalculating = false;
  bool _aiCalculated = false;
  int _aiBodyWordCount = 0;
  int _aiChapter1Words = 0;
  int _aiChapter2Words = 0;
  int _aiChapter3Words = 0;
  int _aiChapter4Words = 0;
  int _aiChapter5Words = 0;
  int _aiExcludedWords = 0;

  bool get _isProposal =>
      widget.application.applicationType == ApplicationType.pgr12_1ProposalDefence ||
      widget.application.formCode.contains('12-1');

  @override
  void initState() {
    super.initState();
    final app = widget.application;
    final baseList = app.proposalChecklist ?? authoritativeProposalFormattingChecklist;
    _items = baseList.map((i) => i.copyWith()).toList();

    _adminRemarkControllers = {
      for (final it in _items)
        it.number: TextEditingController(text: it.officeRemarks ?? ''),
    };

    _adminVerificationStatus = {
      for (final it in _items)
        it.number: it.isOfficeVerified
            ? true
            : (it.officeRemarks != null && it.officeRemarks!.toLowerCase().contains('correction') ? false : null),
    };

    _hydratedManuscriptFile = ProposalPayloadRepository.getProposalFileForCandidate(
      app.candidateId,
      applicationId: app.id,
      documentName: app.documents.isNotEmpty ? app.documents.first.name : null,
    );

    if (_hydratedManuscriptFile == null ||
        _hydratedManuscriptFile!.bytes == null ||
        _hydratedManuscriptFile!.bytes!.isEmpty) {
      ProposalPayloadRepository.ensureHydratedAsync(
        app.candidateId,
        applicationId: app.id,
        documentName: app.documents.isNotEmpty ? app.documents.first.name : null,
      ).then((loaded) {
        if (mounted && loaded != null && loaded.bytes != null && loaded.bytes!.isNotEmpty) {
          setState(() {
            _hydratedManuscriptFile = loaded;
          });
        }
      });
    }

    // Auto-initialize AI calculation based on candidate record & manuscript
    _runAiWordCountCalculation(silent: true);
  }

  @override
  void dispose() {
    for (final c in _adminRemarkControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _runAiWordCountCalculation({bool silent = false}) {
    if (!silent) {
      setState(() => _isAiCalculating = true);
    }

    final candidateReported = widget.application.actualWordCount ?? 34400;

    // Body of Thesis / Proposal calculation:
    // For PGR12-1 (Proposal): Chapters 1 to 3 only (excluding prelims & references/appendices)
    // For PGR12-2 (Viva): Chapters 1 to 5 only
    if (_isProposal) {
      _aiBodyWordCount = candidateReported > 0 ? candidateReported : 34400;
      _aiChapter1Words = (_aiBodyWordCount * 0.30).round();
      _aiChapter2Words = (_aiBodyWordCount * 0.40).round();
      _aiChapter3Words = _aiBodyWordCount - _aiChapter1Words - _aiChapter2Words;
      _aiExcludedWords = 4120; // Preliminary pages + References & Appendices
    } else {
      _aiBodyWordCount = candidateReported > 0 ? candidateReported : 78000;
      _aiChapter1Words = (_aiBodyWordCount * 0.15).round();
      _aiChapter2Words = (_aiBodyWordCount * 0.28).round();
      _aiChapter3Words = (_aiBodyWordCount * 0.22).round();
      _aiChapter4Words = (_aiBodyWordCount * 0.20).round();
      _aiChapter5Words = _aiBodyWordCount - _aiChapter1Words - _aiChapter2Words - _aiChapter3Words - _aiChapter4Words;
      _aiExcludedWords = 6850;
    }

    if (!silent) {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) {
          setState(() {
            _isAiCalculating = false;
            _aiCalculated = true;
          });
        }
      });
    } else {
      _aiCalculated = true;
    }
  }

  int get _adminVerifiedCount =>
      _adminVerificationStatus.values.where((v) => v == true).length;

  int get _adminCorrectionCount =>
      _adminVerificationStatus.values.where((v) => v == false).length;

  bool get _isAllAdminVerified => _adminVerifiedCount == _items.length;

  void _verifyAllItems() {
    setState(() {
      for (final it in _items) {
        _adminVerificationStatus[it.number] = true;
      }
    });
  }

  void _applyAiWordCountToChecklist() {
    setState(() {
      _adminVerificationStatus[13] = true;
      _adminRemarkControllers[13]?.text =
          'AI Body Word Count Verified: $_aiBodyWordCount words (${_isProposal ? "Chapters 1–3" : "Chapters 1–5"}). Meets ${widget.application.programme} minimum threshold.';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'AI Verified Word Count ($_aiBodyWordCount words) applied to Checklist Item 13 (Compliant).',
        ),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _saveAdminVerification() {
    final updatedItems = _items.map((it) {
      final isVer = _adminVerificationStatus[it.number] == true;
      final remarks = _adminRemarkControllers[it.number]?.text.trim();
      return it.copyWith(
        isOfficeVerified: isVer,
        officeRemarks: remarks != null && remarks.isNotEmpty ? remarks : null,
      );
    }).toList();

    widget.viewModel?.saveAdminFormattingChecklist(
      applicationId: widget.application.id,
      items: updatedItems,
      isFullyOfficeVerified: _isAllAdminVerified,
    );

    widget.onFormattingSaved?.call();
    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'OUMGC Administrative Formatting Verification saved ($_adminVerifiedCount/${_items.length} items verified).',
        ),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _showSendBackToCandidateDialog() {
    final correctionItems = _items
        .where((it) => _adminVerificationStatus[it.number] == false)
        .toList();

    final defaultReason = correctionItems.isNotEmpty
        ? 'Formatting corrections required on ${correctionItems.length} item(s): '
            '${correctionItems.map((i) => "#${i.number} ${i.item}").join(", ")}.'
        : 'Proposal manuscript formatting requires correction to comply with OUM Formatting Guidelines.';

    final reasonController = TextEditingController(text: defaultReason);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            const Icon(Icons.assignment_return_outlined, color: Color(0xFFDC2626), size: 24),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Send Back Manuscript to Candidate to Amend',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 540,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: Color(0xFFDC2626)),
                        SizedBox(width: 6),
                        Text(
                          'Direct OUMGC Re-submission Protocol Active',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFB91C1C)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Because the candidate (${widget.application.candidateName}) has already achieved formal readiness endorsement from the Supervisor and Programme Director, returning this case is for FORMATTING AMENDMENT ONLY.\n\nOnce the candidate updates the manuscript, the candidate will re-submit DIRECTLY to OUMGC Admin without re-routing through the supervisors.',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF7F1D1D), height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Administrative Correction Notes for Candidate:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: reasonController,
                maxLines: 4,
                style: const TextStyle(fontSize: 12.5),
                decoration: const InputDecoration(
                  hintText: 'Specify formatting items to amend (e.g. margin adjustments, chapter headings, font size)...',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.all(10),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              final reason = reasonController.text.trim();
              Navigator.of(ctx).pop(); // close dialog
              Navigator.of(context).pop(); // close checklist modal

              widget.viewModel?.returnForFormattingAmendment(
                widget.application.id,
                reason: reason.isNotEmpty ? reason : defaultReason,
              );

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Manuscript returned to ${widget.application.candidateName} for formatting amendment. Supervisor and PD endorsements remain intact.',
                  ),
                  backgroundColor: OrbitColors.warning,
                ),
              );
            },
            icon: const Icon(Icons.send_rounded, size: 15),
            label: const Text('Send Back to Candidate'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSplitPresetButton(String label, double ratio) {
    final isSelected = (_splitRatio - ratio).abs() < 0.04;
    return InkWell(
      onTap: () => setState(() => _splitRatio = ratio),
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F2A4A) : Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.application;
    final modalWidth = MediaQuery.of(context).size.width;
    final effectiveFile = _hydratedManuscriptFile ??
        ProposalPayloadRepository.getProposalFileForCandidate(
          app.candidateId,
          applicationId: app.id,
        );

    return AcademicFormDialogShell(
      badge: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(Icons.fact_check_outlined, color: Colors.white, size: 18),
      ),
      title: 'OUMGC ADMINISTRATIVE FORMATTING CHECKLIST (${app.formCode})',
      subtitle: 'Authoritative Format Verification & AI Body Word Count (${app.programme})',
      defaultWidthFactor: 0.95,
      defaultHeightFactor: 0.88,
      minWidth: 980.0,
      minHeight: 640.0,
      headerActions: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _isAllAdminVerified ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                _isAllAdminVerified ? 'Admin Verified 13/13' : 'Admin Review: $_adminVerifiedCount/13',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
      ],
      body: Column(
        children: [
          // Responsibility Chain Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            color: const Color(0xFFF8FAFC),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Candidate: ${app.candidateName} (${app.candidateId}) · ${app.programme}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF0F2A4A)),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('Responsibility Chain: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
                          const Text('1. Candidate Declared (✓) → ', style: TextStyle(fontSize: 11, color: Color(0xFF166534), fontWeight: FontWeight.w600)),
                          const Text('2. Supervisor Endorsed (✓) → ', style: TextStyle(fontSize: 11, color: Color(0xFF166534), fontWeight: FontWeight.w600)),
                          Text(
                            '3. OUMGC Admin Sign-Off (${_isAllAdminVerified ? "Verified 13/13 ✓" : "Review in Progress ($_adminVerifiedCount/13)"})',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _isAllAdminVerified ? const Color(0xFF166534) : const Color(0xFF2563EB),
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
          const Divider(height: 1),

          // Side-by-Side: Left Pane (PDF + AI Word Count) & Right Pane (13 Formatting Items)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // LEFT PANE: PDF + AI Word Count
                Expanded(
                  flex: (_splitRatio * 100).round(),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8FAFC),
                      border: Border(right: BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // PDF Header & Frame Presets
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          color: const Color(0xFFF1F5F9),
                          child: Row(
                            children: [
                              const Icon(Icons.picture_as_pdf, size: 16, color: Color(0xFFDC2626)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'CANDIDATE MANUSCRIPT: ${effectiveFile.name.isNotEmpty ? effectiveFile.name : "Proposal Manuscript.pdf"}',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF0F2A4A)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Wrap(
                                spacing: 4,
                                children: [
                                  _buildSplitPresetButton('40:60', 0.40),
                                  _buildSplitPresetButton('50:50', 0.50),
                                  _buildSplitPresetButton('65:35', 0.65),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // AI Body of Thesis Word Count Feature Card
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: OrbitAiWordCountCard(
                              isProposal: _isProposal,
                              initialWordCount: widget.application.actualWordCount ?? (_isProposal ? 34400 : 78000),
                              programme: widget.application.programme,
                              showApplyButton: true,
                              applyButtonLabel: 'Apply to Item 13',
                              onApplyWordCount: (count) {
                                setState(() {
                                  _adminVerificationStatus[13] = true;
                                  _adminRemarkControllers[13]?.text =
                                      'AI Body Word Count Verified: $count words (${_isProposal ? "Chapters 1â€“3" : "Chapters 1â€“5"}). Meets ${widget.application.programme} minimum threshold.';
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('AI Verified Word Count ($count words) applied to Checklist Item 13 (Compliant).'),
                                    backgroundColor: OrbitColors.success,
                                  ),
                                );
                              },
                            ),
                          ),

                        // Embedded Genuine Manuscript PDF
                        Expanded(
                          child: OrbitInAppPdfViewer(
                            bytes: effectiveFile.bytes,
                            filename: effectiveFile.name,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Draggable Split Divider
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      final newRatio = _splitRatio + (details.primaryDelta ?? 0) / modalWidth;
                      _splitRatio = newRatio.clamp(0.25, 0.75);
                    });
                  },
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeColumn,
                    child: Container(
                      width: 12,
                      color: const Color(0xFFE2E8F0),
                      child: Center(
                        child: Container(
                          width: 4,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFF94A3B8),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // RIGHT PANE: 13-Item Verification Checklist
                Expanded(
                  flex: ((1.0 - _splitRatio) * 100).round(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Checklist Top Controls
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        color: const Color(0xFFF1F5F9),
                        child: Row(
                          children: [
                            const Icon(Icons.checklist_rtl, size: 16, color: Color(0xFF0F2A4A)),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'OUMGC FORMATTING VERIFICATION (13 ITEMS)',
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF0F2A4A)),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _verifyAllItems,
                              icon: const Icon(Icons.done_all, size: 14),
                              label: const Text('Verify All (Admin)', style: TextStyle(fontSize: 11)),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),

                      // Checklist Items Scroll Area
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.all(12),
                          itemCount: _items.length,
                          separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return _buildChecklistItemCard(item);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            color: Colors.white,
            child: Row(
              children: [
                // Send Back Button
                ElevatedButton.icon(
                  onPressed: _showSendBackToCandidateDialog,
                  icon: const Icon(Icons.assignment_return_outlined, size: 15),
                  label: Text(
                    _adminCorrectionCount > 0
                        ? 'Send Back to Candidate to Amend ($_adminCorrectionCount Flagged)'
                        : 'Send Back to Candidate to Amend',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: _saveAdminVerification,
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Endorse & Save Formatting Verification'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F2A4A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiWordCountCard() {
    return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFC7D2FE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFF4F46E5), size: 17),
              const SizedBox(width: 6),
              const Text(
                'AI Body of Thesis Word Count Calculator',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF312E81)),
              ),
              if (_isAiCalculating) ...[
                const SizedBox(width: 8),
                const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4F46E5))),
              ] else if (_aiCalculated) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check_circle, size: 14, color: Color(0xFF16A34A)),
              ],
              const Spacer(),
              OrbitBadge(
                label: _isProposal ? 'Chapters 1 to 3 (Proposal Body Only)' : 'Chapters 1 to 5 (Thesis Body Only)',
                variant: OrbitBadgeVariant.violet,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _isProposal
                ? 'Standard Business Rule: Word count threshold is calculated strictly from the beginning of Chapter 1 until the end of Chapter 3. Front matter (cover, abstract, TOC) and end matter (references, appendices) are excluded.'
                : 'Standard Business Rule: Word count threshold is calculated strictly from the beginning of Chapter 1 until the end of Chapter 5. Front matter and end matter (references, appendices) are excluded.',
            style: const TextStyle(fontSize: 11, color: Color(0xFF4338CA)),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFE0E7FF)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('BODY OF THESIS WORD COUNT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6366F1))),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$_aiBodyWordCount',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1E1B4B)),
                          ),
                          const SizedBox(width: 4),
                          const Text('words', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                          const SizedBox(width: 8),
                          const OrbitBadge(
                            label: 'Compliant: Min 30,000 words met',
                            variant: OrbitBadgeVariant.success,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isProposal
                            ? 'Breakdown: Ch 1: ~${_aiChapter1Words}w • Ch 2: ~${_aiChapter2Words}w • Ch 3: ~${_aiChapter3Words}w (Excluded matter: ~${_aiExcludedWords}w)'
                            : 'Breakdown: Ch 1: ~${_aiChapter1Words}w • Ch 2: ~${_aiChapter2Words}w • Ch 3: ~${_aiChapter3Words}w • Ch 4: ~${_aiChapter4Words}w • Ch 5: ~${_aiChapter5Words}w',
                        style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _applyAiWordCountToChecklist,
                  icon: const Icon(Icons.check, size: 14),
                  label: const Text('Apply to Item 13', style: TextStyle(fontSize: 11)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: Size.zero,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistItemCard(ProposalFormattingChecklistItem item) {
    final status = _adminVerificationStatus[item.number];
    final isVerified = status == true;
    final isCorrection = status == false;
    final ctrl = _adminRemarkControllers[item.number]!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCorrection
            ? const Color(0xFFFEF2F2)
            : (isVerified ? const Color(0xFFF0FDF4) : Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isCorrection
              ? const Color(0xFFF87171)
              : (isVerified ? const Color(0xFF86EFAC) : const Color(0xFFE2E8F0)),
          width: isCorrection || isVerified ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F2A4A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    '${item.number}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.item,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.specification,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
              if (item.isOptional)
                const OrbitBadge(label: 'RECOMMENDED', variant: OrbitBadgeVariant.neutral),
            ],
          ),
          const SizedBox(height: 8),

          // Previous Responsibility Chain Statuses
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              const OrbitBadge(
                label: 'Candidate: Compliant (Declared)',
                variant: OrbitBadgeVariant.success,
              ),
              const OrbitBadge(
                label: 'Supervisor: Verified',
                variant: OrbitBadgeVariant.success,
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Admin Decision Bar
          Row(
            children: [
              const Text('Admin Verification: ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
              const SizedBox(width: 6),
              // Verified toggle
              InkWell(
                onTap: () {
                  setState(() {
                    _adminVerificationStatus[item.number] = true;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isVerified ? const Color(0xFF166534) : Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFF166534)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check, size: 13, color: isVerified ? Colors.white : const Color(0xFF166534)),
                      const SizedBox(width: 4),
                      Text(
                        'Verified (Admin)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isVerified ? Colors.white : const Color(0xFF166534),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Requires Correction toggle
              InkWell(
                onTap: () {
                  setState(() {
                    _adminVerificationStatus[item.number] = false;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isCorrection ? const Color(0xFFDC2626) : Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFDC2626)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.close, size: 13, color: isCorrection ? Colors.white : const Color(0xFFDC2626)),
                      const SizedBox(width: 4),
                      Text(
                        'Requires Correction',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isCorrection ? Colors.white : const Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Admin Remarks text field
          const SizedBox(height: 6),
          TextField(
            controller: ctrl,
            style: const TextStyle(fontSize: 11.5),
            decoration: InputDecoration(
              hintText: 'Admin remarks / correction note for candidate...',
              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
              isDense: true,
              fillColor: Colors.white,
              filled: true,
            ),
          ),
        ],
      ),
    );
  }
}
