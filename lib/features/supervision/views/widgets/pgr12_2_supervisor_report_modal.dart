import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/academic_form_dialog_shell.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/academic_report_forms.dart';

/// Interactive modal for PGR12-2 — Supervisor Report (Thesis/Dissertation for Viva Voce).
///
/// Implements exact form structure from `PGR12-2 supervisor_viva.docx.docx` and
/// `Dissertation Format Checklist.docx`:
/// - PART A: Student's Background Information & Thesis Title (Read-only)
/// - VIVA SUBMISSION REQUIREMENTS & READINESS EVIDENCE:
///     1. Full Thesis manuscript (Chapters 1–5)
///     2. Turnitin Similarity Report (LC-generated, <=30% threshold, supervisor confirmation)
///     3. Thesis Formatting Checklist (15 authoritative items, supervisor verification)
/// - PART B: Supervisor Comprehensive Report with 7 structured sections
/// - 3 Official Viva Readiness Certifications
/// - Strict Submission Gate (all 8 prerequisites enforced before Certify & Submit)
/// - Save Draft & Final Certification with digital signature and timestamp
///
/// NOTE: Supervisor has ZERO examiner nominations in PGR12-2 (examiners are appointed via PGC governance).
class Pgr12_2SupervisorReportModal extends StatefulWidget {
  const Pgr12_2SupervisorReportModal({
    super.key,
    required this.report,
    this.onSubmit,
    this.onSaveDraft,
    this.isReadOnly = false,
  });

  final Pgr12_2SupervisorReport report;
  final ValueChanged<Pgr12_2SupervisorReport>? onSubmit;
  final ValueChanged<Pgr12_2SupervisorReport>? onSaveDraft;
  final bool isReadOnly;

  static Future<void> show(
    BuildContext context, {
    required Pgr12_2SupervisorReport report,
    ValueChanged<Pgr12_2SupervisorReport>? onSubmit,
    ValueChanged<Pgr12_2SupervisorReport>? onSaveDraft,
    bool isReadOnly = false,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Pgr12_2SupervisorReportModal(
        report: report,
        onSubmit: onSubmit,
        onSaveDraft: onSaveDraft,
        isReadOnly: isReadOnly,
      ),
    );
  }

  @override
  State<Pgr12_2SupervisorReportModal> createState() => _Pgr12_2SupervisorReportModalState();
}

class _Pgr12_2SupervisorReportModalState extends State<Pgr12_2SupervisorReportModal> {
  late final TextEditingController _overallCtrl;
  late final TextEditingController _problemCtrl;
  late final TextEditingController _litCtrl;
  late final TextEditingController _methodCtrl;
  late final TextEditingController _findingsCtrl;
  late final TextEditingController _presCtrl;
  late final TextEditingController _otherCtrl;
  late Pgr12_2ReadinessCertification _certification;

  // Viva Submission Evidence State
  late bool _isTurnitinConfirmed;
  late bool _isFormattingChecklistVerified;
  late DateTime? _formattingChecklistVerifiedAt;
  late String? _formattingChecklistVerifiedBy;

  bool _isSubmitted = false;

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    final isReadOnly = widget.isReadOnly || !widget.report.isDraft;
    _overallCtrl = TextEditingController(
      text: (isReadOnly || widget.report.overallAssessment.isNotEmpty)
          ? widget.report.overallAssessment
          : 'The doctoral thesis demonstrates substantial research scope, theoretical depth, and original contribution to knowledge.',
    );
    _problemCtrl = TextEditingController(
      text: (isReadOnly || widget.report.problemStatementObjectives.isNotEmpty)
          ? widget.report.problemStatementObjectives
          : 'The research problem is rigorously framed and aligned seamlessly with the research objectives and hypotheses.',
    );
    _litCtrl = TextEditingController(
      text: (isReadOnly || widget.report.literatureReview.isNotEmpty)
          ? widget.report.literatureReview
          : 'The literature review presents a comprehensive, up-to-date critical synthesis of foundational and current literature.',
    );
    _methodCtrl = TextEditingController(
      text: (isReadOnly || widget.report.methodology.isNotEmpty)
          ? widget.report.methodology
          : 'The methodology is highly rigorous, with validated instruments, systematic data collection, and robust statistical/thematic analysis.',
    );
    _findingsCtrl = TextEditingController(
      text: (isReadOnly || widget.report.findingsAndDiscussion.isNotEmpty)
          ? widget.report.findingsAndDiscussion
          : 'Findings provide accurate, adequate interpretation with meaningful discussion of theoretical and practical implications.',
    );
    _presCtrl = TextEditingController(
      text: (isReadOnly || widget.report.overallPresentation.isNotEmpty)
          ? widget.report.overallPresentation
          : 'The thesis is well-structured, formatted according to OUM Thesis Guidelines, and adheres to APA referencing.',
    );
    _otherCtrl = TextEditingController(
      text: (isReadOnly || widget.report.otherComments.isNotEmpty)
          ? widget.report.otherComments
          : 'Candidate has demonstrated exemplary dedication and scholarly maturity throughout candidature.',
    );

    _overallCtrl.addListener(_onFieldChanged);
    _problemCtrl.addListener(_onFieldChanged);
    _litCtrl.addListener(_onFieldChanged);
    _methodCtrl.addListener(_onFieldChanged);
    _findingsCtrl.addListener(_onFieldChanged);
    _presCtrl.addListener(_onFieldChanged);
    _otherCtrl.addListener(_onFieldChanged);

    _certification = widget.report.certification;
    _isSubmitted = !widget.report.isDraft;

    _isTurnitinConfirmed = widget.report.isSupervisorTurnitinConfirmed;
    _isFormattingChecklistVerified = widget.report.isFormattingChecklistVerifiedBySupervisor;
    _formattingChecklistVerifiedAt = widget.report.formattingChecklistVerifiedAt;
    _formattingChecklistVerifiedBy = widget.report.formattingChecklistVerifiedBy;
  }

  @override
  void dispose() {
    _overallCtrl.removeListener(_onFieldChanged);
    _problemCtrl.removeListener(_onFieldChanged);
    _litCtrl.removeListener(_onFieldChanged);
    _methodCtrl.removeListener(_onFieldChanged);
    _findingsCtrl.removeListener(_onFieldChanged);
    _presCtrl.removeListener(_onFieldChanged);
    _otherCtrl.removeListener(_onFieldChanged);

    _overallCtrl.dispose();
    _problemCtrl.dispose();
    _litCtrl.dispose();
    _methodCtrl.dispose();
    _findingsCtrl.dispose();
    _presCtrl.dispose();
    _otherCtrl.dispose();
    super.dispose();
  }

  bool get _effectiveReadOnly => widget.isReadOnly || _isSubmitted;

  List<String> _getIncompletePrerequisites() {
    final r = widget.report;
    final List<String> missing = [];
    if (!r.isThesisSubmitted || r.thesisDocumentName.trim().isEmpty) {
      missing.add('Full thesis / dissertation must be submitted.');
    }
    if (r.turnitinReportName.trim().isEmpty) {
      missing.add('Turnitin Similarity Report must be attached.');
    }
    if (!r.isTurnitinCompliant) {
      missing.add('Turnitin similarity index (${r.turnitinSimilarityScore.toStringAsFixed(1)}%) exceeds the University 30% threshold.');
    }
    if (!_isTurnitinConfirmed) {
      missing.add('Supervisor Turnitin similarity review confirmation required.');
    }
    if (!r.isFormattingChecklistCompletedByCandidate) {
      missing.add('Thesis Formatting Checklist must be completed by candidate.');
    }
    if (!r.isFormattingChecklistVerifiedBySupervisor || !r.areAllChecklistItemsVerified) {
      missing.add('Thesis Formatting Checklist must be fully verified and endorsed by Supervisor (all 15 items verified).');
    }
    if (r.candidateActualWordCount == null || r.candidateActualWordCount! <= 0) {
      missing.add('Actual Word Count Required: Candidate has not recorded Actual Word Count.');
    }
    if (_overallCtrl.text.trim().isEmpty ||
        _problemCtrl.text.trim().isEmpty ||
        _litCtrl.text.trim().isEmpty ||
        _methodCtrl.text.trim().isEmpty ||
        _findingsCtrl.text.trim().isEmpty ||
        _presCtrl.text.trim().isEmpty ||
        _otherCtrl.text.trim().isEmpty) {
      missing.add('All 7 qualitative assessment sections in Part B must be completed.');
    }
    return missing;
  }

  bool get _canSubmit => _getIncompletePrerequisites().isEmpty;

  void _save(bool isFinal) {
    if (_effectiveReadOnly) return;
    if (isFinal && !_canSubmit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot submit: Please fulfill all mandatory Viva submission prerequisites.'),
          backgroundColor: OrbitColors.critical,
        ),
      );
      return;
    }

    widget.report.overallAssessment = _overallCtrl.text;
    widget.report.problemStatementObjectives = _problemCtrl.text;
    widget.report.literatureReview = _litCtrl.text;
    widget.report.methodology = _methodCtrl.text;
    widget.report.findingsAndDiscussion = _findingsCtrl.text;
    widget.report.overallPresentation = _presCtrl.text;
    widget.report.otherComments = _otherCtrl.text;
    widget.report.certification = _certification;
    widget.report.isSupervisorTurnitinConfirmed = _isTurnitinConfirmed;
    widget.report.isFormattingChecklistVerifiedBySupervisor = _isFormattingChecklistVerified;
    widget.report.formattingChecklistVerifiedAt = _formattingChecklistVerifiedAt;
    widget.report.formattingChecklistVerifiedBy = _formattingChecklistVerifiedBy;
    widget.report.isDraft = !isFinal;

    if (isFinal) {
      widget.report.submittedAt = DateTime.now();
      widget.report.digitalSignature = 'Verified by ${widget.report.supervisorName} (${widget.report.supervisorAffiliation})';
      widget.onSubmit?.call(widget.report);
      setState(() => _isSubmitted = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGR12-2 Supervisor Report formally certified and submitted for Viva Voce examination staging.'),
          backgroundColor: OrbitColors.success,
        ),
      );
      Navigator.of(context).pop();
    } else {
      widget.onSaveDraft?.call(widget.report);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGR12-2 Supervisor Report draft saved successfully.'),
          backgroundColor: OrbitColors.blueHorizon,
        ),
      );
    }
  }

  void _showFormattingChecklistDialog() {
    showDialog(
      context: context,
      builder: (ctx) => _ThesisFormattingChecklistDialog(
        report: widget.report,
        isVerified: _isFormattingChecklistVerified,
        verifiedAt: _formattingChecklistVerifiedAt,
        verifiedBy: _formattingChecklistVerifiedBy,
        isSubmitted: _effectiveReadOnly,
        onVerify: (updatedItems) {
          setState(() {
            widget.report.formattingChecklistItems = updatedItems;
            _isFormattingChecklistVerified = true;
            _formattingChecklistVerifiedAt = DateTime.now();
            _formattingChecklistVerifiedBy = widget.report.supervisorName;
            widget.report.isFormattingChecklistVerifiedBySupervisor = true;
            widget.report.formattingChecklistVerifiedAt = _formattingChecklistVerifiedAt;
            widget.report.formattingChecklistVerifiedBy = _formattingChecklistVerifiedBy;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Thesis Formatting Checklist (15/15 items) verified and endorsed by ${widget.report.supervisorName}.'),
              backgroundColor: OrbitColors.success,
            ),
          );
        },
        onItemsUpdated: (updatedItems) {
          setState(() {
            widget.report.formattingChecklistItems = updatedItems;
            if (!widget.report.areAllChecklistItemsVerified) {
              _isFormattingChecklistVerified = false;
              _formattingChecklistVerifiedAt = null;
              _formattingChecklistVerifiedBy = null;
              widget.report.isFormattingChecklistVerifiedBySupervisor = false;
              widget.report.formattingChecklistVerifiedAt = null;
              widget.report.formattingChecklistVerifiedBy = null;
            }
          });
        },
      ),
    );
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Pending';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final incomplete = _getIncompletePrerequisites();
    final candidateDeclaredCount = r.formattingChecklistItems.where((i) => i.isCandidateCompliant).length;

    return AcademicFormDialogShell(
      badge: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF00C7B5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'FORM PGR12-2',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF091E42)),
        ),
      ),
      title: 'SUPERVISOR’S REPORT (THESIS / DISSERTATION FOR VIVA VOCE)',
      subtitle: widget.isReadOnly
          ? 'Read-Only Viewer · Official Academic Supervisor Endorsement for Doctoral Viva Voce Examination'
          : 'Official Academic Supervisor Endorsement for Doctoral Viva Voce Examination',
      bodyBuilder: (context, constraints) {
        final modalWidth = constraints.maxWidth;
        final int columns = modalWidth >= 1200
            ? 4
            : (modalWidth >= 900 ? 3 : (modalWidth >= 600 ? 2 : 1));
        final double fieldWidth = columns == 1
            ? double.infinity
            : ((modalWidth - 48 - ((columns - 1) * 16)) / columns).clamp(180.0, 360.0);

        // SelectionArea is provided by AcademicFormDialogShell — do NOT nest a second one
        // (nested SelectionArea causes conflicting SelectionRegistrar and prevents text selection)
        return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // PART A: Candidate Background
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.badge_outlined, size: 18, color: Color(0xFF0F2A4A)),
                          const SizedBox(width: 8),
                          Expanded(child: Text('PART A: CANDIDATE INFORMATION', style: OrbitTypography.sectionTitle())),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        children: [
                          _buildInfoField('Candidate Name', r.candidateName, width: fieldWidth),
                          _buildInfoField('Matric Number', r.candidateId, width: fieldWidth),
                          _buildInfoField('Programme', r.programme, width: fieldWidth),
                          _buildInfoField('Learning Centre', r.learningCentre, width: fieldWidth),
                          _buildInfoField('IC / Passport', r.icPassportNumber, width: fieldWidth),
                          _buildInfoField(
                            'Intake / Semester',
                            (r.intake != null && r.currentSemester != null)
                                ? '${r.intake} (${r.currentSemester})'
                                : (r.intake ?? r.currentSemester),
                            width: fieldWidth,
                          ),
                          _buildInfoField('Supervisor', r.supervisorName, width: fieldWidth),
                          _buildInfoField('OUM Faculty Association', r.supervisorAffiliation, width: fieldWidth),
                          _buildInfoField('Submission Cycle / Version', 'Version ${r.resubmissionVersion}', width: fieldWidth),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SelectableText('THESIS / DISSERTATION TITLE', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: OrbitColors.textMuted)),
                            const SizedBox(height: 2),
                            SelectableText(r.researchTitle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: OrbitSpacing.lg),

              // VIVA SUBMISSION REQUIREMENTS & READINESS EVIDENCE
              OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.fact_check_outlined, size: 18, color: Color(0xFF0F2A4A)),
                        const SizedBox(width: 8),
                        Expanded(child: Text('VIVA SUBMISSION REQUIREMENTS & READINESS EVIDENCE', style: OrbitTypography.sectionTitle())),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Authoritative Viva Voce dossier submission items and prerequisite compliance verification.',
                      style: TextStyle(fontSize: 12, color: OrbitColors.textMuted),
                    ),
                    const SizedBox(height: 16),

                    // Item A: Full Thesis Manuscript
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: modalWidth >= 800
                          ? Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(Icons.menu_book_rounded, size: 20, color: Color(0xFF2563EB)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Full Thesis / Dissertation',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${r.thesisDocumentName} · Complete Examination Copy',
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                      ),
                                    ],
                                  ),
                                ),
                                OrbitBadge(
                                  label: r.isThesisSubmitted ? 'Submitted' : 'Missing',
                                  variant: r.isThesisSubmitted ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                                ),
                                const SizedBox(width: 12),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Viewing candidate thesis manuscript: ${r.thesisDocumentName}'),
                                        backgroundColor: const Color(0xFF0F2A4A),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.visibility_outlined, size: 16),
                                  label: const Text('View Thesis'),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEFF6FF),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Icon(Icons.menu_book_rounded, size: 20, color: Color(0xFF2563EB)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Full Thesis / Dissertation',
                                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${r.thesisDocumentName} · Complete Examination Copy',
                                            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    OrbitBadge(
                                      label: r.isThesisSubmitted ? 'Submitted' : 'Missing',
                                      variant: r.isThesisSubmitted ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Viewing candidate thesis manuscript: ${r.thesisDocumentName}'),
                                            backgroundColor: const Color(0xFF0F2A4A),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.visibility_outlined, size: 16),
                                      label: const Text('View Thesis'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),

                    const SizedBox(height: 12),

                    // Item B: Turnitin Similarity Report
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          modalWidth >= 920
                              ? Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFAF5FF),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Icon(Icons.analytics_outlined, size: 20, color: Color(0xFF7E22CE)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Turnitin Similarity Report',
                                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${r.turnitinReportName} · Generated by ${r.turnitinGeneratingLearningCentre}',
                                            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEEF2F6),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'Similarity: ${r.turnitinSimilarityScore.toStringAsFixed(0)}% (Threshold: ≤30%)',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OrbitBadge(
                                      label: r.isTurnitinCompliant ? 'COMPLIANT' : 'ACTION REQUIRED',
                                      variant: r.isTurnitinCompliant ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                                    ),
                                    const SizedBox(width: 12),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Viewing Turnitin Similarity Report: ${r.turnitinReportName} (${r.turnitinSimilarityScore.toStringAsFixed(0)}%)'),
                                            backgroundColor: const Color(0xFF0F2A4A),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.visibility_outlined, size: 16),
                                      label: const Text('View Report'),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFAF5FF),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Icon(Icons.analytics_outlined, size: 20, color: Color(0xFF7E22CE)),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Turnitin Similarity Report',
                                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${r.turnitinReportName} · Generated by ${r.turnitinGeneratingLearningCentre}',
                                                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEEF2F6),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Similarity: ${r.turnitinSimilarityScore.toStringAsFixed(0)}% (Threshold: ≤30%)',
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                          ),
                                        ),
                                        OrbitBadge(
                                          label: r.isTurnitinCompliant ? 'COMPLIANT' : 'ACTION REQUIRED',
                                          variant: r.isTurnitinCompliant ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text('Viewing Turnitin Similarity Report: ${r.turnitinReportName} (${r.turnitinSimilarityScore.toStringAsFixed(0)}%)'),
                                                backgroundColor: const Color(0xFF0F2A4A),
                                              ),
                                            );
                                          },
                                          icon: const Icon(Icons.visibility_outlined, size: 16),
                                          label: const Text('View Report'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),

                          const SizedBox(height: 12),

                          // Supervisor Turnitin Confirmation Box
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _isTurnitinConfirmed ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _isTurnitinConfirmed ? const Color(0xFF86EFAC) : const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Checkbox(
                                      value: _isTurnitinConfirmed,
                                      onChanged: _effectiveReadOnly
                                          ? null
                                          : (v) {
                                              setState(() {
                                                _isTurnitinConfirmed = v ?? false;
                                              });
                                            },
                                      activeColor: const Color(0xFF0F2A4A),
                                    ),
                                    const SizedBox(width: 6),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Turnitin Similarity Confirmation',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF0F2A4A),
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            'I confirm that I have reviewed the Turnitin Similarity Report submitted with this thesis and that the reported overall similarity index does not exceed the University\'s permitted threshold of 30%.',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              height: 1.4,
                                              color: Color(0xFF334155),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.info_outline, size: 14, color: Color(0xFF64748B)),
                                      SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Responsibility Note: Learning Centre generates the Turnitin report. Candidate submits it with the viva package. Supervisor reviews compliance and does not generate or independently authenticate the report.',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontStyle: FontStyle.italic,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Item C: Thesis Formatting Checklist
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          modalWidth >= 920
                              ? Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE0F2FE),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Icon(Icons.format_list_bulleted_rounded, size: 20, color: Color(0xFF0284C7)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Thesis Formatting Checklist (For PhD & Doctorate ONLY)',
                                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${r.formattingChecklistDocumentName} · 15 Authoritative Format Items',
                                            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    OrbitBadge(
                                      label: 'Candidate Declaration: $candidateDeclaredCount/15',
                                      variant: candidateDeclaredCount == 15
                                          ? OrbitBadgeVariant.success
                                          : OrbitBadgeVariant.warning,
                                    ),
                                    const SizedBox(width: 8),
                                    OrbitBadge(
                                      label: _isFormattingChecklistVerified ? 'Supervisor: Verified' : 'Supervisor: Pending',
                                      variant: _isFormattingChecklistVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE0F2FE),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Icon(Icons.format_list_bulleted_rounded, size: 20, color: Color(0xFF0284C7)),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Thesis Formatting Checklist (For PhD & Doctorate ONLY)',
                                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${r.formattingChecklistDocumentName} · 15 Authoritative Format Items',
                                                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        OrbitBadge(
                                          label: 'Candidate Declaration: $candidateDeclaredCount/15',
                                          variant: candidateDeclaredCount == 15
                                              ? OrbitBadgeVariant.success
                                              : OrbitBadgeVariant.warning,
                                        ),
                                        OrbitBadge(
                                          label: _isFormattingChecklistVerified ? 'Supervisor: Verified' : 'Supervisor: Pending',
                                          variant: _isFormattingChecklistVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                          const SizedBox(height: 10),
                          modalWidth >= 700
                              ? Row(
                                  children: [
                                    if (_isFormattingChecklistVerified)
                                      Expanded(
                                        child: Text(
                                          '✓ Verified by ${_formattingChecklistVerifiedBy ?? r.supervisorName} on ${_formatDate(_formattingChecklistVerifiedAt)}',
                                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF166534), fontWeight: FontWeight.w600),
                                        ),
                                      )
                                    else
                                      const Expanded(
                                        child: Text(
                                          'Verification Required: Supervisor must review and verify the candidate\'s completed 15-item formatting checklist.',
                                          style: TextStyle(fontSize: 11.5, color: Color(0xFFB45309), fontStyle: FontStyle.italic),
                                        ),
                                      ),
                                    OutlinedButton.icon(
                                      onPressed: () => _showFormattingChecklistDialog(),
                                      icon: Icon(_isFormattingChecklistVerified ? Icons.visibility_outlined : Icons.verified_outlined, size: 16),
                                      label: Text(_isFormattingChecklistVerified ? 'View Formatting Checklist' : 'Verify Formatting Checklist'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFF0F2A4A),
                                        side: const BorderSide(color: Color(0xFF0F2A4A)),
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (_isFormattingChecklistVerified)
                                      Text(
                                        '✓ Verified by ${_formattingChecklistVerifiedBy ?? r.supervisorName} on ${_formatDate(_formattingChecklistVerifiedAt)}',
                                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF166534), fontWeight: FontWeight.w600),
                                      )
                                    else
                                      const Text(
                                        'Verification Required: Supervisor must review and verify the candidate\'s completed 15-item formatting checklist.',
                                        style: TextStyle(fontSize: 11.5, color: Color(0xFFB45309), fontStyle: FontStyle.italic),
                                      ),
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                      onPressed: () => _showFormattingChecklistDialog(),
                                      icon: Icon(_isFormattingChecklistVerified ? Icons.visibility_outlined : Icons.verified_outlined, size: 16),
                                      label: Text(_isFormattingChecklistVerified ? 'View Formatting Checklist' : 'Verify Formatting Checklist'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFF0F2A4A),
                                        side: const BorderSide(color: Color(0xFF0F2A4A)),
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

              const SizedBox(height: OrbitSpacing.lg),

              // PART B: Structured Supervisor Report
              OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.rate_review_outlined, size: 18, color: Color(0xFF0F2A4A)),
                        const SizedBox(width: 8),
                        Expanded(child: Text('PART B: SUPERVISOR COMPREHENSIVE ASSESSMENT', style: OrbitTypography.sectionTitle())),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildSectionInput('1. Overall Assessment (Relevance, Scope & Depth)', _overallCtrl, 'Assessment of depth, rigor, and scholarly maturity...'),
                    const SizedBox(height: 12),
                    _buildSectionInput('2. Problem Statement, Objectives & Research Questions (Consistency & Clarity)', _problemCtrl, 'Clarity, consistency, alignment with research outcomes...'),
                    const SizedBox(height: 12),
                    _buildSectionInput('3. Literature Review (Appropriateness & Currency)', _litCtrl, 'Theoretical framework, depth of analysis, current citations...'),
                    const SizedBox(height: 12),
                    _buildSectionInput('4. Methodology (Design, Sampling, Instrumentation, Data Analysis)', _methodCtrl, 'Rigor, execution of methods, instrumentation and statistical rigor...'),
                    const SizedBox(height: 12),
                    _buildSectionInput('5. Findings and Discussion (Interpretation, Relevance to RQ, Significance)', _findingsCtrl, 'Interpretation accuracy, discussion depth, contribution to field...'),
                    const SizedBox(height: 12),
                    _buildSectionInput('6. Overall Presentation (Tables, Citations, Language, Organization)', _presCtrl, 'Formatting, structure, adherence to OUM guidelines...'),
                    const SizedBox(height: 12),
                    _buildSectionInput('7. Other Comments (Attitude, Commitment, Consultation History)', _otherCtrl, 'Candidate responsiveness, diligence, readiness for defense...'),
                  ],
                ),
              ),

              const SizedBox(height: OrbitSpacing.lg),

              // CERTIFICATION SECTION
              OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified_user_outlined, size: 18, color: Color(0xFF0F2A4A)),
                        const SizedBox(width: 8),
                        Expanded(child: Text('SUPERVISOR VIVA READINESS CERTIFICATION', style: OrbitTypography.sectionTitle())),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'I have read the thesis/dissertation and hereby certify that:',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                    ),
                    const SizedBox(height: 8),
                    ...Pgr12_2ReadinessCertification.values.map((cert) {
                      final isSelected = _certification == cert;
                      return InkWell(
                        onTap: _effectiveReadOnly ? null : () => setState(() => _certification = cert),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF0F2A4A).withValues(alpha: 0.05) : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFFE2E8F0),
                              width: isSelected ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Radio<Pgr12_2ReadinessCertification>(
                                value: cert,
                                groupValue: _certification,
                                onChanged: _effectiveReadOnly ? null : (val) {
                                  if (val != null) setState(() => _certification = val);
                                },
                                activeColor: const Color(0xFF0F2A4A),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '[Option ${cert.code}]  ${cert.label}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // Incomplete Gate Banner (if prerequisites are not satisfied)
              if (incomplete.isNotEmpty) ...[
                const SizedBox(height: OrbitSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lock_clock_outlined, size: 20, color: Color(0xFFDC2626)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Final Submission Gate Incomplete (${incomplete.length} prerequisite${incomplete.length > 1 ? "s" : ""} remaining):',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                            ),
                            const SizedBox(height: 6),
                            ...incomplete.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('• ', style: TextStyle(fontSize: 12.5, color: Color(0xFFB91C1C), fontWeight: FontWeight.bold)),
                                  Expanded(
                                    child: Text(item, style: const TextStyle(fontSize: 12, color: Color(0xFF7F1D1D))),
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
              ],
            ],
          ),
        );
      },
      footer: LayoutBuilder(
        builder: (context, fConstraints) {
          final fWidth = fConstraints.maxWidth;
          if (fWidth >= 860) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Row(
                children: [
                  if (r.submittedAt != null)
                    Expanded(
                      child: Text(
                        'Submitted: ${r.submittedAt!.toLocal().toString().substring(0, 16)} · Version ${r.resubmissionVersion} · ${r.digitalSignature ?? ""}',
                        style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 8),
                  if (!_effectiveReadOnly) ...[
                    OutlinedButton.icon(
                      onPressed: () => _save(false),
                      icon: const Icon(Icons.save_outlined, size: 16),
                      label: const Text('Save Draft'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _canSubmit ? () => _save(true) : null,
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Certify & Submit PGR12-2'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F2A4A),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFE2E8F0),
                        disabledForegroundColor: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ],
              ),
            );
          } else {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (r.submittedAt != null) ...[
                    Text(
                      'Submitted: ${r.submittedAt!.toLocal().toString().substring(0, 16)} · Version ${r.resubmissionVersion} · ${r.digitalSignature ?? ""}',
                      style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                      if (!_effectiveReadOnly) ...[
                        OutlinedButton.icon(
                          onPressed: () => _save(false),
                          icon: const Icon(Icons.save_outlined, size: 16),
                          label: const Text('Save Draft'),
                        ),
                        ElevatedButton.icon(
                          onPressed: _canSubmit ? () => _save(true) : null,
                          icon: const Icon(Icons.check_circle_outline, size: 16),
                          label: const Text('Certify & Submit PGR12-2'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F2A4A),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFE2E8F0),
                            disabledForegroundColor: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildInfoField(String label, String? value, {double? width}) {
    final hasValue = value != null && value.trim().isNotEmpty;
    final displayValue = hasValue ? value.trim() : 'Not Recorded';
    return SizedBox(
      width: width ?? 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(label, style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          SelectableText(
            displayValue,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: hasValue ? const Color(0xFF1E293B) : OrbitColors.textMuted,
              fontStyle: hasValue ? FontStyle.normal : FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionInput(String title, TextEditingController ctrl, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          enabled: !_effectiveReadOnly,
          maxLines: 3,
          style: const TextStyle(fontSize: 12.5, height: 1.4),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
      ],
    );
  }
}

/// Dialog for viewing and verifying the authoritative 15-item Thesis Formatting Checklist
class _ThesisFormattingChecklistDialog extends StatefulWidget {
  const _ThesisFormattingChecklistDialog({
    required this.report,
    required this.isVerified,
    required this.verifiedAt,
    required this.verifiedBy,
    required this.isSubmitted,
    required this.onVerify,
    this.onItemsUpdated,
  });

  final Pgr12_2SupervisorReport report;
  final bool isVerified;
  final DateTime? verifiedAt;
  final String? verifiedBy;
  final bool isSubmitted;
  final void Function(List<ThesisFormattingChecklistItem> items) onVerify;
  final void Function(List<ThesisFormattingChecklistItem> items)? onItemsUpdated;

  @override
  State<_ThesisFormattingChecklistDialog> createState() => _ThesisFormattingChecklistDialogState();
}

class _ThesisFormattingChecklistDialogState extends State<_ThesisFormattingChecklistDialog> {
  late List<ThesisFormattingChecklistItem> _items;
  late Map<int, TextEditingController> _remarkControllers;

  @override
  void initState() {
    super.initState();
    _items = widget.report.formattingChecklistItems.map((i) => i.copyWith()).toList();
    _remarkControllers = {
      for (final it in _items)
        it.number: TextEditingController(text: it.supervisorRemarks ?? ''),
    };
  }

  @override
  void dispose() {
    for (final ctrl in _remarkControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  bool get _allVerified => _items.isNotEmpty && _items.every((i) => i.isSupervisorVerified);
  int get _verifiedCount => _items.where((i) => i.isSupervisorVerified).length;
  int get _requiresCorrectionCount => _items.where((i) => i.requiresCorrection).length;

  void _updateItemStatus(ThesisFormattingChecklistItem item, SupervisorItemVerificationStatus newStatus) {
    if (widget.isSubmitted) return;
    setState(() {
      item.supervisorStatus = newStatus;
    });
    widget.onItemsUpdated?.call(_items);
  }

  void _verifyAll() {
    if (widget.isSubmitted) return;
    setState(() {
      for (final it in _items) {
        it.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
    });
    widget.onItemsUpdated?.call(_items);
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Pending';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildSupervisorStatusChip({
    required ThesisFormattingChecklistItem item,
    required SupervisorItemVerificationStatus targetStatus,
    required String label,
    required IconData icon,
    required Color activeColor,
    required Color activeBg,
    required Color activeBorder,
  }) {
    final isSelected = item.supervisorStatus == targetStatus;
    final isEnabled = !widget.isSubmitted;

    return InkWell(
      onTap: isEnabled ? () => _updateItemStatus(item, targetStatus) : null,
      borderRadius: BorderRadius.circular(4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected ? activeBorder : const Color(0xFFCBD5E1),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? icon : Icons.circle_outlined,
              size: 13,
              color: isSelected ? activeColor : const Color(0xFF64748B),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? activeColor : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AcademicFormDialogShell(
      badge: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(Icons.fact_check_outlined, color: Colors.white, size: 18),
      ),
      title: 'THESIS / DISSERTATION FORMAT CHECKLIST',
      subtitle: 'Authoritative OUM Format Checklist (For PhD & Doctorate ONLY) — 15 Items',
      defaultWidthFactor: 0.82,
      defaultHeightFactor: 0.86,
      minWidth: 700.0,
      minHeight: 550.0,
      bodyBuilder: (context, constraints) {
        final modalWidth = constraints.maxWidth;
        return Column(
          children: [
            // Status Banner with 3-Tier Digital Responsibility Chain
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: widget.isVerified ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  modalWidth >= 760
                      ? Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Candidate: ${widget.report.candidateName} (${widget.report.candidateId}) · ${widget.report.programme}',
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Document: ${widget.report.formattingChecklistDocumentName}',
                                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            if (!widget.isSubmitted)
                              OutlinedButton.icon(
                                onPressed: _verifyAll,
                                icon: const Icon(Icons.done_all, size: 14),
                                label: const Text('Verify All 15 Items', style: TextStyle(fontSize: 11.5)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF166534),
                                  side: const BorderSide(color: Color(0xFF86EFAC)),
                                  backgroundColor: const Color(0xFFF0FDF4),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                ),
                              ),
                            const SizedBox(width: 8),
                            OrbitBadge(
                              label: widget.isVerified
                                  ? 'SUPERVISOR ENDORSED'
                                  : '$_verifiedCount/15 ITEMS VERIFIED',
                              variant: widget.isVerified
                                  ? OrbitBadgeVariant.success
                                  : (_allVerified ? OrbitBadgeVariant.info : OrbitBadgeVariant.warning),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Candidate: ${widget.report.candidateName} (${widget.report.candidateId}) · ${widget.report.programme}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Document: ${widget.report.formattingChecklistDocumentName}',
                              style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (!widget.isSubmitted)
                                  OutlinedButton.icon(
                                    onPressed: _verifyAll,
                                    icon: const Icon(Icons.done_all, size: 14),
                                    label: const Text('Verify All 15 Items', style: TextStyle(fontSize: 11.5)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF166534),
                                      side: const BorderSide(color: Color(0xFF86EFAC)),
                                      backgroundColor: const Color(0xFFF0FDF4),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    ),
                                  ),
                                OrbitBadge(
                                  label: widget.isVerified
                                      ? 'SUPERVISOR ENDORSED'
                                      : '$_verifiedCount/15 ITEMS VERIFIED',
                                  variant: widget.isVerified
                                      ? OrbitBadgeVariant.success
                                      : (_allVerified ? OrbitBadgeVariant.info : OrbitBadgeVariant.warning),
                                ),
                              ],
                            ),
                          ],
                        ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.account_tree_outlined, size: 14, color: Color(0xFF0F2A4A)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('Responsibility Chain: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
                              const Text('1. Candidate Declared Compliant (✓)  →  ', style: TextStyle(fontSize: 11, color: Color(0xFF166534), fontWeight: FontWeight.w600)),
                              Text(
                                '2. Supervisor ${widget.isVerified ? "Endorsed (✓)" : (_allVerified ? "Verified (Ready to Endorse)" : "Review ($_verifiedCount/15 Verified)")}  →  ',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: widget.isVerified ? const Color(0xFF166534) : (_allVerified ? const Color(0xFF2563EB) : const Color(0xFFB45309)),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '3. Office Use Only (${widget.report.isFormattingChecklistOfficeVerified ? "Verified ✓" : "Locked / Pending OUMGC"})',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: widget.report.isFormattingChecklistOfficeVerified ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Checklist Items
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: _items.length,
                separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                itemBuilder: (ctx, index) {
                  final item = _items[index];
                  final ctrl = _remarkControllers[item.number]!;

                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: item.requiresCorrection
                          ? const Color(0xFFFFFBEB)
                          : (item.isSupervisorVerified ? const Color(0xFFF8FAFC) : Colors.white),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: item.requiresCorrection
                            ? const Color(0xFFFCD34D)
                            : (item.isSupervisorVerified ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0)),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: item.requiresCorrection
                                    ? const Color(0xFFD97706)
                                    : (item.isSupervisorVerified ? const Color(0xFF166534) : const Color(0xFF0F2A4A)),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '${item.number}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.item,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.specification,
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF475569), height: 1.3),
                                  ),
                                  if (item.number == 10) ...[
                                    const SizedBox(height: 8),
                                    Builder(
                                      builder: (context) {
                                        final req = ResearchLengthPolicy.getRequirement(
                                          programme: widget.report.programme,
                                          stage: AcademicStage.thesis,
                                          intake: widget.report.intake,
                                        );
                                        final actual = widget.report.candidateActualWordCount;
                                        final assessment = req.assess(actual);

                                        Color statusColor;
                                        Color statusBg;
                                        Color statusBorder;
                                        IconData statusIcon;

                                        switch (assessment) {
                                          case ResearchLengthAssessment.withinRange:
                                            statusColor = const Color(0xFF166534);
                                            statusBg = const Color(0xFFDCFCE7);
                                            statusBorder = const Color(0xFF86EFAC);
                                            statusIcon = Icons.check_circle_outline;
                                            break;
                                          case ResearchLengthAssessment.belowMinimum:
                                          case ResearchLengthAssessment.aboveMaximum:
                                            statusColor = const Color(0xFFB91C1C);
                                            statusBg = const Color(0xFFFEE2E2);
                                            statusBorder = const Color(0xFFFCA5A5);
                                            statusIcon = Icons.warning_amber_rounded;
                                            break;
                                          case ResearchLengthAssessment.notRecorded:
                                            statusColor = const Color(0xFFB45309);
                                            statusBg = const Color(0xFFFEF3C7);
                                            statusBorder = const Color(0xFFFCD34D);
                                            statusIcon = Icons.help_outline_rounded;
                                            break;
                                        }

                                        return Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: const Color(0xFFCBD5E1)),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  const Text(
                                                    'Required: ',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF0F2A4A),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Text(
                                                      req.formattedSpecification,
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        color: Color(0xFF334155),
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Wrap(
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                spacing: 8,
                                                runSpacing: 4,
                                                children: [
                                                  const Text(
                                                    'Actual Word Count: ',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF0F2A4A),
                                                    ),
                                                  ),
                                                  Text(
                                                    actual != null ? '$actual words' : 'Not Recorded',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w600,
                                                      color: actual != null
                                                          ? const Color(0xFF0F2A4A)
                                                          : const Color(0xFF64748B),
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: statusBg,
                                                      borderRadius: BorderRadius.circular(4),
                                                      border: Border.all(color: statusBorder),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(statusIcon, size: 12, color: statusColor),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          assessment.label,
                                                          style: TextStyle(
                                                            fontSize: 10.5,
                                                            fontWeight: FontWeight.bold,
                                                            color: statusColor,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Candidate Status Badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: const Color(0xFF86EFAC)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle, size: 12, color: Color(0xFF16A34A)),
                                  SizedBox(width: 4),
                                  Text(
                                    'Candidate: Declared Compliant',
                                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF166534)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Supervisor Per-Item Review Row
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'Supervisor Review:',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                            ),
                            _buildSupervisorStatusChip(
                              item: item,
                              targetStatus: SupervisorItemVerificationStatus.verified,
                              label: 'Verified',
                              icon: Icons.check_circle,
                              activeColor: const Color(0xFF16A34A),
                              activeBg: const Color(0xFFDCFCE7),
                              activeBorder: const Color(0xFF86EFAC),
                            ),
                            _buildSupervisorStatusChip(
                              item: item,
                              targetStatus: SupervisorItemVerificationStatus.requiresCorrection,
                              label: 'Requires Correction',
                              icon: Icons.error_outline,
                              activeColor: const Color(0xFFB45309),
                              activeBg: const Color(0xFFFEF3C7),
                              activeBorder: const Color(0xFFFCD34D),
                            ),
                            _buildSupervisorStatusChip(
                              item: item,
                              targetStatus: SupervisorItemVerificationStatus.pendingReview,
                              label: 'Pending Review',
                              icon: Icons.hourglass_empty,
                              activeColor: const Color(0xFF475569),
                              activeBg: const Color(0xFFF1F5F9),
                              activeBorder: const Color(0xFFCBD5E1),
                            ),
                            // Separate locked Office Use Only Tier
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: item.isOfficeVerified ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: item.isOfficeVerified ? const Color(0xFF93C5FD) : const Color(0xFFCBD5E1)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    item.isOfficeVerified ? Icons.verified : Icons.lock_outline,
                                    size: 11,
                                    color: item.isOfficeVerified ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.isOfficeVerified ? 'Office: Verified' : 'Office Use Only (Locked)',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: item.isOfficeVerified ? const Color(0xFF1E40AF) : const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        // Supervisor Remark input when Requires Correction is selected
                        if (item.requiresCorrection) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: ctrl,
                            enabled: !widget.isSubmitted,
                            onChanged: (val) {
                              item.supervisorRemarks = val;
                              widget.onItemsUpdated?.call(_items);
                            },
                            decoration: InputDecoration(
                              labelText: 'Supervisor Remark (Required for Correction)',
                              labelStyle: const TextStyle(fontSize: 11, color: Color(0xFFB45309), fontWeight: FontWeight.bold),
                              hintText: 'Specify exact formatting correction required for candidate...',
                              hintStyle: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              prefixIcon: const Icon(Icons.edit_note, size: 18, color: Color(0xFFB45309)),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: const BorderSide(color: Color(0xFFF59E0B)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: const BorderSide(color: Color(0xFFF59E0B)),
                              ),
                            ),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
      footer: LayoutBuilder(
        builder: (context, fConstraints) {
          final fWidth = fConstraints.maxWidth;
          final bool canEndorse = !widget.isSubmitted && _allVerified;

          Widget statusMessage() {
            if (widget.isVerified) {
              return Row(
                children: [
                  const Icon(Icons.verified, size: 16, color: Color(0xFF16A34A)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Endorsed by ${widget.verifiedBy ?? widget.report.supervisorName} on ${_formatDate(widget.verifiedAt)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF166534)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            } else if (_requiresCorrectionCount > 0) {
              return Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFFB45309)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$_requiresCorrectionCount item(s) require candidate correction · Endorsement blocked',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFFB45309), fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            } else if (!_allVerified) {
              return Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: Color(0xFF475569)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$_verifiedCount of ${_items.length} items verified · All 15 items must be Verified before endorsement',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            } else {
              return const Row(
                children: [
                  Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF16A34A)),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'All 15 items verified · Ready for official supervisor endorsement',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF166534), fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            }
          }

          if (fWidth >= 650) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Expanded(child: statusMessage()),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                  if (!widget.isSubmitted) ...[
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: canEndorse
                          ? () {
                              Navigator.of(context).pop();
                              widget.onVerify(_items);
                            }
                          : null,
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Verify & Endorse Checklist'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F2A4A),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFE2E8F0),
                        disabledForegroundColor: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ],
              ),
            );
          } else {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  statusMessage(),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                      if (!widget.isSubmitted)
                        ElevatedButton.icon(
                          onPressed: canEndorse
                              ? () {
                                  Navigator.of(context).pop();
                                  widget.onVerify(_items);
                                }
                              : null,
                          icon: const Icon(Icons.check_circle_outline, size: 16),
                          label: const Text('Verify & Endorse Checklist'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F2A4A),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFE2E8F0),
                            disabledForegroundColor: const Color(0xFF94A3B8),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          }
        },
      ),
    );
  }
}
