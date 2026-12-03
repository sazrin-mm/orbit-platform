import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/academic_report_forms.dart';

/// Interactive modal for PGR11-2 — Proposal Defence Chairperson Report.
///
/// Implements exact form structure from `PGR11-2 CHAIRPERSON REPORT_PD...docx`:
/// - Session Metadata (Date, Venue, Panel Members)
/// - Original Title & Suggested Title
/// - Panel Consensus Narrative across 6 assessment areas
/// - Recommendations for Improvement & Suggestions for Next Presentation
/// - Agreed Panel Decision (4 official categories)
/// - Endorsing Reviewer / Chairperson digital certification.
class Pgr11_2ChairpersonReportModal extends StatefulWidget {
  const Pgr11_2ChairpersonReportModal({
    super.key,
    required this.report,
    this.isReadOnly = false,
    this.onSubmit,
  });

  final Pgr11_2ChairpersonReport report;
  final bool isReadOnly;
  final ValueChanged<Pgr11_2ChairpersonReport>? onSubmit;

  static Future<void> show(
    BuildContext context, {
    required Pgr11_2ChairpersonReport report,
    bool isReadOnly = false,
    ValueChanged<Pgr11_2ChairpersonReport>? onSubmit,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          width: 950,
          child: Pgr11_2ChairpersonReportModal(
            report: report,
            isReadOnly: isReadOnly,
            onSubmit: onSubmit,
          ),
        ),
      ),
    );
  }

  @override
  State<Pgr11_2ChairpersonReportModal> createState() => _Pgr11_2ChairpersonReportModalState();
}

class _Pgr11_2ChairpersonReportModalState extends State<Pgr11_2ChairpersonReportModal> {
  late final TextEditingController _suggestedTitleCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bgCtrl;
  late final TextEditingController _problemCtrl;
  late final TextEditingController _significanceCtrl;
  late final TextEditingController _litCtrl;
  late final TextEditingController _methodCtrl;
  late final TextEditingController _recsCtrl;
  late final TextEditingController _nextPresCtrl;
  late Pgr11_1AssessmentResult _agreedResult;

  @override
  void initState() {
    super.initState();
    final r = widget.report;
    _suggestedTitleCtrl = TextEditingController(text: r.suggestedTitle ?? r.originalTitle);
    _titleCtrl = TextEditingController(text: r.titleFeedback.isNotEmpty ? r.titleFeedback : 'Panel concurs: Title clearly captures the core constructs and study scope.');
    _bgCtrl = TextEditingController(text: r.backgroundFeedback.isNotEmpty ? r.backgroundFeedback : 'Adequate context provided with recent industry empirical indicators.');
    _problemCtrl = TextEditingController(text: r.problemStatementFeedback.isNotEmpty ? r.problemStatementFeedback : 'Clear research gaps identified; research questions and objectives are aligned.');
    _significanceCtrl = TextEditingController(text: r.significanceFeedback.isNotEmpty ? r.significanceFeedback : 'Significant practical value for higher education institutions.');
    _litCtrl = TextEditingController(text: r.literatureReviewFeedback.isNotEmpty ? r.literatureReviewFeedback : 'Theoretical underpinning is robust; suggest updating older citations (pre-2018).');
    _methodCtrl = TextEditingController(text: r.methodologyFeedback.isNotEmpty ? r.methodologyFeedback : 'Quantitative cross-sectional design approved; clarify sampling frame details.');
    _recsCtrl = TextEditingController(text: r.recommendationsForImprovement.isNotEmpty ? r.recommendationsForImprovement : 'Incorporate panel suggestions into PGR11-3 matrix with page references.');
    _nextPresCtrl = TextEditingController(text: r.suggestionsForNextPresentation.isNotEmpty ? r.suggestionsForNextPresentation : 'Ensure supervisor verifies all amendments prior to final PGR11-3 submission.');
    _agreedResult = r.agreedResult;
  }

  @override
  void dispose() {
    _suggestedTitleCtrl.dispose();
    _titleCtrl.dispose();
    _bgCtrl.dispose();
    _problemCtrl.dispose();
    _significanceCtrl.dispose();
    _litCtrl.dispose();
    _methodCtrl.dispose();
    _recsCtrl.dispose();
    _nextPresCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final r = widget.report;
    r.suggestedTitle = _suggestedTitleCtrl.text;
    r.titleFeedback = _titleCtrl.text;
    r.backgroundFeedback = _bgCtrl.text;
    r.problemStatementFeedback = _problemCtrl.text;
    r.significanceFeedback = _significanceCtrl.text;
    r.literatureReviewFeedback = _litCtrl.text;
    r.methodologyFeedback = _methodCtrl.text;
    r.recommendationsForImprovement = _recsCtrl.text;
    r.suggestionsForNextPresentation = _nextPresCtrl.text;
    r.agreedResult = _agreedResult;
    r.submittedAt = DateTime.now();
    r.isFinalised = true;

    widget.onSubmit?.call(r);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PGR11-2 Chairperson Session Report finalised and consolidated.'),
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
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'FORM PGR11-2',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PROPOSAL DEFENCE CHAIRPERSON REPORT (SESSION GOVERNANCE)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text(
                      'Official Panel Consensus, Consolidated Remarks & Binding Examination Verdict',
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
                // Session Metadata Card
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.meeting_room_outlined, size: 18, color: Color(0xFF0F172A)),
                          const SizedBox(width: 8),
                          Text('SESSION & PANEL GOVERNANCE', style: OrbitTypography.sectionTitle()),
                          const Spacer(),
                          const OrbitBadge(label: 'PANEL CONSOLIDATED OUTCOME', variant: OrbitBadgeVariant.primary),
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
                          _buildInfoField('Session Date', r.sessionDate.toLocal().toString().substring(0, 10)),
                          _buildInfoField('Venue', r.sessionVenue),
                          _buildInfoField('Chairperson', r.chairpersonName),
                          _buildInfoField('Endorsing Reviewer', r.endorsingReviewerName ?? 'Assessor Panel'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (r.panelMembers.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              const Text('Panel Members: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: OrbitColors.textMuted)),
                              Expanded(
                                child: Text(
                                  r.panelMembers.join(', '),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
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
                      Text('RESEARCH TITLE VERIFICATION', style: OrbitTypography.sectionTitle()),
                      const SizedBox(height: 12),
                      _buildInfoField('Original Title', r.originalTitle),
                      const SizedBox(height: 12),
                      const Text('Suggested Title (if amended by panel):', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _suggestedTitleCtrl,
                        decoration: InputDecoration(
                          hintText: 'Enter suggested title if revised during defence...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // Panel Consolidated Remarks
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.groups_outlined, size: 18, color: Color(0xFF0F172A)),
                          const SizedBox(width: 8),
                          Text('PANEL CONSOLIDATED REMARKS & CORRECTION REQUIREMENTS', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildSectionInput('1. Title Feedback', _titleCtrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('2. Background to the Study', _bgCtrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('3. Problem Statement & Research Objectives', _problemCtrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('4. Significance of the Study', _significanceCtrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('5. Literature Review', _litCtrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('6. Methodology', _methodCtrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('7. Recommendations for Improvement (General)', _recsCtrl),
                      const SizedBox(height: 12),
                      _buildSectionInput('8. Suggestions for Next Presentation / Re-defence (if applicable)', _nextPresCtrl),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // Official Panel Decision
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.gavel_outlined, size: 18, color: Color(0xFF0F172A)),
                          const SizedBox(width: 8),
                          Text('OFFICIAL PANEL DECISION & ACTION', style: OrbitTypography.sectionTitle()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...Pgr11_1AssessmentResult.values.map((res) {
                        final isSelected = _agreedResult == res;
                        return InkWell(
                          onTap: () => setState(() => _agreedResult = res),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFF59E0B).withValues(alpha: 0.1) : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Radio<Pgr11_1AssessmentResult>(
                                  value: res,
                                  groupValue: _agreedResult,
                                  onChanged: widget.isReadOnly
                                      ? null
                                      : (val) {
                                          if (val != null) setState(() => _agreedResult = val);
                                        },
                                  activeColor: const Color(0xFFD97706),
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
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        res.notes,
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
                  label: const Text('Finalise & Submit Official PGR11-2 PD Report'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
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
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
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
