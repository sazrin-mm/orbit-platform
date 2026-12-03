import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/academic_report_forms.dart';

/// Interactive modal for PGR09 — Examiner's Report (Viva Voce).
///
/// Implements exact form structure from `PGR09_examiner_report.docx.docx`:
/// - PART A: Candidate Details & Examiner Identity (Read-only)
/// - PART B: 6 Qualitative Assessment Sections
/// - Official Recommendation & Grade (Excellent / Good / Satisfactory / Unsatisfactory)
/// - Version lock on submission.
class Pgr09ExaminerReportModal extends StatefulWidget {
  const Pgr09ExaminerReportModal({
    super.key,
    required this.report,
    this.isReadOnly = false,
    this.onSubmit,
    this.onSaveDraft,
  });

  final Pgr09ExaminerReport report;
  final bool isReadOnly;
  final ValueChanged<Pgr09ExaminerReport>? onSubmit;
  final ValueChanged<Pgr09ExaminerReport>? onSaveDraft;

  static Future<void> show(
    BuildContext context, {
    required Pgr09ExaminerReport report,
    bool isReadOnly = false,
    ValueChanged<Pgr09ExaminerReport>? onSubmit,
    ValueChanged<Pgr09ExaminerReport>? onSaveDraft,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          width: 920,
          child: Pgr09ExaminerReportModal(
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
  State<Pgr09ExaminerReportModal> createState() => _Pgr09ExaminerReportModalState();
}

class _Pgr09ExaminerReportModalState extends State<Pgr09ExaminerReportModal> {
  late final TextEditingController _overallCtrl;
  late final TextEditingController _problemCtrl;
  late final TextEditingController _litCtrl;
  late final TextEditingController _methodCtrl;
  late final TextEditingController _findingsCtrl;
  late final TextEditingController _presCtrl;
  late Pgr09Recommendation _recommendation;
  bool _isLocked = false;

  @override
  void initState() {
    super.initState();
    final r = widget.report;
    _overallCtrl = TextEditingController(text: r.overallAssessment.isNotEmpty ? r.overallAssessment : 'The thesis demonstrates substantial original research with clear theoretical and practical contributions to the field.');
    _problemCtrl = TextEditingController(text: r.problemStatementObjectives.isNotEmpty ? r.problemStatementObjectives : 'The problem statement is compellingly substantiated. Research objectives and research questions are congruent.');
    _litCtrl = TextEditingController(text: r.literatureReview.isNotEmpty ? r.literatureReview : 'Literature review is rigorous, synthesizing contemporary literature and establishing clear theoretical foundations.');
    _methodCtrl = TextEditingController(text: r.methodology.isNotEmpty ? r.methodology : 'Methodology is thoroughly executed with appropriate data collection and analytical procedures.');
    _findingsCtrl = TextEditingController(text: r.findingsAndDiscussion.isNotEmpty ? r.findingsAndDiscussion : 'Data analysis is sound. Discussion critically links findings back to the research objectives and existing scholarship.');
    _presCtrl = TextEditingController(text: r.overallPresentation.isNotEmpty ? r.overallPresentation : 'Academic writing style is commendable with consistent formatting and referencing.');
    _recommendation = r.recommendation;
    _isLocked = widget.isReadOnly || r.isLocked || !r.isDraft;
  }

  @override
  void dispose() {
    _overallCtrl.dispose();
    _problemCtrl.dispose();
    _litCtrl.dispose();
    _methodCtrl.dispose();
    _findingsCtrl.dispose();
    _presCtrl.dispose();
    super.dispose();
  }

  void _save(bool isFinal) {
    final r = widget.report;
    r.overallAssessment = _overallCtrl.text;
    r.problemStatementObjectives = _problemCtrl.text;
    r.literatureReview = _litCtrl.text;
    r.methodology = _methodCtrl.text;
    r.findingsAndDiscussion = _findingsCtrl.text;
    r.overallPresentation = _presCtrl.text;
    r.recommendation = _recommendation;
    r.isDraft = !isFinal;
    if (isFinal) {
      r.submittedAt = DateTime.now();
      r.isLocked = true;
      widget.onSubmit?.call(r);
      setState(() => _isLocked = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGR09 Examiner Report submitted and locked.'),
          backgroundColor: OrbitColors.success,
        ),
      );
      Navigator.of(context).pop();
    } else {
      widget.onSaveDraft?.call(r);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PGR09 Examiner Report draft saved.'),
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
              colors: [Color(0xFF1E1B4B), Color(0xFF3730A3)],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFA5B4FC),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'FORM PGR09',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF1E1B4B)),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EXAMINER\'S REPORT (VIVA VOCE / THESIS EXAMINATION)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text(
                      'Official External / Internal Examiner Report for Viva Voce Examination',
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
                // PART A: Candidate & Examiner Info
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.badge_outlined, size: 18, color: Color(0xFF1E1B4B)),
                          const SizedBox(width: 8),
                          Text('PART A: CANDIDATE & EXAMINER PROFILE', style: OrbitTypography.sectionTitle()),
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
                          _buildInfoField('Examiner Name', r.examinerName),
                          _buildInfoField('Affiliation', r.examinerAffiliation),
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
                            const Text('THESIS TITLE', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: OrbitColors.textMuted)),
                            const SizedBox(height: 2),
                            Text(r.thesisTitle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // PART B: 6 Qualitative Sections
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.rate_review_outlined, size: 18, color: Color(0xFF1E1B4B)),
                          const SizedBox(width: 8),
                          Text('PART B: QUALITATIVE ASSESSMENT SECTIONS', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildSectionInput('1. Overall Assessment (Relevance, Depth, Scope, Originality)', _overallCtrl, 'Assessment of originality, depth, and overall scholarly contribution...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('2. Problem Statement, Objectives & Research Questions', _problemCtrl, 'Clarity and articulation of research gap, alignment with questions/hypotheses...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('3. Literature Review (Theoretical Framework & Reference Currency)', _litCtrl, 'Theoretical grounding, critical synthesis, depth of coverage...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('4. Methodology (Design, Sampling, Instrumentation, Analysis Procedures)', _methodCtrl, 'Rigor of research design, instrumentation validity, data analysis tools...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('5. Findings & Discussion (Interpretation, Contribution, Synthesis)', _findingsCtrl, 'Interpretation of empirical data, alignment with objectives, discussion of contributions...'),
                      const SizedBox(height: 12),
                      _buildSectionInput('6. Overall Presentation (Academic Style, Tables, Citations, Language)', _presCtrl, 'Quality of academic writing, organizational coherence, formatting...'),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // RECOMMENDATION & OFFICIAL GRADE
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.gavel_outlined, size: 18, color: Color(0xFF1E1B4B)),
                          const SizedBox(width: 8),
                          Text('RECOMMENDATION & OFFICIAL GRADE', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Select the official thesis recommendation and corresponding grade:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 10),
                      ...Pgr09Recommendation.values.map((rec) {
                        final isSelected = _recommendation == rec;
                        return InkWell(
                          onTap: _isLocked ? null : () => setState(() => _recommendation = rec),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF3730A3).withValues(alpha: 0.05) : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF3730A3) : const Color(0xFFE2E8F0),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Radio<Pgr09Recommendation>(
                                  value: rec,
                                  groupValue: _recommendation,
                                  onChanged: _isLocked ? null : (val) {
                                    if (val != null) setState(() => _recommendation = val);
                                  },
                                  activeColor: const Color(0xFF3730A3),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              rec.label,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                                color: isSelected ? const Color(0xFF1E1B4B) : const Color(0xFF1E293B),
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: _getGradeColor(rec.grade),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              'Grade: ${rec.grade}',
                                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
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
                  label: const Text('Submit Official PGR09 Examiner Report'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1B4B),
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

  Color _getGradeColor(String grade) {
    switch (grade.toLowerCase()) {
      case 'excellent':
        return const Color(0xFF059669);
      case 'good':
        return const Color(0xFF2563EB);
      case 'satisfactory':
        return const Color(0xFFD97706);
      case 'unsatisfactory':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF64748B);
    }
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
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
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
