import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/shared_storage/shared_storage.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/academic_rubric_models.dart';

/// Reusable Configuration-Driven Selectable-Card Rubric Scorecard for ORBIT.
///
/// Built from authoritative documentary references:
/// - `quantitative research Proposal Defense Rubric.xlsx` (13 criteria · 100 pts)
/// - `quantitative research Viva Voce Rubric.xlsx` (15 criteria · 100 pts)
/// - `Qualitative Research Rubric Assessment.docx` (30 sub-criteria · 100 pts)
///
/// Features:
/// 1. Dynamic weighted score calculation out of 100.
/// 2. Selectable rating cards with Level 4 (4), Level 3 (3), Level 2 (2), Level 1 (1), Level 0 (0).
/// 3. Clear TBC threshold indicator for "No Correction" boundary.
/// 4. Save Draft & Submit Evaluation actions with mandatory criteria validation.
/// 5. Criterion comments and overall remarks entry.
/// 6. Fully responsive layout without horizontal RenderFlex overflow.
class AcademicRubricScorecard extends StatefulWidget {
  const AcademicRubricScorecard({
    super.key,
    this.title,
    this.subtitle,
    this.template,
    this.candidateName,
    this.candidateId,
    this.assessorId,
    this.programme,
    this.faculty,
    this.researchTitle,
    this.externalScores,
    this.onScoreChanged,
    this.onScoresMapChanged,
    this.onSaveDraft,
    this.onSubmitEvaluation,
    this.onPrintPdf,
    this.onGenerateReport,
    this.isReadOnly = false,
    this.allowTemplateSwitching = false,
  });

  final String? title;
  final String? subtitle;
  final RubricTemplate? template;
  final String? candidateName;
  final String? candidateId;
  final String? assessorId;
  final String? programme;
  final String? faculty;
  final String? researchTitle;
  final Map<String, int>? externalScores;
  final void Function(double score, String verdict)? onScoreChanged;
  final void Function(Map<String, int> scores, double score, String verdict)? onScoresMapChanged;
  final VoidCallback? onSaveDraft;
  final VoidCallback? onSubmitEvaluation;
  final VoidCallback? onPrintPdf;
  final VoidCallback? onGenerateReport;
  final bool isReadOnly;
  final bool allowTemplateSwitching;

  @override
  State<AcademicRubricScorecard> createState() => _AcademicRubricScorecardState();
}

class _AcademicRubricScorecardState extends State<AcademicRubricScorecard> {
  late RubricTemplate _currentTemplate;
  late RubricAssessment _assessment;
  bool _isSubmitted = false;
  String? _validationErrorMessage;
  DateTime? _lastAutoSavedAt;
  Timer? _autosaveDebounce;
  final TextEditingController _overallRemarksController = TextEditingController();
  final Map<String, TextEditingController> _criterionControllers = {};
  final Set<String> _showCommentFields = {};

  String get _storageKey {
    final cand = (widget.candidateId ?? 'cand').trim().toUpperCase();
    final assessor = (widget.assessorId ?? '').trim().toUpperCase();
    if (assessor.isNotEmpty) {
      return 'rubric_state_${assessor}_${cand}_${_currentTemplate.id}';
    }
    return 'rubric_state_${cand}_${_currentTemplate.id}';
  }

  void _restoreSavedState() {
    try {
      var saved = SharedStorageService.getString(_storageKey);
      if (saved == null || saved.isEmpty) {
        final fallbackKey = 'rubric_state_${(widget.candidateId ?? "cand").trim().toUpperCase()}_${_currentTemplate.id}';
        saved = SharedStorageService.getString(fallbackKey);
      }
      if (saved != null && saved.isNotEmpty) {
        final dynamic raw = jsonDecode(saved);
        if (raw is Map) {
          final data = raw;
          if (data['scores'] is Map) {
            (data['scores'] as Map).forEach((k, v) {
              if (v is num) {
                _assessment.setScore(k.toString(), v.toInt());
              }
            });
          }
          if (data['comments'] is Map) {
            (data['comments'] as Map).forEach((k, v) {
              if (v is String) {
                _assessment.setComment(k.toString(), v);
                _criterionControllers.putIfAbsent(k.toString(), () => TextEditingController()).text = v;
                if (v.isNotEmpty) {
                  _showCommentFields.add(k.toString());
                }
              }
            });
          }
          if (data['overallComments'] is String) {
            _overallRemarksController.text = data['overallComments'] as String;
            _assessment.overallComments = data['overallComments'] as String;
          }
          if (data['isSubmitted'] == true) {
            _isSubmitted = true;
            _assessment.isLocked = true;
            if (data['submittedAt'] is String) {
              _assessment.submittedAt = DateTime.tryParse(data['submittedAt'] as String);
            }
          }
        }
      }
    } catch (_) {}
  }

  void _saveCurrentState({required bool isSubmitted}) {
    try {
      _assessment.overallComments = _overallRemarksController.text;
      for (final entry in _criterionControllers.entries) {
        _assessment.setComment(entry.key, entry.value.text);
      }
      _lastAutoSavedAt = DateTime.now();
      final stateData = {
        'candidateId': widget.candidateId,
        'assessorId': widget.assessorId,
        'templateId': _currentTemplate.id,
        'scores': _assessment.scores,
        'comments': _assessment.comments,
        'overallComments': _overallRemarksController.text,
        'isSubmitted': isSubmitted,
        'submittedAt': isSubmitted ? (_assessment.submittedAt ?? DateTime.now()).toIso8601String() : null,
        'autoSavedAt': _lastAutoSavedAt!.toIso8601String(),
      };
      final jsonStr = jsonEncode(stateData);
      SharedStorageService.setString(_storageKey, jsonStr);
      final fallbackKey = 'rubric_state_${(widget.candidateId ?? "cand").trim().toUpperCase()}_${_currentTemplate.id}';
      SharedStorageService.setString(fallbackKey, jsonStr);
    } catch (_) {}
  }

  void _scheduleAutosave() {
    if (widget.isReadOnly || _isSubmitted) return;
    _autosaveDebounce?.cancel();
    _autosaveDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() {
        _saveCurrentState(isSubmitted: _isSubmitted);
      });
    });
  }

  void _initializeAssessmentFromSources() {
    _isSubmitted = false;
    _overallRemarksController.text = '';
    _showCommentFields.clear();
    _assessment = RubricAssessment(
      templateId: _currentTemplate.id,
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
    );

    // Initialize all criteria to Level 4 by default, or from externalScores if provided
    for (final criterion in _currentTemplate.criteria) {
      final extScore = widget.externalScores?[criterion.id];
      _assessment.setScore(criterion.id, extScore ?? 4);
      _criterionControllers.putIfAbsent(criterion.id, () => TextEditingController()).text = '';
    }

    _restoreSavedState();
    // If externalScores was explicitly updated from docked rubric, apply on top if not locked
    if (widget.externalScores != null && !_isSubmitted) {
      for (final entry in widget.externalScores!.entries) {
        _assessment.setScore(entry.key, entry.value);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _currentTemplate = widget.template ?? OumRubricTemplates.proposalDefenseQuantitative;
    _initializeAssessmentFromSources();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _notifyScoreChanged();
      }
    });
  }

  @override
  void dispose() {
    _autosaveDebounce?.cancel();
    _overallRemarksController.dispose();
    for (final c in _criterionControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AcademicRubricScorecard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final templateChanged = widget.template != null && widget.template != oldWidget.template;
    final identityChanged = widget.candidateId != oldWidget.candidateId || widget.assessorId != oldWidget.assessorId;
    if (templateChanged || identityChanged) {
      setState(() {
        if (widget.template != null) {
          _currentTemplate = widget.template!;
        }
        _initializeAssessmentFromSources();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _notifyScoreChanged();
      });
    } else if (widget.externalScores != null && !_isSubmitted) {
      bool diff = false;
      for (final entry in widget.externalScores!.entries) {
        if (_assessment.getScore(entry.key) != entry.value) {
          diff = true;
          break;
        }
      }
      if (diff) {
        setState(() {
          for (final entry in widget.externalScores!.entries) {
            _assessment.setScore(entry.key, entry.value);
          }
        });
      }
    }
  }

  void _notifyScoreChanged() {
    final score = _assessment.calculateTotalScore(_currentTemplate);
    final verdict = _currentTemplate.outcomeMapping.evaluateOutcome(score);
    widget.onScoreChanged?.call(score, verdict);
    widget.onScoresMapChanged?.call(Map<String, int>.from(_assessment.scores), score, verdict);
  }

  void _onTemplateSelected(RubricTemplate newTemplate) {
    setState(() {
      _currentTemplate = newTemplate;
      _assessment = RubricAssessment(
        templateId: newTemplate.id,
        candidateId: widget.candidateId,
        candidateName: widget.candidateName,
      );
      for (final criterion in newTemplate.criteria) {
        _assessment.setScore(criterion.id, 4);
        _criterionControllers.putIfAbsent(criterion.id, () => TextEditingController());
      }
    });
    _notifyScoreChanged();
  }

  @override
  Widget build(BuildContext context) {
    final totalScore = _assessment.calculateTotalScore(_currentTemplate);
    final completionPct = _assessment.calculateCompletionPercentage(_currentTemplate);
    final calculatedOutcome = _currentTemplate.outcomeMapping.evaluateOutcome(totalScore);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Header & Live Scorecard Summary Card
        _buildScoreSummaryCard(totalScore, completionPct, calculatedOutcome),

        const SizedBox(height: OrbitSpacing.lg),

        // 2. Validation Error Banner (if incomplete submission attempted)
        if (_validationErrorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _validationErrorMessage!,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 16, color: Color(0xFF991B1B)),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => setState(() => _validationErrorMessage = null),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.lg),
        ],

        // 3. Template Switcher (if enabled)
        if (widget.allowTemplateSwitching) ...[
          _buildTemplateSwitcher(),
          const SizedBox(height: OrbitSpacing.lg),
        ],

        // 4. Criteria List
        ..._currentTemplate.criteria.map((criterion) => _buildCriterionCard(criterion)),

        const SizedBox(height: OrbitSpacing.lg),

        // 5. Overall Qualitative Comments
        _buildOverallCommentsCard(),

        const SizedBox(height: OrbitSpacing.lg),

        // 6. Action Controls Bar
        _buildActionButtons(totalScore, calculatedOutcome),
      ],
    );
  }

  Widget _buildScoreSummaryCard(double totalScore, double completionPct, String outcome) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F2A4A).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.analytics_outlined, color: Color(0xFF0F2A4A), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          widget.title ?? _currentTemplate.title,
                          style: OrbitTypography.sectionTitle(color: const Color(0xFF0F2A4A)),
                        ),
                        OrbitBadge(
                          label: _currentTemplate.formCode,
                          variant: OrbitBadgeVariant.primary,
                        ),
                        OrbitBadge(
                          label: _isSubmitted ? 'Submitted & Locked' : 'Draft (In Progress)',
                          variant: _isSubmitted ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
                        ),
                        if (_lastAutoSavedAt != null && !_isSubmitted)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFA7F3D0)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.cloud_done_outlined, size: 12, color: Color(0xFF059669)),
                                const SizedBox(width: 4),
                                Text(
                                  'Auto-saved ${_lastAutoSavedAt!.toLocal().toString().substring(11, 19)}',
                                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF059669)),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle ?? _currentTemplate.subtitle,
                      style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              // Live Total Score Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF091E42), Color(0xFF13427C)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF091E42).withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'TOTAL WEIGHTED SCORE',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF00C7B5),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${totalScore.toStringAsFixed(1)} / 100.0',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (widget.candidateName != null || widget.candidateId != null) ...[
            const SizedBox(height: OrbitSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      const Icon(Icons.person_pin_outlined, size: 18, color: Color(0xFF0F2A4A)),
                      Text(
                        '${widget.candidateName ?? "Candidate"} (${widget.candidateId ?? "ID Pending"})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                      ),
                      if (widget.programme != null) ...[
                        Text(
                          '·  ${widget.programme}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                        ),
                      ],
                      if (widget.faculty != null) ...[
                        Text(
                          '·  ${widget.faculty}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ],
                    ],
                  ),
                  if (widget.researchTitle != null && widget.researchTitle!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Research Title: ${widget.researchTitle}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const Padding(
            padding: EdgeInsets.symmetric(vertical: OrbitSpacing.md),
            child: Divider(color: OrbitColors.border),
          ),

          // Outcome & Audit Notes
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.gavel_rounded, color: Color(0xFF0F2A4A), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'CALCULATED RUBRIC VERDICT (PRELIMINARY GUIDANCE)',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: OrbitColors.textMuted),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              outcome,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F2A4A)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Icon(Icons.info_outline_rounded, color: Color(0xFFD97706), size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Note: Spreadsheet grading lookup table contains cutoffs for Resubmission (0–49.4), Major (49.5–69.4), and Minor (69.5–79.5+). "Passed without corrections" threshold requires OUM confirmation. Formal decision is certified on Form PGR11-2.',
                          style: TextStyle(fontSize: 11, color: Color(0xFF92400E), height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCriterionCard(RubricCriterion criterion) {
    final currentScore = _assessment.getScore(criterion.id);
    final isScored = currentScore != null;
    final scoreVal = currentScore ?? 0;
    final weightedPoints = criterion.weight * scoreVal;
    final isCommentOpen = _showCommentFields.contains(criterion.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isScored ? const Color(0xFFE2E8F0) : const Color(0xFFFCA5A5),
          width: isScored ? 1.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F2A4A),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'ITEM ${criterion.number.toString().replaceAll(RegExp(r'\.0$'), '')}',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        criterion.name,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0F2A4A)),
                      ),
                      if (criterion.chapter != null)
                        Text(
                          criterion.chapter!,
                          style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFBAE6FD)),
                  ),
                  child: Text(
                    'Weight: ${criterion.weight} · Points: ${weightedPoints.toStringAsFixed(1)} / ${criterion.maxScore.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0369A1)),
                  ),
                ),
              ],
            ),
          ),

          // Rating Selection Cards (5 levels: 4/3/2/1/0)
          Padding(
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 650;
                if (!isWide) {
                  return Column(
                    children: [
                      Row(
                        children: [
                          _buildRatingCard(criterion, 4, 'Level 4 (4)', 'EXCELLENT', const Color(0xFF10B981)),
                          const SizedBox(width: 8),
                          _buildRatingCard(criterion, 3, 'Level 3 (3)', 'GOOD', const Color(0xFF0284C7)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildRatingCard(criterion, 2, 'Level 2 (2)', 'FAIR', const Color(0xFFF59E0B)),
                          const SizedBox(width: 8),
                          _buildRatingCard(criterion, 1, 'Level 1 (1)', 'POOR', const Color(0xFFEF4444)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildRatingCard(criterion, 0, 'Level 0 (0)', 'UNSATISFACTORY', const Color(0xFF64748B)),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildRatingCard(criterion, 4, 'Level 4 (4)', 'EXCELLENT', const Color(0xFF10B981)),
                    const SizedBox(width: 8),
                    _buildRatingCard(criterion, 3, 'Level 3 (3)', 'GOOD', const Color(0xFF0284C7)),
                    const SizedBox(width: 8),
                    _buildRatingCard(criterion, 2, 'Level 2 (2)', 'FAIR', const Color(0xFFF59E0B)),
                    const SizedBox(width: 8),
                    _buildRatingCard(criterion, 1, 'Level 1 (1)', 'POOR', const Color(0xFFEF4444)),
                    const SizedBox(width: 8),
                    _buildRatingCard(criterion, 0, 'Level 0 (0)', 'UNSATISFACTORY', const Color(0xFF64748B)),
                  ],
                );
              },
            ),
          ),

          // Criterion Comment Field Toggle / Display
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      if (isCommentOpen) {
                        _showCommentFields.remove(criterion.id);
                      } else {
                        _showCommentFields.add(criterion.id);
                      }
                    });
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isCommentOpen ? Icons.remove_circle_outline : Icons.add_comment_outlined,
                        size: 14,
                        color: const Color(0xFF0284C7),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isCommentOpen ? 'Hide Specific Criterion Comment' : 'Add / View Specific Criterion Comment',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF0284C7)),
                      ),
                    ],
                  ),
                ),
                if (isCommentOpen) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _criterionControllers[criterion.id],
                    readOnly: widget.isReadOnly || _isSubmitted,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Enter assessor remarks for Item ${criterion.number.toString().replaceAll(RegExp(r'\.0$'), '')}...',
                      hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.all(10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                    ),
                    onChanged: (val) {
                      _assessment.setComment(criterion.id, val);
                      _scheduleAutosave();
                    },
                  ),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _buildRatingCard(
    RubricCriterion criterion,
    int ratingValue,
    String levelLabel,
    String tierName,
    Color themeColor,
  ) {
    final currentVal = _assessment.getScore(criterion.id);
    final isSelected = currentVal == ratingValue;
    final descriptor = criterion.getDescriptor(ratingValue);

    return Expanded(
      child: InkWell(
        onTap: widget.isReadOnly || _isSubmitted
            ? null
            : () {
                setState(() {
                  _assessment.setScore(criterion.id, ratingValue);
                  if (_validationErrorMessage != null && _assessment.isComplete(_currentTemplate)) {
                    _validationErrorMessage = null;
                  }
                  _saveCurrentState(isSubmitted: false);
                });
                _notifyScoreChanged();
              },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isSelected ? themeColor.withValues(alpha: 0.08) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? themeColor : const Color(0xFFE2E8F0),
              width: isSelected ? 2.0 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: isSelected ? themeColor : const Color(0xFF94A3B8), width: 1.5),
                      color: isSelected ? themeColor : Colors.transparent,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, size: 10, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tierName,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? themeColor : const Color(0xFF475569),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                descriptor,
                style: TextStyle(
                  fontSize: 11,
                  color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                  height: 1.3,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                ),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverallCommentsCard() {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.notes_rounded, color: Color(0xFF0F2A4A), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Overall Quantitative Rubric Comments & Scholarly Remarks',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F2A4A)),
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          TextField(
            controller: _overallRemarksController,
            readOnly: widget.isReadOnly || _isSubmitted,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Enter overall feedback regarding research methodology, scope, and defence readiness...',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onChanged: (val) {
              _assessment.overallComments = val;
              _scheduleAutosave();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(double totalScore, String outcome) {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          if (widget.onPrintPdf != null)
            OutlinedButton.icon(
              onPressed: widget.onPrintPdf,
              icon: const Icon(Icons.print_outlined, size: 16),
              label: const Text('Print Rubric PDF'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          const Spacer(),
          if (widget.onSaveDraft != null || true)
            OutlinedButton.icon(
              onPressed: _isSubmitted
                  ? null
                  : () {
                      _saveCurrentState(isSubmitted: false);
                      widget.onSaveDraft?.call();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Rubric evaluation draft saved successfully. Status: Draft (In Progress).'),
                          backgroundColor: OrbitColors.success,
                        ),
                      );
                    },
              icon: const Icon(Icons.save_outlined, size: 16),
              label: const Text('Save Draft Rubric'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: widget.isReadOnly || _isSubmitted
                ? null
                : () {
                    // Mandatory validation check
                    if (!_assessment.isComplete(_currentTemplate)) {
                      final missing = _assessment.getIncompleteCriteriaNames(_currentTemplate);
                      setState(() {
                        _validationErrorMessage =
                            'Cannot submit evaluation report: Mandatory evaluation criteria are incomplete (${missing.join(', ')}). All ${_currentTemplate.criteria.length} criteria must be scored.';
                      });
                      return;
                    }

                    setState(() {
                      _isSubmitted = true;
                      _assessment.isLocked = true;
                      _assessment.submittedAt = DateTime.now();
                      _assessment.overallComments = _overallRemarksController.text;
                      _validationErrorMessage = null;
                    });
                    _saveCurrentState(isSubmitted: true);
                    widget.onSubmitEvaluation?.call();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Form PGR11-1 finalized and submitted successfully (${totalScore.toStringAsFixed(1)}/100 · $outcome).'),
                        backgroundColor: OrbitColors.blueHorizon,
                      ),
                    );
                  },
            icon: const Icon(Icons.check_circle_outline, size: 16),
            label: Text(_isSubmitted ? 'Rubric Submitted & Locked' : 'Finalise & Lock Rubric'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F2A4A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateSwitcher() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          const Text('Select Rubric Template: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(width: 12),
          _buildTemplateChip(
            template: OumRubricTemplates.proposalDefenseQuantitative,
            label: 'PD Quantitative (13 Criteria)',
          ),
          const SizedBox(width: 8),
          _buildTemplateChip(
            template: OumRubricTemplates.vivaVoceQuantitative,
            label: 'Viva Voce Quantitative (15 Criteria)',
          ),
          const SizedBox(width: 8),
          _buildTemplateChip(
            template: OumRubricTemplates.qualitativeResearch,
            label: 'Qualitative Research (30 Dimensions)',
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateChip({required RubricTemplate template, required String label}) {
    final isSelected = _currentTemplate.id == template.id;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500)),
      selected: isSelected,
      onSelected: (val) {
        if (val) _onTemplateSelected(template);
      },
      selectedColor: const Color(0xFF0F2A4A),
      labelStyle: TextStyle(color: isSelected ? Colors.white : const Color(0xFF334155)),
    );
  }
}
