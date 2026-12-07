import '../../auth/doctoral_workspace.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../shared/services/shared_storage/shared_storage.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../../../canonical/models/assessor_appointment_models.dart';
import '../../../canonical/services/admin_template_repository.dart';
import '../../../canonical/services/assessor_appointment_service.dart';
import '../models/academic_report_forms.dart';
import '../models/academic_rubric_models.dart';
import '../../../shared/services/notifications/orbit_notification_service.dart';
import '../../../shared/services/pdf/official_letter_pdf_generator.dart';
import 'widgets/academic_gated_content.dart';
import 'widgets/academic_rubric_scorecard.dart';
import 'widgets/academic_workspace_header.dart';
import 'widgets/oum_cv_preview_modal.dart';
import 'widgets/pgr11_1_assessor_report_modal.dart';
import 'widgets/appointment_letter_and_acceptance_modal.dart';
import 'widgets/research_ethics_dossier_modal.dart';
import '../models/academic_profile_models.dart';
import '../../../canonical/services/proposal_payload_repository.dart';
import '../../../canonical/services/proposal_defence_report_repository.dart';
import '../../../shared/services/file_service/orbit_file_service.dart';
import '../../../shared/widgets/orbit_rich_editor_box.dart';
import '../../../shared/widgets/orbit_in_app_pdf_viewer.dart';
import '../../../shared/widgets/orbit_pdf_annotation_overlay.dart';
import '../../../shared/widgets/orbit_floating_window_scaffold.dart';
import '../../../canonical/services/session_reschedule_hub_service.dart';
import '../../../shared/widgets/session_reschedule_modals.dart';

/// Authoritative Proposal Defence Assessor Workspace for ORBIT.
class AssessorWorkspaceView extends StatefulWidget {
  const AssessorWorkspaceView({
    super.key,
    this.viewModel,
    this.academicId,
    this.assessorName,
    this.onNavigateToRoute,
    this.initialTab = 0,
    this.initialTabName,
    this.initialApplicationId,
  });

  final ApplicationsViewModel? viewModel;
  final String? academicId;
  final String? assessorName;
  final ValueChanged<String>? onNavigateToRoute;
  final int initialTab;
  final String? initialTabName;
  final String? initialApplicationId;

  @override
  State<AssessorWorkspaceView> createState() => _AssessorWorkspaceViewState();
}

class _AssessorWorkspaceViewState extends State<AssessorWorkspaceView> {
  late int _activeTab;
  int _selectedCandidateIndex = 0;
  double _currentScore = 100.0;
  String _calculatedVerdict = 'Minor Corrections (up to 3 months)';

  // 2-Pane Assessment Desk & Interactive PDF Markup State
  final GlobalKey<OrbitPdfAnnotationOverlayState> _pdfOverlayKey = GlobalKey<OrbitPdfAnnotationOverlayState>();
  int _currentPage = 1;
  int _zoomPercent = 100;
  bool _isFullscreen = false;
  String _searchQuery = '';
  AnnotationType _activeTool = AnnotationType.highlight;
  bool _isPdfMarkupInteractive = false;
  String _activeMarkupColorHex = '#FACC15';
  String _annotationFilter = 'All'; // 'All', 'Active', 'Resolved'
  final TextEditingController _commentInputController = TextEditingController();
  bool _showAssessorReportInRightPane = true;
  bool _isReportPaneMaximized = false;
  bool _isReportPaneMinimized = false;
  final ValueNotifier<int> _deskSyncNotifier = ValueNotifier<int>(0);
  DateTime? _annotationSavedAt;
  bool _isContinuousScrollView = false;
  bool _isFitWidth = true;
  bool _isPdfMode = true; // Authentic PDF manuscript viewer by default
  bool _showSearchBar = false;
  final TextEditingController _searchController = TextEditingController();
  int _searchMatchIndex = 0;
  List<int> _searchMatchPages = [];
  bool _hasSearched = false;
  String _selectedTextSnippet = '';

  String _applicationIdFor(AssessorAppointment apt) {
    final isSazrin = apt.candidateMatric == 'CGS-2026-PROP' ||
        apt.candidateName.toLowerCase().contains('sazrin');
    return isSazrin ? 'APP-2026-SAZRIN-PGR12-1' : 'APP-${apt.candidateMatric}-PGR12-1';
  }

  String _documentIdFor(AssessorAppointment apt) {
    final isSazrin = apt.candidateMatric == 'CGS-2026-PROP' ||
        apt.candidateName.toLowerCase().contains('sazrin');
    return isSazrin ? 'OUM-DBA-2026-PROP' : 'OUM-${apt.candidateMatric}-PROP';
  }

  // Form PGR11-1 Proposal Defence Assessor Report & Autosave state
  int _dockedReportMode = 0; // 0: Form PGR11-1 (Qualitative Report), 1: Proposal Rubric (13 Criteria)
  String _pgr11_1Verdict = 'Category 1: Passed without corrections';
  Timer? _reportAutosaveTimer;
  bool _isLoadingReportState = false;
  final TextEditingController _titleAndProblemController = TextEditingController(
    text: 'Research problem is well-articulated, establishing clear justification within Malaysian public sector performance governance contexts.',
  );
  final TextEditingController _objectivesController = TextEditingController(
    text: 'Research questions and objectives align solidly with the theoretical hypotheses and empirical inquiry.',
  );
  final TextEditingController _scopeAndSignificanceController = TextEditingController(
    text: 'Scope encompasses Malaysian federal administrative departments, offering high institutional policy significance.',
  );

  // Form PGR11-1 Proposal Defence Assessor Rubric state (13 Authoritative Criteria · 100 Points — Live Synced)
  Map<String, int> _pgr12_1Scores = {
    for (final c in OumRubricTemplates.proposalDefenseQuantitative.criteria) c.id: 4,
  };
  final TextEditingController _pgr12_1CommentsController = TextEditingController(
    text: 'The candidate demonstrates rigorous conceptual foundations and a sound empirical strategy for doctoral qualification. Minor updates to sample stratifications recommended.',
  );
  bool _isPgr12_1ReportLocked = false;
  DateTime? _pgr12_1DraftSavedAt;

  String get _autosaveBadgeText {
    if (_pgr12_1DraftSavedAt == null) return 'Auto-save active';
    final t = _pgr12_1DraftSavedAt!.toLocal().toString();
    return 'Auto-saved ${t.length >= 19 ? t.substring(11, 19) : t}';
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _deskSyncNotifier.value++;
  }

  void _openUndockedCombinedAssessorDesk(
    AssessorAppointment appointment,
    OrbitPlatformFile proposalFile,
  ) {
    if (_isReportPaneMaximized) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _isReportPaneMaximized = true;
      _isReportPaneMinimized = false;
      _showAssessorReportInRightPane = true;
    });

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Undocked Assessment Desk',
      barrierColor: Colors.black.withValues(alpha: 0.25),
      transitionDuration: Duration.zero,
      pageBuilder: (dialogCtx, _, _) {
        return ValueListenableBuilder<int>(
          valueListenable: _deskSyncNotifier,
          builder: (ctx, _, _) {
            final liveAnnotations = AssessorAppointmentService.getScopedAnnotations(
              assessorId: appointment.assessorId,
              applicationId: _applicationIdFor(appointment),
              documentVersion: 'v1.0',
            );
            return OrbitFloatingWindowScaffold(
              title: 'Undocked Full-Screen Assessment Desk — Proposal Viewer & Report (PGR11-1)',
              subtitle: '${appointment.candidateName} (${appointment.candidateMatric}) · ${appointment.programmeName}',
              icon: Icons.open_in_full_rounded,
              headerColor: const Color(0xFF0F2A4A),
              startMaximized: true,
              initialWidth: 1360,
              initialHeight: 860,
              minWidth: 880,
              minHeight: 560,
              onClose: () => Navigator.of(dialogCtx).pop(),
              body: LayoutBuilder(
                builder: (context, box) {
                  final effectiveH = box.maxHeight < 760 ? 760.0 : box.maxHeight - 24;
                  final effectiveW = box.maxWidth < 980 ? 980.0 : box.maxWidth - 24;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: effectiveW,
                        height: effectiveH,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: _showAssessorReportInRightPane ? 6 : 10,
                              child: _buildCentreViewerPane(appointment, liveAnnotations, proposalFile),
                            ),
                            if (_showAssessorReportInRightPane) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 4,
                                child: _buildRightAssessorReportPane(appointment, proposalFile),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      if (mounted) {
        setState(() {
          _isReportPaneMaximized = false;
        });
      }
    });
  }

  String get _annotationAutosaveBadgeText {
    if (_annotationSavedAt == null) return 'Annotations Auto-save Ready';
    final t = _annotationSavedAt!.toLocal().toString();
    return 'Annotations Auto-saved ${t.length >= 19 ? t.substring(11, 19) : t}';
  }

  static String _rubricClassificationLabel(int level) {
    switch (level) {
      case 4:
        return 'EXCELLENT';
      case 3:
        return 'GOOD';
      case 2:
        return 'FAIR';
      case 1:
        return 'POOR';
      default:
        return 'UNSATISFACTORY';
    }
  }

  String _extractSearchSnippet(String text, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty || text.isEmpty) return '';
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final idx = clean.toLowerCase().indexOf(q);
    if (idx == -1) return '';
    final start = (idx - 45).clamp(0, clean.length);
    final end = (idx + q.length + 65).clamp(0, clean.length);
    final prefix = start > 0 ? '...' : '';
    final suffix = end < clean.length ? '...' : '';
    return '$prefix${clean.substring(start, end)}$suffix';
  }

  void _recomputeRubricTotalsFromMap() {
    const template = OumRubricTemplates.proposalDefenseQuantitative;
    double total = 0.0;
    for (final crit in template.criteria) {
      final rating = _pgr12_1Scores[crit.id] ?? 4;
      total += crit.weight * rating;
    }
    _currentScore = total;
    _calculatedVerdict = template.outcomeMapping.evaluateOutcome(total);
  }

  void _syncCandidateEvaluationState([AssessorAppointment? explicitApt]) {
    final apt = explicitApt ?? _currentAppointment;
    if (apt == null) return;
    _isLoadingReportState = true;
    const template = OumRubricTemplates.proposalDefenseQuantitative;
    final assessorKey = apt.academicId.trim().toUpperCase();
    final candKey = apt.candidateMatric.trim().toUpperCase();
    final rubricKey = 'rubric_state_${assessorKey}_${candKey}_${template.id}';
    final fallbackRubricKey = 'rubric_state_${candKey}_${template.id}';
    final appId = candKey == 'CGS-2026-PROP' ? 'APP-2026-SAZRIN-PGR12-1' : 'APP-$candKey';
    final reportKey = 'orbit_pgr12_1_rep_${assessorKey}_${appId.toUpperCase()}_v1.0';

    // Default all 13 criteria to 4 (synced with AcademicRubricScorecard default)
    _pgr12_1Scores = {
      for (final c in template.criteria) c.id: 4,
    };
    _isPgr12_1ReportLocked = false;

    // 1. Restore from unified rubric storage if present
    final savedRubric = SharedStorageService.getString(rubricKey) ?? SharedStorageService.getString(fallbackRubricKey);
    if (savedRubric != null && savedRubric.isNotEmpty) {
      try {
        final raw = jsonDecode(savedRubric) as Map<String, dynamic>;
        if (raw['scores'] is Map) {
          (raw['scores'] as Map).forEach((k, v) {
            if (v is num) _pgr12_1Scores[k.toString()] = v.toInt();
          });
        }
        if (raw['isSubmitted'] == true) {
          _isPgr12_1ReportLocked = true;
        }
      } catch (_) {}
    }

    // Default qualitative report text tailored to this specific candidate dossier (overridden below if saved draft exists)
    final isSazrinCand = candKey == 'CGS-2026-PROP' || apt.candidateName.toLowerCase().contains('sazrin');
    if (isSazrinCand) {
      _titleAndProblemController.text =
          'Research problem is well-articulated, establishing clear justification within Malaysian public sector performance governance contexts.';
      _objectivesController.text =
          'Research questions and objectives align solidly with the theoretical hypotheses and empirical inquiry.';
      _scopeAndSignificanceController.text =
          'Scope encompasses Malaysian federal administrative departments, offering high institutional policy significance.';
      _termDefController.text =
          'Key terms (public service motivation, organizational culture, job performance metrics) are operationally defined with appropriate boundaries for Malaysian public sector agencies.';
      _litReviewController.text =
          'Literature review rigorously examines public sector performance management frameworks and public service motivation models from 2020 to 2026.';
      _methodologyController.text =
          'Empirical survey design across public service agencies is methodologically sound. Stratified sampling plan is well-specified.';
      _recommendationsController.text =
          'Validate survey instruments across state-level administrative bodies in addition to federal ministries in phase 2.';
      _compulsoryAmendmentsController.text =
          'Incorporate civil service appraisal circular compliance metrics into the quantitative questionnaire design.';
      _pgr12_1CommentsController.text =
          'The candidate demonstrates rigorous conceptual foundations and a sound empirical strategy for doctoral qualification. Minor updates to sample stratifications recommended.';
    } else {
      _titleAndProblemController.text =
          'Research problem for "${apt.researchTitle}" (${apt.candidateName}) is clearly framed and aligned with ${apt.programmeName} doctoral standards.';
      _objectivesController.text =
          'Research objectives and questions coherently address key mediating relationships proposed by ${apt.candidateName}.';
      _scopeAndSignificanceController.text =
          'Empirical scope within ${apt.candidateFacultyName} provides clear theoretical and industry significance.';
      _termDefController.text =
          'Core constructs (${apt.keywords.take(3).join(", ")}) are operationally defined for measurement validity.';
      _litReviewController.text =
          'Literature synthesis demonstrates strong command of contemporary 2020-2026 scholarship relevant to ${apt.candidateName}\'s study.';
      _methodologyController.text =
          'Quantitative/mixed-methods survey design and structural modeling approach are methodologically appropriate.';
      _recommendationsController.text =
          'Strengthen pilot-testing reliability reporting and clarify sampling frame inclusion criteria.';
      _compulsoryAmendmentsController.text =
          'Refine measurement item wording for construct discriminant validity prior to final fieldwork.';
      _pgr12_1CommentsController.text =
          '${apt.candidateName} (${apt.candidateMatric}) presents a well-structured doctoral proposal with minor methodological refinements advised.';
    }

    // 2. Restore qualitative report fields & timestamp
    final rawRep = SharedStorageService.getString(reportKey);
    if (rawRep != null && rawRep.isNotEmpty) {
      try {
        final data = jsonDecode(rawRep) as Map<String, dynamic>;
        if (savedRubric == null && data['scores'] is Map) {
          final sc = data['scores'] as Map<String, dynamic>;
          _pgr12_1Scores = sc.map((k, v) => MapEntry(k, (v as num).toInt()));
        }
        if (data['comments'] is String) _pgr12_1CommentsController.text = data['comments'] as String;
        if (data['titleAndProblem'] is String) _titleAndProblemController.text = data['titleAndProblem'] as String;
        if (data['objectives'] is String) _objectivesController.text = data['objectives'] as String;
        if (data['scopeAndSignificance'] is String) _scopeAndSignificanceController.text = data['scopeAndSignificance'] as String;
        if (data['termDef'] is String) _termDefController.text = data['termDef'] as String;
        if (data['litReview'] is String) _litReviewController.text = data['litReview'] as String;
        if (data['methodology'] is String) _methodologyController.text = data['methodology'] as String;
        if (data['recommendations'] is String) _recommendationsController.text = data['recommendations'] as String;
        if (data['compulsoryAmendments'] is String) _compulsoryAmendmentsController.text = data['compulsoryAmendments'] as String;
        if (data['verdict'] is String) _pgr11_1Verdict = data['verdict'] as String;
        if (data['isLocked'] == true) _isPgr12_1ReportLocked = true;
        if (data['savedAt'] is String) {
          _pgr12_1DraftSavedAt = DateTime.tryParse(data['savedAt'] as String);
        }
      } catch (_) {}
    }

    _recomputeRubricTotalsFromMap();
    _isLoadingReportState = false;
  }

  void _persistUnifiedRubricAndReport(AssessorAppointment apt, {bool isLocked = false}) {
    const template = OumRubricTemplates.proposalDefenseQuantitative;
    final assessorKey = apt.academicId.trim().toUpperCase();
    final candKey = apt.candidateMatric.trim().toUpperCase();
    final rubricKey = 'rubric_state_${assessorKey}_${candKey}_${template.id}';
    final fallbackRubricKey = 'rubric_state_${candKey}_${template.id}';
    final appId = candKey == 'CGS-2026-PROP' ? 'APP-2026-SAZRIN-PGR12-1' : 'APP-$candKey';
    final reportKey = 'orbit_pgr12_1_rep_${assessorKey}_${appId.toUpperCase()}_v1.0';

    _pgr12_1DraftSavedAt = DateTime.now();

    // Update unified rubric storage so AcademicRubricScorecard stays 1:1 synced
    Map<String, dynamic> existingRubric = {};
    final prevRubric = SharedStorageService.getString(rubricKey);
    if (prevRubric != null && prevRubric.isNotEmpty) {
      try {
        existingRubric = Map<String, dynamic>.from(jsonDecode(prevRubric) as Map);
      } catch (_) {}
    }
    existingRubric['candidateId'] = apt.candidateMatric;
    existingRubric['assessorId'] = apt.academicId;
    existingRubric['templateId'] = template.id;
    existingRubric['scores'] = _pgr12_1Scores;
    existingRubric['isSubmitted'] = isLocked || (existingRubric['isSubmitted'] == true);
    existingRubric['autoSavedAt'] = _pgr12_1DraftSavedAt!.toIso8601String();
    final rubricJson = jsonEncode(existingRubric);
    SharedStorageService.setString(rubricKey, rubricJson);
    SharedStorageService.setString(fallbackRubricKey, rubricJson);

    // Update qualitative report storage
    final repData = {
      'assessorId': apt.academicId,
      'applicationId': appId,
      'candidateId': apt.candidateMatric,
      'documentVersion': 'v1.0',
      'scores': _pgr12_1Scores,
      'comments': _pgr12_1CommentsController.text,
      'titleAndProblem': _titleAndProblemController.text,
      'objectives': _objectivesController.text,
      'scopeAndSignificance': _scopeAndSignificanceController.text,
      'termDef': _termDefController.text,
      'litReview': _litReviewController.text,
      'methodology': _methodologyController.text,
      'recommendations': _recommendationsController.text,
      'compulsoryAmendments': _compulsoryAmendmentsController.text,
      'verdict': _pgr11_1Verdict,
      'isLocked': isLocked || _isPgr12_1ReportLocked,
      'savedAt': _pgr12_1DraftSavedAt!.toIso8601String(),
    };
    SharedStorageService.setString(reportKey, jsonEncode(repData));
  }

  void _scheduleReportAutosave() {
    if (_isLoadingReportState || _isPgr12_1ReportLocked) return;
    _reportAutosaveTimer?.cancel();
    _reportAutosaveTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      final apt = _currentAppointment;
      if (apt != null) {
        setState(() {
          _persistUnifiedRubricAndReport(apt, isLocked: _isPgr12_1ReportLocked);
        });
      }
    });
  }

  void _savePgr12_1Draft(String assessorId, String applicationId) {
    final apt = _currentAppointment;
    if (apt != null) {
      _recomputeRubricTotalsFromMap();
      _persistUnifiedRubricAndReport(apt, isLocked: _isPgr12_1ReportLocked);
      setState(() {});
    }
  }

  void _finaliseAndLockPgr12_1Report(String assessorId, String applicationId) {
    _isPgr12_1ReportLocked = true;
    final apt = _currentAppointment;
    if (apt != null) {
      _recomputeRubricTotalsFromMap();
      _persistUnifiedRubricAndReport(apt, isLocked: true);
      setState(() {});
    }
  }

  void _performSearch(String query, List<String> pages) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() {
        _searchQuery = '';
        _searchMatchPages = [];
        _searchMatchIndex = 0;
        _hasSearched = false;
      });
      return;
    }
    final matches = <int>[];
    for (int i = 0; i < pages.length; i++) {
      if (pages[i].toLowerCase().contains(q)) {
        matches.add(i + 1);
      }
    }
    setState(() {
      _searchQuery = query;
      _searchMatchPages = matches;
      _searchMatchIndex = 0;
      _hasSearched = true;
      if (matches.isNotEmpty) {
        _currentPage = matches[0];
      }
    });
  }

  void _nextSearchMatch() {
    if (_searchMatchPages.isEmpty) return;
    setState(() {
      _searchMatchIndex = (_searchMatchIndex + 1) % _searchMatchPages.length;
      _currentPage = _searchMatchPages[_searchMatchIndex];
    });
  }

  void _prevSearchMatch() {
    if (_searchMatchPages.isEmpty) return;
    setState(() {
      _searchMatchIndex = (_searchMatchIndex - 1 + _searchMatchPages.length) % _searchMatchPages.length;
      _currentPage = _searchMatchPages[_searchMatchIndex];
    });
  }

  Widget _buildHighlightedText(
    String text,
    String query,
    double fontSize, {
    List<AssessorAnnotation> pageAnnotations = const [],
    bool enableSelectionCapture = false,
  }) {
    final qLower = query.trim().toLowerCase();
    final activeTextMarks = pageAnnotations
        .where((a) => (a.selectedText ?? '').trim().isNotEmpty)
        .toList();

    if (qLower.isEmpty && activeTextMarks.isEmpty) {
      return SelectableText(
        text,
        onSelectionChanged: enableSelectionCapture
            ? (selection, _) {
                if (selection.isValid && !selection.isCollapsed) {
                  final start = selection.start.clamp(0, text.length);
                  final end = selection.end.clamp(0, text.length);
                  if (end > start && mounted) {
                    setState(() {
                      _selectedTextSnippet = text.substring(start, end).trim();
                    });
                  }
                }
              }
            : null,
        style: TextStyle(
          fontSize: fontSize,
          fontFamily: 'serif',
          height: 1.6,
          color: const Color(0xFF1E293B),
        ),
      );
    }

    // Build non-overlapping styled intervals across `text` for search matches and saved inline annotations
    final len = text.length;
    final lowerText = text.toLowerCase();
    final List<({int start, int end, TextStyle style})> spansSpec = [];

    for (final ann in activeTextMarks) {
      final needle = (ann.selectedText ?? '').trim().toLowerCase();
      if (needle.isEmpty) continue;
      int pos = 0;
      while (pos < len) {
        final found = lowerText.indexOf(needle, pos);
        if (found == -1) break;
        Color markColor = const Color(0xFFFACC15);
        try {
          final clean = ann.colorHex.replaceAll('#', '');
          if (clean.length == 6) {
            markColor = Color(0xFF000000 | int.parse(clean, radix: 16));
          }
        } catch (_) {}

        final TextStyle annStyle;
        switch (ann.type) {
          case AnnotationType.underline:
            annStyle = TextStyle(
              decoration: TextDecoration.underline,
              decorationColor: markColor,
              decorationThickness: 2.6,
              backgroundColor: markColor.withValues(alpha: 0.14),
            );
            break;
          case AnnotationType.strikethrough:
            annStyle = const TextStyle(
              decoration: TextDecoration.lineThrough,
              decorationColor: Color(0xFFDC2626),
              decorationThickness: 2.2,
              backgroundColor: Color(0xFFFEE2E2),
            );
            break;
          case AnnotationType.stickyComment:
          case AnnotationType.textComment:
            annStyle = TextStyle(
              backgroundColor: const Color(0xFFFEF08A),
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationStyle: TextDecorationStyle.dotted,
              decorationColor: markColor,
            );
            break;
          case AnnotationType.highlight:
          case AnnotationType.freehandMarker:
            annStyle = TextStyle(
              backgroundColor: markColor.withValues(alpha: 0.42),
              color: const Color(0xFF0F172A),
            );
            break;
        }
        spansSpec.add((start: found, end: found + needle.length, style: annStyle));
        pos = found + needle.length;
      }
    }

    if (qLower.isNotEmpty) {
      int pos = 0;
      while (pos < len) {
        final found = lowerText.indexOf(qLower, pos);
        if (found == -1) break;
        spansSpec.add((
          start: found,
          end: found + qLower.length,
          style: const TextStyle(
            backgroundColor: Color(0xFFFEF08A),
            color: Color(0xFF854D0E),
            fontWeight: FontWeight.bold,
          ),
        ));
        pos = found + qLower.length;
      }
    }

    spansSpec.sort((a, b) => a.start.compareTo(b.start));

    final spans = <TextSpan>[];
    int cursor = 0;
    for (final s in spansSpec) {
      if (s.end <= cursor) continue;
      final effStart = s.start < cursor ? cursor : s.start;
      if (effStart > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, effStart)));
      }
      spans.add(TextSpan(text: text.substring(effStart, s.end), style: s.style));
      cursor = s.end;
    }
    if (cursor < len) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return SelectableText.rich(
      TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontFamily: 'serif',
          height: 1.6,
          color: const Color(0xFF1E293B),
        ),
        children: spans,
      ),
      onSelectionChanged: enableSelectionCapture
          ? (selection, _) {
              if (selection.isValid && !selection.isCollapsed) {
                final start = selection.start.clamp(0, text.length);
                final end = selection.end.clamp(0, text.length);
                if (end > start && mounted) {
                  setState(() {
                    _selectedTextSnippet = text.substring(start, end).trim();
                  });
                }
              }
            }
          : null,
    );
  }



  // Qualitative feedback fields for Form PGR11-2
  final TextEditingController _termDefController = TextEditingController(
    text: 'Key terms (public service motivation, organizational culture, job performance metrics) are operationally defined with appropriate boundaries for Malaysian public sector agencies.',
  );
  final TextEditingController _litReviewController = TextEditingController(
    text: 'Literature review rigorously examines public sector performance management frameworks and public service motivation models from 2020 to 2026.',
  );
  final TextEditingController _methodologyController = TextEditingController(
    text: 'Empirical survey design across public service agencies is methodologically sound. Stratified sampling plan is well-specified.',
  );
  final TextEditingController _recommendationsController = TextEditingController(
    text: 'Validate survey instruments across state-level administrative bodies in addition to federal ministries in phase 2.',
  );
  final TextEditingController _compulsoryAmendmentsController = TextEditingController(
    text: 'Incorporate civil service appraisal circular compliance metrics into the quantitative questionnaire design.',
  );

  @override
  void initState() {
    super.initState();
    int tab = widget.initialTab;
    if (widget.initialTabName != null) {
      final t = widget.initialTabName!.toLowerCase();
      if (t == 'appointments' || t == 'appointment' || t == '1') {
        tab = 1;
      } else if (t == 'dossier' || t == 'proposal' || t == '0') {
        tab = 0;
      }
    }
    _activeTab = tab.clamp(0, 6);

    if (widget.initialApplicationId != null && widget.initialApplicationId!.isNotEmpty) {
      final roster = _roster;
      final target = widget.initialApplicationId!.toLowerCase();
      final idx = roster.indexWhere((a) =>
          a.appointmentId.toLowerCase() == target ||
          a.referenceNumber.toLowerCase() == target ||
          a.candidateId.toLowerCase() == target ||
          a.candidateMatric.toLowerCase() == target ||
          (target.contains('sazrin') && a.candidateName.toLowerCase().contains('sazrin')));
      if (idx != -1) {
        _selectedCandidateIndex = idx;
      }
    }

    _syncCandidateEvaluationState();

    // Attach real-time debounced autosave listeners to all qualitative report fields
    for (final ctrl in [
      _titleAndProblemController,
      _objectivesController,
      _scopeAndSignificanceController,
      _termDefController,
      _litReviewController,
      _methodologyController,
      _recommendationsController,
      _compulsoryAmendmentsController,
      _pgr12_1CommentsController,
    ]) {
      ctrl.addListener(_scheduleReportAutosave);
    }
  }

  @override
  void dispose() {
    _reportAutosaveTimer?.cancel();
    for (final ctrl in [
      _titleAndProblemController,
      _objectivesController,
      _scopeAndSignificanceController,
      _termDefController,
      _litReviewController,
      _methodologyController,
      _recommendationsController,
      _compulsoryAmendmentsController,
      _pgr12_1CommentsController,
    ]) {
      ctrl.removeListener(_scheduleReportAutosave);
    }
    _commentInputController.dispose();
    _searchController.dispose();
    _pgr12_1CommentsController.dispose();
    _termDefController.dispose();
    _litReviewController.dispose();
    _methodologyController.dispose();
    _recommendationsController.dispose();
    _compulsoryAmendmentsController.dispose();
    _titleAndProblemController.dispose();
    _objectivesController.dispose();
    _scopeAndSignificanceController.dispose();
    super.dispose();
  }

  String get _currentAcademicId {
    final prof = InstitutionConfig.activeProfile;
    return widget.academicId ?? prof.academicId ?? prof.id;
  }

  List<AssessorAppointment> get _roster {
    return AssessorAppointmentService.getActiveAssessorCandidatesForAcademic(_currentAcademicId);
  }

  AssessorAppointment? get _currentAppointment {
    final list = _roster;
    if (list.isEmpty) return null;
    final idx = _selectedCandidateIndex.clamp(0, list.length - 1);
    return list[idx];
  }

  @override
  Widget build(BuildContext context) {
    final verified = DoctoralWorkspaceScope.maybeOf(context);
    if (verified != null) return DoctoralWorkspaceRecords(scope: verified);
    final activeProf = InstitutionConfig.activeProfile;
    final roster = _roster;
    final isAssessor = activeProf.isAssessor || (widget.academicId != null && widget.academicId!.isNotEmpty);
    if (!isAssessor || roster.isEmpty) {
      final historicalList = AssessorAppointmentService.getHistoricalAppointmentsForAcademic(_currentAcademicId);
      final hasHistorical = historicalList.isNotEmpty;

      return SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AcademicWorkspaceHeader(
              title: 'Proposal Defense Assessor Workspace',
              subtitle: 'Academic Account: ${activeProf.displayName}',
              portalModeBadge: 'MQA QUALITY ASSURANCE PANEL',
              statusMetrics: [
                const HeaderMetricItem(
                  label: 'Appointment Status',
                  value: 'No Active Appointment',
                  valueColor: Color(0xFF64748B),
                  dotColor: Color(0xFF94A3B8),
                ),
                const HeaderMetricItem(
                  label: 'Pending Dossiers',
                  value: '0 Assessments',
                  valueColor: Color(0xFF64748B),
                ),
              ],
              actions: [
                OutlinedButton.icon(
                  onPressed: () {
                    final academicProfile = AcademicProfileRepository.getProfileByName(activeProf.displayName);
                    OumCvPreviewModal.show(context, profile: academicProfile.toAdminView());
                  },
                  icon: const Icon(Icons.description_outlined, size: 16, color: Colors.white),
                  label: const Text('View OUM Academic Profile / CV', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF4A6B8A)),
                    backgroundColor: const Color(0xFF1E3A5F),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: OrbitSpacing.lg),
            const OrbitCard(
              child: Padding(
                padding: EdgeInsets.all(OrbitSpacing.xl),
                child: Column(
                  children: [
                    Icon(Icons.assignment_late_outlined, size: 48, color: Color(0xFF94A3B8)),
                    SizedBox(height: OrbitSpacing.md),
                    Text(
                      'No Active Assessor Appointment',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    SizedBox(height: OrbitSpacing.xs),
                    Text(
                      'There are no proposal defence assessor appointments or pending evaluation dossiers assigned to this academic account.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ),
            if (hasHistorical) ...[
              const SizedBox(height: OrbitSpacing.lg),
              for (final hist in historicalList) ...[
                _buildHistoricalSupersededAuditCard(hist),
                const SizedBox(height: OrbitSpacing.md),
              ],
            ],
          ],
        ),
      );
    }

    final appointment = _currentAppointment!;
    final isAccepted = appointment.status.isAcceptedAndActive;

    return AnimatedBuilder(
      animation: Listenable.merge([
        if (widget.viewModel != null) widget.viewModel!,
        SessionRescheduleHubService.instance,
      ]),
      builder: (context, _) {
        final isViewerFullscreen = _isFullscreen && _activeTab == 3;
        return SingleChildScrollView(
          padding: EdgeInsets.all(isViewerFullscreen ? OrbitSpacing.sm : OrbitSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isViewerFullscreen) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F2A4A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.fullscreen_rounded, color: Color(0xFF00C7B5), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'FULLSCREEN PROPOSAL ASSESSMENT DESK · ${appointment.candidateName} (${appointment.candidateMatric})',
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => setState(() => _isFullscreen = false),
                        icon: const Icon(Icons.fullscreen_exit, size: 16),
                        label: const Text('Exit Fullscreen', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F2A4A),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // 1. Navy Header (Role switching maintained in left sidebar)
                _buildWorkspaceHeader(appointment, isAccepted),

                if (roster.length > 1) ...[
                  _buildCandidateSelector(roster),
                ],

                const SizedBox(height: OrbitSpacing.lg),

                // 2. Secondary Quick-Navigation Tab Bar (7 sub-tabs)
                _buildSubTabBar(),

                const SizedBox(height: OrbitSpacing.lg),
              ],

              // 3. Tab Body
              _buildTabContent(appointment),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCandidateSelector(List<AssessorAppointment> roster) {
    return Container(
      margin: const EdgeInsets.only(top: OrbitSpacing.md),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.school_outlined, size: 20, color: Color(0xFF0F2A4A)),
          const SizedBox(width: 10),
          const Text(
            'Assigned Assessor Dossier:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: roster.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final apt = entry.value;
                  final isSelected = _selectedCandidateIndex == idx;
                  final isAccepted = apt.status.isAcceptedAndActive;
                  final shortProg = apt.programmeName.contains("(")
                      ? apt.programmeName.split("(").last.replaceAll(")", "")
                      : apt.programmeName;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${apt.candidateName} (${apt.candidateMatric} · $shortProg)'),
                      selected: isSelected,
                      onSelected: (val) {
                        if (val) {
                          setState(() {
                            _selectedCandidateIndex = idx;
                            _currentPage = 1;
                            _syncCandidateEvaluationState(roster[idx]);
                          });
                        }
                      },
                      selectedColor: const Color(0xFF0F2A4A),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : const Color(0xFF334155),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 12,
                      ),
                      avatar: Icon(
                        isAccepted ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
                        size: 16,
                        color: isSelected
                            ? (isAccepted ? const Color(0xFF00C7B5) : const Color(0xFFFBBF24))
                            : (isAccepted ? Colors.green : Colors.amber),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoricalSupersededAuditCard(AssessorAppointment hist) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.history_edu_outlined, color: Color(0xFFB45309), size: 22),
              SizedBox(width: 10),
              Text(
                'Historical Assessor Appointment Record (Auditable)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF92400E)),
              ),
            ],
          ),
          const Divider(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Color(0xFFB45309), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Record Status: ${hist.status.displayName}\n'
                    'This historical appointment has been formally superseded and withdrawn per OUMGC panel reconstitution directive. '
                    'It does not count toward the active assessor candidate badge, does not permit rubric submission, '
                    'and carries no external assessor honorarium entitlement.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF78350F), height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildKeyVal('Reference Number', hist.referenceNumber),
          _buildKeyVal('Candidate', '${hist.candidateName} (${hist.candidateMatric})'),
          _buildKeyVal('Programme', '${hist.programmeName} — ${hist.candidateFacultyName}'),
          _buildKeyVal('Historical Role', hist.role),
          _buildKeyVal('Research Title', hist.researchTitle),
          _buildKeyVal('Superseded Date', _formatDate(hist.supersededDate ?? DateTime(2026, 10, 11))),
          _buildKeyVal('Reason for Withdrawal', hist.supersededReason ?? 'Expertise mismatch per OUMGC panel reconstitution'),
          _buildKeyVal('Honorarium Eligibility', hist.paymentEligibilityStatus),
        ],
      ),
    );
  }



  Widget _buildWorkspaceHeader(AssessorAppointment appointment, bool isAccepted) {
    return AcademicWorkspaceHeader(
      title: 'Proposal Defense Assessor Workspace',
      subtitle: 'Candidate: ${appointment.candidateName} (${appointment.candidateMatric}) • Programme: ${appointment.programmeName} • Faculty: ${appointment.candidateFacultyName}',
      portalModeBadge: 'MQA QUALITY ASSURANCE PANEL',
      statusMetrics: [
        HeaderMetricItem(
          label: 'Appointment Status',
          value: isAccepted ? 'Accepted & Active' : 'Offered (Pending Acceptance)',
          valueColor: isAccepted ? const Color(0xFF00C7B5) : const Color(0xFFFBBF24),
          dotColor: isAccepted ? const Color(0xFF00C7B5) : const Color(0xFFFBBF24),
        ),
        HeaderMetricItem(
          label: 'Proposal Verification',
          value: appointment.candidateMatric,
        ),
        HeaderMetricItem(
          label: 'Current Rubric Score',
          value: '${_currentScore.toStringAsFixed(1)} / 100',
        ),
        HeaderMetricItem(
          label: 'Calculated Verdict',
          value: _calculatedVerdict,
          valueColor: const Color(0xFF00C7B5),
        ),
      ],
      unreadNotificationsCount: 0,
      onProfilePressed: () => widget.onNavigateToRoute?.call('academic_profile'),
      actions: [
        OutlinedButton.icon(
          onPressed: () => _handleResetAppointment(appointment),
          icon: const Icon(Icons.restart_alt_rounded, size: 16, color: Colors.white),
          label: const Text('Reset Simulation (Offer)', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF4A6B8A)),
            backgroundColor: const Color(0xFF1E3A5F),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () {
            final academicProfile = AcademicProfileRepository.getProfileByName(
              appointment.assessorName.isNotEmpty ? appointment.assessorName : InstitutionConfig.activeProfile.displayName,
            );
            OumCvPreviewModal.show(context, profile: academicProfile.toAdminView());
          },
          icon: const Icon(Icons.description_outlined, size: 16, color: Colors.white),
          label: const Text('View OUM Academic Profile / CV', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF4A6B8A)),
            backgroundColor: const Color(0xFF1E3A5F),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                backgroundColor: OrbitColors.blueHorizon,
                content: Text('Generating official PDF assessment dossier...'),
              ),
            );
          },
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 16, color: Colors.white),
          label: const Text('Export Dossier PDF', style: TextStyle(color: Colors.white, fontSize: 12)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF334E68)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
      ],
    );
  }



  Widget _buildSubTabBar() {
    final tabs = [
      'Overview',
      'Appointments & Letters',
      'Proposal Defence Schedule',
      'Proposal Viewer',
      'Proposal Rubric',
      'Assessor Report (PGR11-1)',
      'Reference Documents',
    ];

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(tabs.length, (index) {
            final isSelected = _activeTab == index;

            return InkWell(
              onTap: () {
                setState(() => _activeTab = index);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected ? const Color(0xFF0F2A4A) : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                  color: isSelected ? const Color(0xFF0F2A4A).withValues(alpha: 0.04) : Colors.transparent,
                ),
                child: Text(
                  tabs[index],
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF475569),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }



  Widget _buildTabContent(AssessorAppointment appointment) {
    // Invariant: Proposal Viewer, Proposal Rubric, and Form PGR11-1 are locked under OUM governance until appointment acceptance
    final isGatedTab = _activeTab == 3 || _activeTab == 4 || _activeTab == 5;
    if (isGatedTab && !appointment.status.isAcceptedAndActive) {
      return AcademicGatedContent(
        title: 'Proposal Manuscript & Evaluation Documents Locked',
        message: 'Under OUM Academic Governance Regulations, candidate proposal manuscripts, rubric scorecards, and Form PGR11-1 reports are locked until formal acceptance of appointment.\n\nUpon receiving the appointment, you may view the Official Appointment Letter, Report Due Date, Tentative Date/Time for the Session, and Honorarium Entitlement.\n\nPlease accept the appointment offer in the Appointments & Letters tab to unlock the proposal dossier.',
        onAcceptOffer: () {
          setState(() {
            appointment.acceptAppointment(
              actorName: widget.assessorName ?? InstitutionConfig.activeProfile.displayName,
              actorId: _currentAcademicId,
            );
            AssessorAppointmentService.acceptAppointment(
              appointment.appointmentId,
              actorName: widget.assessorName ?? InstitutionConfig.activeProfile.displayName,
              actorId: _currentAcademicId,
            );
          });
        },
      );
    }

    switch (_activeTab) {
      case 0:
        return _buildOverviewTab(appointment);
      case 1:
        return _buildAppointmentsTab(appointment);
      case 2:
        return _buildScheduleTab(appointment);
      case 3:
        return _buildProposalViewerTab(appointment);
      case 4:
        return _buildRubricTab(appointment);
      case 5:
        return _buildAssessorReportsTab(appointment);
      case 6:
        return _buildReferenceDocumentsTab();
      default:
        return _buildOverviewTab(appointment);
    }
  }

  // ===========================================================================
  // TAB 0: OVERVIEW
  // ===========================================================================
  Widget _buildOverviewTab(AssessorAppointment appointment) {
    final isAccepted = appointment.status.isAcceptedAndActive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Unaccepted offer banner
        if (!isAccepted) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Formal Appointment Acceptance Required',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF92400E)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'You have been nominated as ${appointment.role} for candidate ${appointment.candidateName} (${appointment.candidateMatric} · ${appointment.programmeName}). Please review the official appointment letter and accept the appointment to unlock full proposal manuscript downloads, printing rights, and formal assessment sheets.',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF78350F)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () => setState(() => _activeTab = 1),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD97706),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  child: const Text('Review Offer & Accept', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.lg),
        ],

        // Assessor Suitability & Governance Review Banner
        _buildSuitabilityAlertCard(appointment),

        const SizedBox(height: OrbitSpacing.lg),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left column: Candidate Profile & Assessment Milestones
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  _buildCandidateProfileCard(appointment),
                  const SizedBox(height: OrbitSpacing.lg),
                  _buildExaminationMilestonesCard(isAccepted),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.lg),
            // Right column: Proposal Defence Scheduling, Disbursement Desk, Senate Guidelines
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  _buildPdSchedulingCard(appointment),
                  const SizedBox(height: OrbitSpacing.lg),
                  _buildDisbursementDeskCard(appointment),
                  const SizedBox(height: OrbitSpacing.lg),
                  _buildSenateGuidelinesCard(),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }



  Widget _buildSuitabilityAlertCard(AssessorAppointment appointment) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_user_outlined, color: Color(0xFFB45309), size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Assessor Suitability & Governance Notice: Expertise alignment requires administrative review',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF92400E)),
                ),
                const SizedBox(height: 4),
                Text(
                  'Candidate: ${appointment.candidateName} • Programme: ${appointment.programmeName} (${appointment.candidateFacultyName})\n'
                  'Assessor Affiliation: ${appointment.assessorFacultyName} • Proposal Focus: ${appointment.researchTitle}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF78350F), height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: () => _showSuitabilityReviewModal(appointment),
            icon: const Icon(Icons.rule_folder_outlined, size: 16),
            label: const Text('OUMGC Review Details'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB45309),
              side: const BorderSide(color: Color(0xFFFBBF24)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }



  void _showSuitabilityReviewModal(AssessorAppointment appointment) {
    final record = AssessorAppointmentService.evaluateSuitability(
      appointment: appointment,
      assessorExpertise: const [
        'Educational Technology',
        'Pedagogical Design',
        'Curriculum Frameworks',
      ],
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: const [
              Icon(Icons.shield_outlined, color: Color(0xFF0F2A4A)),
              SizedBox(width: 8),
              Text('OUMGC Assessor Suitability & Governance Review', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: 650,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFCD34D)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Color(0xFFB45309), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Status: ${record.outcome.title}\n${record.governanceNote}',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('1. CANDIDATE & PROPOSAL DETAILS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF64748B))),
                  const SizedBox(height: 6),
                  _buildKeyVal('Candidate', '${record.candidateName} (${record.candidateMatric})'),
                  _buildKeyVal('Registered Programme', record.candidateProgramme),
                  _buildKeyVal('Candidate Faculty', record.candidateProgrammeFaculty),
                  _buildKeyVal('Proposal Title', record.researchTitle),
                  _buildKeyVal('Keywords', record.researchKeywords.join(', ')),
                  const Divider(height: 24),
                  const Text('2. PROPOSED ASSESSOR CREDENTIALS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF64748B))),
                  const SizedBox(height: 6),
                  _buildKeyVal('Assessor Name', record.assessorName),
                  _buildKeyVal('Assessor Academic ID', record.assessorAcademicId),
                  _buildKeyVal('Assessor Primary Faculty', record.assessorFaculty),
                  _buildKeyVal('Recorded Expertise', record.assessorExpertiseAreas.join(', ')),
                  _buildKeyVal('Doctoral Eligibility', record.isDoctoralEligible ? 'Eligible (Professor rank)' : 'Ineligible'),
                  _buildKeyVal('Conflict of Interest Check', record.hasConflictOfInterest ? 'Conflict Detected' : 'Passed (No COI)'),
                  const Divider(height: 24),
                  const Text('3. ADMINISTRATIVE AUDIT & DECISION', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF64748B))),
                  const SizedBox(height: 6),
                  _buildKeyVal('OUMGC Audit Status', record.adminDecision ?? 'Pending Confirmation'),
                  _buildKeyVal('Decision Audit Reason', record.decisionReason ?? 'Audit pending'),
                  _buildKeyVal('Audited Timestamp', record.auditedAt?.toIso8601String().substring(0, 16) ?? '2026-07-02 10:00'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }



  Widget _buildKeyVal(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 170, child: Text(k, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
          Expanded(child: Text(v, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)))),
        ],
      ),
    );
  }



  Widget _buildCandidateProfileCard(AssessorAppointment appointment) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.person_outline_rounded, color: Color(0xFF0F2A4A), size: 18),
              SizedBox(width: 8),
              Text(
                'Candidate Profile & Proposal Overview',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A)),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Candidate Name', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(appointment.candidateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 12),
                    const Text('Candidate Programme Faculty', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(appointment.candidateFacultyName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Registration Program', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(appointment.programmeName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 12),
                    const Text('Supervisor', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(appointment.supervisorName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Registered Proposal Title', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          const SizedBox(height: 2),
          Text(
            appointment.researchTitle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
          ),
          const SizedBox(height: 12),
          const Text('Abstract', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          const SizedBox(height: 4),
          Text(
            appointment.abstractText,
            style: const TextStyle(fontSize: 12, color: Color(0xFF334155), height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: appointment.keywords
                .map((kw) => OrbitBadge(label: kw, variant: OrbitBadgeVariant.secondary))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildExaminationMilestonesCard(bool isAccepted) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.schedule_rounded, color: Color(0xFF0F2A4A), size: 18),
              SizedBox(width: 8),
              Text(
                'Assessment Milestones & Deadlines',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A)),
              ),
            ],
          ),
          const Divider(height: 20),
          _buildMilestoneRow(
            title: 'Appointment Acceptance Offer',
            subtitle: 'Response required before defense scheduling',
            status: isAccepted ? 'Accepted' : 'Pending Response',
            isDone: isAccepted,
          ),
          const Divider(height: 16),
          _buildMilestoneRow(
            title: 'Proposal Defence Rubric Scorecard (PGR11-1)',
            subtitle: 'Online entry of 13 quantitative assessment criteria',
            status: _isPgr12_1ReportLocked ? 'Completed' : (_pgr12_1DraftSavedAt != null ? 'Draft Saved' : 'Pending'),
            isDone: _isPgr12_1ReportLocked,
          ),
          const Divider(height: 16),
          _buildMilestoneRow(
            title: 'Assessor Qualitative Evaluation Report Form PGR11-1',
            subtitle: 'Detailed chapter comments, strengths & compulsory amendments',
            status: _isPgr12_1ReportLocked ? 'Submitted' : (_pgr12_1DraftSavedAt != null ? 'Draft Saved' : 'Pending'),
            isDone: _isPgr12_1ReportLocked,
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneRow({
    required String title,
    required String subtitle,
    required String status,
    required bool isDone,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
              Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            ],
          ),
        ),
        OrbitBadge(
          label: status,
          variant: isDone ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
        ),
      ],
    );
  }

  Widget _buildPdSchedulingCard(AssessorAppointment appointment) {
    final reschedule = AssessorAppointmentService.getLatestRescheduleRequest(appointment.appointmentId);
    final isPendingReschedule = reschedule != null && reschedule.status == RescheduleStatus.submitted;
    final isAccepted = appointment.status.isAcceptedAndActive;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0B3B60),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PROPOSAL DEFENCE SCHEDULING',
            style: TextStyle(color: Color(0xFF93C5FD), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, color: Colors.white70, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Scheduled Date', style: TextStyle(color: Colors.white70, fontSize: 10)),
                    Text(_formatDate(appointment.sessionDate), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.access_time_rounded, color: Colors.white70, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Scheduled Session', style: TextStyle(color: Colors.white70, fontSize: 10)),
                    Text('${appointment.sessionTime} (MYT)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.videocam_outlined, color: Colors.white70, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Venue / Meet Link', style: TextStyle(color: Colors.white70, fontSize: 10)),
                    InkWell(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(backgroundColor: const Color(0xFF2563EB), content: Text('Connecting to room: ${appointment.meetingUrl ?? "Pending Confirmation"}')),
                        );
                      },
                      child: Text(
                        appointment.meetingUrl ?? 'Meeting link will be confirmed upon scheduling',
                        style: const TextStyle(color: Color(0xFF60A5FA), fontWeight: FontWeight.bold, fontSize: 12, decoration: TextDecoration.underline),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text('Participation Status', style: TextStyle(color: Colors.white70, fontSize: 11)),
              OrbitBadge(
                label: isPendingReschedule
                    ? 'Pending Reschedule'
                    : (isAccepted ? 'Confirmed' : 'Pending Formal Confirmation'),
                variant: isPendingReschedule
                    ? OrbitBadgeVariant.warning
                    : (isAccepted ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => setState(() => _activeTab = 2),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              ),
              child: const Text('Manage Invitation Desk', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisbursementDeskCard(AssessorAppointment appointment) {
    final isInternal = appointment.isInternalAssessor || appointment.honorariumAmount == 0.0;
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text(
                'DISBURSEMENT & HONORARIUM DESK',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF0F2A4A)),
              ),
              OrbitBadge(
                label: isInternal ? 'Internal Academic Staff' : 'External Assessor Rate',
                variant: isInternal ? OrbitBadgeVariant.secondary : OrbitBadgeVariant.success,
              ),
            ],
          ),
          const Divider(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 2,
            children: [
              const Text('CLAIM CODE:', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              Text(
                isInternal ? 'N/A (Salaried Internal Staff)' : 'CLM-ASR-${appointment.candidateMatric.replaceAll(RegExp(r'[^0-9]'), '').padRight(4, '0')}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 2,
            children: [
              const Text('COMPENSATION:', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              Text(
                isInternal ? 'RM 0.00' : 'RM 300.00',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isInternal ? const Color(0xFF475569) : const Color(0xFF059669),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 2,
            children: [
              const Text('DISBURSEMENT POLICY:', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              Text(
                isInternal ? 'Institutional Workload Allowance' : 'Upon Form PGR11-1 Submission',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5),
              ),
            ],
          ),
          if (isInternal) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 14, color: Color(0xFF475569)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${appointment.assessorName} is an Internal Academic Staff (${appointment.assessorFacultyName}). In OUM governance, proposal assessment duties are performed under institutional academic workload (RM 0.00 honorarium).',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 6),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('BANK NAME', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                Text('Maybank Islamic Berhad', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 4),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('ELIGIBILITY GATE', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                Text('PGR11-1 + Session Conducted', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSenateGuidelinesCard() {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SENATE REFERENCE GUIDELINES',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF0F2A4A)),
          ),
          const SizedBox(height: 6),
          const Text(
            'Access the read-only Senate definitions of proposal defence verdicts, minor/major correction parameters, and official 30-day review timelines.',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B), height: 1.35),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => setState(() => _activeTab = 6),
              child: const Text('View Grading Rulebook', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }



  void _handleAcceptAppointment(AssessorAppointment appointment) {
    setState(() {
      appointment.acceptAppointment(
        actorName: widget.assessorName ?? InstitutionConfig.activeProfile.displayName,
        actorId: _currentAcademicId,
      );
      AssessorAppointmentService.acceptAppointment(
        appointment.appointmentId,
        actorName: widget.assessorName ?? InstitutionConfig.activeProfile.displayName,
        actorId: _currentAcademicId,
      );
    });

    // Notify Academic
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-ACC-${DateTime.now().millisecondsSinceEpoch}',
        personaId: _currentAcademicId,
        title: 'Appointment Accepted & Active',
        message: 'You have formally accepted the appointment as ${appointment.role} for candidate ${appointment.candidateName} (${appointment.candidateMatric}). Full workspace is now unlocked.',
        timestamp: DateTime.now(),
        destinationRoute: 'assessor_workspace',
        subTab: '1',
        targetEntityId: appointment.candidateMatric,
        requiredRole: 'assessor',
      ),
    );

    // Notify Admin / OUMGC Secretariat
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-ADMIN-ACC-${DateTime.now().millisecondsSinceEpoch}',
        personaId: 'manager',
        title: 'Assessor Appointment Formally Accepted',
        message: '${appointment.assessorName} has formally accepted the appointment as ${appointment.role} for candidate ${appointment.candidateName} (${appointment.candidateMatric}). Appendix A Acceptance Slip has been logged.',
        timestamp: DateTime.now(),
        destinationRoute: 'pd_viva_operations',
        targetEntityId: appointment.candidateMatric,
        requiredRole: 'manager',
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Appointment formally accepted! Full workspace unlocked and Acceptance Slip (Appendix A) generated.'),
        duration: Duration(seconds: 4),
      ),
    );

    // Automatically display the generated Acceptance Slip (Appendix A)
    AppointmentLetterAndAcceptanceModal.show(
      context,
      roleType: appointment.isInternalAssessor
          ? OumAppointmentRoleType.internalAssessor
          : OumAppointmentRoleType.externalAssessor,
      referenceNumber: appointment.referenceNumber.replaceAll('OUM/CGS/', 'OUM/OUMGC/'),
      appointmentDate: _formatDate(appointment.appointedDate ?? DateTime.now()),
      recipientName: appointment.assessorName,
      recipientFaculty: appointment.assessorFacultyName,
      candidateName: appointment.candidateName,
      candidateMatric: appointment.candidateMatric,
      candidateProgramme: appointment.programmeName,
      thesisTitle: appointment.researchTitle,
      sessionDate: appointment.sessionDate != null
          ? _formatDate(appointment.sessionDate!)
          : '04 November 2026',
      sessionTime: appointment.sessionTime,
      submissionDateline: appointment.reportDueAt != null
          ? _formatDate(appointment.reportDueAt!)
          : '09 November 2026',
      isAccepted: true,
      acceptedDate: _formatDate(DateTime.now()),
      initialTab: 1, // Automatically open Appendix A tab!
    );
  }



  Future<void> _downloadLetterheadPdf(AssessorAppointment appointment) async {
    try {
      await OfficialLetterPdfGenerator.downloadOfferLetterPdf(
        roleCategory: appointment.isInternalAssessor
            ? OfficialLetterRoleCategory.internalAssessor
            : OfficialLetterRoleCategory.externalAssessor,
        referenceNumber: appointment.referenceNumber.replaceAll('OUM/CGS/', 'OUM/OUMGC/'),
        appointmentDate: _formatDate(appointment.appointedDate ?? DateTime.now()),
        recipientName: appointment.assessorName,
        recipientFaculty: appointment.assessorFacultyName,
        candidateName: appointment.candidateName,
        candidateMatric: appointment.candidateMatric,
        candidateProgramme: appointment.programmeName,
        thesisTitle: appointment.researchTitle,
        sessionDate: appointment.sessionDate != null
            ? _formatDate(appointment.sessionDate!)
            : '04 November 2026',
        sessionTime: appointment.sessionTime,
        submissionDateline: appointment.reportDueAt != null
            ? _formatDate(appointment.reportDueAt!)
            : '09 November 2026',
        honorariumAmount: appointment.isInternalAssessor ? null : 'RM 300.00',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.success,
            content: Text('Official OUM Offer Letter (PDF) downloaded successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: OrbitColors.critical,
            content: Text('Failed to generate PDF: $e'),
          ),
        );
      }
    }
  }

  Future<void> _downloadAnnotatedCorrectionsSupplement(AssessorAppointment appointment) async {
    try {
      final anns = AssessorAppointmentService.getScopedAnnotations(
        assessorId: appointment.assessorId,
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        documentVersion: 'v1.0',
      );
      await OfficialLetterPdfGenerator.downloadAnnotatedSupplementPdf(
        referenceNumber: appointment.referenceNumber.replaceAll('OUM/CGS/', 'OUM/OUMGC/'),
        evaluationType: 'Proposal Defence',
        candidateName: appointment.candidateName,
        candidateMatric: appointment.candidateMatric,
        candidateProgramme: appointment.programmeName,
        thesisTitle: appointment.researchTitle,
        evaluatorName: appointment.assessorName,
        evaluatorRole: appointment.role,
        evaluatorFaculty: appointment.assessorFacultyName,
        verdict: _calculatedVerdict,
        score: _currentScore,
        chapterRemarks: [
          {'chapter': 'Chapter 1', 'title': 'Title, Problem & Objectives', 'remarks': '${_titleAndProblemController.text}\n${_objectivesController.text}'},
          {'chapter': 'Chapter 2', 'title': 'Literature Review & Operational Terms', 'remarks': '${_litReviewController.text}\n${_termDefController.text}'},
          {'chapter': 'Chapter 3', 'title': 'Research Methodology & Design', 'remarks': _methodologyController.text},
        ],
        inlineAnnotations: anns
            .map((a) => {
                  'page': a.pageNumber.toString(),
                  'type': a.type.label,
                  'content': a.content,
                })
            .toList(),
        specificAmendments: _compulsoryAmendmentsController.text.isNotEmpty
            ? _compulsoryAmendmentsController.text
            : '1. Refine operational definitions for agile leadership constructs in public sector agencies.\n2. Address G*Power statistical power calculation and stratified sampling justification.',
        sessionDate: appointment.sessionDate != null ? _formatDate(appointment.sessionDate!) : '04 November 2026',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.success,
            content: Text('Official Annotated Corrections Supplement (PDF) downloaded successfully! Ready for dispatch to candidate.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: OrbitColors.critical,
            content: Text('Failed to generate Supplement PDF: $e'),
          ),
        );
      }
    }
  }

  void _handleResetAppointment(AssessorAppointment appointment) {
    setState(() {
      AssessorAppointmentService.resetAssessorAcceptance(appointment.appointmentId);
      appointment.status = AssessorAppointmentStatus.offered;
      appointment.acceptedDate = null;
      appointment.acceptedAuditText = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: OrbitColors.blueHorizon,
        content: Text('Simulation reset: Assessor appointment is reset to newly offered state. All confidential tabs re-locked.'),
        duration: Duration(seconds: 4),
      ),
    );
  }

  // ===========================================================================
  // TAB 1: APPOINTMENTS & LETTERS (Admin Template Driven)
  // ===========================================================================
  Widget _buildAppointmentsTab(AssessorAppointment appointment) {
    if (appointment.isNomination) {
      return OrbitCard(
        title: 'External Assessor Nomination',
        subtitle: 'Nomination dossier submitted — Pending PGC / MJPAU statutory governance approval',
        titleIcon: Icons.assignment_ind_outlined,
        headerAction: const OrbitBadge(
          label: 'External Assessor Nomination',
          variant: OrbitBadgeVariant.warning,
          showDot: true,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: Color(0xFF1D4ED8), size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nomination Record — Pending PGC/MJPAU Approval',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: Color(0xFF1E40AF),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'This record represents an External Assessor Nomination submitted by the Programme Director. It is currently awaiting Postgraduate Committee (PGC) recommendation and Majlis Jawatankuasa Pengajian Akademik Universiti (MJPAU) endorsement. Formal appointment letters and acceptance actions are issued only after statutory university endorsement.',
                          style: TextStyle(fontSize: 12.5, color: Color(0xFF1E3A8A), height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.lg),
            _buildNominationField('Nominated Candidate', '${appointment.candidateName} (${appointment.candidateMatric})'),
            const SizedBox(height: 12),
            _buildNominationField('Programme', appointment.programmeName),
            const SizedBox(height: 12),
            _buildNominationField('Faculty', appointment.candidateFacultyName),
            const SizedBox(height: 12),
            _buildNominationField('Nominated Assessor Role', appointment.role),
            const SizedBox(height: 12),
            _buildNominationField('Nominated External Institution', appointment.assessorFacultyName),
            const SizedBox(height: 12),
            _buildNominationField('Research Title', appointment.researchTitle),
            const SizedBox(height: 12),
            _buildNominationField('Abstract', appointment.abstractText),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildNominationField('Governance Classification', 'External Assessor Nomination (Pending PGC/MJPAU Approval)'),
                ),
                Expanded(
                  child: _buildNominationField('Honorarium Eligibility', 'Pending PGC/MJPAU Approval (Ineligible prior to appointment)'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final activeTemplate = AdminTemplateRepository.getActiveTemplate(
      roleType: appointment.role,
      documentType: 'Appointment Letter',
      programmeFaculty: appointment.candidateFacultyName,
    );

    final isAccepted = appointment.status.isAcceptedAndActive;

    final GeneratedLetter generated = activeTemplate != null
        ? activeTemplate.generateLetter(
            candidateName: appointment.candidateName,
            candidateId: appointment.candidateMatric,
            candidateProgramme: appointment.programmeName,
            candidateFaculty: appointment.candidateFacultyName,
            assessorName: appointment.assessorName,
            assessorRole: appointment.role,
            referenceNumber: appointment.referenceNumber,
            appointmentDate: appointment.appointedDate ?? DateTime.now(),
            acceptanceStatus: isAccepted ? 'Appointment Accepted & Active' : 'Offered (Pending Acceptance)',
            isAccepted: isAccepted,
            acceptedDateText: appointment.acceptedDate != null ? _formatDate(appointment.acceptedDate!) : null,
            acceptanceAuditTrail: appointment.acceptedAuditText,
            honorariumAmount: appointment.honorariumAmount,
            sessionDate: appointment.sessionDate ?? DateTime.now(),
            sessionTime: appointment.sessionTime,
            venue: appointment.venue,
            meetingUrl: appointment.meetingUrl ?? '',
            publicationDate: appointment.appointmentLetterPublishedAt,
            reportDueAt: appointment.reportDueAt,
            researchTitle: appointment.researchTitle,
            letterVersion: appointment.letterVersion,
            acceptanceDeadline: appointment.acceptanceDeadline,
          )
        : AdminTemplateRepository.createPrototypeDemonstrationSample(
            candidateName: appointment.candidateName,
            candidateId: appointment.candidateMatric,
            candidateProgramme: appointment.programmeName,
            candidateFaculty: appointment.candidateFacultyName,
            assessorName: appointment.assessorName,
            assessorRole: appointment.role,
            referenceNumber: appointment.referenceNumber,
            appointmentDate: appointment.appointedDate ?? DateTime.now(),
            acceptanceStatus: isAccepted ? 'Appointment Accepted & Active' : 'Offered (Pending Acceptance)',
            isAccepted: isAccepted,
            acceptedDateText: appointment.acceptedDate != null ? _formatDate(appointment.acceptedDate!) : null,
            acceptanceAuditTrail: appointment.acceptedAuditText,
          );

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: generated.isPrototypeSample ? const Color(0xFFDC2626) : const Color(0xFF0F2A4A),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: Text(
                        generated.isPrototypeSample ? 'DEMO' : 'OUM',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        generated.letterheadTitle,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: generated.isPrototypeSample ? const Color(0xFFDC2626) : const Color(0xFF0F2A4A),
                        ),
                      ),
                      Text(
                        generated.centreIdentity,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Text(
                      'Template: ${generated.templateId} (v${generated.templateVersion})',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                    ),
                  ),
                  if (appointment.pendingAdministrativeConfirmation) ...[
                    const OrbitBadge(
                      label: 'Prototype Nominee (Pending Admin Confirmation)',
                      variant: OrbitBadgeVariant.warning,
                    ),
                  ],
                  OrbitBadge(
                    label: isAccepted ? 'Appointment Accepted & Active' : 'Offered (Pending Acceptance)',
                    variant: isAccepted ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                  ),
                  if (!isAccepted) ...[
                    ElevatedButton.icon(
                      onPressed: () => _handleAcceptAppointment(appointment),
                      icon: const Icon(Icons.check_circle_rounded, size: 16),
                      label: const Text('Accept Appointment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ],
                  if (isAccepted) ...[
                    ElevatedButton.icon(
                      onPressed: () {
                        AppointmentLetterAndAcceptanceModal.show(
                          context,
                          roleType: appointment.isInternalAssessor
                              ? OumAppointmentRoleType.internalAssessor
                              : OumAppointmentRoleType.externalAssessor,
                          referenceNumber: appointment.referenceNumber.replaceAll('OUM/CGS/', 'OUM/OUMGC/'),
                          appointmentDate: _formatDate(appointment.appointedDate ?? DateTime.now()),
                          recipientName: appointment.assessorName,
                          recipientFaculty: appointment.assessorFacultyName,
                          candidateName: appointment.candidateName,
                          candidateMatric: appointment.candidateMatric,
                          candidateProgramme: appointment.programmeName,
                          thesisTitle: appointment.researchTitle,
                          sessionDate: appointment.sessionDate != null
                              ? _formatDate(appointment.sessionDate!)
                              : '04 November 2026',
                          sessionTime: appointment.sessionTime,
                          submissionDateline: appointment.reportDueAt != null
                              ? _formatDate(appointment.reportDueAt!)
                              : '09 November 2026',
                          isAccepted: true,
                          acceptedDate: appointment.acceptedDate != null
                              ? _formatDate(appointment.acceptedDate!)
                              : _formatDate(DateTime.now()),
                          initialTab: 1,
                        );
                      },
                      icon: const Icon(Icons.receipt_long_outlined, size: 16),
                      label: const Text('View Acceptance Slip (Appendix A)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F2A4A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const Divider(height: 24),

          // Fallback Prototype Demonstration Warning
          if (generated.isPrototypeSample) ...[
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 24),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No approved appointment template is available. OUMGC administrator action required.',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFFB91C1C)),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Official publication is blocked. Do not generate or present an official letter until an approved template is uploaded and activated by an OUMGC administrator.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Official Letter Body (Standardized OUMGC Letterhead Format — Mocked 1:1 with Examiner Workspace)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Prominent Watermark Banner ONLY if Demonstration Preview
                if (generated.isPrototypeSample) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
                    ),
                    child: const Center(
                      child: Text(
                        'DEMONSTRATION ONLY — NOT AN OFFICIAL APPOINTMENT LETTER',
                        style: TextStyle(
                          color: Color(0xFF991B1B),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],

                // Reference & Date Row (No duplicate Accepted badge next to Date)
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 8,
                  children: [
                    Text(
                      'Ref: ${generated.referenceNumber.replaceAll('OUM/CGS/', 'OUM/OUMGC/')}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                    ),
                    const Text(
                      'PRIVATE AND CONFIDENTIAL',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Color(0xFFDC2626), letterSpacing: 0.5),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Date: ${generated.appointmentDate}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                        ),
                        if (!isAccepted) ...[
                          const SizedBox(width: 14),
                          ElevatedButton.icon(
                            onPressed: () => _handleAcceptAppointment(appointment),
                            icon: const Icon(Icons.check_circle_rounded, size: 15),
                            label: const Text('Accept Appointment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              elevation: 1,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Recipient Name & Official Postal Address Block
                Text(generated.assessorName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                Text(appointment.assessorFacultyName, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                Text(
                  appointment.isInternalAssessor
                      ? 'Open University Malaysia, Menara OUM, Block C, Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor.'
                      : (appointment.assessorFacultyName.toLowerCase().contains('islamic')
                          ? 'Kulliyyah of Economics and Management Sciences, Jalan Gombak, 53100 Kuala Lumpur, Malaysia.'
                          : 'Office of Postgraduate Studies, Partner University Campus, Malaysia.'),
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),

                Text('Dear ${generated.assessorName},', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                const SizedBox(height: 10),

                Text(
                  'APPOINTMENT AS ${appointment.role.toUpperCase()} FOR ${appointment.programmeName.toUpperCase()} PROPOSAL DEFENCE, OPEN UNIVERSITY MALAYSIA',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF0F2A4A)),
                ),
                const SizedBox(height: 10),

                Text(
                  'With reference to the above matter, we are pleased to inform you that OUM has agreed to appoint you as an ${appointment.role} for the ${appointment.programmeName} Research Proposal of the following student. Details of the said student, and the terms and conditions of the appointment are given below:',
                  style: const TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF1E293B)),
                ),
                const SizedBox(height: 12),

                // Standardized Bordered Student Details Box (1:1 parity with Examiner Workspace)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(width: 170, child: Text('Name of Student', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF475569)))),
                          Expanded(child: Text(':  ${appointment.candidateName.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A)))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(width: 170, child: Text('Matric No', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF475569)))),
                          Expanded(child: Text(':  ${appointment.candidateMatric}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A)))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(width: 170, child: Text('Name of the Programme', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF475569)))),
                          Expanded(child: Text(':  ${appointment.programmeName.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A)))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(width: 170, child: Text('Title of Proposal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF475569)))),
                          Expanded(child: Text(':  ${appointment.researchTitle.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A)))),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                const Text('Terms and conditions are as follows:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF1E293B))),
                const SizedBox(height: 6),
                Text(
                  'Assessment Duration & Submission of Proposal Report:\n'
                  'You are kindly requested to submit your Proposal Assessment Report (Form PGR11-1) within THIRTY (30) calendar days from the date of publication of this letter, on or before ${_formatDate(appointment.reportDueAt ?? DateTime(2026, 11, 9))}.\n\n'
                  'As part of the assessment process, your attendance at the Proposal Defence session is also required.\n\n'
                  'The Proposal Defence is scheduled for ${_formatDate(appointment.sessionDate)}, ${appointment.sessionTime} via Google Meet (${appointment.meetingUrl ?? "https://meet.google.com/oum-prop-def"}). You will only be notified if there are any changes; otherwise, the session will proceed as scheduled.\n\n'
                  '${!appointment.isInternalAssessor ? "Honorarium Entitlement:\nAn external assessor honorarium of RM 300.00 is payable upon formal submission of Form PGR11-1 and completion of the Proposal Defence session.\n\n" : ""}'
                  'If you are agreeable to the above terms and conditions, please confirm your acceptance digitally via the ORBIT Academic Portal and submit the Acceptance of Appointment form (Appendix A) duly signed to:\n'
                  'Sazrin Bin Mohd Mohtar / Nor Munira Bt Mahmood\n'
                  'Email: sazrin@oum.edu.my, normunira@oum.edu.my\n\n'
                  'Please note that, in accordance with MQA requirements, you are required to submit the completed Acceptance Form to formally confirm your acceptance of the appointment. If you are unable to accept the appointment, kindly inform us and formally decline the appointment within seven (7) days from the date of this letter.\n\n'
                  'If you require any further information, please do not hesitate to contact Mr Sazrin or Ms Munira at 03-7801 1321 / 1324.\n\n'
                  'Thank you for your cooperation.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF334155), height: 1.5),
                ),
                const SizedBox(height: 16),

                // Signatory Area with Digitally Signed & Verified Institutional Container
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Yours faithfully,', style: TextStyle(fontSize: 12)),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: generated.isPrototypeSample ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: generated.isPrototypeSample ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  generated.isPrototypeSample ? Icons.warning_amber_rounded : Icons.verified_rounded,
                                  size: 16,
                                  color: generated.isPrototypeSample ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    generated.isPrototypeSample
                                        ? 'UNAPPROVED DRAFT'
                                        : 'DIGITALLY SIGNED & VERIFIED · OUMGC INSTITUTIONAL AUTHORITY',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: generated.isPrototypeSample ? const Color(0xFFDC2626) : const Color(0xFF15803D),
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            generated.signatoryName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF0F2A4A)),
                          ),
                          Text(
                            generated.signatoryTitle,
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                          ),
                          Text(
                            generated.signatoryInstitution,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF0F2A4A)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Flexible(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            generated.auditInformation,
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            generated.isPrototypeSample
                                ? 'Status: Non-Authoritative Sample'
                                : 'Institutional Governance Stamp: CGS/SEC/2026/VALID',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 9.5,
                              color: generated.isPrototypeSample ? const Color(0xFFDC2626) : const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Acceptance Status & Action Bar
          if (generated.isPrototypeSample) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.block, color: Color(0xFFDC2626), size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No approved appointment template is available. OUMGC administrator action required.',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF991B1B)),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (isAccepted) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle_outline, color: Color(0xFF059669), size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Appointment Accepted & Active',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF065F46)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              appointment.acceptedAuditText ??
                                  'Accepted via ORBIT Academic Portal on ${_formatDate(appointment.acceptedDate ?? DateTime.now())}',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF047857)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          AppointmentLetterAndAcceptanceModal.show(
                            context,
                            roleType: appointment.isInternalAssessor
                                ? OumAppointmentRoleType.internalAssessor
                                : OumAppointmentRoleType.externalAssessor,
                            referenceNumber: appointment.referenceNumber,
                            appointmentDate: _formatDate(appointment.appointedDate ?? DateTime.now()),
                            recipientName: appointment.assessorName,
                            recipientFaculty: appointment.assessorFacultyName,
                            candidateName: appointment.candidateName,
                            candidateMatric: appointment.candidateMatric,
                            candidateProgramme: appointment.programmeName,
                            thesisTitle: appointment.researchTitle,
                            sessionDate: appointment.sessionDate != null
                                ? _formatDate(appointment.sessionDate!)
                                : '04 November 2026',
                            sessionTime: appointment.sessionTime,
                            submissionDateline: appointment.reportDueAt != null
                                ? _formatDate(appointment.reportDueAt!)
                                : '09 November 2026',
                            isAccepted: true,
                            acceptedDate: appointment.acceptedDate != null
                                ? _formatDate(appointment.acceptedDate!)
                                : _formatDate(DateTime.now()),
                            initialTab: 0,
                          );
                        },
                        icon: const Icon(Icons.description_outlined, size: 16),
                        label: const Text('View Full Official Letterhead'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _downloadLetterheadPdf(appointment),
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Download Offer Letter (PDF)'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          AppointmentLetterAndAcceptanceModal.show(
                            context,
                            roleType: appointment.isInternalAssessor
                                ? OumAppointmentRoleType.internalAssessor
                                : OumAppointmentRoleType.externalAssessor,
                            referenceNumber: appointment.referenceNumber,
                            appointmentDate: _formatDate(appointment.appointedDate ?? DateTime.now()),
                            recipientName: appointment.assessorName,
                            recipientFaculty: appointment.assessorFacultyName,
                            candidateName: appointment.candidateName,
                            candidateMatric: appointment.candidateMatric,
                            candidateProgramme: appointment.programmeName,
                            thesisTitle: appointment.researchTitle,
                            sessionDate: appointment.sessionDate != null
                                ? _formatDate(appointment.sessionDate!)
                                : '04 November 2026',
                            sessionTime: appointment.sessionTime,
                            submissionDateline: appointment.reportDueAt != null
                                ? _formatDate(appointment.reportDueAt!)
                                : '09 November 2026',
                            isAccepted: true,
                            acceptedDate: appointment.acceptedDate != null
                                ? _formatDate(appointment.acceptedDate!)
                                : _formatDate(DateTime.now()),
                            initialTab: 1,
                          );
                        },
                        icon: const Icon(Icons.receipt_long_outlined, size: 16),
                        label: const Text('View / Download Acceptance Slip (Appendix A)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F2A4A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            // Show Accept and Decline actions for offered appointment
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.access_time_rounded, size: 16, color: Color(0xFFD97706)),
                    const SizedBox(width: 6),
                    Text(
                      'Acceptance Deadline: ${_formatDate(appointment.acceptanceDeadline ?? DateTime(2026, 10, 24))}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _downloadLetterheadPdf(appointment),
                      icon: const Icon(Icons.download_rounded, size: 16),
                      label: const Text('Download Offer Letter (PDF)'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          appointment.declineAppointment();
                        });
                        OrbitNotificationService.instance.addNotification(
                          OrbitNotificationItem(
                            id: 'NOTIF-DEC-${DateTime.now().millisecondsSinceEpoch}',
                            personaId: _currentAcademicId,
                            title: 'Appointment Declined',
                            message: 'You have declined the appointment offer for candidate ${appointment.candidateName} (${appointment.candidateMatric}). Notification dispatched to OUMGC.',
                            timestamp: DateTime.now(),
                            destinationRoute: 'assessor_workspace',
                            targetEntityId: appointment.candidateMatric,
                            requiredRole: 'assessor',
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: OrbitColors.error,
                            content: Text('Appointment offer declined. Notification dispatched to OUMGC.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.cancel_outlined, size: 16),
                      label: const Text('Decline Appointment'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _handleAcceptAppointment(appointment),
                      icon: const Icon(Icons.check_circle_rounded, size: 16),
                      label: const Text('Accept Appointment Offer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }



  Widget _buildNominationField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF64748B),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
            height: 1.35,
          ),
        ),
      ],
    );
  }



  // ===========================================================================
  // TAB 2: PROPOSAL DEFENCE SCHEDULE & RESCHEDULING WORKFLOW
  // ===========================================================================
  Widget _buildScheduleTab(AssessorAppointment appointment) {
    final session = AssessorAppointmentService.getProposalDefenceSession(appointment.candidateId);
    final reschedule = AssessorAppointmentService.getLatestRescheduleRequest(appointment.appointmentId);
    final hubTicket = SessionRescheduleHubService.instance.getLatestTicketForCandidate(
      candidateId: appointment.candidateMatric,
      candidateName: appointment.candidateName,
    );
    final confirmedOverride = SessionRescheduleHubService.instance.getConfirmedOverride(
      candidateId: appointment.candidateMatric,
      candidateName: appointment.candidateName,
    );
    final isPendingReschedule = confirmedOverride == null &&
        ((reschedule != null && reschedule.status == RescheduleStatus.submitted) ||
            (hubTicket != null && hubTicket.isPending));
    final effectiveDateStr = confirmedOverride?.confirmedDateText ?? _formatDate(appointment.sessionDate);
    final effectiveTimeStr = confirmedOverride?.confirmedTimeText ?? appointment.sessionTime;
    final effectiveMeetUrl = confirmedOverride?.googleMeetUrl ??
        (appointment.meetingUrl ?? 'Meeting link will be confirmed upon scheduling');

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Text('Proposal Defence Hearing & Calendar Schedule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              OrbitBadge(
                label: confirmedOverride != null
                    ? 'Rescheduled & Confirmed by OUMGC'
                    : (isPendingReschedule
                        ? 'Reschedule Request Pending OUMGC AI Match'
                        : (session.isConducted ? 'Session Conducted' : 'Confirmed Official Schedule (v${appointment.letterVersion})')),
                variant: confirmedOverride != null
                    ? OrbitBadgeVariant.success
                    : (isPendingReschedule
                        ? OrbitBadgeVariant.warning
                        : (session.isConducted ? OrbitBadgeVariant.success : OrbitBadgeVariant.primary)),
              ),
            ],
          ),
          const Divider(height: 24),

          // Official Schedule Display
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('CONFIRMED OFFICIAL DATE & TIME', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                      const SizedBox(height: 6),
                      Text(effectiveDateStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(effectiveTimeStr, style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155))),
                      const SizedBox(height: 8),
                      Text(
                        'Report Due Date: ${_formatDate(appointment.reportDueAt ?? DateTime(2026, 11, 9))} (30 calendar days from publication)',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('MEETING LINK & VENUE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
                      const SizedBox(height: 6),
                      Text(appointment.venue.isNotEmpty ? appointment.venue : 'Online via Google Meet', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E3A8A))),
                      const SizedBox(height: 4),
                      Text(effectiveMeetUrl, style: const TextStyle(fontSize: 12, color: Color(0xFF2563EB), decoration: TextDecoration.underline)),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Unified Pending Reschedule Progress Tracker (Applied -> Awaiting Confirmation + Follow Up + Panel Chat;
          // automatically disappears once Admin approves & communicates new date; history kept in backend only)
          PendingRescheduleTrackerCard(
            candidateId: appointment.candidateMatric,
            candidateName: appointment.candidateName,
            actorName: appointment.assessorName,
            actorRole: appointment.role,
          ),

          // Apply for Reschedule Button Row
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!appointment.status.isAcceptedAndActive) ...[
                OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Rescheduling is enabled once appointment is formally accepted. Please accept the appointment offer in Appointments & Letters.'),
                        backgroundColor: OrbitColors.warning,
                      ),
                    );
                  },
                  icon: const Icon(Icons.lock_outline, size: 16),
                  label: const Text('Rescheduling Locked (Accept Offer First)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF64748B),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  ),
                ),
              ] else ...[
                ElevatedButton.icon(
                  onPressed: () => _showApplyForRescheduleModal(appointment),
                  icon: const Icon(Icons.calendar_month_outlined, size: 16),
                  label: const Text('Apply for Reschedule (Propose 3 Dates)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F2A4A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 24),
          const Divider(height: 20),

          // Proposal Defence Session Hearing & Attendance Desk
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PROPOSAL DEFENCE HEARING & INVITATION DESK',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Appointed Chairperson: ${session.chairpersonName} (FBM · Conflict-Free)',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2563EB)),
                  ),
                ],
              ),
              if (!session.isConducted) ...[
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      AssessorAppointmentService.conductProposalDefenceSession(session.sessionId);
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: OrbitColors.success,
                        content: Text('Proposal Defence hearing conducted. Consolidated outcome recorded.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.gavel_rounded, size: 16),
                  label: const Text('Conduct Proposal Defence'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF15803D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ] else ...[
                const OrbitBadge(label: 'Hearing Conducted & Completed', variant: OrbitBadgeVariant.success),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Invitations Table
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: session.invitations.map((inv) {
                final matchesCurrentAccepted = appointment.status.isAcceptedAndActive &&
                    inv.recipientName.toLowerCase().contains(appointment.assessorName.split(' ').last.toLowerCase());
                final isConfirmed = inv.attendanceConfirmed || matchesCurrentAccepted;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isConfirmed ? Icons.check_circle : Icons.mail_outline,
                        size: 16,
                        color: isConfirmed ? const Color(0xFF16A34A) : const Color(0xFF64748B),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 220,
                        child: Text(inv.recipientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      ),
                      SizedBox(
                        width: 140,
                        child: Text(inv.recipientRole, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                      ),
                      Expanded(
                        child: Text(inv.email, style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155))),
                      ),
                      OrbitBadge(
                        label: isConfirmed ? 'Attendance Confirmed' : inv.status,
                        variant: isConfirmed ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }



  void _showApplyForRescheduleModal(AssessorAppointment appointment) {
    final session = AssessorAppointmentService.getProposalDefenceSession(appointment.candidateId);
    final parties = <SessionPanelParty>[
      SessionPanelParty(
        name: appointment.candidateName,
        role: 'Candidate',
        personaId: appointment.candidateName.toLowerCase().contains('sazrin')
            ? 'candidate_sazrin'
            : 'candidate_ahmad',
        email: '${appointment.candidateName.split(" ").first.toLowerCase()}@oum.edu.my',
      ),
      SessionPanelParty(
        name: appointment.supervisorName,
        role: 'Main Supervisor',
        personaId: appointment.supervisorName.toLowerCase().contains('zaidi')
            ? 'supervisor_ahmad_zaidi'
            : 'supervisor_hamzah',
        email: 'ahmad_zaidi@oum.edu.my',
      ),
      const SessionPanelParty(
        name: 'Assoc. Prof. Dr. Noraini Ahmad',
        role: 'Co-Supervisor',
        personaId: 'co_supervisor_noraini',
        email: 'noraini.ahmad@oum.edu.my',
      ),
      SessionPanelParty(
        name: appointment.assessorName,
        role: appointment.role,
        personaId: appointment.assessorName.toLowerCase().contains('nusrah')
            ? 'pd_nusrah'
            : 'assessor_zabeda',
        email: appointment.assessorName.toLowerCase().contains('nusrah')
            ? 'nusrah_samat@oum.edu.my'
            : 'zabeda@iium.edu.my',
      ),
      const SessionPanelParty(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        personaId: 'assessor_zabeda',
        email: 'zabeda@iium.edu.my',
      ),
      SessionPanelParty(
        name: session.chairpersonName,
        role: 'Chairperson',
        personaId: session.chairpersonName.toLowerCase().contains('nusrah')
            ? 'pd_nusrah'
            : 'manager',
        email: 'chairperson@oum.edu.my',
      ),
    ];

    ProposeThreeDatesRescheduleModal.show(
      context,
      candidateId: appointment.candidateId,
      candidateMatric: appointment.candidateMatric,
      candidateName: appointment.candidateName,
      programme: appointment.programmeName,
      faculty: appointment.candidateFacultyName,
      sessionType: 'Proposal Defence',
      currentDateText: _formatDate(appointment.sessionDate),
      currentTimeText: appointment.sessionTime,
      googleMeetUrl: appointment.meetingUrl ?? 'https://meet.google.com/oum-dba-sazrin',
      requestedByName: appointment.assessorName,
      requestedByRole: appointment.role,
      involvedParties: parties,
      initialDate1: DateTime(2026, 12, 2),
      initialDate2: DateTime(2026, 12, 8),
      initialDate3: DateTime(2026, 12, 16),
      onSubmitted: (ticket) {
        final opts = ticket.proposedSlots.map((s) {
          return ProposedRescheduleOption(
            optionNumber: s.optionNumber,
            proposedDate: DateTime.tryParse(s.dateIso) ?? DateTime(2026, 12, 2),
            timeSlot: s.timeDisplay,
          );
        }).toList();
        setState(() {
          AssessorAppointmentService.submitRescheduleRequest(
            appointmentId: appointment.appointmentId,
            candidateId: appointment.candidateId,
            requestedByAcademicId: _currentAcademicId,
            requestedByAcademicName: appointment.assessorName,
            reason: ticket.reason,
            proposedOptions: opts,
            assessorNote: ticket.remarks,
          );
        });
      },
    );
  }



  // ===========================================================================
  // TAB 3: PROPOSAL VIEWER (Responsive 3-Pane Assessment Desk & Annotations)
  // ===========================================================================
  Widget _buildProposalViewerTab(AssessorAppointment appointment) {
    if (!appointment.status.isAcceptedAndActive) {
      return Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 620),
          margin: const EdgeInsets.symmetric(vertical: 40),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFCD34D)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 54, color: Color(0xFFD97706)),
              const SizedBox(height: 16),
              const Text(
                'Formal Appointment Acceptance Required',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
              ),
              const SizedBox(height: 8),
              const Text(
                'As an appointed assessor, you must review and formally accept your appointment offer before full proposal manuscript access is unlocked.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF78350F), height: 1.4),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => setState(() => _activeTab = 1),
                icon: const Icon(Icons.assignment_turned_in_outlined, size: 16),
                label: const Text('Review Offer & Accept'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isSazrin = appointment.candidateMatric == 'CGS-2026-PROP' ||
        appointment.candidateName.toLowerCase().contains('sazrin');
    final applicationId = _applicationIdFor(appointment);
    final proposalFile = isSazrin
        ? ProposalPayloadRepository.getProposalFileForCandidate(
            appointment.candidateMatric,
            applicationId: applicationId,
            documentVersion: 'v1.0',
          )
        : (appointment.hasUploadedProposal
            ? ProposalPayloadRepository.ensureCandidateDossierPdf(
                applicationId: applicationId,
                candidateId: appointment.candidateMatric,
                candidateName: appointment.candidateName,
                programme: appointment.programmeName,
                faculty: appointment.candidateFacultyName,
                researchTitle: appointment.researchTitle,
                supervisorName: appointment.supervisorName,
                filename: appointment.uploadedProposalFileName ??
                    'Proposal_${appointment.candidateMatric}.pdf',
                abstractText: appointment.abstractText,
              )
            : ProposalPayloadRepository.getProposalFileForCandidate(
                appointment.candidateMatric,
                applicationId: applicationId,
                documentVersion: 'v1.0',
              ));
    if ((proposalFile.bytes == null || proposalFile.bytes!.length < 2500) && isSazrin) {
      ProposalPayloadRepository.loadAuthoritativeProposalFromAsset(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
      ).then((loaded) {
        if (mounted && loaded != null && loaded.bytes != null && loaded.bytes!.isNotEmpty) {
          setState(() {});
        }
      });
    }

    if (proposalFile.hasIdentityMismatch) {
      final marker = proposalFile.detectedConflictingMarker ?? 'CGS02049529';
      return Center(
        child: Container(
          key: const ValueKey('proposal_identity_mismatch_banner'),
          constraints: const BoxConstraints(maxWidth: 720),
          margin: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFEF4444).withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.gpp_bad_rounded, size: 48, color: Color(0xFFDC2626)),
              ),
              const SizedBox(height: 18),
              const SelectableText(
                'Document Identity Mismatch Detected',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF991B1B),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 18, color: Color(0xFFDC2626)),
                    const SizedBox(width: 8),
                    SelectableText(
                      'Conflicting Marker: $marker',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SelectableText(
                proposalFile.mismatchReason ??
                    'Uploaded proposal identity mismatch: Conflicting candidate marker "$marker" detected in uploaded PDF. OUMGC review is required.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF7F1D1D),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: const [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_rounded, size: 16, color: Color(0xFF0F172A)),
                        SizedBox(width: 6),
                        Text(
                          'Governance Gate Active',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Assessor and Supervisor endorsement is strictly blocked until an authoritative revised manuscript with consistent candidate identity is uploaded and validated by OUMGC.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Color(0xFF475569), height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (proposalFile.bytes == null || proposalFile.bytes!.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFCA5A5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.description_outlined, size: 54, color: Color(0xFFDC2626)),
              SizedBox(height: 16),
              SelectableText(
                'The submitted proposal file content is unavailable.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final assessorId = appointment.assessorId;
    const documentVersion = 'v1.0';

    final annotations = AssessorAppointmentService.getScopedAnnotations(
      assessorId: assessorId,
      applicationId: applicationId,
      documentVersion: documentVersion,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1050;

        if (!isWide) {
          return DefaultTabController(
            length: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TabBar(
                  isScrollable: true,
                  labelColor: Color(0xFF0F2A4A),
                  indicatorColor: Color(0xFF0F2A4A),
                  tabs: [
                    Tab(text: '1. Manuscript & Annotations'),
                    Tab(text: '2. Assessor Report & Rubric (PGR11-1)'),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.md),
                SizedBox(
                  height: 780,
                  child: TabBarView(
                    children: [
                      _buildCentreViewerPane(appointment, annotations, proposalFile),
                      _buildRightAssessorReportPane(appointment, proposalFile),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // Clean 2-Pane Responsive Assessment Desk with Combined 2-Pane Maximize/Undock & Minimize support
        final deskHeight = _isFullscreen
            ? (MediaQuery.of(context).size.height - 140).clamp(840.0, 1400.0)
            : 880.0;

        if (_isReportPaneMaximized) {
          return Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              children: [
                const Icon(Icons.open_in_new_rounded, size: 24, color: Color(0xFF0F2A4A)),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Proposal Viewer & Assessor Report (PGR11-1) are currently open together in Full-Screen Undocked Mode.',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F2A4A)),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_fullscreen_rounded, size: 16),
                  label: const Text('Dock Back to Tab'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F2A4A),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          );
        }

        if (_isReportPaneMinimized) {
          return Container(
            key: const ValueKey('assessor_combined_desk_minimized_bar'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.web_asset_rounded, size: 19, color: Color(0xFF0F2A4A)),
                    SizedBox(width: 8),
                    Text(
                      'Proposal Viewer & Assessor Report (PGR11-1) — Combined Section Minimized',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('assessor_restore_combined_desk_btn'),
                      onPressed: () => setState(() => _isReportPaneMinimized = false),
                      icon: const Icon(Icons.open_in_browser_rounded, size: 15),
                      label: const Text('Restore Split Desk', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openUndockedCombinedAssessorDesk(appointment, proposalFile),
                      icon: const Icon(Icons.crop_square_rounded, size: 15),
                      label: const Text('Maximize Combined 2-Pane Desk', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F2A4A),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        return SizedBox(
          height: deskHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // MAIN PANE: Authentic Manuscript Reader & Interactive Annotations
              Expanded(
                flex: _showAssessorReportInRightPane ? 6 : 10,
                child: _buildCentreViewerPane(appointment, annotations, proposalFile),
              ),

              // RIGHT PANE: Docked Form PGR11-1 Assessor Report & Scoring Rubric
              if (_showAssessorReportInRightPane) ...[
                const SizedBox(width: OrbitSpacing.md),
                Expanded(
                  flex: 4,
                  child: _buildRightAssessorReportPane(appointment, proposalFile),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCentreViewerPane(
    AssessorAppointment appointment,
    List<AssessorAnnotation> annotations,
    OrbitPlatformFile proposalFile,
  ) {
    final pages = ProposalPayloadRepository.extractProposalPages(proposalFile.bytes);
    if (pages.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFCA5A5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.description_outlined, size: 54, color: Color(0xFFDC2626)),
              SizedBox(height: 16),
              SelectableText(
                'The submitted proposal file content is unavailable.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
              ),
            ],
          ),
        ),
      );
    }

    final pageCount = pages.length;
    final activePageIndex = (_currentPage - 1).clamp(0, pageCount - 1);
    final activePageText = pages[activePageIndex];

    final assessorId = appointment.assessorId;
    final applicationId = _applicationIdFor(appointment);
    final documentId = _documentIdFor(appointment);
    const documentVersion = 'v1.0';

    final filteredAnnotations = annotations.where((a) {
      if (_annotationFilter == 'Active') return !a.isResolved;
      if (_annotationFilter == 'Resolved') return a.isResolved;
      return true;
    }).toList();

    final pageAnnotations = filteredAnnotations.where((a) => a.pageNumber == _currentPage).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // View Mode Selector & Export Supplement Button
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () => setState(() => _isPdfMode = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: _isPdfMode ? const Color(0xFF0F2A4A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.picture_as_pdf_rounded, size: 16, color: _isPdfMode ? Colors.white : const Color(0xFF475569)),
                                const SizedBox(width: 4),
                                Text('Authentic PDF Manuscript', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: _isPdfMode ? Colors.white : const Color(0xFF475569))),
                              ],
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => setState(() => _isPdfMode = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: !_isPdfMode ? const Color(0xFF0F2A4A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.notes_rounded, size: 16, color: !_isPdfMode ? Colors.white : const Color(0xFF475569)),
                                const SizedBox(width: 4),
                                Text('Annotation Text Layer', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: !_isPdfMode ? Colors.white : const Color(0xFF475569))),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _downloadAnnotatedCorrectionsSupplement(appointment),
                  icon: const Icon(Icons.download_for_offline_rounded, size: 16),
                  label: const Text(
                    'Export Annotated Corrections Supplement (PDF)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F2A4A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          // Reader Toolbar: All buttons genuinely wired to PDF & Text viewers
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    '${appointment.candidateMatric}: Page $_currentPage/$pageCount',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),

                // Zoom Out
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.zoom_out),
                  onPressed: _zoomPercent > 70
                      ? () => setState(() => _zoomPercent -= 15)
                      : null,
                  tooltip: 'Zoom Out ($_zoomPercent%)',
                ),
                Text('$_zoomPercent%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                // Zoom In
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.zoom_in),
                  onPressed: _zoomPercent < 200
                      ? () => setState(() => _zoomPercent += 15)
                      : null,
                  tooltip: 'Zoom In ($_zoomPercent%)',
                ),
                const VerticalDivider(width: 14),

                // Page Navigation (Chevron Left)
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _currentPage > 1 ? () => setState(() => _currentPage--) : null,
                  tooltip: 'Previous Page',
                ),
                Text('Page $_currentPage of $pageCount', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                // Page Navigation (Chevron Right)
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _currentPage < pageCount ? () => setState(() => _currentPage++) : null,
                  tooltip: 'Next Page',
                ),
                const VerticalDivider(width: 14),

                // Fit Width / Fit Page
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(_isFitWidth ? Icons.fit_screen_outlined : Icons.photo_size_select_actual_outlined),
                  color: _isFitWidth ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                  onPressed: () => setState(() {
                    _isFitWidth = !_isFitWidth;
                    _zoomPercent = 100;
                  }),
                  tooltip: _isFitWidth ? 'Switch to Fit Full Page' : 'Switch to Fit Width',
                ),

                // Continuous Scroll Toggle
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(_isContinuousScrollView ? Icons.view_day_outlined : Icons.menu_book_outlined),
                  color: _isContinuousScrollView ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                  onPressed: () => setState(() => _isContinuousScrollView = !_isContinuousScrollView),
                  tooltip: _isContinuousScrollView ? 'Switch to Single Page Mode' : 'Switch to Continuous Scroll Mode',
                ),
                const VerticalDivider(width: 14),

                // Download Button
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.download_rounded),
                  onPressed: () => OrbitFileService.viewOrDownload(proposalFile, context: context),
                  tooltip: 'Download Original Proposal PDF',
                ),

                // Open Submitted Proposal PDF in New Browser Tab
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.open_in_new_rounded),
                  onPressed: () {
                    if (proposalFile.bytes != null && proposalFile.bytes!.isNotEmpty) {
                      OrbitInAppPdfViewer.openInNewTab(
                        proposalFile.bytes!,
                        filename: proposalFile.name,
                      );
                    }
                    OrbitFileService.viewOrDownload(proposalFile, context: context);
                  },
                  tooltip: 'Open Proposal PDF in New Tab',
                ),

                // Print Button (Real PDF Print Trigger)
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.print_outlined),
                  onPressed: () {
                    if (proposalFile.bytes != null && proposalFile.bytes!.isNotEmpty) {
                      OrbitInAppPdfViewer.printDocument(
                        proposalFile.bytes!,
                        filename: proposalFile.name,
                      );
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF0F2A4A),
                        content: Text('Opening print dialog for ${proposalFile.name}...'),
                      ),
                    );
                  },
                  tooltip: 'Print Proposal PDF',
                ),

                // Fullscreen Button
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(_isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
                  color: _isFullscreen ? const Color(0xFF0284C7) : null,
                  onPressed: () => setState(() => _isFullscreen = !_isFullscreen),
                  tooltip: _isFullscreen ? 'Exit Fullscreen Desk' : 'Expand Fullscreen Desk',
                ),

                // Search Button
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(Icons.search, color: _showSearchBar ? const Color(0xFF0284C7) : null),
                  onPressed: () => setState(() => _showSearchBar = !_showSearchBar),
                  tooltip: 'Search Proposal Content',
                ),

                // Dock / Undock Assessor Report
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(_showAssessorReportInRightPane ? Icons.view_sidebar : Icons.view_sidebar_outlined),
                  onPressed: () => setState(() {
                    _showAssessorReportInRightPane = !_showAssessorReportInRightPane;
                    if (_showAssessorReportInRightPane) {
                      _isReportPaneMinimized = false;
                    }
                  }),
                  tooltip: _showAssessorReportInRightPane ? 'Hide Assessor Report Dock' : 'Dock Assessor Report (PGR11-1)',
                ),
              ],
            ),
          ),
          const Divider(height: 14),

          // Live Interactive Search Bar + Matched Snippet Preview Strip
          if (_showSearchBar) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.search, size: 20, color: Color(0xFF0F2A4A)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          decoration: InputDecoration(
                            hintText: 'Type keyword to search live across all $pageCount pages (e.g. background, performance)...',
                            hintStyle: const TextStyle(fontSize: 12),
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 4),
                          ),
                          onChanged: (val) => _performSearch(val, pages),
                          onSubmitted: (val) => _performSearch(val, pages),
                        ),
                      ),
                      if (_hasSearched) ...[
                        if (_searchMatchPages.isNotEmpty)
                          Text(
                            '${_searchMatchIndex + 1} of ${_searchMatchPages.length} matches (Page ${_searchMatchPages[_searchMatchIndex]})',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                          )
                        else
                          const Text(
                            'No matches found',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                          ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.chevron_left, size: 20),
                          onPressed: _searchMatchPages.isNotEmpty ? _prevSearchMatch : null,
                          tooltip: 'Previous match',
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right, size: 20),
                          onPressed: _searchMatchPages.isNotEmpty ? _nextSearchMatch : null,
                          tooltip: 'Next match',
                        ),
                      ],
                      IconButton(
                        icon: const Icon(Icons.search, size: 20),
                        onPressed: () => _performSearch(_searchController.text, pages),
                        tooltip: 'Execute Search',
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch('', pages);
                          setState(() => _showSearchBar = false);
                        },
                        tooltip: 'Close Search Bar',
                      ),
                    ],
                  ),
                  if (_hasSearched && _searchMatchPages.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEFCE8),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFFDE047)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.find_in_page_outlined, size: 15, color: Color(0xFF854D0E)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildHighlightedText(
                              'Page $_currentPage Match: "${_extractSearchSnippet(activePageText, _searchQuery)}"',
                              _searchQuery,
                              11.5,
                            ),
                          ),
                          if (_isPdfMode) ...[
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: () => setState(() => _isPdfMode = false),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.highlight_rounded, size: 13, color: Color(0xFF0F2A4A)),
                              label: const Text(
                                'Highlight in Text Layer',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Scoped Interactive Annotation Toolbar + Non-Clipped Autosave & Save Annotations Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text('Annotation Layer: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
                      const SizedBox(width: 6),
                      if (_isPdfMode)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InkWell(
                            onTap: () => setState(() => _isPdfMarkupInteractive = false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: !_isPdfMarkupInteractive ? const Color(0xFF0284C7) : Colors.white,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: const Color(0xFFCBD5E1)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.pan_tool_alt_outlined, size: 14, color: !_isPdfMarkupInteractive ? Colors.white : const Color(0xFF475569)),
                                  const SizedBox(width: 4),
                                  Text('Scroll PDF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: !_isPdfMarkupInteractive ? Colors.white : const Color(0xFF475569))),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ...AnnotationType.values.map((tool) {
                        final isSel = _activeTool == tool && (!_isPdfMode || _isPdfMarkupInteractive);
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: InkWell(
                            onTap: () => setState(() {
                              _activeTool = tool;
                              _isPdfMarkupInteractive = true;
                              if (!_isPdfMode && _selectedTextSnippet.trim().isNotEmpty) {
                                AssessorAppointmentService.addScopedAnnotation(
                                  assessorId: assessorId,
                                  applicationId: applicationId,
                                  documentVersion: documentVersion,
                                  annotation: AssessorAnnotation(
                                    id: 'ANN-${DateTime.now().microsecondsSinceEpoch}',
                                    documentId: documentId,
                                    pageNumber: _currentPage,
                                    type: tool,
                                    content: '${tool.label}: "${_selectedTextSnippet.trim()}"',
                                    selectedText: _selectedTextSnippet.trim(),
                                    authorName: appointment.assessorName,
                                    authorId: assessorId,
                                    createdAt: DateTime.now(),
                                    colorHex: _activeMarkupColorHex,
                                  ),
                                );
                                AssessorAppointmentService.saveScopedAnnotations(
                                  assessorId: assessorId,
                                  applicationId: applicationId,
                                  documentVersion: documentVersion,
                                );
                                _annotationSavedAt = DateTime.now();
                                _selectedTextSnippet = '';
                              }
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSel ? const Color(0xFF0F2A4A) : Colors.transparent,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                children: [
                                  Icon(tool.icon, size: 14, color: isSel ? Colors.white : const Color(0xFF475569)),
                                  const SizedBox(width: 4),
                                  Text(tool.label, style: TextStyle(fontSize: 11, fontWeight: isSel ? FontWeight.bold : FontWeight.normal, color: isSel ? Colors.white : const Color(0xFF475569))),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(width: 8),
                      for (final hex in const ['#FACC15', '#4ADE80', '#F87171', '#38BDF8', '#C084FC'])
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: InkWell(
                            onTap: () => setState(() {
                              _activeMarkupColorHex = hex;
                              _isPdfMarkupInteractive = true;
                            }),
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: Color(0xFF000000 | int.parse(hex.substring(1), radix: 16)),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _activeMarkupColorHex == hex ? const Color(0xFF0F2A4A) : Colors.white,
                                  width: _activeMarkupColorHex == hex ? 2.2 : 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      IconButton(
                        icon: const Icon(Icons.undo_rounded, size: 16, color: Color(0xFF334155)),
                        tooltip: 'Undo Last Markup Stroke',
                        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                        padding: EdgeInsets.zero,
                        onPressed: () => _pdfOverlayKey.currentState?.undoLastMark(),
                      ),
                      const SizedBox(width: 6),
                      DropdownButton<String>(
                        value: _annotationFilter,
                        isDense: true,
                        items: const [
                          DropdownMenuItem(value: 'All', child: Text('Filter: All Notes', style: TextStyle(fontSize: 11))),
                          DropdownMenuItem(value: 'Active', child: Text('Filter: Active Only', style: TextStyle(fontSize: 11))),
                          DropdownMenuItem(value: 'Resolved', child: Text('Filter: Resolved', style: TextStyle(fontSize: 11))),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _annotationFilter = val);
                        },
                        underline: const SizedBox(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                // Pinned Always-Visible Annotation Autosave Status + Explicit Save & Clear Buttons
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_done_rounded, size: 13, color: Color(0xFF059669)),
                          const SizedBox(width: 5),
                          Text(
                            _annotationAutosaveBadgeText,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF047857)),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            _pdfOverlayKey.currentState?.clearAllMarks();
                            setState(() {
                              AssessorAppointmentService.clearAllScopedAnnotations(
                                assessorId: assessorId,
                                applicationId: applicationId,
                                documentVersion: documentVersion,
                              );
                              _annotationSavedAt = DateTime.now();
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('All annotations cleared and auto-saved.')),
                            );
                          },
                          icon: const Icon(Icons.clear_all, size: 14, color: Color(0xFFDC2626)),
                          label: const Text('Clear All', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFDC2626))),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                        ElevatedButton.icon(
                          key: const ValueKey('assessor_save_annotations_btn'),
                          onPressed: () {
                            _pdfOverlayKey.currentState?.saveNow();
                            AssessorAppointmentService.saveScopedAnnotations(
                              assessorId: assessorId,
                              applicationId: applicationId,
                              documentVersion: documentVersion,
                            );
                            setState(() {
                              _annotationSavedAt = DateTime.now();
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: OrbitColors.success,
                                content: Text('Proposal annotations and visual highlights saved.'),
                              ),
                            );
                          },
                          icon: const Icon(Icons.save_rounded, size: 14),
                          label: const Text('Save Annotations', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F2A4A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Proposal File Metadata & Parity Information Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              children: [
                const Icon(Icons.picture_as_pdf_rounded, size: 20, color: Color(0xFFDC2626)),
                const SizedBox(width: 8),
                Expanded(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(proposalFile.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F2A4A))),
                      Text('${proposalFile.formattedSize} · $pageCount Pages', style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
                      Text('SHA-256: ${proposalFile.effectiveSha256.length > 16 ? "${proposalFile.effectiveSha256.substring(0, 16)}..." : proposalFile.effectiveSha256}', style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFF0F2A4A))),
                    ],
                  ),
                ),
                OrbitBadge(
                  label: 'Authentic $pageCount Pages',
                  variant: OrbitBadgeVariant.success,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Authentic Manuscript Reader with Interactive Highlighter & Annotation Overlay (IndexedStack keeps PDF alive across mode switches)
          Expanded(
            child: IndexedStack(
              index: _isPdfMode ? 0 : 1,
              sizing: StackFit.expand,
              children: [
                // Layer 0: Authentic PDF Manuscript + Interactive Visual Markup Overlay
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF525659),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: proposalFile.bytes != null && proposalFile.bytes!.isNotEmpty
                      ? OrbitPdfAnnotationOverlay(
                          key: _pdfOverlayKey,
                          storageScopeKey: 'ASR_${assessorId}_${appointment.candidateMatric}',
                          currentPage: _currentPage,
                          activeTool: _activeTool,
                          isMarkupInteractive: _isPdfMarkupInteractive,
                          activeColorHex: _activeMarkupColorHex,
                          authorName: appointment.assessorName,
                          onToggleScrollMode: () => setState(() => _isPdfMarkupInteractive = false),
                          onAnnotationsChanged: () {
                            AssessorAppointmentService.saveScopedAnnotations(
                              assessorId: assessorId,
                              applicationId: applicationId,
                              documentVersion: documentVersion,
                            );
                            if (mounted) {
                              setState(() {
                                _annotationSavedAt = DateTime.now();
                              });
                            }
                          },
                          onMarkAdded: (tool, note, page) {
                            setState(() {
                              AssessorAppointmentService.addScopedAnnotation(
                                assessorId: assessorId,
                                applicationId: applicationId,
                                documentVersion: documentVersion,
                                annotation: AssessorAnnotation(
                                  id: 'ANN-${DateTime.now().microsecondsSinceEpoch}',
                                  documentId: documentId,
                                  pageNumber: page,
                                  type: tool,
                                  content: note,
                                  selectedText: '',
                                  authorName: appointment.assessorName,
                                  authorId: assessorId,
                                  createdAt: DateTime.now(),
                                  colorHex: _activeMarkupColorHex,
                                ),
                              );
                              AssessorAppointmentService.saveScopedAnnotations(
                                assessorId: assessorId,
                                applicationId: applicationId,
                                documentVersion: documentVersion,
                              );
                              _annotationSavedAt = DateTime.now();
                            });
                          },
                          child: LayoutBuilder(
                            builder: (context, box) {
                              final targetH = box.hasBoundedHeight
                                  ? (box.maxHeight - 72).clamp(180.0, 1200.0)
                                  : 640.0;
                              return OrbitInAppPdfViewer(
                                bytes: proposalFile.bytes,
                                filename: proposalFile.name.isNotEmpty
                                    ? proposalFile.name
                                    : 'Proposal for PD_Sazrin Bin Mohd.pdf',
                                initialPage: _currentPage,
                                zoomPercent: _zoomPercent,
                                fitWidth: _isFitWidth,
                                continuousScroll: _isContinuousScrollView,
                                searchHighlightQuery: _searchQuery,
                                isMarkupInteractive: _isPdfMarkupInteractive,
                                height: targetH,
                              );
                            },
                          ),
                        )
                      : const Center(
                          child: CircularProgressIndicator(),
                        ),
                ),

                // Layer 1: Annotation Text Layer (Always non-blank; supports live text selection markup & page notes)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_selectedTextSnippet.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFF93C5FD)),
                          ),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(_activeTool.icon, size: 15, color: const Color(0xFF1E40AF)),
                                  const SizedBox(width: 6),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 320),
                                    child: Text(
                                      'Selected: "${_selectedTextSnippet.length > 55 ? "${_selectedTextSnippet.substring(0, 55)}..." : _selectedTextSnippet}"',
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A)),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              Wrap(
                                spacing: 6,
                                children: [
                                  ElevatedButton.icon(
                                    key: const ValueKey('assessor_apply_selected_text_mark_btn'),
                                    onPressed: () {
                                      final sel = _selectedTextSnippet.trim();
                                      if (sel.isEmpty) return;
                                      setState(() {
                                        AssessorAppointmentService.addScopedAnnotation(
                                          assessorId: assessorId,
                                          applicationId: applicationId,
                                          documentVersion: documentVersion,
                                          annotation: AssessorAnnotation(
                                            id: 'ANN-${DateTime.now().microsecondsSinceEpoch}',
                                            documentId: documentId,
                                            pageNumber: _currentPage,
                                            type: _activeTool,
                                            content: '${_activeTool.label}: "$sel"',
                                            selectedText: sel,
                                            authorName: appointment.assessorName,
                                            authorId: assessorId,
                                            createdAt: DateTime.now(),
                                            colorHex: _activeMarkupColorHex,
                                          ),
                                        );
                                        AssessorAppointmentService.saveScopedAnnotations(
                                          assessorId: assessorId,
                                          applicationId: applicationId,
                                          documentVersion: documentVersion,
                                        );
                                        _annotationSavedAt = DateTime.now();
                                        _selectedTextSnippet = '';
                                      });
                                    },
                                    icon: Icon(_activeTool.icon, size: 13),
                                    label: Text('Apply ${_activeTool.label}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0F2A4A),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => setState(() => _selectedTextSnippet = ''),
                                    child: const Text('Dismiss', style: TextStyle(fontSize: 11)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: _isContinuousScrollView
                            ? ListView.separated(
                                itemCount: pageCount,
                                separatorBuilder: (context, index) => const Divider(height: 32, thickness: 2, color: Color(0xFFCBD5E1)),
                                itemBuilder: (context, pageIdx) {
                                  final pText = pages[pageIdx].trim().isNotEmpty
                                      ? pages[pageIdx]
                                      : '[Page ${pageIdx + 1} — Visual / Preliminary Page in Manuscript]';
                                  final pNum = pageIdx + 1;
                                  final pAnn = filteredAnnotations.where((a) => a.pageNumber == pNum).toList();

                                  return Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6),
                                      boxShadow: [
                                        BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4, offset: const Offset(0, 2)),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'PAGE $pNum OF $pageCount',
                                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFF64748B)),
                                            ),
                                            ElevatedButton.icon(
                                              onPressed: () {
                                                Clipboard.setData(ClipboardData(text: pText));
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('Page $pNum authentic text copied to clipboard.')),
                                                );
                                              },
                                              icon: const Icon(Icons.copy_rounded, size: 14),
                                              label: const Text('Copy Page Text', style: TextStyle(fontSize: 11)),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(0xFFF1F5F9),
                                                foregroundColor: const Color(0xFF0F2A4A),
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Divider(height: 16),
                                        _buildHighlightedText(
                                          pText,
                                          _searchQuery,
                                          12.5 * (_zoomPercent / 100),
                                          pageAnnotations: pAnn,
                                          enableSelectionCapture: true,
                                        ),
                                        if (pAnn.isNotEmpty) ...[
                                          const SizedBox(height: 12),
                                          Text('NOTES ON PAGE $pNum:', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                          ...pAnn.map((ann) => Container(
                                                margin: const EdgeInsets.only(top: 4),
                                                padding: const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: ann.isResolved ? const Color(0xFFF1F5F9) : const Color(0xFFFEF3C7),
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text('[${ann.type.label}] ${ann.content} (by ${ann.authorName})', style: const TextStyle(fontSize: 11)),
                                              )),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              )
                            : SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'PAGE $_currentPage OF $pageCount',
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFF64748B)),
                                        ),
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            Clipboard.setData(ClipboardData(text: activePageText));
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Page $_currentPage authentic text copied to clipboard.')),
                                            );
                                          },
                                          icon: const Icon(Icons.copy_rounded, size: 14),
                                          label: const Text('Copy Authentic Text', style: TextStyle(fontSize: 11)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFF1F5F9),
                                            foregroundColor: const Color(0xFF0F2A4A),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 16),

                                    // Authentic Selectable Page Text with inline marks + search highlight
                                    _buildHighlightedText(
                                      activePageText.trim().isNotEmpty
                                          ? activePageText
                                          : '[Page $_currentPage — Formatted Visual / Table / Preliminary Page in Manuscript — Switch to Authentic PDF Manuscript for full layout or add page annotations below]',
                                      _searchQuery,
                                      12.5 * (_zoomPercent / 100),
                                      pageAnnotations: pageAnnotations,
                                      enableSelectionCapture: true,
                                    ),
                                    const SizedBox(height: 16),

                                    // Scoped Annotations for this page
                                    if (pageAnnotations.isNotEmpty) ...[
                                      const Text('ANNOTATIONS & REVIEW MARKS ON THIS PAGE:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                      const SizedBox(height: 6),
                                      ...pageAnnotations.map((ann) {
                                        return Container(
                                          margin: const EdgeInsets.only(bottom: 8),
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: ann.isResolved ? const Color(0xFFF1F5F9) : const Color(0xFFFEF3C7),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: ann.isResolved ? const Color(0xFFCBD5E1) : const Color(0xFFFCD34D)),
                                          ),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Icon(ann.type.icon, size: 16, color: ann.isResolved ? Colors.grey : const Color(0xFFB45309)),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      '[${ann.type.label} · Page ${ann.pageNumber}]',
                                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5),
                                                    ),
                                                    Text(ann.content, style: const TextStyle(fontSize: 12)),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      'By ${ann.authorName} on ${ann.createdAt.toIso8601String().substring(0, 16)}',
                                                      style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.delete_outline, size: 16, color: Color(0xFFEF4444)),
                                                onPressed: () {
                                                  setState(() {
                                                    AssessorAppointmentService.removeScopedAnnotation(
                                                      assessorId: assessorId,
                                                      applicationId: applicationId,
                                                      documentVersion: documentVersion,
                                                      annotationId: ann.id,
                                                    );
                                                  });
                                                },
                                                tooltip: 'Delete Annotation',
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ],

                                    // Add Scoped Annotation Box
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _commentInputController,
                                            decoration: InputDecoration(
                                              hintText: 'Add ${_activeTool.label} note to page $_currentPage...',
                                              hintStyle: const TextStyle(fontSize: 11.5),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            if (_commentInputController.text.trim().isEmpty) return;
                                            setState(() {
                                              AssessorAppointmentService.addScopedAnnotation(
                                                assessorId: assessorId,
                                                applicationId: applicationId,
                                                documentVersion: documentVersion,
                                                annotation: AssessorAnnotation(
                                                  id: 'ANN-${DateTime.now().millisecondsSinceEpoch}',
                                                  documentId: documentId,
                                                  pageNumber: _currentPage,
                                                  type: _activeTool,
                                                  content: _commentInputController.text.trim(),
                                                  selectedText: _selectedTextSnippet.trim(),
                                                  authorName: appointment.assessorName,
                                                  authorId: assessorId,
                                                  createdAt: DateTime.now(),
                                                  colorHex: _activeMarkupColorHex,
                                                ),
                                              );
                                              AssessorAppointmentService.saveScopedAnnotations(
                                                assessorId: assessorId,
                                                applicationId: applicationId,
                                                documentVersion: documentVersion,
                                              );
                                              _annotationSavedAt = DateTime.now();
                                              _commentInputController.clear();
                                              _selectedTextSnippet = '';
                                            });
                                          },
                                          icon: const Icon(Icons.add, size: 14),
                                          label: const Text('Add Mark', style: TextStyle(fontSize: 12)),
                                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F2A4A), foregroundColor: Colors.white),
                                        ),
                                      ],
                                    ),
                                  ],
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
    );
  }



  // Authoritative Docked Form PGR11-1 Proposal Defence Assessor Report Pane
  Widget _buildRightAssessorReportPane(
    AssessorAppointment appointment,
    OrbitPlatformFile proposalFile,
  ) {
    final assessorId = appointment.assessorId;
    const applicationId = 'APP-2026-SAZRIN-PGR11-1';
    final rubricTemplate = OumRubricTemplates.proposalDefenseQuantitative;
    final criteriaList = rubricTemplate.criteria;

    double totalScore = 0.0;
    for (final crit in criteriaList) {
      final rating = _pgr12_1Scores[crit.id] ?? 4;
      totalScore += crit.weight * rating;
    }
    const maxScore = 100.0;
    final percentage = (totalScore / maxScore * 100).toStringAsFixed(1);
    final outcome = rubricTemplate.outcomeMapping.evaluateOutcome(totalScore);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.rate_review_outlined, size: 20, color: Color(0xFF0F2A4A)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isReportPaneMaximized
                      ? 'ASSESSOR REPORT (PGR11-1) · UNDOCKED 2-PANE DESK'
                      : 'ASSESSOR REPORT (PGR11-1)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!_isReportPaneMaximized)
                IconButton(
                  key: const ValueKey('assessor_report_minimize_btn'),
                  icon: const Icon(Icons.horizontal_rule_rounded, size: 18, color: Color(0xFF475569)),
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  onPressed: () => setState(() {
                    _isReportPaneMinimized = true;
                  }),
                  tooltip: 'Minimize Combined Proposal Viewer & Report Section',
                ),
              IconButton(
                key: const ValueKey('assessor_report_maximize_btn'),
                icon: Icon(
                  _isReportPaneMaximized ? Icons.close_fullscreen_rounded : Icons.crop_square_rounded,
                  size: 17,
                  color: const Color(0xFF0F2A4A),
                ),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                onPressed: () => _openUndockedCombinedAssessorDesk(appointment, proposalFile),
                tooltip: _isReportPaneMaximized
                    ? 'Dock Combined Viewer & Report Back to Tab'
                    : 'Maximize / Undock Proposal Viewer & Report Together (Full Screen)',
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18, color: Color(0xFF475569)),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                onPressed: () => setState(() {
                  _showAssessorReportInRightPane = false;
                  _isReportPaneMaximized = false;
                  _isReportPaneMinimized = false;
                }),
                tooltip: 'Hide Assessor Report Dock',
              ),
            ],
          ),
          const Divider(height: 14),

          // Metadata Card
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text('Candidate: ${appointment.candidateName}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    OrbitBadge(
                      label: _isPgr12_1ReportLocked ? 'FINAL REPORT LOCKED' : 'DRAFT IN PROGRESS',
                      variant: _isPgr12_1ReportLocked ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text('Matric: ${appointment.candidateMatric} · Form PGR11-1 Assessor Report', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                Text('Assessor: ${appointment.assessorName} (${appointment.role})', style: const TextStyle(fontSize: 10.5, color: Color(0xFF0F2A4A), fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Score: ${totalScore.toStringAsFixed(1)} / 100 · $outcome',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF047857)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_done_outlined, size: 11, color: Color(0xFF059669)),
                          const SizedBox(width: 4),
                          Text(_autosaveBadgeText, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: Color(0xFF047857))),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Toggle Mode Selector: [Form PGR11-1 Qualitative] vs [Scoring Rubric (13 Criteria)]
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _dockedReportMode = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: _dockedReportMode == 0 ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: _dockedReportMode == 0
                            ? [const BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(0, 1))]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          'PGR11-1 Qualitative Form',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: _dockedReportMode == 0 ? FontWeight.bold : FontWeight.w500,
                            color: _dockedReportMode == 0 ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _dockedReportMode = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: _dockedReportMode == 1 ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: _dockedReportMode == 1
                            ? [const BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(0, 1))]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          'Scoring Rubric (13 Ctr)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: _dockedReportMode == 1 ? FontWeight.bold : FontWeight.w500,
                            color: _dockedReportMode == 1 ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Body Content: Tab 0 (Qualitative) vs Tab 1 (Rubric)
          Expanded(
            child: _dockedReportMode == 0
                ? _buildDockedQualitativePgr11View(appointment)
                : _buildDockedRubricScorecardView(appointment, criteriaList, totalScore, maxScore, percentage, outcome),
          ),
          const SizedBox(height: 10),

          // Actions
          if (_isPgr12_1ReportLocked)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_rounded, size: 18, color: Color(0xFF059669)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Report finalised and submitted by ${appointment.assessorName}. Immutable record preserved.',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF065F46), fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _savePgr12_1Draft(assessorId, applicationId);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Form PGR11-1 Assessor Report draft saved successfully.')),
                      );
                    },
                    icon: const Icon(Icons.save_outlined, size: 15),
                    label: const Text('Save Draft', style: TextStyle(fontSize: 11.5)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _finaliseAndLockPgr12_1Report(assessorId, applicationId);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Form PGR11-1 Assessor Report finalised and submitted.')),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline, size: 15),
                    label: const Text('Finalise & Submit', style: TextStyle(fontSize: 11.5)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F2A4A),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }



  Widget _buildDockedQualitativePgr11View(AssessorAppointment appointment) {
    return ListView(
      children: [
        _buildDockedSectionEditor(
          title: '1. Title of Study & Problem Statement',
          subtitle: 'Is the title clear and research problem rigorously articulated?',
          controller: _titleAndProblemController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '2. Research Questions & Objectives',
          subtitle: 'Are research questions coherent, achievable, and logically mapped?',
          controller: _objectivesController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '3. Operational Definitions of Terms',
          subtitle: 'Are key constructs and contextual variables clearly operationalised?',
          controller: _termDefController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '4. Literature Review & Conceptual Framework',
          subtitle: 'Does the literature synthesis establish a sound theoretical foundation?',
          controller: _litReviewController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '5. Methodology & Research Design',
          subtitle: 'Are sampling design, instruments, and data analyses appropriate?',
          controller: _methodologyController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '6. Scope, Significance & Limitations',
          subtitle: 'Are practical implications and institutional boundaries defined?',
          controller: _scopeAndSignificanceController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '7. Recommendations for Improvement',
          subtitle: 'Constructive scholarly feedback and refinements for candidate.',
          controller: _recommendationsController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '8. Compulsory Amendments (Must-Do)',
          subtitle: 'Mandatory corrections candidate must fulfill before endorsement.',
          controller: _compulsoryAmendmentsController,
          isCompulsory: true,
        ),
        const SizedBox(height: 12),
        // Recommended Verdict Dropdown
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('9. Recommended Assessment Outcome (Verdict):', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                key: ValueKey(_pgr11_1Verdict),
                initialValue: _pgr11_1Verdict,
                isExpanded: true,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF1E293B)),
                items: const [
                  DropdownMenuItem(
                    value: 'Category 1: Passed without corrections',
                    child: Text('Category 1: Passed without corrections', overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 'Category 2: Passed with minor corrections (up to 3 months)',
                    child: Text('Category 2: Minor corrections (up to 3 months)', overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 'Category 3: Major corrections required (up to 6 months)',
                    child: Text('Category 3: Major corrections (up to 6 months)', overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 'Category 4: Re-defence required',
                    child: Text('Category 4: Re-defence required', overflow: TextOverflow.ellipsis),
                  ),
                ],
                onChanged: _isPgr12_1ReportLocked
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _pgr11_1Verdict = val);
                          _scheduleReportAutosave();
                        }
                      },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            Pgr11_1AssessorReportModal.show(
              context,
              report: Pgr11_1AssessorReport(
                id: 'PGR11-1-SAZRIN',
                assessorId: _currentAcademicId,
                assessorName: appointment.assessorName,
                assessorAffiliation: appointment.assessorFacultyName,
                candidateId: appointment.candidateMatric,
                candidateName: appointment.candidateName,
                programme: appointment.programmeName,
                learningCentre: 'Main Campus (Kuala Lumpur)',
                intake: 'January 2026',
                researchTitle: appointment.researchTitle,
              ),
            );
          },
          icon: const Icon(Icons.open_in_full_rounded, size: 14),
          label: const Text('Open Fullscreen Form PGR11-1', style: TextStyle(fontSize: 11.5)),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 10),
          ),
        ),
      ],
    );
  }



  Widget _buildDockedSectionEditor({
    required String title,
    required String subtitle,
    required TextEditingController controller,
    bool isCompulsory = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isCompulsory ? const Color(0xFFFEF2F2) : const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isCompulsory ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isCompulsory ? const Color(0xFF991B1B) : const Color(0xFF0F2A4A),
                  ),
                ),
              ),
              if (isCompulsory)
                const OrbitBadge(label: 'COMPULSORY', variant: OrbitBadgeVariant.critical),
            ],
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
          const SizedBox(height: 6),
          // Rich Editor Box with formatting toolbar & live autosave status
          OrbitRichEditorBox(
            controller: controller,
            label: title,
            minLines: 3,
            compact: true,
            autosaveStatus: _autosaveBadgeText,
            hintText: 'Enter qualitative scholarly remarks and observations...',
          ),
        ],
      ),
    );
  }



  Widget _buildDockedRubricScorecardView(
    AssessorAppointment appointment,
    List<RubricCriterion> criteriaList,
    double totalScore,
    double maxScore,
    String percentage,
    String outcome,
  ) {
    return ListView(
      children: [
        // Score Summary Card (Authoritative 100-Point Model — Live Synced)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  const Text('Total Weighted Score (13 Criteria):', style: TextStyle(fontSize: 11.5, color: Color(0xFF475569), fontWeight: FontWeight.w600)),
                  Text('${totalScore.toStringAsFixed(1)} / 100.0 ($percentage%)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Outcome: $outcome', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF1E40AF))),
                  Text('· $_autosaveBadgeText', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF047857))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text('Proposal Rubric 13 Criteria (Synced with Proposal Rubric Tab):', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
        const SizedBox(height: 6),
        ...criteriaList.map((crit) {
          final key = crit.id;
          final currentVal = _pgr12_1Scores[key] ?? 4;
          final weightedItemScore = (crit.weight * currentVal).toStringAsFixed(1);
          final maxItemScore = (crit.weight * 4).toStringAsFixed(1);

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Item ${crit.number.toInt()}: ${crit.name}',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      ),
                    ),
                    Text(
                      '$weightedItemScore / $maxItemScore pts (wt: ${crit.weight.toStringAsFixed(1)})',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  crit.getDescriptor(currentVal),
                  style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [4, 3, 2, 1, 0].map((scoreVal) {
                    final isSel = currentVal == scoreVal;
                    final label = _rubricClassificationLabel(scoreVal);
                    return InkWell(
                      onTap: _isPgr12_1ReportLocked
                          ? null
                          : () {
                              setState(() {
                                _pgr12_1Scores[key] = scoreVal;
                                _recomputeRubricTotalsFromMap();
                                _persistUnifiedRubricAndReport(appointment, isLocked: _isPgr12_1ReportLocked);
                              });
                            },
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFF0F2A4A) : Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: isSel ? const Color(0xFF0F2A4A) : const Color(0xFFCBD5E1)),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                            color: isSel ? Colors.white : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }



  // ===========================================================================
  // TAB 4: EVALUATION RUBRIC (Form PGR11-1 13 Criteria)
  // ===========================================================================
  Widget _buildRubricTab(AssessorAppointment appointment) {
    if (!appointment.status.isAcceptedAndActive) {
      return Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 620),
          margin: const EdgeInsets.symmetric(vertical: 40),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFCD34D)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 54, color: Color(0xFFD97706)),
              const SizedBox(height: 16),
              const Text(
                'Formal Appointment Acceptance Required',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
              ),
              const SizedBox(height: 8),
              const Text(
                'As an appointed assessor, you must review and formally accept your appointment offer before the evaluation rubric is unlocked.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF78350F), height: 1.4),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => setState(() => _activeTab = 1),
                icon: const Icon(Icons.assignment_turned_in_outlined, size: 16),
                label: const Text('Review Offer & Accept'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isSazrin = appointment.candidateMatric == 'CGS-2026-PROP' ||
        appointment.candidateName.toLowerCase().contains('sazrin');
    final applicationId = _applicationIdFor(appointment);
    final proposalFile = isSazrin
        ? ProposalPayloadRepository.getProposalFileForCandidate(
            appointment.candidateMatric,
            applicationId: applicationId,
            documentVersion: 'v1.0',
          )
        : (appointment.hasUploadedProposal
            ? ProposalPayloadRepository.ensureCandidateDossierPdf(
                applicationId: applicationId,
                candidateId: appointment.candidateMatric,
                candidateName: appointment.candidateName,
                programme: appointment.programmeName,
                faculty: appointment.candidateFacultyName,
                researchTitle: appointment.researchTitle,
                supervisorName: appointment.supervisorName,
                filename: appointment.uploadedProposalFileName ??
                    'Proposal_${appointment.candidateMatric}.pdf',
                abstractText: appointment.abstractText,
              )
            : ProposalPayloadRepository.getProposalFileForCandidate(
                appointment.candidateMatric,
                applicationId: applicationId,
                documentVersion: 'v1.0',
              ));
    if ((proposalFile.bytes == null || proposalFile.bytes!.length < 2500) && isSazrin) {
      ProposalPayloadRepository.loadAuthoritativeProposalFromAsset(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
      ).then((loaded) {
        if (mounted && loaded != null && loaded.bytes != null && loaded.bytes!.isNotEmpty) {
          setState(() {});
        }
      });
    }

    if (proposalFile.hasIdentityMismatch) {
      final marker = proposalFile.detectedConflictingMarker ?? 'CGS02049529';
      return Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 720),
          margin: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.block, size: 56, color: Color(0xFFDC2626)),
              const SizedBox(height: 16),
              const SelectableText(
                'Assessor Evaluation Blocked: Document Identity Mismatch',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: SelectableText(
                  'Conflicting Marker: $marker',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                ),
              ),
              const SizedBox(height: 14),
              const SelectableText(
                'Evaluation submission and endorsement cannot proceed while the candidate proposal contains an unresolved identity conflict. OUMGC administrative review is required.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF7F1D1D)),
              ),
            ],
          ),
        ),
      );
    }

    return AcademicRubricScorecard(
      title: 'Form PGR11-1 Assessor Rubric Scorecard',
      subtitle: 'Quantitative Research Proposal Defence Evaluation (13 Criteria · 100 Pts)',
      template: OumRubricTemplates.proposalDefenseQuantitative,
      candidateName: appointment.candidateName,
      candidateId: appointment.candidateMatric,
      assessorId: appointment.academicId,
      programme: appointment.programmeName,
      faculty: appointment.candidateFacultyName,
      researchTitle: appointment.researchTitle,
      externalScores: _pgr12_1Scores,
      onScoreChanged: (score, verdict) {
        if (!mounted) return;
        if ((_currentScore - score).abs() > 0.01 || _calculatedVerdict != verdict) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _currentScore = score;
                _calculatedVerdict = verdict;
              });
            }
          });
        }
      },
      onScoresMapChanged: (scores, score, verdict) {
        if (!mounted) return;
        setState(() {
          _pgr12_1Scores = Map<String, int>.from(scores);
          _currentScore = score;
          _calculatedVerdict = verdict;
          _pgr12_1DraftSavedAt = DateTime.now();
        });
      },
      onSaveDraft: () {
        _persistUnifiedRubricAndReport(appointment, isLocked: false);
        final draftReport = Pgr11_1AssessorReport(
          id: 'REP-PD-${appointment.appointmentId}',
          assessorId: appointment.academicId,
          assessorName: appointment.assessorName,
          assessorAffiliation: appointment.assessorFacultyName,
          candidateId: appointment.candidateMatric,
          candidateName: appointment.candidateName,
          programme: appointment.programmeName,
          learningCentre: 'Main Campus (Kuala Lumpur)',
          intake: 'January 2026 (Sem 2)',
          researchTitle: appointment.researchTitle,
          titleFeedback: _titleAndProblemController.text,
          introductionBackgroundFeedback: _titleAndProblemController.text,
          problemStatementObjectivesFeedback: _objectivesController.text,
          significanceFeedback: _scopeAndSignificanceController.text,
          operationalDefinitionsFeedback: _termDefController.text,
          literatureReviewFeedback: _litReviewController.text,
          methodologyFeedback: _methodologyController.text,
          recommendationsForImprovement: _recommendationsController.text,
          result: Pgr11_1AssessmentResult.passedWithMinorCorrections,
          isDraft: true,
          submittedAt: DateTime.now(),
          isLocked: false,
        );
        ProposalDefenceReportRepository.instance.savePgr11_1Report(draftReport);
        setState(() {});
      },
      onSubmitEvaluation: () {
        _isPgr12_1ReportLocked = true;
        _persistUnifiedRubricAndReport(appointment, isLocked: true);
        AssessorAppointmentService.submitPgr11Report(
          appointmentId: appointment.appointmentId,
          totalScore: _currentScore,
          outcomeVerdict: _calculatedVerdict,
          comments: 'Assessor evaluation completed and submitted.',
        );
        final finalReport = Pgr11_1AssessorReport(
          id: 'REP-PD-${appointment.appointmentId}',
          assessorId: appointment.academicId,
          assessorName: appointment.assessorName,
          assessorAffiliation: appointment.assessorFacultyName,
          candidateId: appointment.candidateMatric,
          candidateName: appointment.candidateName,
          programme: appointment.programmeName,
          learningCentre: 'Main Campus (Kuala Lumpur)',
          intake: 'January 2026 (Sem 2)',
          researchTitle: appointment.researchTitle,
          titleFeedback: _titleAndProblemController.text,
          introductionBackgroundFeedback: _titleAndProblemController.text,
          problemStatementObjectivesFeedback: _objectivesController.text,
          significanceFeedback: _scopeAndSignificanceController.text,
          operationalDefinitionsFeedback: _termDefController.text,
          literatureReviewFeedback: _litReviewController.text,
          methodologyFeedback: _methodologyController.text,
          recommendationsForImprovement: _recommendationsController.text,
          result: Pgr11_1AssessmentResult.passedWithMinorCorrections,
          isDraft: false,
          submittedAt: DateTime.now(),
          isLocked: true,
        );
        ProposalDefenceReportRepository.instance.savePgr11_1Report(finalReport);
        setState(() {});
      },
    );
  }



  // ===========================================================================
  // TAB 5: ASSESSOR REPORTS (Form PGR11-1 Qualitative)
  // ===========================================================================
  Widget _buildAssessorReportsTab(AssessorAppointment appointment) {
    if (!appointment.status.isAcceptedAndActive) {
      return AcademicGatedContent(
        title: 'Qualitative Evaluation Report Form Locked',
        message: 'Form PGR11-1 qualitative evaluation entries are locked until appointment acceptance.',
        onAcceptOffer: () => setState(() => appointment.acceptAppointment(actorName: appointment.assessorName, actorId: _currentAcademicId)),
      );
    }

    return Column(
      children: [
        OrbitCard(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'FORM PGR11-1 QUALITATIVE PROPOSAL ASSESSMENT REPORT',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F2A4A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Candidate: ${appointment.candidateName} (${appointment.candidateMatric}) · Live Synced Score: ${_currentScore.toStringAsFixed(1)} / 100 · $_calculatedVerdict',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_done_outlined, size: 15, color: Color(0xFF059669)),
                    const SizedBox(width: 6),
                    Text(
                      _autosaveBadgeText,
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF047857)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '1. TITLE OF STUDY & PROBLEM STATEMENT',
          prompt: 'Is the proposal title concise and reflective of the study? Is the research problem rigorously articulated and justified?',
          controller: _titleAndProblemController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '2. RESEARCH QUESTIONS & OBJECTIVES',
          prompt: 'Are the research questions coherent, achievable, and logically mapped to the research objectives?',
          controller: _objectivesController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '3. SCOPE, SIGNIFICANCE & LIMITATIONS',
          prompt: 'Are practical implications, theoretical significance, and institutional boundaries clearly defined?',
          controller: _scopeAndSignificanceController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '4. OPERATIONAL DEFINITIONS OF TERMS',
          prompt: 'Are all key technical terms and industry variables operationally defined within the parameters of this study?',
          controller: _termDefController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '5. LITERATURE REVIEW AND CITATIONS / REFERENCES',
          prompt: 'Is literature appropriate, current, and relevant? Is there a sound theoretical framework? Are references in correct A.P.A. style?',
          controller: _litReviewController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '6. METHODOLOGY & RESEARCH DESIGN',
          prompt: 'Is the research design appropriate? Are sampling techniques, data collection, and analytical methods rigorous and well-described?',
          controller: _methodologyController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '7. RECOMMENDATIONS FOR IMPROVEMENT & GENERAL FEEDBACK',
          prompt: 'Provide overall scholarly advice, stylistic feedback, or analytical insights for the candidate.',
          controller: _recommendationsController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '8. HIGHLIGHTED COMPULSORY AMENDMENTS',
          prompt: 'Detail all MUST-DO corrections that the candidate has to fulfill prior to approval clearance.',
          controller: _compulsoryAmendmentsController,
          isCompulsory: true,
        ),
        const SizedBox(height: OrbitSpacing.lg),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 10,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () {
                _persistUnifiedRubricAndReport(appointment, isLocked: _isPgr12_1ReportLocked);
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Form PGR11-1 Assessor Report draft saved successfully.')),
                );
              },
              icon: const Icon(Icons.save_outlined, size: 16),
              label: const Text('Save Draft'),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
            ),
            OutlinedButton.icon(
              onPressed: () {
                Pgr11_1AssessorReportModal.show(
                  context,
                  report: Pgr11_1AssessorReport(
                    id: 'PGR11-1-SAZRIN',
                    assessorId: _currentAcademicId,
                    assessorName: appointment.assessorName,
                    assessorAffiliation: appointment.assessorFacultyName,
                    candidateId: appointment.candidateMatric,
                    candidateName: appointment.candidateName,
                    programme: appointment.programmeName,
                    learningCentre: 'Main Campus (Kuala Lumpur)',
                    intake: 'January 2026',
                    researchTitle: appointment.researchTitle,
                  ),
                );
              },
              icon: const Icon(Icons.rate_review_outlined, size: 16),
              label: const Text('Open Form PGR11-1 Assessor Report'),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
            ),
            ElevatedButton.icon(
              onPressed: () => _handleSubmitPgr11_1Form(appointment),
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Submit PGR11-1 Form'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF15803D),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              ),
            ),
          ],
        ),
      ],
    );
  }



  void _handleSubmitPgr11_1Form(AssessorAppointment appointment) {
    _isPgr12_1ReportLocked = true;
    _persistUnifiedRubricAndReport(appointment, isLocked: true);
    setState(() {});

    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-PGR11-SUB-${DateTime.now().millisecondsSinceEpoch}',
        personaId: 'manager',
        title: 'Form PGR11-1 Assessor Report Submitted',
        message: 'Assessor ${appointment.assessorName} has submitted the official Form PGR11-1 evaluation report for candidate ${appointment.candidateName} (${appointment.candidateMatric}). Score: ${_currentScore.toStringAsFixed(1)} / 100, Verdict: $_calculatedVerdict.',
        timestamp: DateTime.now(),
        destinationRoute: 'pd_action_centre',
        targetEntityId: appointment.candidateMatric,
        requiredRole: 'manager',
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Form PGR11-1 Assessor Report successfully submitted and transmitted to OUMGC Secretariat. Candidate: ${appointment.candidateName}.',
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }



  Widget _buildQualitativeSectionCard({
    required String title,
    required String prompt,
    required TextEditingController controller,
    bool isCompulsory = false,
  }) {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isCompulsory)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE11D48),
                    shape: BoxShape.circle,
                  ),
                ),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: isCompulsory ? const Color(0xFFE11D48) : const Color(0xFF0F2A4A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(prompt, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          const SizedBox(height: 12),
          OrbitRichEditorBox(
            controller: controller,
            label: title,
            hintText: prompt,
            minLines: 4,
            autosaveStatus: _autosaveBadgeText,
          ),
        ],
      ),
    );
  }



  // ===========================================================================
  // TAB 6: REFERENCE DOCUMENTS
  // ===========================================================================
  Widget _buildReferenceDocumentsTab() {
    final apt = _currentAppointment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OrbitCard(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('GUIDE FOR PROPOSAL DEFENCE ASSESSMENT (READ-ONLY REFERENCE)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A))),
                  SizedBox(height: 2),
                  Text('This serves strictly as an institutional Senate grading rulebook for Form PGR11-1. Input is not required here.', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      ResearchEthicsDossierModal.show(
                        context,
                        record: ResearchEthicsApplicationRecord(
                          id: 'ETHICS-REF-${apt?.candidateMatric ?? "SAZRIN"}',
                          candidateId: apt?.candidateMatric ?? 'CGS-2026-PROP',
                          candidateName: apt?.candidateName ?? 'Sazrin bin Mohd',
                          programme: apt?.programmeName ?? 'Doctor of Business Administration (DBA)',
                          projectTitle: apt?.researchTitle ?? 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
                          supervisorName: apt?.supervisorName ?? 'Prof. Dr. Ahmad Zaidi',
                        ),
                      );
                    },
                    icon: const Icon(Icons.policy_outlined, size: 16),
                    label: const Text('View Ethics Application Form Reference'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(backgroundColor: OrbitColors.blueHorizon, content: Text('Downloading complete Guide for Proposal Defence Assessment (PDF)...')),
                      );
                    },
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('Download Guide'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F2A4A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        OrbitCard(
          child: Table(
            border: TableBorder.all(color: const Color(0xFFE2E8F0)),
            columnWidths: const {
              0: FlexColumnWidth(1.4),
              1: FlexColumnWidth(2.0),
              2: FlexColumnWidth(2.0),
              3: FlexColumnWidth(2.0),
            },
            children: [
              const TableRow(
                decoration: BoxDecoration(color: Color(0xFF0F2A4A)),
                children: [
                  Padding(padding: EdgeInsets.all(12), child: Text('Assessment Dimension', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                  Padding(padding: EdgeInsets.all(12), child: Text('Minor Corrections (Band)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                  Padding(padding: EdgeInsets.all(12), child: Text('Major Corrections (Band)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                  Padding(padding: EdgeInsets.all(12), child: Text('Re-Defence Required (Band)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                ],
              ),
              _buildReferenceTableRow(
                '1. Problem Formulation & Objectives',
                'Problem statement and research questions are clear, justified, and aligned with doctoral expectations.',
                'Problem statement lacks focus or alignment between research questions and hypotheses requires substantive revision.',
                'Fundamental ambiguity in research problem or absence of doctoral-level inquiry.',
              ),
              _buildReferenceTableRow(
                '2. Literature & Theoretical Framework',
                'Comprehensive critical synthesis of contemporary literature with a coherent conceptual framework.',
                'Literature review is largely descriptive with gaps in theoretical underpinning or operational constructs.',
                'Inadequate literature synthesis; conceptual model is absent or theoretically untenable.',
              ),
              _buildReferenceTableRow(
                '3. Research Design & Methodology',
                'Sampling, instrumentation, and analytical strategy are rigorous, ethical, and feasible.',
                'Gaps in sampling frame, instrument validation, or statistical/qualitative analysis plan requiring revision.',
                'Research methodology is fundamentally flawed or unable to address the stated objectives.',
              ),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        OrbitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.folder_shared_outlined, color: Color(0xFF0F2A4A), size: 20),
                  SizedBox(width: 8),
                  Text('Official Institutional Reference Documents', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
              const Divider(height: 20),
              _buildRefDocItem('OUM Postgraduate Research Guidebook 2026', 'PDF · 1.8 MB'),
              const Divider(height: 16),
              _buildRefDocItem('Form PGR11-1 Proposal Defence Assessment Rubric Specifications', 'PDF · 450 KB'),
              const Divider(height: 16),
              _buildRefDocItem('MQA Doctoral Candidature Standards Framework', 'PDF · 2.1 MB'),
              const Divider(height: 16),
              _buildRefDocItem('Research Ethics Dossier Reference Manual', 'PDF · 820 KB', onAction: () {
                ResearchEthicsDossierModal.show(
                  context,
                  record: ResearchEthicsApplicationRecord(
                    id: 'ETHICS-REF-${apt?.candidateMatric ?? "SAZRIN"}',
                    candidateId: apt?.candidateMatric ?? 'CGS-2026-PROP',
                    candidateName: apt?.candidateName ?? 'Sazrin bin Mohd',
                    programme: apt?.programmeName ?? 'Doctor of Business Administration (DBA)',
                    projectTitle: apt?.researchTitle ?? 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
                    supervisorName: apt?.supervisorName ?? 'Prof. Dr. Ahmad Zaidi',
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  TableRow _buildReferenceTableRow(String col1, String col2, String col3, String col4) {
    return TableRow(
      children: [
        Padding(padding: const EdgeInsets.all(12), child: Text(col1, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F2A4A)))),
        Padding(padding: const EdgeInsets.all(12), child: Text(col2, style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155), height: 1.35))),
        Padding(padding: const EdgeInsets.all(12), child: Text(col3, style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155), height: 1.35))),
        Padding(padding: const EdgeInsets.all(12), child: Text(col4, style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155), height: 1.35))),
      ],
    );
  }



  Widget _buildRefDocItem(String title, String meta, {VoidCallback? onAction}) {
    return Row(
      children: [
        const Icon(Icons.picture_as_pdf, color: Color(0xFFE11D48), size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text(meta, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
            ],
          ),
        ),
        OutlinedButton(
          onPressed: onAction ?? () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Downloading $title...')),
            );
          },
          child: Text(onAction != null ? 'Open Dossier' : 'Download'),
        ),
      ],
    );
  }



  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Pending Confirmation';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }
}
