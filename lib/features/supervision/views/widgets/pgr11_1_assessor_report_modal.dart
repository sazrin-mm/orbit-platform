import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/academic_report_forms.dart';

/// Interactive modal for PGR11-1 — Proposal Assessment Report (Assessor).
///
/// Implements exact form structure from `PGR11-1 assessor_report.docx.docx`:
/// - PART A: Candidate Details & Assessor Identity (Read-only)
/// - PART B: 8 Qualitative Assessment Sections
/// - Official Outcome Decision (4 official categories)
/// - Lock on submission, audit timestamp.
class Pgr11_1AssessorReportModal extends StatefulWidget {
  const Pgr11_1AssessorReportModal({
    super.key,
    required this.report,
    this.isReadOnly = false,
    this.onSubmit,
    this.onSaveDraft,
  });

  final Pgr11_1AssessorReport report;
  final bool isReadOnly;
  final ValueChanged<Pgr11_1AssessorReport>? onSubmit;
  final ValueChanged<Pgr11_1AssessorReport>? onSaveDraft;

  static Future<void> show(
    BuildContext context, {
    required Pgr11_1AssessorReport report,
    bool isReadOnly = false,
    ValueChanged<Pgr11_1AssessorReport>? onSubmit,
    ValueChanged<Pgr11_1AssessorReport>? onSaveDraft,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          width: 920,
          child: Pgr11_1AssessorReportModal(
            report: report,
            isReadOnly: isReadOnly,
            onSubmit: onSubmit,
            onSaveDraft: onSaveDraft,
          ),
        ),
      ),
    );
  }

  @override
  State<Pgr11_1AssessorReportModal> createState() => _Pgr11_1AssessorReportModalState();
}

class _Pgr11_1AssessorReportModalState extends State<Pgr11_1AssessorReportModal> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _introCtrl;
  late final TextEditingController _problemCtrl;
  late final TextEditingController _significanceCtrl;
  late final TextEditingController _definitionsCtrl;
  late final TextEditingController _literatureCtrl;
  late final TextEditingController _methodologyCtrl;
  late final TextEditingController _recommendationsCtrl;
  late Pgr11_1AssessmentResult _result;
  bool _isLocked = false;

  @override
  void initState() {
    super.initState();
    final r = widget.report;
    _titleCtrl = TextEditingController(text: r.titleFeedback.isNotEmpty ? r.titleFeedback : 'Title is concise and accurately captures the independent and dependent constructs.');
    _introCtrl = TextEditingController(text: r.introductionBackgroundFeedback.isNotEmpty ? r.introductionBackgroundFeedback : 'Context is well established with relevant contextual industry background.');
    _problemCtrl = TextEditingController(text: r.problemStatementObjectivesFeedback.isNotEmpty ? r.problemStatementObjectivesFeedback : 'Clear research gap identified; objectives are SMART and align with research questions.');
    _significanceCtrl = TextEditingController(text: r.significanceFeedback.isNotEmpty ? r.significanceFeedback : 'Practical and theoretical contributions are clearly articulated.');
    _definitionsCtrl = TextEditingController(text: r.operationalDefinitionsFeedback.isNotEmpty ? r.operationalDefinitionsFeedback : 'Operational definitions are provided for all major study variables.');
    _literatureCtrl = TextEditingController(text: r.literatureReviewFeedback.isNotEmpty ? r.literatureReviewFeedback : 'Underpinning theory is well argued with synthesis of recent empirical literature.');
    _methodologyCtrl = TextEditingController(text: r.methodologyFeedback.isNotEmpty ? r.methodologyFeedback : 'Quantitative cross-sectional survey design with PLS-SEM analysis is suitable.');
    _recommendationsCtrl = TextEditingController(text: r.recommendationsForImprovement.isNotEmpty ? r.recommendationsForImprovement : 'Minor refinements recommended for sampling frame documentation and measurement item references.');
    _result = r.result;
    _isLocked = widget.isReadOnly || r.isLocked || !r.isDraft;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _introCtrl.dispose();
    _problemCtrl.dispose();
    _significanceCtrl.dispose();
    _definitionsCtrl.dispose();
    _literatureCtrl.dispose();
    _methodologyCtrl.dispose();
    _recommendationsCtrl.dispose();
    super.dispose();
  }

  void _save(bool isFinal) {
    final r = widget.report;
    r.titleFeedback = _titleCtrl.text;
    r.introductionBackgroundFeedback = _introCtrl.text;
    r.problemStatementObjectivesFeedback = _problemCtrl.text;
    r.significanceFeedback = _significanceCtrl.text;
    r.operationalDefinitionsFeedback = _definitionsCtrl.text;
    r.literatureReviewFeedback = _literatureCtrl.text;
    r.methodologyFeedback = _methodologyCtrl.text;
    r.recommendationsForImprovement = _recommendationsCtrl.text;
    r.result = _result;
    r.isDraft = !isFinal;
    if (isFinal) {
      r.submittedAt = DateTime.now();
      r.isLocked = true;
      widget.onSubmit?.call(r);
      setState(() => _isLocked = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGR11-1 Assessor Report submitted and locked.'),
          backgroundColor: OrbitColors.success,
        ),
      );
      Navigator.of(context).pop();
    } else {
      widget.onSaveDraft?.call(r);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGR11-1 Assessor Report draft saved.'),
          backgroundColor: OrbitColors.blueHorizon,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F2A4A), Color(0xFF1E3A8A)],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF38BDF8),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'FORM PGR11-1',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF0F2A4A)),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PROPOSAL ASSESSMENT REPORT (INDIVIDUAL ASSESSOR)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text(
                      'Official Assessor Qualitative Evaluation for Proposal Defence',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white70),
              ),
            ],
          ),
        ),

        // Scrollable Body
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // PART A: Student & Assessor Info
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_pin_outlined, size: 18, color: Color(0xFF0F2A4A)),
                          const SizedBox(width: 8),
                          Text('PART A: CANDIDATE & ASSESSOR PROFILE', style: OrbitTypography.sectionTitle()),
                          const Spacer(),
                          if (_isLocked)
                            const OrbitBadge(label: 'REPORT LOCKED', variant: OrbitBadgeVariant.primary)
                          else
                            const OrbitBadge(label: 'DRAFT IN PROGRESS', variant: OrbitBadgeVariant.warning),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 24,
                        runSpacing: 10,
                        children: [
                          _buildInfoField('Candidate Name', r.candidateName),
                          _buildInfoField('Matric Number', r.candidateId),
                          _buildInfoField('Programme', r.programme),
                          _buildInfoField('Learning Centre', r.learningCentre),
                          _buildInfoField('Intake', r.intake),
                          _buildInfoField('Assessor Name', r.assessorName),
                          _buildInfoField('Affiliation', r.assessorAffiliation),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('TITLE OF RESEARCH PROPOSAL', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: OrbitColors.textMuted)),
                            const SizedBox(height: 2),
                            Text(r.researchTitle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // PART B: 8 Structured Qualitative Sections
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.edit_note_outlined, size: 18, color: Color(0xFF0F2A4A)),
                          const SizedBox(width: 8),
                          Text('PART B: QUALITATIVE ASSESSMENT SECTIONS', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildSectionInput('1. Title of Research Proposal', _titleCtrl, 'Suitability, focus, clarity of research title...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('2. Introduction & Background to the Study', _introCtrl, 'Contextual background, industry relevance, preliminary statistics...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('3. Problem Statement, Objectives & Research Questions / Hypotheses', _problemCtrl, 'Identification of research gap, conceptual clarity, alignment with questions/hypotheses...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('4. Significance of the Study', _significanceCtrl, 'Theoretical, practical, and methodological contributions...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('5. Operational Definitions of Terms', _definitionsCtrl, 'Adequacy and operationalization of key terminology...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('6. Literature Review and References', _literatureCtrl, 'Critical review of literature, underpinning theories, conceptual model, currency of references...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('7. Methodology', _methodologyCtrl, 'Research design, sampling strategy, instrumentation, validity/reliability, data analysis tools...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('8. Recommendations for Improvement', _recommendationsCtrl, 'Specific guidance, recommended amendments, corrections to be addressed...'),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // RESULT & RECOMMENDATION SECTION
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.gavel_outlined, size: 18, color: Color(0xFF0F2A4A)),
                          const SizedBox(width: 8),
                          Text('ASSESSMENT RESULT & RECOMMENDATION', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Based on the proposal document and defense performance, the assessor recommends:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 10),
                      ...Pgr11_1AssessmentResult.values.map((res) {
                        final isSelected = _result == res;
                        return InkWell(
                          onTap: _isLocked ? null : () => setState(() => _result = res),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF0F2A4A).withValues(alpha: 0.05) : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFFE2E8F0),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Radio<Pgr11_1AssessmentResult>(
                                  value: res,
                                  groupValue: _result,
                                  onChanged: _isLocked ? null : (val) {
                                    if (val != null) setState(() => _result = val);
                                  },
                                  activeColor: const Color(0xFF0F2A4A),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        res.label,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                          color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF1E293B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        res.notes,
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.3),
                                      ),
                                    ],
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
              ],
            ),
          ),
        ),

        // Footer
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Row(
            children: [
              if (widget.isReadOnly)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: const Text(
                    'READ-ONLY INSPECTION (VIEW ONLY)',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                  ),
                )
              else if (r.submittedAt != null)
                Text(
                  'Submitted: ${r.submittedAt!.toLocal().toString().substring(0, 16)} · Form Locked',
                  style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
              const SizedBox(width: 8),
              if (!_isLocked) ...[
                OutlinedButton.icon(
                  onPressed: () => _save(false),
                  icon: const Icon(Icons.save_outlined, size: 16),
                  label: const Text('Save Draft'),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _save(true),
                  icon: const Icon(Icons.lock_outline, size: 16),
                  label: const Text('Submit Official PGR11-1 Assessor Report'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F2A4A),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoField(String label, String value) {
    return SizedBox(
      width: 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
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
          enabled: !_isLocked,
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
