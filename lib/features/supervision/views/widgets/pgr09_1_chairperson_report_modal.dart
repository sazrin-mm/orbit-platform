import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/academic_report_forms.dart';

/// Interactive modal for PGR09-1 — Viva Voce Chairperson Report.
///
/// Implements exact form structure from `PGR09-1 CHAIRPERSON REPORT -VIVA...docx`:
/// - Session Governance (Date, Venue, Field of Study, Cluster, Panel Members)
/// - Original Title & Suggested Title
/// - Chapter-by-Chapter Feedback (Overall, Ch 1 to 5, Recommendations)
/// - Agreed Examination Recommendation & Official Grade
/// - Authoritative trigger for PGR09-2 Post-Viva Correction Matrix.
class Pgr09_1ChairpersonReportModal extends StatefulWidget {
  const Pgr09_1ChairpersonReportModal({
    super.key,
    required this.report,
    this.isReadOnly = false,
    this.onSubmit,
  });

  final Pgr09_1ChairpersonReport report;
  final bool isReadOnly;
  final ValueChanged<Pgr09_1ChairpersonReport>? onSubmit;

  static Future<void> show(
    BuildContext context, {
    required Pgr09_1ChairpersonReport report,
    bool isReadOnly = false,
    ValueChanged<Pgr09_1ChairpersonReport>? onSubmit,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          width: 950,
          child: Pgr09_1ChairpersonReportModal(
            report: report,
            isReadOnly: isReadOnly,
            onSubmit: onSubmit,
          ),
        ),
      ),
    );
  }

  @override
  State<Pgr09_1ChairpersonReportModal> createState() => _Pgr09_1ChairpersonReportModalState();
}

class _Pgr09_1ChairpersonReportModalState extends State<Pgr09_1ChairpersonReportModal> {
  late final TextEditingController _suggestedTitleCtrl;
  late final TextEditingController _overallCtrl;
  late final TextEditingController _ch1Ctrl;
  late final TextEditingController _ch2Ctrl;
  late final TextEditingController _ch3Ctrl;
  late final TextEditingController _ch4Ctrl;
  late final TextEditingController _ch5Ctrl;
  late final TextEditingController _recsCtrl;
  late Pgr09Recommendation _agreedRec;

  @override
  void initState() {
    super.initState();
    final r = widget.report;
    _suggestedTitleCtrl = TextEditingController(text: r.suggestedTitle ?? r.originalTitle);
    _overallCtrl = TextEditingController(text: r.overallComments.isNotEmpty ? r.overallComments : 'Thesis demonstrates rigorous empirical investigation with valuable theoretical and practical insights.');
    _ch1Ctrl = TextEditingController(text: r.chapter1Feedback.isNotEmpty ? r.chapter1Feedback : 'Problem statement well substantiated; research questions and objectives are coherent.');
    _ch2Ctrl = TextEditingController(text: r.chapter2Feedback.isNotEmpty ? r.chapter2Feedback : 'Comprehensive literature review; theoretical framework provides sound grounding.');
    _ch3Ctrl = TextEditingController(text: r.chapter3Feedback.isNotEmpty ? r.chapter3Feedback : 'Methodology executed as planned; sampling and analytical techniques appropriate.');
    _ch4Ctrl = TextEditingController(text: r.chapter4Feedback.isNotEmpty ? r.chapter4Feedback : 'Data analysis thoroughly presented with clear statistical tables and structural model evaluations.');
    _ch5Ctrl = TextEditingController(text: r.chapter5Feedback.isNotEmpty ? r.chapter5Feedback : 'Discussion aligns well with hypotheses; implications for theory and practice well articulated.');
    _recsCtrl = TextEditingController(text: r.recommendations.isNotEmpty ? r.recommendations : 'Complete post-viva amendments as detailed in PGR09-2 matrix within the stipulated timeframe.');
    _agreedRec = r.agreedRecommendation;
  }

  @override
  void dispose() {
    _suggestedTitleCtrl.dispose();
    _overallCtrl.dispose();
    _ch1Ctrl.dispose();
    _ch2Ctrl.dispose();
    _ch3Ctrl.dispose();
    _ch4Ctrl.dispose();
    _ch5Ctrl.dispose();
    _recsCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final r = widget.report;
    r.suggestedTitle = _suggestedTitleCtrl.text;
    r.overallComments = _overallCtrl.text;
    r.chapter1Feedback = _ch1Ctrl.text;
    r.chapter2Feedback = _ch2Ctrl.text;
    r.chapter3Feedback = _ch3Ctrl.text;
    r.chapter4Feedback = _ch4Ctrl.text;
    r.chapter5Feedback = _ch5Ctrl.text;
    r.recommendations = _recsCtrl.text;
    r.agreedRecommendation = _agreedRec;
    r.submittedAt = DateTime.now();
    r.isFinalised = true;

    widget.onSubmit?.call(r);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PGR09-1 Viva Chairperson Report finalised and recorded.'),
        backgroundColor: OrbitColors.success,
      ),
    );
    Navigator.of(context).pop();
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
              colors: [Color(0xFF1E1B4B), Color(0xFF312E81)],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFC7D2FE),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'FORM PGR09-1',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF1E1B4B)),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'VIVA VOCE CHAIRPERSON REPORT (EXAMINATION COMMITTEE)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text(
                      'Official Examination Panel Verdict, Chapter Feedback & Consolidated Post-Viva Actions',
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
                // Session Governance Card
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.account_balance_outlined, size: 18, color: Color(0xFF1E1B4B)),
                          const SizedBox(width: 8),
                          Text('SESSION & COMMITTEE GOVERNANCE', style: OrbitTypography.sectionTitle()),
                          const Spacer(),
                          const OrbitBadge(label: 'VIVA COMMITTEE VERDICT', variant: OrbitBadgeVariant.primary),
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
                          _buildInfoField('Field of Study', r.fieldOfStudy),
                          _buildInfoField('Cluster', r.cluster),
                          _buildInfoField('Session Date', r.sessionDate.toLocal().toString().substring(0, 10)),
                          _buildInfoField('Venue', r.sessionVenue),
                          _buildInfoField('Chairperson', r.chairpersonName),
                          _buildInfoField('Endorsing Reviewer', r.endorsingReviewerName ?? 'Viva Committee'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (r.panelMembers.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              const Text('Committee Members: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: OrbitColors.textMuted)),
                              Expanded(
                                child: Text(
                                  r.panelMembers.join(', '),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E1B4B)),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // Title Section
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('THESIS TITLE VERIFICATION', style: OrbitTypography.sectionTitle()),
                      const SizedBox(height: 12),
                      _buildInfoField('Original Title', r.originalTitle),
                      const SizedBox(height: 12),
                      const Text('Suggested Title (if amended by Viva Committee):', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _suggestedTitleCtrl,
                        decoration: InputDecoration(
                          hintText: 'Enter suggested title if revised during viva voce...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // Chapter-by-Chapter Feedback
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.menu_book_outlined, size: 18, color: Color(0xFF1E1B4B)),
                          const SizedBox(width: 8),
                          Text('CHAPTER-BY-CHAPTER EXAMINATION FEEDBACK', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildSectionInput('Overall Comments (Abstract, Title, Structure)', _overallCtrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('Chapter 1 Feedback (Introduction, Problem, Objectives, Questions)', _ch1Ctrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('Chapter 2 Feedback (Literature Review, Theoretical Framework)', _ch2Ctrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('Chapter 3 Feedback (Methodology, Research Design, Instrumentation)', _ch3Ctrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('Chapter 4 Feedback (Data Analysis, Findings, Structural Model)', _ch4Ctrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('Chapter 5 Feedback (Discussion, Implications, Conclusion)', _ch5Ctrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('Consolidated Recommendations for Post-Viva Amendments', _recsCtrl),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // Agreed Examination Recommendation & Grade
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.gavel_outlined, size: 18, color: Color(0xFF1E1B4B)),
                          const SizedBox(width: 8),
                          Text('OFFICIAL COMMITTEE VERDICT & GRADE', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...Pgr09Recommendation.values.map((rec) {
                        final isSelected = _agreedRec == rec;
                        return InkWell(
                          onTap: () => setState(() => _agreedRec = rec),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF4F46E5).withValues(alpha: 0.08) : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF4F46E5) : const Color(0xFFE2E8F0),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Radio<Pgr09Recommendation>(
                                  value: rec,
                                  groupValue: _agreedRec,
                                  onChanged: widget.isReadOnly
                                      ? null
                                      : (val) {
                                          if (val != null) setState(() => _agreedRec = val);
                                        },
                                  activeColor: const Color(0xFF1E1B4B),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          rec.label,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                            color: const Color(0xFF1E1B4B),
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
                ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(widget.isReadOnly ? 'Close' : 'Cancel'),
              ),
              if (!widget.isReadOnly) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Finalise & Submit Official PGR09-1 Viva Report'),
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
      width: 200,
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

  Widget _buildSectionInput(String title, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          enabled: !widget.isReadOnly,
          maxLines: 3,
          style: const TextStyle(fontSize: 12.5, height: 1.4),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
      ],
    );
  }
}
