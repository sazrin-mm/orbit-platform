import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/window_launcher/window_launcher.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_rich_editor_box.dart';
import '../../models/supervisee_models.dart';

/// Interactive modal for PGR11-3 (Proposal Defence Correction Report)
/// and PGR09-2 (Post-Viva Correction Report).
///
/// Implements full multi-role traceability:
/// - Candidate amendment notes & page references
/// - Supervisor verification comment & certification
/// - Internal assessor / External examiner compliance sign-off
class CorrectionMatrixModal extends StatefulWidget {
  const CorrectionMatrixModal({
    super.key,
    required this.record,
    required this.candidateName,
    required this.candidateMatric,
    required this.programme,
    required this.researchTitle,
    this.isCandidateView = false,
    this.isSupervisorView = true,
    this.isReviewerView = false,
    this.onSave,
  });

  final CorrectionProgressRecord record;
  final String candidateName;
  final String candidateMatric;
  final String programme;
  final String researchTitle;
  final bool isCandidateView;
  final bool isSupervisorView;
  final bool isReviewerView;
  final ValueChanged<CorrectionProgressRecord>? onSave;

  static Future<void> show(
    BuildContext context, {
    required CorrectionProgressRecord record,
    required String candidateName,
    required String candidateMatric,
    required String programme,
    required String researchTitle,
    bool isCandidateView = false,
    bool isSupervisorView = true,
    bool isReviewerView = false,
    ValueChanged<CorrectionProgressRecord>? onSave,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          width: 1380,
          height: MediaQuery.of(context).size.height * 0.94,
          child: CorrectionMatrixModal(
            record: record,
            candidateName: candidateName,
            candidateMatric: candidateMatric,
            programme: programme,
            researchTitle: researchTitle,
            isCandidateView: isCandidateView,
            isSupervisorView: isSupervisorView,
            isReviewerView: isReviewerView,
            onSave: onSave,
          ),
        ),
      ),
    );
  }

  @override
  State<CorrectionMatrixModal> createState() => _CorrectionMatrixModalState();
}

class _CorrectionMatrixModalState extends State<CorrectionMatrixModal> {
  late List<CorrectionItem> _items;
  late final TextEditingController _supGeneralCtrl;
  late final TextEditingController _panelRemarksCtrl;
  final Map<String, TextEditingController> _candidateAmendmentControllers = {};
  bool _isSupervisorVerified = false;
  bool _isReviewerEndorsed = false;

  int _selectedPageNumber = 14;
  int _activeEvidenceTab = 0; // 0: Assessor/Examiner Individual Report, 1: Consolidated Panel Decision
  int _responsiveActiveTab = 1; // 0: Evidence, 1: Matrix, 2: Document (for screens < 1050px)

  bool get _canEditCandidate => widget.isCandidateView && !widget.isSupervisorView && !widget.isReviewerView;
  bool get _canEditSupervisor => widget.isSupervisorView;
  bool get _canEditReviewer => widget.isReviewerView;

  @override
  void initState() {
    super.initState();
    _items = widget.record.items.isNotEmpty
        ? widget.record.items.map((e) => e.copyWith()).toList()
        : _buildDefaultItems();
    _supGeneralCtrl = TextEditingController(text: widget.record.supervisorComments ?? 'Candidate has systematically incorporated all assessor suggestions into the revised document.');
    _panelRemarksCtrl = TextEditingController(text: widget.record.panelRemarks ?? 'Address all methodology and operationalization comments with clear page citations.');
    _isSupervisorVerified = widget.record.isSupervisorVerified;
    _isReviewerEndorsed = widget.record.isReviewerEndorsed;

    for (var it in _items) {
      _candidateAmendmentControllers[it.id] = TextEditingController(text: it.candidateAmendment);
    }

    // Set initial page number based on first item
    final firstPageStr = _items.firstOrNull?.pageNumber;
    if (firstPageStr != null) {
      final match = RegExp(r'\d+').firstMatch(firstPageStr);
      if (match != null) {
        _selectedPageNumber = int.tryParse(match.group(0) ?? '14') ?? 14;
      }
    }
  }

  List<CorrectionItem> _buildDefaultItems() {
    final isPD = widget.record.correctionType == CorrectionStageType.proposalDefenceMinor ||
        widget.record.correctionType == CorrectionStageType.proposalDefenceMajor;

    if (isPD) {
      return [
        CorrectionItem(
          id: 'item-1',
          itemNumber: 1,
          sectionOrTopic: 'Problem Statement',
          sourceFeedback: 'Elaborate on the theoretical gap connecting construct A to construct B.',
          sourceAssessorOrExaminerName: 'Assessor 1 (Prof. Dr. Siti)',
          candidateAmendment: 'Added theoretical framework integration in Section 1.3 with 4 recent 2024 citations.',
          pageNumber: 'pp. 14-17',
          supervisorComment: 'Verified. Theoretical gap is now clearly articulated.',
          isSupervisorVerified: true,
          reviewerCompliance: ReviewerComplianceStatus.complied,
        ),
        CorrectionItem(
          id: 'item-2',
          itemNumber: 2,
          sectionOrTopic: 'Methodology & Sampling',
          sourceFeedback: 'Clarify target population justification and sampling frame parameters.',
          sourceAssessorOrExaminerName: 'Assessor 2 (Assoc. Prof. Dr. Lee)',
          candidateAmendment: 'Table 3.2 added defining sample distribution and power analysis calculations (G*Power).',
          pageNumber: 'pp. 45-48',
          supervisorComment: 'Sampling frame parameters verified against industry census data.',
          isSupervisorVerified: true,
          reviewerCompliance: ReviewerComplianceStatus.complied,
        ),
        CorrectionItem(
          id: 'item-3',
          itemNumber: 3,
          sectionOrTopic: 'Operational Definitions',
          sourceFeedback: 'Standardise APA 7th referencing format across tables and measurement items.',
          sourceAssessorOrExaminerName: 'Assessor Panel Consensus',
          candidateAmendment: 'Re-formatted all tables and measurement citations to APA 7th edition standard.',
          pageNumber: 'pp. 52-56',
          supervisorComment: 'Checked and confirmed.',
          isSupervisorVerified: true,
          reviewerCompliance: ReviewerComplianceStatus.complied,
        ),
      ];
    } else {
      return [
        CorrectionItem(
          id: 'item-1',
          itemNumber: 1,
          sectionOrTopic: 'Chapter 4 — Data Analysis',
          sourceFeedback: 'Include effect sizes (f²) and predictive relevance (Q²) reporting in structural model section.',
          sourceAssessorOrExaminerName: 'External Examiner (Prof. Dr. Wong)',
          candidateAmendment: 'Updated PLS-SEM reporting to include f² effect sizes and Blindfolding Q² results in Table 4.8.',
          pageNumber: 'pp. 142-146',
          supervisorComment: 'Statistical values verified against SmartPLS output.',
          isSupervisorVerified: true,
          reviewerCompliance: ReviewerComplianceStatus.complied,
        ),
        CorrectionItem(
          id: 'item-2',
          itemNumber: 2,
          sectionOrTopic: 'Chapter 5 — Discussion & Implications',
          sourceFeedback: 'Strengthen practical recommendations for policy makers and industry stakeholders.',
          sourceAssessorOrExaminerName: 'Internal Examiner (Dr. Rahmah)',
          candidateAmendment: 'Expanded Section 5.4 with three concrete institutional recommendations.',
          pageNumber: 'pp. 188-192',
          supervisorComment: 'Practical implications now provide substantial actionable guidance.',
          isSupervisorVerified: true,
          reviewerCompliance: ReviewerComplianceStatus.complied,
        ),
      ];
    }
  }

  @override
  void dispose() {
    for (var c in _candidateAmendmentControllers.values) {
      c.dispose();
    }
    _supGeneralCtrl.dispose();
    _panelRemarksCtrl.dispose();
    super.dispose();
  }

  void _save() {
    List<CorrectionItem> mergedItems = [];
    if (widget.record.items.isNotEmpty) {
      for (int i = 0; i < widget.record.items.length; i++) {
        final orig = widget.record.items[i];
        final current = i < _items.length ? _items[i] : orig;
        if (_canEditCandidate) {
          mergedItems.add(orig.copyWith(
            candidateAmendment: current.candidateAmendment,
            pageNumber: current.pageNumber,
          ));
        } else if (_canEditSupervisor) {
          mergedItems.add(orig.copyWith(
            supervisorComment: current.supervisorComment,
            isSupervisorVerified: current.isSupervisorVerified,
          ));
        } else if (_canEditReviewer) {
          mergedItems.add(orig.copyWith(
            reviewerCompliance: current.reviewerCompliance,
          ));
        } else {
          mergedItems.add(orig);
        }
      }
    } else {
      mergedItems = _items;
    }

    final updated = widget.record.copyWith(
      items: mergedItems,
      supervisorComments: _canEditSupervisor ? _supGeneralCtrl.text : widget.record.supervisorComments,
      panelRemarks: _canEditReviewer ? _panelRemarksCtrl.text : widget.record.panelRemarks,
      isSupervisorVerified: _canEditSupervisor ? _isSupervisorVerified : widget.record.isSupervisorVerified,
      isReviewerEndorsed: _canEditReviewer ? _isReviewerEndorsed : widget.record.isReviewerEndorsed,
      lastUpdated: DateTime.now(),
    );

    widget.onSave?.call(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.record.correctionType.formCode} Correction Matrix saved and updated.'),
        backgroundColor: OrbitColors.success,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final rec = widget.record;
    final isPgr11 = rec.correctionType.formCode == 'PGR11-3';

    return Column(
      children: [
        // 1. Top Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isPgr11
                  ? [const Color(0xFF065F46), const Color(0xFF047857)]
                  : [const Color(0xFF4338CA), const Color(0xFF3730A3)],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'FORM ${rec.correctionType.formCode}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: isPgr11 ? const Color(0xFF065F46) : const Color(0xFF4338CA),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPgr11
                          ? 'PROPOSAL CORRECTION REPORT (PGR11-3) — 3-PANE COMPARISON WORKSPACE'
                          : 'POST-VIVA CORRECTION REPORT (PGR09-2) — 3-PANE COMPARISON WORKSPACE',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const Text(
                      '3-Pane Traceability: Panel Evidence ↔ Interactive Matrix & Verification ↔ Amended Document Viewer',
                      style: TextStyle(fontSize: 11.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  final launched = launchWebWindow(
                    'correction_matrix?type=${rec.correctionType.formCode}&candidate=${Uri.encodeComponent(widget.candidateMatric)}',
                    'orbit_correction_popout_${DateTime.now().millisecondsSinceEpoch}',
                    'width=1380,height=880,left=60,top=40,resizable=yes,scrollbars=yes',
                  );
                  Navigator.of(context).pop();
                  if (launched) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: OrbitColors.success,
                        content: Text('Popped out Correction Matrix to 2nd screen/separate window. The main page is now fully accessible.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 12, color: Colors.white),
                label: const Text(
                  '2nd Screen / Pop Out',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white60),
                  backgroundColor: Colors.white.withValues(alpha: 0.15),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white70),
              ),
            ],
          ),
        ),

        // 2. Dossier & Candidate Summary Sub-Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: const BoxDecoration(
            color: Color(0xFFF1F5F9),
            border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 20,
                  runSpacing: 6,
                  children: [
                    _buildSubHeaderInfo('Candidate', widget.candidateName),
                    _buildSubHeaderInfo('Matric', widget.candidateMatric),
                    _buildSubHeaderInfo('Programme', widget.programme),
                    _buildSubHeaderInfo('Outcome Date', rec.outcomeRecordedDate.toLocal().toString().substring(0, 10)),
                    _buildSubHeaderInfo('Deadline', rec.submissionDeadline.toLocal().toString().substring(0, 10)),
                  ],
                ),
              ),
              OrbitBadge(
                label: '${rec.remainingDays} Days Remaining',
                variant: rec.remainingDays > 14 ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
              ),
            ],
          ),
        ),

        // 3. Main 3-Pane Body
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isDesktopWide = constraints.maxWidth >= 1050;

              if (!isDesktopWide) {
                // Responsive Tab Switcher for Narrow Screens
                return Column(
                  children: [
                    Container(
                      color: const Color(0xFFE2E8F0),
                      child: Row(
                        children: [
                          _buildResponsiveTabBtn(0, '1. Panel Evidence', Icons.menu_book_outlined),
                          _buildResponsiveTabBtn(1, '2. Matrix (${_items.length})', Icons.table_chart_outlined),
                          _buildResponsiveTabBtn(2, '3. Doc Viewer (p.$_selectedPageNumber)', Icons.description_outlined),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _responsiveActiveTab == 0
                          ? _buildEvidencePane(isPgr11)
                          : (_responsiveActiveTab == 1
                              ? _buildMatrixPane(isPgr11)
                              : _buildDocumentViewerPane(isPgr11)),
                    ),
                  ],
                );
              }

              // Full 3-Pane Side-by-Side Comparison Layout
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Pane: Panel Examination Evidence (320px)
                  SizedBox(
                    width: 320,
                    child: _buildEvidencePane(isPgr11),
                  ),
                  const VerticalDivider(width: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                  // Centre Pane: Interactive Correction Matrix & Verification
                  Expanded(
                    flex: 5,
                    child: _buildMatrixPane(isPgr11),
                  ),
                  const VerticalDivider(width: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                  // Right Pane: Amended Thesis/Proposal Document Viewer (380px)
                  SizedBox(
                    width: 380,
                    child: _buildDocumentViewerPane(isPgr11),
                  ),
                ],
              );
            },
          ),
        ),

        // 4. Footer Action Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 15, color: Color(0xFF64748B)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Active Document Reader: Page $_selectedPageNumber · Click "Jump to Page" in matrix to sync viewer.',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: Text('Save & Update Form ${rec.correctionType.formCode}'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPgr11 ? const Color(0xFF065F46) : const Color(0xFF4338CA),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResponsiveTabBtn(int index, String label, IconData icon) {
    final isSelected = _responsiveActiveTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _responsiveActiveTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          color: isSelected ? Colors.white : const Color(0xFFF1F5F9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF64748B)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // LEFT PANE: ORIGINAL EXAMINATION EVIDENCE & PANEL FEEDBACK
  // ---------------------------------------------------------------------------
  Widget _buildEvidencePane(bool isPgr11) {
    return Container(
      color: const Color(0xFFFAFAFA),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: const Color(0xFF0F2A4A),
            child: Row(
              children: [
                const Icon(Icons.assessment_outlined, size: 16, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isPgr11 ? 'PANEL EVIDENCE (PGR11-1 / 11-2)' : 'PANEL EVIDENCE (PGR09 / 09-1)',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
                const OrbitBadge(label: 'Read-Only', variant: OrbitBadgeVariant.neutral),
              ],
            ),
          ),

          // Sub-Tab Switcher
          Container(
            color: const Color(0xFFF1F5F9),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _activeEvidenceTab = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _activeEvidenceTab == 0 ? Colors.white : Colors.transparent,
                        border: Border(bottom: BorderSide(color: _activeEvidenceTab == 0 ? const Color(0xFF0284C7) : Colors.transparent, width: 2)),
                      ),
                      child: Center(
                        child: Text(
                          isPgr11 ? 'Assessor Report' : 'Examiner Report',
                          style: TextStyle(fontSize: 11, fontWeight: _activeEvidenceTab == 0 ? FontWeight.bold : FontWeight.normal, color: const Color(0xFF1E293B)),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _activeEvidenceTab = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _activeEvidenceTab == 1 ? Colors.white : Colors.transparent,
                        border: Border(bottom: BorderSide(color: _activeEvidenceTab == 1 ? const Color(0xFF0284C7) : Colors.transparent, width: 2)),
                      ),
                      child: Center(
                        child: Text(
                          'Panel Consensus',
                          style: TextStyle(fontSize: 11, fontWeight: _activeEvidenceTab == 1 ? FontWeight.bold : FontWeight.normal, color: const Color(0xFF1E293B)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Evidence Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: _activeEvidenceTab == 0
                  ? _buildIndividualReportEvidence(isPgr11)
                  : _buildPanelConsensusEvidence(isPgr11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIndividualReportEvidence(bool isPgr11) {
    if (isPgr11) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEvidenceItemCard('Assessor 1 (Prof. Dr. Siti)', 'Problem Statement & Theoretical Gap', 'Theoretical framework connecting construct A to construct B requires explicit empirical and literature justification.'),
          _buildEvidenceItemCard('Assessor 2 (Assoc. Prof. Dr. Lee)', 'Methodology & Sampling Frame', 'Target population parameters must be defined with power analysis calculations (G*Power) in Chapter 3.'),
          _buildEvidenceItemCard('Assessor Panel Consensus', 'Referencing & Formatting', 'Standardise all table formats and in-text citations strictly to APA 7th edition standard.'),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEvidenceItemCard('External Examiner (Prof. Dr. Wong)', 'Chapter 4 — Structural Model', 'Include effect sizes (f²) and blindfolding predictive relevance (Q²) reporting in structural model section.'),
          _buildEvidenceItemCard('Internal Examiner (Dr. Rahmah)', 'Chapter 5 — Discussion', 'Strengthen practical recommendations for policy makers and educational stakeholders.'),
        ],
      );
    }
  }

  Widget _buildPanelConsensusEvidence(bool isPgr11) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isPgr11 ? 'Proposal Defence Consensus Outcome' : 'Doctoral Viva Voce Consensus Outcome',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF1D4ED8)),
              ),
              const SizedBox(height: 4),
              Text(
                isPgr11
                    ? 'Decision: Minor Corrections (Category 2)\nCorrection Period: 30 Calendar Days\nChairperson: Prof. Dr. Siti'
                    : 'Decision: Pass with Minor Corrections (Category 2)\nCorrection Period: 90 Calendar Days\nChairperson: Prof. Dr. Arifin',
                style: const TextStyle(fontSize: 11, color: Color(0xFF1E40AF), height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text('Mandatory Committee Conditions:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF334155))),
        const SizedBox(height: 6),
        ..._items.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_circle, size: 13, color: Color(0xFF0284C7)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Item #${item.itemNumber}: ${item.sourceFeedback}',
                    style: const TextStyle(fontSize: 10.5, color: Color(0xFF475569)),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildEvidenceItemCard(String evaluator, String topic, String feedback) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(evaluator, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF0F2A4A))),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(topic, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 10.5, color: Color(0xFF0284C7))),
          const SizedBox(height: 4),
          Text(feedback, style: const TextStyle(fontSize: 11, color: Color(0xFF334155), height: 1.35)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CENTRE PANE: INTERACTIVE CORRECTION MATRIX & SUPERVISOR VERIFICATION
  // ---------------------------------------------------------------------------
  Widget _buildMatrixPane(bool isPgr11) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            children: [
              const Icon(Icons.table_chart_outlined, size: 18, color: Color(0xFF0F172A)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'TRACEABLE AMENDMENT MATRIX & VERIFICATION',
                  style: OrbitTypography.sectionTitle(),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_items.length} Required Items',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: OrbitColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Matrix Items
          ..._items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            return _buildCorrectionItemCard(index, item);
          }),

          const SizedBox(height: 16),

          // Supervisor & Reviewer Sign-Off Card
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_outlined, size: 18, color: Color(0xFF0F172A)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'SUPERVISOR VERIFICATION & REVIEWER ENDORSEMENT',
                        style: OrbitTypography.sectionTitle(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Supervisor General Endorsement Comment:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                const SizedBox(height: 6),
                OrbitRichEditorBox(
                  controller: _supGeneralCtrl,
                  label: 'Supervisor General Assessment & Verification',
                  hintText: _canEditSupervisor
                      ? 'Supervisor verifies that candidate addressed all required matrix amendments...'
                      : 'Pending supervisor verification.',
                  compact: true,
                  minLines: 2,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Checkbox(
                      value: _isSupervisorVerified,
                      onChanged: _canEditSupervisor
                          ? (val) => setState(() => _isSupervisorVerified = val ?? false)
                          : null,
                      activeColor: const Color(0xFF065F46),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'I hereby certify that all amendments requested by the panel/examiners have been satisfactorily made by the candidate.',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 18),
                Row(
                  children: [
                    Checkbox(
                      value: _isReviewerEndorsed,
                      onChanged: _canEditReviewer
                          ? (val) => setState(() => _isReviewerEndorsed = val ?? false)
                          : null,
                      activeColor: const Color(0xFF4338CA),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Internal Assessor / External Examiner Final Sign-off: Candidate has complied with all requested corrections.',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCorrectionItemCard(int index, CorrectionItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Item #${item.itemNumber}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
              if (item.sectionOrTopic != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.sectionOrTopic!,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ] else
                const Spacer(),
              if (item.sourceAssessorOrExaminerName != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    item.sourceAssessorOrExaminerName!,
                    style: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: OrbitColors.textMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),

          // 1. Committee Suggestion (Read-only prompt)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PANEL / ASSESSOR SUGGESTION:', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFF92400E))),
                const SizedBox(height: 2),
                Text(item.sourceFeedback, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF78350F))),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 2. Student Amendment & Page No & Jump Link
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Student\'s Amendments / Action Taken:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                    const SizedBox(height: 4),
                    OrbitRichEditorBox(
                      controller: _candidateAmendmentControllers[item.id] ?? TextEditingController(text: item.candidateAmendment),
                      label: 'Item #${item.itemNumber} Amendment',
                      hintText: _canEditCandidate
                          ? 'Enter specific changes made, formulas used, and references...'
                          : 'No candidate amendment response recorded.',
                      compact: true,
                      minLines: 2,
                      onChanged: _canEditCandidate ? (val) => item.candidateAmendment = val : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Page No(s):', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                    const SizedBox(height: 4),
                    TextFormField(
                      initialValue: item.pageNumber,
                      enabled: _canEditCandidate,
                      style: const TextStyle(fontSize: 11.5),
                      decoration: InputDecoration(
                        hintText: 'e.g., pp. 14-16',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        contentPadding: const EdgeInsets.all(8),
                        filled: !_canEditCandidate,
                        fillColor: !_canEditCandidate ? const Color(0xFFF1F5F9) : Colors.white,
                      ),
                      onChanged: _canEditCandidate ? (val) => item.pageNumber = val : null,
                    ),
                    const SizedBox(height: 4),
                    // Quick Jump to Page Button
                    InkWell(
                      onTap: () {
                        final pageText = item.pageNumber;
                        if (pageText.isNotEmpty) {
                          final match = RegExp(r'\d+').firstMatch(pageText);
                          if (match != null) {
                            final p = int.tryParse(match.group(0) ?? '14') ?? 14;
                            setState(() {
                              _selectedPageNumber = p;
                              _responsiveActiveTab = 2; // Switch to doc tab on small screens
                            });
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0284C7).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: const Color(0xFF0284C7).withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.open_in_new, size: 11, color: Color(0xFF0284C7)),
                            SizedBox(width: 4),
                            Text('Jump to Doc', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF0284C7))),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 3. Supervisor Verification
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Supervisor Verification', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              const SizedBox(height: 2),
              const Text('Comment & Compliance Verification:', style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
              const SizedBox(height: 4),
              TextFormField(
                initialValue: item.supervisorComment,
                enabled: _canEditSupervisor,
                style: const TextStyle(fontSize: 11.5),
                decoration: InputDecoration(
                  hintText: _canEditSupervisor
                      ? 'Supervisor verifies that this item has been addressed...'
                      : 'Pending supervisor verification.',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  contentPadding: const EdgeInsets.all(8),
                  filled: !_canEditSupervisor,
                  fillColor: !_canEditSupervisor ? const Color(0xFFF1F5F9) : Colors.white,
                ),
                onChanged: _canEditSupervisor ? (val) => item.supervisorComment = val : null,
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 4. Reviewer Compliance Status
          Row(
            children: [
              const Text('Reviewer Sign-off: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              const SizedBox(width: 8),
              if (_canEditReviewer)
                DropdownButton<ReviewerComplianceStatus>(
                  value: item.reviewerCompliance,
                  underline: const SizedBox(),
                  items: ReviewerComplianceStatus.values.map((s) {
                    return DropdownMenuItem(
                      value: s,
                      child: OrbitBadge(label: s.label, variant: s.badgeVariant),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => item.reviewerCompliance = val);
                  },
                )
              else
                OrbitBadge(
                  label: item.reviewerCompliance.label,
                  variant: item.reviewerCompliance.badgeVariant,
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // RIGHT PANE: AMENDED THESIS / PROPOSAL DOCUMENT VIEWER
  // ---------------------------------------------------------------------------
  Widget _buildDocumentViewerPane(bool isPgr11) {
    final docTitle = isPgr11
        ? 'Amended_Proposal_v2_${widget.candidateName.replaceAll(' ', '_')}.pdf'
        : 'Amended_Doctoral_Thesis_vFinal_${widget.candidateName.replaceAll(' ', '_')}.pdf';

    return Container(
      color: const Color(0xFFF1F5F9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Document Viewer Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: const Color(0xFF1E293B),
            child: Row(
              children: [
                const Icon(Icons.picture_as_pdf, size: 16, color: Color(0xFFF87171)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    docTitle,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF065F46),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('Tracked Changes', style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

          // Page Navigation Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left, size: 18),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: _selectedPageNumber > 1
                            ? () => setState(() => _selectedPageNumber--)
                            : null,
                      ),
                      const SizedBox(width: 4),
                      Text('Page $_selectedPageNumber of 120', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.chevron_right, size: 18),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: _selectedPageNumber < 120
                            ? () => setState(() => _selectedPageNumber++)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildQuickPageChip(14),
                      const SizedBox(width: 4),
                      _buildQuickPageChip(45),
                      const SizedBox(width: 4),
                      _buildQuickPageChip(52),
                      const SizedBox(width: 4),
                      _buildQuickPageChip(142),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFCBD5E1)),

          // Document Reader Canvas
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 2)),
                  ],
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Document Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'OPEN UNIVERSITY MALAYSIA · DOCTORAL THESIS',
                            style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text('Page $_selectedPageNumber', style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
                      ],
                    ),
                    const Divider(height: 12),
                    const SizedBox(height: 6),

                    // Dynamic Page Content Based on Selected Page
                    ..._buildAmendedPageContent(isPgr11, _selectedPageNumber),

                    const SizedBox(height: 16),
                    const Divider(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Expanded(
                          child: Text(
                            'OUM Graduate Centre · Verified Revision',
                            style: TextStyle(fontSize: 8.5, color: Color(0xFF94A3B8)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 4),
                        Text('CONFIDENTIAL', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPageChip(int page) {
    final isCurrent = _selectedPageNumber == page;
    return InkWell(
      onTap: () => setState(() => _selectedPageNumber = page),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: isCurrent ? const Color(0xFF0F2A4A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          'p.$page',
          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: isCurrent ? Colors.white : const Color(0xFF475569)),
        ),
      ),
    );
  }

  List<Widget> _buildAmendedPageContent(bool isPgr11, int page) {
    if (page <= 25) {
      return [
        const Text('1.3 Theoretical Gap and Conceptual Grounding', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A))),
        const SizedBox(height: 8),
        const Text(
          'While prior research extensively investigated digital leadership in higher education, limited empirical inquiry exists connecting construct operationalization in secondary schools.',
          style: TextStyle(fontSize: 11, height: 1.45, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(4),
            border: const Border(left: BorderSide(color: Color(0xFF10B981), width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('AMENDED SECTION (Item #1):', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF065F46))),
              SizedBox(height: 2),
              Text(
                'Specifically, following the recommendations of Ahmad et al. (2024) and Tan & Ibrahim (2024), this study integrates Self-Determination Theory to bridge the motivational construct gap between transformational leadership and digital adoption.',
                style: TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: Color(0xFF064E3B), height: 1.35),
              ),
            ],
          ),
        ),
      ];
    } else if (page <= 50) {
      return [
        const Text('3.2 Target Population & Sampling Frame Calculation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A))),
        const SizedBox(height: 8),
        const Text(
          'The target population comprises secondary school educators across five educational divisions in Selangor.',
          style: TextStyle(fontSize: 11, height: 1.45, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(4),
            border: const Border(left: BorderSide(color: Color(0xFF10B981), width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('AMENDED SECTION (Item #2 — Table 3.2 G*Power):', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF065F46))),
              SizedBox(height: 2),
              Text(
                'Table 3.2: G*Power 3.1.9.7 Calculation (Effect Size f² = 0.15, α err prob = 0.05, Power 1-β = 0.95, Total Sample Size N = 234). Minimum threshold is met with total achieved sample of N = 310.',
                style: TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: Color(0xFF064E3B), height: 1.35),
              ),
            ],
          ),
        ),
      ];
    } else if (page <= 100) {
      return [
        const Text('3.6 Operational Definitions & APA 7th Referencing', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A))),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(4),
            border: const Border(left: BorderSide(color: Color(0xFF10B981), width: 3)),
          ),
          child: const Text(
            'AMENDED SECTION (Item #3): Standardised all operational definitions, table structures, and statistical reporting to conform strictly to APA 7th Edition guidelines.',
            style: TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: Color(0xFF064E3B), height: 1.35),
          ),
        ),
      ];
    } else {
      return [
        const Text('4.8 Structural Model Assessment (Effect Sizes & Q²)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A))),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(4),
            border: const Border(left: BorderSide(color: Color(0xFF10B981), width: 3)),
          ),
          child: const Text(
            'AMENDED SECTION (Post-Viva): Structural equation modeling reporting incorporates Cohen\'s (1988) f² effect size benchmarks (f² = 0.245) and Blindfolding Stone-Geisser Q² predictive relevance (Q² = 0.382).',
            style: TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: Color(0xFF064E3B), height: 1.35),
          ),
        ),
      ];
    }
  }

  Widget _buildSubHeaderInfo(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label: ', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
        Text(value, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
      ],
    );
  }
}
