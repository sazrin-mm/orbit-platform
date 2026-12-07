import '../../auth/doctoral_workspace.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../models/academic_profile_models.dart';
import '../models/academic_report_forms.dart';
import '../models/academic_rubric_models.dart';
import '../../../canonical/models/assessor_appointment_models.dart';
import 'widgets/academic_gated_content.dart';
import 'widgets/academic_rubric_scorecard.dart';
import 'widgets/academic_workspace_header.dart';
import 'widgets/oum_cv_preview_modal.dart';
import 'widgets/pgr09_examiner_report_modal.dart';
import 'widgets/appointment_letter_and_acceptance_modal.dart';
import 'widgets/research_ethics_dossier_modal.dart';
import '../../../shared/services/notifications/orbit_notification_service.dart';
import '../../../shared/services/pdf/official_letter_pdf_generator.dart';
import '../../../shared/services/exporter/paper_exporter.dart';
import '../../../shared/services/shared_storage/shared_storage.dart';
import '../../../shared/widgets/orbit_in_app_pdf_viewer.dart';
import '../../../shared/widgets/orbit_pdf_annotation_overlay.dart';
import '../../../shared/widgets/orbit_floating_window_scaffold.dart';
import '../../../shared/widgets/orbit_rich_editor_box.dart';
import '../../../canonical/services/proposal_payload_repository.dart';
import '../../../canonical/services/session_reschedule_hub_service.dart';
import '../../../shared/widgets/session_reschedule_modals.dart';

/// Canonical Candidate Examination Case Model for Viva Voce Examiner Workspace
class ExaminerCandidateCase {
  final String candidateId;
  final String matricId;
  final String candidateName;
  final String programme;
  final String faculty;
  final String thesisTitle;
  final String abstractText;
  final List<String> keywords;
  final String supervisoryCommittee;
  final String chairperson;
  final String internalExaminer;
  final String externalExaminer1;
  final String? externalExaminer2;
  final String secretariat;
  final String sessionDateText;
  final String sessionTime;
  final String googleMeetUrl;
  final String referenceNumber;
  final String templateId;
  final bool isInternalExaminer;
  final double honorariumAmount;
  final String submissionDeadline;
  final double initialScore;
  final String initialVerdict;
  final String proposalFileName;

  const ExaminerCandidateCase({
    required this.candidateId,
    required this.matricId,
    required this.candidateName,
    required this.programme,
    required this.faculty,
    required this.thesisTitle,
    required this.abstractText,
    required this.keywords,
    required this.supervisoryCommittee,
    required this.chairperson,
    required this.internalExaminer,
    required this.externalExaminer1,
    this.externalExaminer2,
    required this.secretariat,
    required this.sessionDateText,
    required this.sessionTime,
    required this.googleMeetUrl,
    required this.referenceNumber,
    required this.templateId,
    required this.isInternalExaminer,
    required this.honorariumAmount,
    required this.submissionDeadline,
    required this.initialScore,
    required this.initialVerdict,
    required this.proposalFileName,
  });
}

/// Authoritative Doctoral Thesis Examination Portal for ORBIT V1 (Wave 2).
///
/// Implements the exact presentation architecture from AI Studio Prototype:
/// - Header: "POSTGRADUATE BOARD OF EXAMINERS" · "Doctoral Thesis Examination Portal"
/// - Secondary sub-tabs:
///   0: Overview
///   1: Appointments & Letters
///   2: Viva Schedule
///   3: Thesis Viewer
///   4: Examination Rubric (PGR09-A)
///   5: Examiner Reports (PGR09-B Qualitative)
///   6: Reference Documents
///   7: Notifications
///   8: My Profile
/// - Gated confidential tabs until formal appointment offer acceptance.
/// - Dynamic 1-month reading clock countdown.
/// - Honorarium tracking: RM 700.00 (Internal) / RM 1,200.00 (External).
class ExaminerWorkspaceView extends StatefulWidget {
  const ExaminerWorkspaceView({
    super.key,
    required this.viewModel,
    this.examinerName,
    this.examinerId,
    this.onNavigateToRoute,
    this.initialTab = 0,
  });

  final ApplicationsViewModel viewModel;
  final String? examinerName;
  final String? examinerId;
  final ValueChanged<String>? onNavigateToRoute;
  final int initialTab;

  @override
  State<ExaminerWorkspaceView> createState() => _ExaminerWorkspaceViewState();
}

class _ExaminerWorkspaceViewState extends State<ExaminerWorkspaceView> {
  late int _activeTab;
  int _selectedCandidateIndex = 0;
  List<ExaminerCandidateCase> _examinerCandidates = [];
  bool _isPdfMode = true;
  Uint8List? _cachedThesisPdfBytes;
  final Map<String, Uint8List> _thesisPdfCache = {};
  double _currentScore = 100.0;
  String _calculatedVerdict = 'Pass without Corrections';

  // 2-Panel Unified Thesis Viewer & Annotation Overlay state
  int _currentThesisPage = 1;
  int _thesisZoomPercent = 100;
  bool _isThesisFitWidth = true;
  bool _isContinuousScrollView = true;
  bool _isFullscreen = false;
  bool _showDockedExaminerReport = true;
  bool _isReportPaneMaximized = false;
  bool _isReportPaneMinimized = false;
  final ValueNotifier<int> _deskSyncNotifier = ValueNotifier<int>(0);
  DateTime? _annotationSavedAt;
  int _dockedReportMode = 0; // 0: PGR09 Qualitative Form, 1: Examination Rubric (15 Ctr)
  bool _showThesisSearchBar = false;
  final TextEditingController _thesisSearchController = TextEditingController();
  String _thesisSearchQuery = '';
  List<int> _searchMatchChapters = [];
  int _searchMatchIndex = 0;
  bool _hasSearched = false;

  // Interactive Highlighter & Annotation Layer state
  final GlobalKey<OrbitPdfAnnotationOverlayState> _pdfOverlayKey = GlobalKey<OrbitPdfAnnotationOverlayState>();
  AnnotationType _activeTool = AnnotationType.highlight;
  String _activeMarkupColorHex = '#FACC15';
  bool _isPdfMarkupInteractive = false;
  String _annotationFilter = 'All';
  List<Map<String, dynamic>> _examinerNotes = [];
  String _selectedThesisTextSnippet = '';

  // Unified PGR09 Rubric (15 Criteria · 100 Pts) & Debounced Autosave state
  Map<String, int> _examinerRubricScores = {
    for (final crit in OumRubricTemplates.vivaVoceQuantitative.criteria) crit.id: 4,
  };
  bool _isPgr09Locked = false;
  DateTime? _pgr09DraftSavedAt;
  Timer? _reportAutosaveTimer;
  bool _isLoadingReportState = false;
  bool _isVivaConducted = false;

  // Qualitative feedback fields for Thesis Examination (PGR09-B)
  final TextEditingController _chapterCommentsController = TextEditingController(
    text: 'Chapters 1 to 5 exhibit high scholarly rigor, strong theoretical grounding, and robust empirical modeling across the Malaysian context.',
  );
  final TextEditingController _strengthsController = TextEditingController(
    text: 'Clear methodological contributions, rigorous measurement and structural model validation, and actionable implications for industry and institutional policy.',
  );
  final TextEditingController _weaknessesController = TextEditingController(
    text: 'Minor citation style variations in Chapter 4 tables; ensure strict adherence to APA 7th Edition formatting standards.',
  );
  final TextEditingController _amendmentsController = TextEditingController(
    text: '1. Standardize metric reporting tables across Chapters 3 and 4.\n2. Expand discussion on boundary conditions and longitudinal future research implications.',
  );

  String get _currentAcademicId {
    if (widget.examinerId != null && widget.examinerId!.isNotEmpty) {
      return widget.examinerId!;
    }
    final activeProf = InstitutionConfig.activeProfile;
    return activeProf.academicId ?? activeProf.id;
  }

  String get _autosaveBadgeText {
    if (_pgr09DraftSavedAt == null) return 'Auto-save active';
    final t = _pgr09DraftSavedAt!.toLocal().toString();
    return 'Auto-saved ${t.length >= 19 ? t.substring(11, 19) : t}';
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _deskSyncNotifier.value++;
  }

  void _openUndockedCombinedExaminerDesk() {
    if (_isReportPaneMaximized) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _isReportPaneMaximized = true;
      _isReportPaneMinimized = false;
      _showDockedExaminerReport = true;
    });

    final c = _currentCandidate;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Undocked Examination Desk',
      barrierColor: Colors.black.withValues(alpha: 0.25),
      transitionDuration: Duration.zero,
      pageBuilder: (dialogCtx, _, _) {
        return ValueListenableBuilder<int>(
          valueListenable: _deskSyncNotifier,
          builder: (ctx, _, _) {
            return OrbitFloatingWindowScaffold(
              title: 'Undocked Full-Screen Examination Desk — Thesis Viewer & Report (PGR09)',
              subtitle: '${c.candidateName} (${c.matricId}) · ${c.programme}',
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
                              flex: _showDockedExaminerReport ? 6 : 10,
                              child: _buildThesisMiddlePdfPane(),
                            ),
                            if (_showDockedExaminerReport) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 4,
                                child: _buildThesisDockedPgr09Pane(),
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

  void _recomputeExaminerRubricTotals() {
    const template = OumRubricTemplates.vivaVoceQuantitative;
    double total = 0.0;
    for (final crit in template.criteria) {
      final rating = _examinerRubricScores[crit.id] ?? 4;
      total += crit.weight * rating;
    }
    _currentScore = total;
    _calculatedVerdict = template.outcomeMapping.evaluateOutcome(total);
  }

  void _syncCandidateEvaluationState([ExaminerCandidateCase? explicitCand]) {
    final c = explicitCand ?? _currentCandidate;
    _isLoadingReportState = true;
    const template = OumRubricTemplates.vivaVoceQuantitative;
    final examinerKey = _currentAcademicId.trim().toUpperCase();
    final candKey = c.matricId.trim().toUpperCase();
    final rubricKey = 'rubric_state_${examinerKey}_${candKey}_${template.id}';
    final fallbackRubricKey = 'rubric_state_${candKey}_${template.id}';
    final reportKey = 'orbit_pgr09_rep_${examinerKey}_${candKey}_v1';
    final notesKey = 'orbit_exm_notes_${examinerKey}_$candKey';

    // Default all 15 criteria to 4 (100.0 / 100.0 — synced with AcademicRubricScorecard)
    _examinerRubricScores = {
      for (final crit in template.criteria) crit.id: 4,
    };
    _isPgr09Locked = false;
    _pgr09DraftSavedAt = null;

    // 1. Restore from unified rubric storage if present
    final savedRubric = SharedStorageService.getString(rubricKey) ?? SharedStorageService.getString(fallbackRubricKey);
    if (savedRubric != null && savedRubric.isNotEmpty) {
      try {
        final raw = jsonDecode(savedRubric) as Map<String, dynamic>;
        if (raw['scores'] is Map) {
          (raw['scores'] as Map).forEach((k, v) {
            if (v is num) _examinerRubricScores[k.toString()] = v.toInt();
          });
        }
        if (raw['isSubmitted'] == true) {
          _isPgr09Locked = true;
        }
        if (raw['autoSavedAt'] is String) {
          _pgr09DraftSavedAt = DateTime.tryParse(raw['autoSavedAt'] as String);
        }
      } catch (_) {}
    }

    // 2. Restore qualitative report fields (with candidate-aligned defaults if none saved)
    final rawRep = SharedStorageService.getString(reportKey);
    if (rawRep != null && rawRep.isNotEmpty) {
      try {
        final data = jsonDecode(rawRep) as Map<String, dynamic>;
        if (savedRubric == null && data['scores'] is Map) {
          (data['scores'] as Map).forEach((k, v) {
            if (v is num) _examinerRubricScores[k.toString()] = v.toInt();
          });
        }
        if (data['chapterComments'] is String) _chapterCommentsController.text = data['chapterComments'] as String;
        if (data['strengths'] is String) _strengthsController.text = data['strengths'] as String;
        if (data['weaknesses'] is String) _weaknessesController.text = data['weaknesses'] as String;
        if (data['amendments'] is String) _amendmentsController.text = data['amendments'] as String;
        if (data['isLocked'] == true) _isPgr09Locked = true;
        if (data['savedAt'] is String) {
          _pgr09DraftSavedAt = DateTime.tryParse(data['savedAt'] as String);
        }
      } catch (_) {}
    } else {
      _chapterCommentsController.text =
          'Chapters 1 to 5 of ${c.candidateName}\'s thesis ("${c.thesisTitle}") demonstrate strong doctoral scholarship, coherent theoretical synthesis, and rigorous empirical analysis.';
      _strengthsController.text =
          'Substantive theoretical and empirical contributions to ${c.keywords.take(2).join(" and ")}, supported by validated measurement and structural models.';
      _weaknessesController.text =
          'Minor table formatting and citation consistency refinements in Chapter 4; ensure strict adherence to APA 7th Edition guidelines.';
      _amendmentsController.text =
          '1. Standardize statistical reporting tables across Chapters 3 and 4.\n2. Expand practical policy recommendations for Malaysian stakeholders in Chapter 5.';
    }

    // 3. Restore scoped examiner inline notes
    _examinerNotes = [];
    final rawNotes = SharedStorageService.getString(notesKey);
    if (rawNotes != null && rawNotes.isNotEmpty) {
      try {
        final list = jsonDecode(rawNotes) as List<dynamic>;
        _examinerNotes = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }

    _recomputeExaminerRubricTotals();
    _isLoadingReportState = false;
  }

  void _persistUnifiedExaminerState(ExaminerCandidateCase c, {bool isLocked = false}) {
    const template = OumRubricTemplates.vivaVoceQuantitative;
    final examinerKey = _currentAcademicId.trim().toUpperCase();
    final candKey = c.matricId.trim().toUpperCase();
    final rubricKey = 'rubric_state_${examinerKey}_${candKey}_${template.id}';
    final fallbackRubricKey = 'rubric_state_${candKey}_${template.id}';
    final reportKey = 'orbit_pgr09_rep_${examinerKey}_${candKey}_v1';

    _pgr09DraftSavedAt = DateTime.now();

    Map<String, dynamic> existingRubric = {};
    final prevRubric = SharedStorageService.getString(rubricKey);
    if (prevRubric != null && prevRubric.isNotEmpty) {
      try {
        existingRubric = Map<String, dynamic>.from(jsonDecode(prevRubric) as Map);
      } catch (_) {}
    }
    existingRubric['candidateId'] = c.matricId;
    existingRubric['assessorId'] = _currentAcademicId;
    existingRubric['templateId'] = template.id;
    existingRubric['scores'] = _examinerRubricScores;
    existingRubric['isSubmitted'] = isLocked || (existingRubric['isSubmitted'] == true);
    existingRubric['autoSavedAt'] = _pgr09DraftSavedAt!.toIso8601String();
    final rubricJson = jsonEncode(existingRubric);
    SharedStorageService.setString(rubricKey, rubricJson);
    SharedStorageService.setString(fallbackRubricKey, rubricJson);

    final repData = {
      'examinerId': _currentAcademicId,
      'candidateId': c.matricId,
      'scores': _examinerRubricScores,
      'chapterComments': _chapterCommentsController.text,
      'strengths': _strengthsController.text,
      'weaknesses': _weaknessesController.text,
      'amendments': _amendmentsController.text,
      'verdict': _calculatedVerdict,
      'isLocked': isLocked || _isPgr09Locked,
      'savedAt': _pgr09DraftSavedAt!.toIso8601String(),
    };
    SharedStorageService.setString(reportKey, jsonEncode(repData));
  }

  void _saveExaminerNotes(ExaminerCandidateCase c) {
    final examinerKey = _currentAcademicId.trim().toUpperCase();
    final candKey = c.matricId.trim().toUpperCase();
    final notesKey = 'orbit_exm_notes_${examinerKey}_$candKey';
    SharedStorageService.setString(notesKey, jsonEncode(_examinerNotes));
    _annotationSavedAt = DateTime.now();
  }

  void _scheduleReportAutosave() {
    if (_isLoadingReportState || _isPgr09Locked) return;
    _reportAutosaveTimer?.cancel();
    _reportAutosaveTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        _persistUnifiedExaminerState(_currentCandidate, isLocked: _isPgr09Locked);
      });
    });
  }

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    _initCandidates();
    _syncCandidateEvaluationState();
    for (final ctrl in [
      _chapterCommentsController,
      _strengthsController,
      _weaknessesController,
      _amendmentsController,
    ]) {
      ctrl.addListener(_scheduleReportAutosave);
    }
    _ensureThesisPdfLoaded();
  }

  Future<void> _ensureThesisPdfLoaded([ExaminerCandidateCase? explicitCand]) async {
    final c = explicitCand ?? _currentCandidate;
    final cached = _thesisPdfCache[c.matricId];
    if (cached != null) {
      if (mounted) {
        setState(() {
          _cachedThesisPdfBytes = cached;
        });
      } else {
        _cachedThesisPdfBytes = cached;
      }
      return;
    }

    try {
      final bytes = await OfficialLetterPdfGenerator.buildCandidateThesisPdfBytes(
        candidateName: c.candidateName,
        candidateMatric: c.matricId,
        programme: c.programme,
        faculty: c.faculty,
        thesisTitle: c.thesisTitle,
        abstractText: c.abstractText,
        supervisoryCommittee: c.supervisoryCommittee,
        chapters: _getCandidateThesisChapters(c),
      );
      _thesisPdfCache[c.matricId] = bytes;
      if (mounted && _currentCandidate.matricId == c.matricId) {
        setState(() {
          _cachedThesisPdfBytes = bytes;
        });
      }
    } catch (_) {}
  }

  void _initCandidates() {
    final activeProf = InstitutionConfig.activeProfile;
    final isFbm = activeProf.id == 'academic_dr_nusrah' ||
        activeProf.displayName.contains('Nusrah') ||
        activeProf.isProgrammeDirector ||
        (activeProf.faculty != null && (activeProf.faculty!.contains('Business') || activeProf.faculty!.contains('FBM')));

    if (isFbm) {
      _examinerCandidates = [
        const ExaminerCandidateCase(
          candidateId: 'CAND-CHAN-KONG-LOONG',
          matricId: 'CGS-2026-DBA-0104',
          candidateName: 'CHAN KONG LOONG',
          programme: 'Doctor of Business Administration (DBA)',
          faculty: 'Faculty of Business and Management (FBM)',
          thesisTitle: 'STRATEGIC AGILITY, ORGANISATIONAL RESILIENCE AND FIRM PERFORMANCE AMONG MALAYSIAN SMALL AND MEDIUM ENTERPRISES',
          abstractText: 'This doctoral thesis explores the empirical relationships between strategic agility, organizational resilience, and sustainable firm performance in Malaysian SMEs navigating digital market disruption. Utilizing dynamic capability theory, the study demonstrates the critical mediating role of managerial agile leadership.',
          keywords: ['Strategic Agility', 'Organizational Resilience', 'SME Performance', 'Digital Transformation'],
          supervisoryCommittee: 'Prof. Dr. Ahmad Zaidi (Main Supervisor) · Assoc. Prof. Dr. Zabeda Abdul Hamid (Co-Supervisor)',
          chairperson: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal (Director, OUMGC)',
          internalExaminer: 'Dr. Nusrah binti Samat (OUM - FBM)',
          externalExaminer1: 'Prof. Dr. David Wong (Universiti Putra Malaysia)',
          externalExaminer2: 'Assoc. Prof. Dr. Ahmad Zabidi (Universiti Malaya)',
          secretariat: 'OUMGC Viva Voce Secretariat',
          sessionDateText: 'Wednesday, 18 November 2026',
          sessionTime: '09:30 AM - 12:30 PM (MYT)',
          googleMeetUrl: 'https://meet.google.com/oum-dba-viva-chan',
          referenceNumber: 'OUM/OUMGC/VIVA/2026/EXM-0104',
          templateId: 'OUMGC-TPL-INT-EXAMINER-DOCX-2026',
          isInternalExaminer: true,
          honorariumAmount: 0.0,
          submissionDeadline: '11 November 2026',
          initialScore: 100.0,
          initialVerdict: 'Pass without Corrections',
          proposalFileName: 'Thesis_Chan_Kong_Loong_DBA_Strategic_Agility.pdf',
        ),
        const ExaminerCandidateCase(
          candidateId: 'CAND-WONG-FOO-KEONG',
          matricId: 'CGS-2026-PHD-0219',
          candidateName: 'WONG FOO KEONG',
          programme: 'Doctor of Philosophy (Business Administration) - PhD (BA)',
          faculty: 'Faculty of Business and Management (FBM)',
          thesisTitle: 'SUPPLY CHAIN DIGITAL TRANSFORMATION AND DYNAMIC CAPABILITIES IN MALAYSIAN LOGISTICS ENTERPRISES',
          abstractText: 'This empirical dissertation investigates how digital supply chain innovations and dynamic capabilities enhance operational efficiency and competitive advantage in third-party logistics (3PL) providers in Malaysia. Structural Equation Modeling (PLS-SEM) on 280 logistics enterprises validates the conceptual model.',
          keywords: ['Supply Chain Digitization', 'Dynamic Capabilities', 'Logistics Management', 'Industry 4.0'],
          supervisoryCommittee: 'Assoc. Prof. Dr. Roslan bin Samsudin (Main Supervisor)',
          chairperson: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal (Director, OUMGC)',
          internalExaminer: 'Dr. Nusrah binti Samat (OUM - FBM)',
          externalExaminer1: 'Prof. Dr. Kenneth Tan (Universiti Malaya)',
          secretariat: 'OUMGC Viva Voce Secretariat',
          sessionDateText: 'Tuesday, 01 December 2026',
          sessionTime: '02:30 PM - 05:30 PM (MYT)',
          googleMeetUrl: 'https://meet.google.com/oum-phd-viva-wong',
          referenceNumber: 'OUM/OUMGC/VIVA/2026/EXM-0219',
          templateId: 'OUMGC-TPL-INT-EXAMINER-DOCX-2026',
          isInternalExaminer: true,
          honorariumAmount: 0.0,
          submissionDeadline: '24 November 2026',
          initialScore: 100.0,
          initialVerdict: 'Pass without Corrections',
          proposalFileName: 'Thesis_Wong_Foo_Keong_PhD_Supply_Chain.pdf',
        ),
      ];
    } else {
      _examinerCandidates = [
        const ExaminerCandidateCase(
          candidateId: 'CAND-SITI-HAJAR-OSMAN',
          matricId: 'CGS-2022-7712',
          candidateName: 'Siti Hajar binti Osman',
          programme: 'Doctor of Philosophy (Education) - PhD (Edu)',
          faculty: 'Faculty of Education (FoE)',
          thesisTitle: 'AI-DRIVEN PERSONALIZED LEARNING ANALYTICS IN MALAYSIAN HIGHER EDUCATION',
          abstractText: 'This empirical dissertation investigates the design, structural modeling, and predictive efficacy of an explainable Artificial Intelligence Learning Analytics Dashboard (AI-LAD) engineered for adult distance learners in Malaysian ODL higher education...',
          keywords: ['Learning Analytics', 'Self-Regulated Learning', 'Predictive Modeling', 'ODL Higher Education'],
          supervisoryCommittee: 'Assoc. Prof. Dr. Mahani binti Abdul Malik (Main Supervisor)',
          chairperson: 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal (Director, OUMGC)',
          internalExaminer: 'Assoc. Prof. Dr. Harvinder Kaur (Faculty of Education)',
          externalExaminer1: 'Prof. Dr. Rosinah Mahmood (Universiti Kebangsaan Malaysia)',
          externalExaminer2: 'Prof. Dr. Jamalul Lail (Universiti Sains Malaysia)',
          secretariat: 'OUMGC Viva Voce Secretariat',
          sessionDateText: 'Wednesday, 18 November 2026',
          sessionTime: '09:30 AM - 12:30 PM (MYT)',
          googleMeetUrl: 'https://meet.google.com/oum-viva-voce',
          referenceNumber: 'OUM/OUMGC/VIVA/2026/EXM-7712',
          templateId: 'OUMGC-TPL-INT-EXAMINER-DOCX-2026',
          isInternalExaminer: true,
          honorariumAmount: 0.0,
          submissionDeadline: '11 November 2026',
          initialScore: 100.0,
          initialVerdict: 'Pass without Corrections',
          proposalFileName: 'Thesis_Siti_Hajar_PhD_Edu_Learning_Analytics.pdf',
        ),
      ];
    }
  }

  ExaminerCandidateCase get _currentCandidate {
    if (_examinerCandidates.isEmpty) _initCandidates();
    final idx = _selectedCandidateIndex.clamp(0, _examinerCandidates.length - 1);
    return _examinerCandidates[idx];
  }

  bool _isCandidateAccepted(String matricId) {
    final key = 'examiner_accepted_$matricId';
    final val = SharedStorageService.getString(key);
    if (val != null) return val == 'true';
    return false;
  }

  bool get _isAppointmentAccepted => _isCandidateAccepted(_currentCandidate.matricId);

  @override
  void dispose() {
    _reportAutosaveTimer?.cancel();
    _chapterCommentsController.dispose();
    _strengthsController.dispose();
    _weaknessesController.dispose();
    _amendmentsController.dispose();
    _thesisSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final verified = DoctoralWorkspaceScope.maybeOf(context);
    if (verified != null) return DoctoralWorkspaceRecords(scope: verified);
    final activeProf = InstitutionConfig.activeProfile;
    final isExaminer = activeProf.isExaminer ||
        activeProf.isAcademic ||
        activeProf.isSupervisor ||
        activeProf.isCoSupervisor ||
        activeProf.isAssessor ||
        activeProf.isProgrammeDirector;
    if (!isExaminer) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AcademicWorkspaceHeader(
              title: 'Viva Voce Thesis Examination Workspace',
              subtitle: 'Academic Account: ${activeProf.displayName}',
              portalModeBadge: 'POSTGRADUATE COMMITTEE (PGC) VIVA BOARD',
              statusMetrics: const [
                HeaderMetricItem(
                  label: 'Appointment Status',
                  value: 'No Active Appointment',
                  valueColor: Color(0xFF64748B),
                  dotColor: Color(0xFF94A3B8),
                ),
                HeaderMetricItem(
                  label: 'Assigned Theses',
                  value: '0 Examinations',
                  valueColor: Color(0xFF64748B),
                ),
              ],
            ),
            const SizedBox(height: OrbitSpacing.lg),
            OrbitCard(
              child: Padding(
                padding: const EdgeInsets.all(OrbitSpacing.xl),
                child: Column(
                  children: const [
                    Icon(Icons.gavel_outlined, size: 48, color: Color(0xFF94A3B8)),
                    SizedBox(height: OrbitSpacing.md),
                    Text(
                      'No Active Examiner Appointment',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    SizedBox(height: OrbitSpacing.xs),
                    Text(
                      'There are no viva examination panel appointments or pending thesis dossiers assigned to this academic account.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.viewModel,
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
                          'FULLSCREEN THESIS EXAMINATION DESK · ${_currentCandidate.candidateName} (${_currentCandidate.matricId})',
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
                // 1. Navy Workspace Header (Role navigation is maintained in OrbitSidebar)
                _buildWorkspaceHeader(),

                if (_examinerCandidates.length > 1) ...[
                  _buildCandidateSelector(),
                ],

                const SizedBox(height: OrbitSpacing.lg),

                // 2. Secondary Quick-Navigation Tab Bar
                _buildSubTabBar(),

                const SizedBox(height: OrbitSpacing.lg),
              ],

              // 3. Tab Body
              _buildTabContent(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCandidateSelector() {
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
            'Assigned Examiner Dossier:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _examinerCandidates.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final cand = entry.value;
                  final isSelected = _selectedCandidateIndex == idx;
                  final isAccepted = _isCandidateAccepted(cand.matricId);
                  final shortProg = cand.programme.contains("(")
                      ? cand.programme.split("(").last.replaceAll(")", "")
                      : cand.programme;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${cand.candidateName} (${cand.matricId} · $shortProg)'),
                      selected: isSelected,
                      onSelected: (val) {
                        if (val && _selectedCandidateIndex != idx) {
                          setState(() {
                            _selectedCandidateIndex = idx;
                            _currentThesisPage = 1;
                            _cachedThesisPdfBytes = _thesisPdfCache[cand.matricId];
                            _syncCandidateEvaluationState(cand);
                          });
                          _ensureThesisPdfLoaded(cand);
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

  Widget _buildWorkspaceHeader() {
    final activeProf = InstitutionConfig.activeProfile;
    final c = _currentCandidate;
    final isAccepted = _isCandidateAccepted(c.matricId);

    return AcademicWorkspaceHeader(
      title: 'Doctoral Thesis Examination Portal',
      subtitle: 'Candidate: ${c.candidateName} (${c.matricId}) • Programme: ${c.programme} • Faculty: ${c.faculty}',
      portalModeBadge: 'POSTGRADUATE BOARD OF EXAMINERS',
      statusMetrics: [
        HeaderMetricItem(
          label: 'Appointment Status',
          value: isAccepted ? 'Accepted & Active' : 'Offered (Pending Acceptance)',
          valueColor: isAccepted ? const Color(0xFF00C7B5) : const Color(0xFFFBBF24),
          dotColor: isAccepted ? const Color(0xFF00C7B5) : const Color(0xFFFBBF24),
        ),
        HeaderMetricItem(
          label: 'Thesis Verification',
          value: '${c.matricId}-FINAL',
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
          onPressed: _handleResetAppointment,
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
              widget.examinerName?.isNotEmpty == true ? widget.examinerName! : activeProf.displayName,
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
                content: Text('Generating official PDF thesis examination dossier...'),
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
      'Viva Schedule',
      'Thesis Viewer',
      'Examination Rubric',
      'Examiner Reports',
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

  Widget _buildTabContent() {
    // Invariant: Thesis Viewer, Rubric, and Reports are strictly locked until acceptance
    final isGatedTab = _activeTab == 3 || _activeTab == 4 || _activeTab == 5;
    if (isGatedTab && !_isAppointmentAccepted) {
      return AcademicGatedContent(
        title: 'Doctoral Thesis & Examination Documents Locked',
        message: 'Under OUM Research Regulations, the confidential doctoral thesis manuscript, scoring rubric, and Form PGR09 reports are locked until formal acceptance of appointment.\n\nUpon receiving the appointment, you may view the Official Appointment Letter, Report Due Date, Tentative Date/Time for the Session, and Honorarium Entitlement.\n\nPlease accept the appointment offer in the Appointments & Letters tab to unlock the complete thesis dossier.',
        onAcceptOffer: () => _handleAcceptAppointment(_currentCandidate),
      );
    }

    switch (_activeTab) {
      case 0:
        return _buildOverviewTab();
      case 1:
        return _buildAppointmentsTab();
      case 2:
        return _buildScheduleTab();
      case 3:
        return _buildThesisViewerTab();
      case 4:
        return _buildRubricTab();
      case 5:
        return _buildExaminerReportsTab();
      case 6:
        return _buildReferenceDocumentsTab();
      default:
        return _buildOverviewTab();
    }
  }

  // -------------------------------------------------------------
  // TAB 0: OVERVIEW
  // -------------------------------------------------------------
  Widget _buildOverviewTab() {
    final c = _currentCandidate;
    final isAccepted = _isAppointmentAccepted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                        'You have been nominated as Examiner for doctoral candidate ${c.candidateName} (${c.matricId} · ${c.programme}). Please review the official appointment letter and accept the appointment to unlock full thesis manuscript downloads, printing rights, and formal examination sheets.',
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

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left column: Candidate Profile & Examination Milestones
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  _buildCandidateProfileCard(),
                  const SizedBox(height: OrbitSpacing.lg),
                  _buildExaminationMilestonesCard(),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.lg),
            // Right column: Viva Voce Scheduling, Disbursement Desk, Guidelines
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  _buildVivaSchedulingCard(),
                  const SizedBox(height: OrbitSpacing.lg),
                  _buildDisbursementDeskCard(),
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

  Widget _buildCandidateProfileCard() {
    final c = _currentCandidate;
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.person_outline_rounded, color: Color(0xFF0F2A4A), size: 18),
              SizedBox(width: 8),
              Text(
                'Candidate Profile & Thesis Overview',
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
                    Text(c.candidateName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 12),
                    const Text('Faculty / Institution', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(c.faculty, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Registration Program', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(c.programme, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 12),
                    const Text('Supervisory Committee', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(c.supervisoryCommittee, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Registered Thesis Title', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          const SizedBox(height: 2),
          Text(
            c.thesisTitle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
          ),
          const SizedBox(height: 12),
          const Text('Abstract', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          const SizedBox(height: 4),
          Text(
            c.abstractText,
            style: const TextStyle(fontSize: 12, color: Color(0xFF334155), height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: c.keywords
                .map((kw) => OrbitBadge(label: kw, variant: OrbitBadgeVariant.secondary))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildExaminationMilestonesCard() {
    final isAccepted = _isAppointmentAccepted;
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.schedule_rounded, color: Color(0xFF0F2A4A), size: 18),
              SizedBox(width: 8),
              Text(
                'Examination Milestones & Deadlines',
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
            title: 'Thesis Examination Rubric Form PGR09-A',
            subtitle: 'Online entry of 15 assessment criteria (Live synced)',
            status: _isPgr09Locked
                ? 'Submitted'
                : (isAccepted ? 'In Progress (${_currentScore.toStringAsFixed(1)}/100)' : 'Locked'),
            isDone: _isPgr09Locked,
          ),
          const Divider(height: 16),
          _buildMilestoneRow(
            title: 'Examiner Comment Report Form PGR09-B',
            subtitle: 'Qualitative chapter comments & strengths',
            status: _isPgr09Locked
                ? 'Submitted'
                : (_pgr09DraftSavedAt != null
                    ? 'Draft Auto-Saved'
                    : (isAccepted ? 'In Progress' : 'Locked')),
            isDone: _isPgr09Locked,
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

  Widget _buildVivaSchedulingCard() {
    final c = _currentCandidate;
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
            'VIVA VOCE SCHEDULING',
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
                    Text(
                      SessionRescheduleHubService.instance
                              .getConfirmedOverride(candidateId: c.matricId, candidateName: c.candidateName)
                              ?.confirmedDateText ??
                          c.sessionDateText,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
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
                    Text(
                      SessionRescheduleHubService.instance
                              .getConfirmedOverride(candidateId: c.matricId, candidateName: c.candidateName)
                              ?.confirmedTimeText ??
                          c.sessionTime,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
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
                          SnackBar(backgroundColor: const Color(0xFF2563EB), content: Text('Connecting to room: ${c.googleMeetUrl}')),
                        );
                      },
                      child: Text(
                        c.googleMeetUrl,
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
                label: _isAppointmentAccepted ? 'Confirmed' : 'Pending Formal Confirmation',
                variant: _isAppointmentAccepted ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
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

  Widget _buildDisbursementDeskCard() {
    final activeProf = InstitutionConfig.activeProfile;
    final c = _currentCandidate;
    final isInternal = c.isInternalExaminer || c.honorariumAmount == 0.0;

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
                label: isInternal ? 'Internal Academic Staff' : 'External Examiner Rate',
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
                isInternal ? 'N/A (Salaried Internal Staff)' : 'CLM-EXM-${c.matricId.replaceAll(RegExp(r'[^0-9]'), '')}',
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
                isInternal ? 'RM 0.00' : 'RM 700.00',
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
                isInternal ? 'Institutional Workload Allowance' : 'Upon Form PGR09 Submission',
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
                      '${activeProf.displayName} is an Internal Academic Staff (${c.faculty}). In OUM governance, thesis examination is performed under institutional academic workload (RM 0.00 honorarium).',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text('BANK NAME', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                Text('CIMB Bank Berhad', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text('ACCOUNT NUMBER', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                Text('8681-2244-5588-99', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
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
            'Access the read-only Senate definitions of dissertation grades, minor/major correction parameters, and official timelines.',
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

  void _handleAcceptAppointment(ExaminerCandidateCase c) {
    final activeProf = InstitutionConfig.activeProfile;
    setState(() {
      SharedStorageService.setString('examiner_accepted_${c.matricId}', 'true');
    });

    // Notify Academic Persona
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-EXM-ACC-${DateTime.now().millisecondsSinceEpoch}',
        personaId: activeProf.academicId ?? activeProf.id,
        title: 'Examiner Appointment Accepted & Active',
        message: 'You have formally accepted the appointment as ${c.isInternalExaminer ? "Internal Examiner" : "External Examiner"} for candidate ${c.candidateName} (${c.matricId}). Full thesis manuscript and examination sheets are now unlocked.',
        timestamp: DateTime.now(),
        destinationRoute: 'examiner_workspace',
        subTab: '1',
        targetEntityId: c.matricId,
        requiredRole: 'examiner',
      ),
    );

    // Notify Admin / OUMGC Secretariat
    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-ADMIN-EXM-ACC-${DateTime.now().millisecondsSinceEpoch}',
        personaId: 'manager',
        title: 'Examiner Appointment Formally Accepted',
        message: '${activeProf.displayName} has formally accepted the appointment as ${c.isInternalExaminer ? "Internal Examiner" : "External Examiner"} for candidate ${c.candidateName} (${c.matricId}). Appendix A Acceptance Slip has been logged.',
        timestamp: DateTime.now(),
        destinationRoute: 'pd_viva_operations',
        targetEntityId: c.matricId,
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
      roleType: c.isInternalExaminer
          ? OumAppointmentRoleType.internalExaminer
          : OumAppointmentRoleType.externalExaminer,
      referenceNumber: c.referenceNumber,
      appointmentDate: '18 October 2026',
      recipientName: activeProf.displayName,
      recipientTitle: 'Dr.',
      recipientFaculty: c.faculty,
      candidateName: c.candidateName,
      candidateMatric: c.matricId,
      candidateProgramme: c.programme,
      thesisTitle: c.thesisTitle,
      sessionDate: c.sessionDateText,
      sessionTime: c.sessionTime,
      submissionDateline: c.submissionDeadline,
      isAccepted: true,
      acceptedDate: '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
      initialTab: 1,
    );
  }

  void _handleResetAppointment() {
    final c = _currentCandidate;
    setState(() {
      SharedStorageService.remove('examiner_accepted_${c.matricId}');
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.blueHorizon,
        content: Text('Simulation reset: Examiner appointment for ${c.candidateName} reset to newly offered state. All confidential tabs re-locked.'),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _downloadOfferLetterPdf(ExaminerCandidateCase c) async {
    final activeProf = InstitutionConfig.activeProfile;
    try {
      await OfficialLetterPdfGenerator.downloadOfferLetterPdf(
        roleCategory: c.isInternalExaminer
            ? OfficialLetterRoleCategory.internalExaminer
            : OfficialLetterRoleCategory.externalExaminer,
        referenceNumber: c.referenceNumber,
        appointmentDate: '18 October 2026',
        recipientName: activeProf.displayName,
        recipientTitle: 'Dr.',
        recipientFaculty: c.faculty,
        candidateName: c.candidateName,
        candidateMatric: c.matricId,
        candidateProgramme: c.programme,
        thesisTitle: c.thesisTitle,
        sessionDate: c.sessionDateText,
        sessionTime: c.sessionTime,
        submissionDateline: c.submissionDeadline,
        honorariumAmount: c.isInternalExaminer ? null : 'RM 700.00',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.success,
            content: Text('Official OUM Examiner Offer Letter (PDF) downloaded successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: OrbitColors.critical,
            content: Text('Failed to generate Offer Letter PDF: $e'),
          ),
        );
      }
    }
  }

  Future<void> _downloadAcceptanceSlipPdf(ExaminerCandidateCase c) async {
    final activeProf = InstitutionConfig.activeProfile;
    try {
      await OfficialLetterPdfGenerator.downloadAcceptanceSlipPdf(
        roleCategory: c.isInternalExaminer
            ? OfficialLetterRoleCategory.internalExaminer
            : OfficialLetterRoleCategory.externalExaminer,
        referenceNumber: c.referenceNumber,
        appointmentDate: '18 October 2026',
        recipientName: activeProf.displayName,
        recipientTitle: 'Dr.',
        recipientFaculty: c.faculty,
        candidateName: c.candidateName,
        candidateMatric: c.matricId,
        candidateProgramme: c.programme,
        thesisTitle: c.thesisTitle,
        sessionDate: c.sessionDateText,
        sessionTime: c.sessionTime,
        submissionDateline: c.submissionDeadline,
        acceptedDate: '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.success,
            content: Text('Appendix A Acceptance Slip (PDF) downloaded successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: OrbitColors.critical,
            content: Text('Failed to generate Acceptance Slip PDF: $e'),
          ),
        );
      }
    }
  }

  Future<void> _exportAnnotatedSupplement(ExaminerCandidateCase c) async {
    final activeProf = InstitutionConfig.activeProfile;
    final visualMarks = OrbitPdfAnnotationOverlay.loadMarks('EXM_${_currentAcademicId}_${c.matricId}');
    final inlineAnnotations = <Map<String, String>>[
      ...visualMarks.map((m) => {
            'page': 'Page ${m.pageNumber}',
            'tool': m.tool.label,
            'note': m.note.isNotEmpty ? m.note : '${m.tool.label} mark (${m.colorHex})',
          }),
      ..._examinerNotes.map((n) => {
            'page': 'Page ${n['page'] ?? 1}',
            'tool': (n['tool'] ?? 'Highlight').toString(),
            'note': (n['note'] ?? '').toString(),
          }),
    ];

    try {
      await OfficialLetterPdfGenerator.downloadAnnotatedSupplementPdf(
        referenceNumber: c.referenceNumber,
        evaluationType: 'Viva Voce',
        candidateName: c.candidateName,
        candidateMatric: c.matricId,
        candidateProgramme: c.programme,
        thesisTitle: c.thesisTitle,
        evaluatorName: activeProf.displayName,
        evaluatorRole: c.isInternalExaminer ? 'Internal Examiner' : 'External Examiner',
        evaluatorFaculty: c.faculty,
        verdict: _calculatedVerdict,
        score: _currentScore,
        chapterRemarks: [
          {'chapter': 'Chapters 1–5', 'title': 'Overall Scholarly Evaluation', 'remarks': _chapterCommentsController.text},
          {'chapter': 'Strengths', 'title': 'Specific Strengths & Contributions', 'remarks': _strengthsController.text},
          {'chapter': 'Refinements', 'title': 'Weaknesses & Areas for Refinement', 'remarks': _weaknessesController.text},
        ],
        specificAmendments: _amendmentsController.text.isNotEmpty
            ? _amendmentsController.text
            : '1. Standardize metric reporting tables across Chapters 3 and 4.\n2. Incorporate recent 2025/2026 industry benchmark references.\n3. Verify APA 7th Edition formatting in reference list.',
        sessionDate: c.sessionDateText,
        inlineAnnotations: inlineAnnotations,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.success,
            content: Text('Official Annotated Thesis Supplement (PDF) downloaded successfully! Ready for dispatch to candidate.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: OrbitColors.critical,
            content: Text('Failed to generate Thesis Supplement PDF: $e'),
          ),
        );
      }
    }
  }

  // -------------------------------------------------------------
  // TAB 1: APPOINTMENTS & LETTERS (Authoritative OUMGC Template)
  // -------------------------------------------------------------
  Widget _buildAppointmentsTab() {
    final activeProf = InstitutionConfig.activeProfile;
    final c = _currentCandidate;
    final examinerName = widget.examinerName ?? activeProf.displayName;
    final examinerFaculty = c.faculty;
    final isAccepted = _isAppointmentAccepted;
    final roleLabel = c.isInternalExaminer ? 'Internal Examiner' : 'External Examiner';
    final roleUpper = roleLabel.toUpperCase();
    final roleType = c.isInternalExaminer
        ? OumAppointmentRoleType.internalExaminer
        : OumAppointmentRoleType.externalExaminer;
    final addressLine = c.isInternalExaminer
        ? 'Open University Malaysia, Kelana Centre Point, Jalan SS 7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor.'
        : 'Postgraduate Studies & Research Division, Accredited Partner University, Malaysia.';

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
                      color: const Color(0xFF0F2A4A),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Center(
                      child: Text('OUM', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'OPEN UNIVERSITY MALAYSIA',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A)),
                      ),
                      Text(
                        'OUM GRADUATE CENTRE (OUMGC)',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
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
                      'Template: ${c.templateId} (v2026.3-DOCX)',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                    ),
                  ),
                  OrbitBadge(
                    label: isAccepted ? 'Appointment Accepted & Active' : 'Offered (Pending Acceptance)',
                    variant: isAccepted ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                  ),
                  if (!isAccepted)
                    ElevatedButton.icon(
                      onPressed: () => _handleAcceptAppointment(c),
                      icon: const Icon(Icons.check_circle_rounded, size: 16),
                      label: const Text('Accept Appointment Offer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  if (isAccepted)
                    ElevatedButton.icon(
                      onPressed: () {
                        AppointmentLetterAndAcceptanceModal.show(
                          context,
                          roleType: roleType,
                          referenceNumber: c.referenceNumber,
                          appointmentDate: '18 October 2026',
                          recipientName: examinerName,
                          recipientTitle: 'Dr.',
                          recipientFaculty: examinerFaculty,
                          candidateName: c.candidateName,
                          candidateMatric: c.matricId,
                          candidateProgramme: c.programme,
                          thesisTitle: c.thesisTitle,
                          sessionDate: c.sessionDateText,
                          sessionTime: c.sessionTime,
                          submissionDateline: c.submissionDeadline,
                          isAccepted: true,
                          acceptedDate: '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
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
              ),
            ],
          ),
          const Divider(height: 24),

          // Official Standardized Letter Body (Uniform with Assessor Workspace)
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
                // Clean Reference & Date Row (No duplicate inline badge/button next to Date)
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Text('Ref: ${c.referenceNumber}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
                    const Text('PRIVATE AND CONFIDENTIAL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Color(0xFFDC2626), letterSpacing: 0.5)),
                    const Text('Date: 18 October 2026', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  ],
                ),
                const SizedBox(height: 14),

                // Recipient Name & Official Postal Address Block
                Text(examinerName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                Text(examinerFaculty, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                Text(addressLine, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                const SizedBox(height: 14),

                Text('Dear $examinerName,', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                const SizedBox(height: 10),

                Text(
                  'APPOINTMENT AS $roleUpper FOR ${c.programme.toUpperCase()} THESIS, OPEN UNIVERSITY MALAYSIA',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF0F2A4A)),
                ),
                const SizedBox(height: 10),

                Text(
                  'With reference to the above matter, we are pleased to inform you that OUM has agreed to appoint you as an $roleLabel for ${c.programme} Thesis of the following student. Details of the said student, and the terms and conditions of the appointment are given below:',
                  style: const TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF1E293B)),
                ),
                const SizedBox(height: 12),

                // Standardized 4-Row Student Details Box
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
                        children: [
                          const SizedBox(width: 170, child: Text('Name of Student', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF475569)))),
                          Expanded(child: Text(':  ${c.candidateName.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A)))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const SizedBox(width: 170, child: Text('Matric No', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF475569)))),
                          Expanded(child: Text(':  ${c.matricId}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A)))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const SizedBox(width: 170, child: Text('Name of the Programme', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF475569)))),
                          Expanded(child: Text(':  ${c.programme.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A)))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(width: 170, child: Text('Title of Thesis', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF475569)))),
                          Expanded(child: Text(':  ${c.thesisTitle.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A)))),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                const Text('Terms and conditions are as follows:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                const SizedBox(height: 6),
                Text(
                  'Examination Duration & Submission of Thesis Report:\n'
                  'You are kindly requested to submit your Examiner\'s Report (Form PGR09) within ONE (1) month from the date of this letter. In exceptional cases, a maximum of TWO (2) months may be allowed. Please email a softcopy of your report to the person in charge as stated below on or before ${c.submissionDeadline}.\n\n'
                  '${c.isInternalExaminer ? "" : "Honorarium Entitlement:\nAn external examiner honorarium of RM 700.00 will be disbursed upon formal submission of the completed Form PGR09 Examiner Report and attendance at the Viva Voce session.\n\n"}'
                  'As part of the examination process, your attendance at the Viva Voce is also required.\n\n'
                  'The Viva Voce is tentatively scheduled for ${c.sessionDateText}, ${c.sessionTime} via Google Meet. You will only be notified if there are any changes; otherwise, the session will proceed as scheduled.\n\n'
                  'If you are agreeable to the above terms and conditions please submit the Acceptance of Appointment form (Appendix A) duly signed to:\n'
                  'Sazrin Bin Mohd Mohtar / Nor Munira Bt Mahmood\n'
                  'Email: sazrin@oum.edu.my, normunira@oum.edu.my\n\n'
                  'Please note that, in accordance with MQA requirements, you are required to submit the completed Acceptance Form to formally confirm your acceptance of the appointment. If you are unable to accept the appointment, kindly inform us and formally decline the appointment within seven (7) days from the date of this letter.\n\n'
                  'Should you cancel or withdraw from this role after the confirmation period without prior notice or a valid justification, it may adversely affect academic scheduling and progression. Please be advised that such instances will be duly noted and may influence your eligibility for future appointments as an assessor or examiner.\n\n'
                  'If you require any further information, please do not hesitate to contact Mr Sazrin or Ms Munira at 03-7801 1321 / 1324.\n\n'
                  'Thank you for your cooperation.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF334155), height: 1.5),
                ),
                const SizedBox(height: 16),

                // Signatory with Digitally Signed & Verified Container
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Yours faithfully,', style: TextStyle(fontSize: 12)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, size: 16, color: Color(0xFF16A34A)),
                          SizedBox(width: 8),
                          Text(
                            'DIGITALLY SIGNED & VERIFIED · OUMGC INSTITUTIONAL AUTHORITY',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF15803D),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF0F2A4A))),
                    const Text('Director', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                    const Text('OUM Graduate Centre (OUMGC)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF0F2A4A))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Bottom Action Bar
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  AppointmentLetterAndAcceptanceModal.show(
                    context,
                    roleType: roleType,
                    referenceNumber: c.referenceNumber,
                    appointmentDate: '18 October 2026',
                    recipientName: examinerName,
                    recipientTitle: 'Dr.',
                    recipientFaculty: examinerFaculty,
                    candidateName: c.candidateName,
                    candidateMatric: c.matricId,
                    candidateProgramme: c.programme,
                    thesisTitle: c.thesisTitle,
                    sessionDate: c.sessionDateText,
                    sessionTime: c.sessionTime,
                    submissionDateline: c.submissionDeadline,
                    isAccepted: isAccepted,
                    acceptedDate: isAccepted ? '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}' : null,
                    initialTab: 0,
                  );
                },
                icon: const Icon(Icons.description_outlined, size: 16),
                label: const Text('View Full Official Letterhead'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _downloadOfferLetterPdf(c),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Download Offer Letter (PDF)'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              if (isAccepted) ...[
                OutlinedButton.icon(
                  onPressed: () => _downloadAcceptanceSlipPdf(c),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: const Text('Download Appendix A (PDF)'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    AppointmentLetterAndAcceptanceModal.show(
                      context,
                      roleType: roleType,
                      referenceNumber: c.referenceNumber,
                      appointmentDate: '18 October 2026',
                      recipientName: examinerName,
                      recipientTitle: 'Dr.',
                      recipientFaculty: examinerFaculty,
                      candidateName: c.candidateName,
                      candidateMatric: c.matricId,
                      candidateProgramme: c.programme,
                      thesisTitle: c.thesisTitle,
                      sessionDate: c.sessionDateText,
                      sessionTime: c.sessionTime,
                      submissionDateline: c.submissionDeadline,
                      isAccepted: true,
                      acceptedDate: '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
                      initialTab: 1,
                    );
                  },
                  icon: const Icon(Icons.receipt_long_outlined, size: 16),
                  label: const Text('View / Download Acceptance Slip (Appendix A)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F2A4A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ] else ...[
                OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: OrbitColors.error,
                        content: Text('Examiner appointment offer declined. Notification dispatched to OUMGC.'),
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
                  onPressed: () => _handleAcceptAppointment(c),
                  icon: const Icon(Icons.check_circle_rounded, size: 16),
                  label: const Text('Accept Appointment Offer'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 2: VIVA SCHEDULE (Mocked 1:1 with Assessor Schedule Desk)
  // -------------------------------------------------------------
  Widget _buildScheduleTab() {
    final c = _currentCandidate;
    final isAccepted = _isAppointmentAccepted;
    if (!isAccepted) {
      return AcademicGatedContent(
        title: 'Viva Voce Hearing Schedule Locked',
        message: 'Formal viva schedule and panel access links will be unlocked once you accept the examiner nomination offer.',
        onAcceptOffer: () => _handleAcceptAppointment(c),
      );
    }

    final supParts = c.supervisoryCommittee.split('·').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    String slugify(String raw) => raw
        .split('(')
        .first
        .replaceAll(RegExp(r'^(Assoc\.\s*Prof\.|Prof\.|Ts\.|Dr\.)\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'^(Assoc\.\s*Prof\.|Prof\.|Ts\.|Dr\.)\s*', caseSensitive: false), '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    final panelInvitations = <Map<String, dynamic>>[
      {
        'name': c.candidateName,
        'role': 'Candidate',
        'email': '${slugify(c.candidateName).split('_').first}_cgs@oum.edu.my',
        'confirmed': true,
      },
      for (int i = 0; i < supParts.length; i++)
        {
          'name': supParts[i].split('(').first.trim(),
          'role': i == 0 ? 'Main Supervisor' : 'Co-Supervisor',
          'email': '${slugify(supParts[i])}@oum.edu.my',
          'confirmed': true,
        },
      {
        'name': c.internalExaminer.split('(').first.trim(),
        'role': 'Internal Examiner',
        'email': '${slugify(c.internalExaminer)}@oum.edu.my',
        'confirmed': isAccepted,
      },
      {
        'name': c.externalExaminer1.split('(').first.trim(),
        'role': 'External Examiner 1',
        'email': '${slugify(c.externalExaminer1)}@upm.edu.my',
        'confirmed': true,
      },
      if (c.externalExaminer2 != null && c.externalExaminer2!.trim().isNotEmpty)
        {
          'name': c.externalExaminer2!.split('(').first.trim(),
          'role': 'External Examiner 2',
          'email': '${slugify(c.externalExaminer2!)}@um.edu.my',
          'confirmed': false,
        },
      {
        'name': c.chairperson.split('(').first.trim(),
        'role': 'Chairperson',
        'email': 'shishi@oum.edu.my',
        'confirmed': true,
      },
    ];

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
              const Text('Doctoral Viva Voce Hearing & Calendar Schedule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Builder(
                builder: (_) {
                  final override = SessionRescheduleHubService.instance.getConfirmedOverride(
                    candidateId: c.matricId,
                    candidateName: c.candidateName,
                  );
                  final latestTicket = SessionRescheduleHubService.instance.getLatestTicketForCandidate(
                    candidateId: c.matricId,
                    candidateName: c.candidateName,
                  );
                  if (_isVivaConducted) {
                    return const OrbitBadge(label: 'Session Conducted', variant: OrbitBadgeVariant.success);
                  }
                  if (override != null) {
                    return const OrbitBadge(
                      label: 'Rescheduled & Confirmed by OUMGC',
                      variant: OrbitBadgeVariant.success,
                    );
                  }
                  if (latestTicket != null && latestTicket.isPending) {
                    return const OrbitBadge(
                      label: 'Reschedule Request Pending OUMGC AI Match',
                      variant: OrbitBadgeVariant.warning,
                    );
                  }
                  return const OrbitBadge(
                    label: 'Confirmed Official Schedule (v1)',
                    variant: OrbitBadgeVariant.primary,
                  );
                },
              ),
            ],
          ),
          const Divider(height: 24),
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
                      Text(
                        SessionRescheduleHubService.instance
                                .getConfirmedOverride(candidateId: c.matricId, candidateName: c.candidateName)
                                ?.confirmedDateText ??
                            c.sessionDateText,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      Text(
                        SessionRescheduleHubService.instance
                                .getConfirmedOverride(candidateId: c.matricId, candidateName: c.candidateName)
                                ?.confirmedTimeText ??
                            c.sessionTime,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Report Due Date: ${c.submissionDeadline} (30 calendar days from dispatch)',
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
                      const Text('Online via Google Meet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E3A8A))),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () {
                          final url = SessionRescheduleHubService.instance
                                  .getConfirmedOverride(candidateId: c.matricId, candidateName: c.candidateName)
                                  ?.googleMeetUrl ??
                              c.googleMeetUrl;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(backgroundColor: const Color(0xFF2563EB), content: Text('Connecting to Google Meet room: $url')),
                          );
                        },
                        child: Text(
                          SessionRescheduleHubService.instance
                                  .getConfirmedOverride(candidateId: c.matricId, candidateName: c.candidateName)
                                  ?.googleMeetUrl ??
                              c.googleMeetUrl,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF2563EB), decoration: TextDecoration.underline),
                        ),
                      ),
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
            candidateId: c.matricId,
            candidateName: c.candidateName,
            actorName: widget.examinerName ?? InstitutionConfig.activeProfile.displayName,
            actorRole: c.isInternalExaminer ? 'Internal Examiner' : 'External Examiner',
          ),

          // Apply for Reschedule Button Row (Uniform with Assessor Workspace)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: () => _showVivaRescheduleDialog(),
                icon: const Icon(Icons.calendar_month_outlined, size: 16),
                label: const Text('Apply for Reschedule (Propose 3 Dates)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
          const Divider(height: 20),

          // VIVA VOCE EXAMINATION HEARING & INVITATION DESK (Mocked from Assessor Workspace)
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
                    'VIVA VOCE EXAMINATION HEARING & INVITATION DESK',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Appointed Chairperson: ${c.chairperson} (Conflict-Free)',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2563EB)),
                  ),
                ],
              ),
              if (!_isVivaConducted)
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _isVivaConducted = true;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: OrbitColors.success,
                        content: Text('Viva Voce examination hearing conducted. Panel deliberation recorded.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.gavel_rounded, size: 16),
                  label: const Text('Conduct Viva Voce'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF15803D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                )
              else
                const OrbitBadge(label: 'Hearing Conducted & Completed', variant: OrbitBadgeVariant.success),
            ],
          ),
          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: panelInvitations.map((inv) {
                final isConfirmed = inv['confirmed'] == true;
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
                        child: Text(inv['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      ),
                      SizedBox(
                        width: 145,
                        child: Text(inv['role'] as String, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                      ),
                      Expanded(
                        child: Text(inv['email'] as String, style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155))),
                      ),
                      OrbitBadge(
                        label: isConfirmed ? 'Attendance Confirmed' : 'Pending Examiner Acceptance',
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

  // -------------------------------------------------------------
  // TAB 3: THESIS VIEWER (2-Panel Unified Examination & Annotation Desk)
  // -------------------------------------------------------------
  Widget _buildThesisViewerTab() {
    if (!_isAppointmentAccepted) {
      return AcademicGatedContent(
        title: 'Confidential Doctoral Thesis Manuscript Locked',
        message: 'The candidate doctoral thesis manuscript is protected under OUM Research Confidentiality bylaws. Accept the examiner offer to view and annotate the full manuscript.',
        onAcceptOffer: () => _handleAcceptAppointment(_currentCandidate),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1100;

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
                    Tab(text: '1. Thesis Manuscript Reader'),
                    Tab(text: '2. Examiner Report & Rubric (PGR09)'),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.md),
                SizedBox(
                  height: 780,
                  child: TabBarView(
                    children: [
                      _buildThesisMiddlePdfPane(),
                      _buildThesisDockedPgr09Pane(),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // Clean 2-Pane Split Desk with Combined 2-Pane Maximize/Undock & Minimize Support (1:1 Uniform with Assessor Proposal Viewer)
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
                    'Thesis Viewer & Examiner Report (PGR09) are currently open together in Full-Screen Undocked Mode.',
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
            key: const ValueKey('examiner_combined_desk_minimized_bar'),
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
                      'Thesis Viewer & Examiner Report (PGR09) — Combined Section Minimized',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('examiner_restore_combined_desk_btn'),
                      onPressed: () => setState(() => _isReportPaneMinimized = false),
                      icon: const Icon(Icons.open_in_browser_rounded, size: 15),
                      label: const Text('Restore Split Desk', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    ),
                    ElevatedButton.icon(
                      onPressed: _openUndockedCombinedExaminerDesk,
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
              // MAIN MANUSCRIPT & ANNOTATION PANE
              Expanded(
                flex: _showDockedExaminerReport ? 6 : 10,
                child: _buildThesisMiddlePdfPane(),
              ),

              // RIGHT DOCKED EVALUATION & RUBRIC PANE (PGR09)
              if (_showDockedExaminerReport) ...[
                const SizedBox(width: OrbitSpacing.md),
                Expanded(
                  flex: 4,
                  child: _buildThesisDockedPgr09Pane(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  List<Map<String, dynamic>> _getCandidateThesisChapters(ExaminerCandidateCase c) {
    final lowerName = c.candidateName.toLowerCase();
    if (lowerName.contains('chan kong loong')) {
      return const [
        {
          'chapter': 1,
          'title': 'Introduction & Problem Formulation',
          'pages': 'Pages 1 – 34',
          'startPage': 1,
          'content': '''CHAPTER 1: INTRODUCTION AND RESEARCH PROBLEM FORMULATION

1.1 Background of the Study
Small and Medium Enterprises (SMEs) constitute 97.4% of business establishments in Malaysia and contribute substantially to national GDP and employment. Navigating post-pandemic digital disruption, supply volatility, and shifting consumer expectations demands strategic agility and organizational resilience at the executive level.

1.2 Problem Statement
Despite national digitalization incentives under the Twelfth Malaysia Plan (12MP), over 42% of Malaysian SMEs exhibit strategic rigidity when confronting sudden market shocks. Prior empirical studies examine digital adoption and firm survival in isolation without modeling how managerial agile leadership translates strategic sensing into organizational resilience and sustained financial and non-financial firm performance.

1.3 Research Objectives
1. To examine the direct influence of strategic agility dimensions (strategic sensitivity, leadership unity, and resource fluidity) on firm performance among Malaysian SMEs.
2. To evaluate the structural mediating effect of organizational resilience between strategic agility and sustainable SME performance.
3. To test the moderating role of digital market turbulence on the relationship between dynamic capabilities and SME competitive advantage.''',
        },
        {
          'chapter': 2,
          'title': 'Literature Review & Theoretical Framework',
          'pages': 'Pages 35 – 88',
          'startPage': 2,
          'content': '''CHAPTER 2: LITERATURE REVIEW AND DYNAMIC CAPABILITIES FRAMEWORK

2.1 Theoretical Grounding: Dynamic Capabilities View (DCV)
Grounded in Teece, Pisano, and Shuen's (1997) Dynamic Capabilities Theory and Doz and Kosonen's (2010) Strategic Agility meta-capabilities, this thesis conceptualizes organizational resilience as a higher-order adaptive capability enabling Malaysian SMEs to absorb market shocks and reconfigure operational resources.

2.2 Hypotheses Formulation
- H1: Strategic sensitivity positively influences organizational resilience among Malaysian SMEs.
- H2: Resource fluidity positively influences sustainable firm performance.
- H3: Organizational resilience significantly mediates the relationship between strategic agility and firm performance.''',
        },
        {
          'chapter': 3,
          'title': 'Research Methodology & Sampling Design',
          'pages': 'Pages 89 – 142',
          'startPage': 3,
          'content': '''CHAPTER 3: RESEARCH METHODOLOGY AND EMPIRICAL DESIGN

3.1 Population and Stratified Sampling
Using the SME Corp Malaysia directory across Klang Valley, Penang, and Johor, a stratified random sample of N = 346 SME owner-managers and C-suite executives was surveyed using validated 7-point Likert scales.

3.2 Common Method Bias & Psychometric Controls
Procedural and statistical remedies including Harman's single-factor test (24.6% variance) and full collinearity VIFs (< 2.41) confirmed the absence of common method variance.''',
        },
        {
          'chapter': 4,
          'title': 'Empirical Findings & PLS-SEM Structural Model',
          'pages': 'Pages 143 – 208',
          'startPage': 4,
          'content': '''CHAPTER 4: EMPIRICAL FINDINGS AND PLS-SEM EVALUATION

4.1 Measurement & Structural Model Results
SmartPLS 4 analysis confirmed composite reliability (CR: 0.88–0.94), convergent validity (AVE > 0.61), and HTMT discriminant validity (< 0.81). Bootstrapping (10,000 resamples) supported H1 (β = 0.442, t = 8.92, p < 0.001), H2 (β = 0.318, t = 6.14, p < 0.001), and H3 indirect mediation (β = 0.219, p < 0.001), explaining R² = 61.8% of SME firm performance.''',
        },
        {
          'chapter': 5,
          'title': 'Discussion, Policy & Managerial Implications',
          'pages': 'Pages 209 – 254',
          'startPage': 5,
          'content': '''CHAPTER 5: SCHOLARLY DISCUSSION AND STRATEGIC IMPLICATIONS

5.1 Theoretical & Practical Contributions
The findings establish that strategic agility requires institutionalized resilience routines to yield superior return on assets and market growth. Actionable governance blueprints are proposed for SME Corp Malaysia, MDEC, and DBA executive practitioners.''',
        },
        {
          'chapter': 6,
          'title': 'References & Survey Instruments',
          'pages': 'Pages 255 – 284',
          'startPage': 6,
          'content': '''CHAPTER 6: REFERENCES AND APPENDICES (APA 7TH EDITION)

Doz, Y. L., & Kosonen, M. (2010). Embedding strategic agility: A leadership agenda for accelerating business model renewal. Long Range Planning, 43(2-3), 370-382.
Hair, J. F., Hult, G. T. M., Ringle, C. M., & Sarstedt, M. (2022). A primer on partial least squares structural equation modeling (PLS-SEM) (3rd ed.). SAGE.
Teece, D. J. (2018). Business models and dynamic capabilities. Long Range Planning, 51(1), 40-49.''',
        },
      ];
    }

    if (lowerName.contains('wong foo keong')) {
      return const [
        {
          'chapter': 1,
          'title': 'Introduction & Logistics Digitalization Context',
          'pages': 'Pages 1 – 32',
          'startPage': 1,
          'content': '''CHAPTER 1: INTRODUCTION AND RESEARCH PROBLEM FORMULATION

1.1 Background of the Study
Malaysia's third-party logistics (3PL) and freight forwarding sector serves as the backbone of ASEAN trade connectivity. Industry 4.0 technologies—IoT fleet telemetry, cloud warehouse management, and predictive routing—are reshaping supply chain competitiveness.

1.2 Problem Statement
Fragmented legacy IT systems and capability gaps hinder end-to-end supply chain visibility across Malaysian 3PL enterprises. Empirical clarity is needed on how supply chain digital transformation interacts with dynamic capabilities to drive operational agility and cost-service performance.''',
        },
        {
          'chapter': 2,
          'title': 'Literature Review & Conceptual Model',
          'pages': 'Pages 33 – 84',
          'startPage': 2,
          'content': '''CHAPTER 2: LITERATURE REVIEW AND DYNAMIC SUPPLY CHAIN CAPABILITIES

Synthesizes Resource-Based View (RBV) and Dynamic Capabilities Theory across digital supply chain integration, partner collaboration, and logistics operational resilience.''',
        },
        {
          'chapter': 3,
          'title': 'Research Methodology & Survey Design',
          'pages': 'Pages 85 – 136',
          'startPage': 3,
          'content': '''CHAPTER 3: RESEARCH METHODOLOGY

Quantitative cross-sectional survey of N = 280 registered logistics enterprises under Federation of Malaysian Freight Forwarders (FMFF), analyzed via PLS-SEM and Necessary Condition Analysis (NCA).''',
        },
        {
          'chapter': 4,
          'title': 'Empirical Findings &PLS-SEM Validation',
          'pages': 'Pages 137 – 198',
          'startPage': 4,
          'content': '''CHAPTER 4: DATA ANALYSIS AND STRUCTURAL MODELING

Digital supply chain integration significantly enhances sensing and seizing capabilities (β = 0.467, p < 0.001), accounting for 58.4% of variance in logistics operational efficiency.''',
        },
        {
          'chapter': 5,
          'title': 'Discussion & National Logistics Policy',
          'pages': 'Pages 199 – 244',
          'startPage': 5,
          'content': '''CHAPTER 5: DISCUSSION AND IMPLICATIONS

Provides policy recommendations aligned with the National Transport Policy (NTP) 2019–2030 and smart port-logistics ecosystems.''',
        },
        {
          'chapter': 6,
          'title': 'References & Appendices',
          'pages': 'Pages 245 – 276',
          'startPage': 6,
          'content': '''CHAPTER 6: REFERENCES AND VALIDATED QUESTIONNAIRE INSTRUMENTS

Comprehensive APA 7th Edition bibliography and OUM Research Ethics Board clearance documentation.''',
        },
      ];
    }

    return _thesisChapters;
  }

  static const List<Map<String, dynamic>> _thesisChapters = [
    {
      'chapter': 1,
      'title': 'Introduction & Problem Formulation',
      'pages': 'Pages 1 – 27',
      'startPage': 1,
      'content': '''CHAPTER 1: INTRODUCTION AND RESEARCH PROBLEM FORMULATION

1.1 Background of the Study
The integration of Artificial Intelligence (AI) and predictive learning analytics in Malaysian Open and Distance Learning (ODL) environments represents an institutional inflection point. As non-traditional learners balance professional, personal, and academic demands, the ability of Learning Management Systems (LMS) to proactively identify learning disengagement and provide dynamic instructional scaffolding is critical to educational retention and academic excellence.

1.2 Problem Statement
Despite exponential growth in educational data warehousing, contemporary higher education institutions in Malaysia struggle with passive retrospective analytics rather than actionable, real-time diagnostic intelligence.

1.3 Research Objectives
1. To formulate and empirically validate a multi-tiered predictive AI architecture that detects at-risk academic behaviors with greater than 88% precision at Week 4 of the academic semester.
2. To investigate the structural mediating effects of personalized algorithmic feedback on student self-efficacy, self-regulated learning strategies, and semester CGPA.''',
    },
    {
      'chapter': 2,
      'title': 'Literature Review & Theoretical Framework',
      'pages': 'Pages 28 – 71',
      'startPage': 2,
      'content': '''CHAPTER 2: LITERATURE REVIEW AND THEORETICAL FRAMEWORK

2.1 Theoretical Foundations: Self-Regulated Learning (SRL)
This dissertation grounds its investigative lens in Zimmerman's (2002) tripartite cyclical model of Self-Regulated Learning, encompassing Forethought, Performance/Volitional Control, and Self-Reflection.''',
    },
    {
      'chapter': 3,
      'title': 'Research Methodology & Pipeline Design',
      'pages': 'Pages 72 – 133',
      'startPage': 3,
      'content': '''CHAPTER 3: RESEARCH METHODOLOGY AND SYSTEM ARCHITECTURE

A sequential explanatory mixed-methods design incorporating Design Science Research (Hevner et al., 2004) was executed across three academic semesters on an anonymized institutional dataset of 1,420 postgraduate distance learners.''',
    },
    {
      'chapter': 4,
      'title': 'Empirical Findings & Structural Model',
      'pages': 'Pages 134 – 197',
      'startPage': 4,
      'content': '''CHAPTER 4: EMPIRICAL FINDINGS, DIAGNOSTICS AND STRUCTURAL MODEL

Empirical testing demonstrated that the optimized XGBoost model outperformed all baseline classifiers, achieving an AUC-ROC of 0.912 by Week 4 of the semester, while PLS-SEM explained 64.2% of variance in student retention.''',
    },
    {
      'chapter': 5,
      'title': 'Scholarly Discussion & Institutional Policy',
      'pages': 'Pages 198 – 249',
      'startPage': 5,
      'content': '''CHAPTER 5: SCHOLARLY DISCUSSION, PEDAGOGICAL IMPLICATIONS AND POLICY

Expands Zimmerman's SRL model into a Co-Regulated Human-AI Learning Matrix and proposes institutional governance guidelines for ethical ODL analytics.''',
    },
    {
      'chapter': 6,
      'title': 'References & Instruments Catalog',
      'pages': 'Pages 250 – 284',
      'startPage': 6,
      'content': '''CHAPTER 6: REFERENCES AND RESEARCH INSTRUMENTS

Selected scholarly references in APA 7th Edition and Institutional Research Ethics Approval (Ref: OUM/IREC/2026/0291).''',
    },
  ];

  void _performThesisSearch(String query, List<String> searchablePages) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() {
        _thesisSearchQuery = '';
        _searchMatchChapters = [];
        _searchMatchIndex = 0;
        _hasSearched = false;
      });
      return;
    }
    final matches = <int>[];
    for (int i = 0; i < searchablePages.length; i++) {
      if (searchablePages[i].toLowerCase().contains(q)) {
        matches.add(i + 1);
      }
    }
    setState(() {
      _thesisSearchQuery = query;
      _searchMatchChapters = matches;
      _searchMatchIndex = 0;
      _hasSearched = true;
      if (matches.isNotEmpty) {
        _currentThesisPage = matches.first;
      }
    });
  }

  Widget _buildHighlightedThesisText(
    String text,
    String query,
    double fontSize, {
    List<Map<String, dynamic>> pageNotes = const [],
    bool enableSelectionCapture = false,
  }) {
    final lowerQuery = query.trim().toLowerCase();
    final activeTextNotes = pageNotes
        .where((n) => (n['selectedText']?.toString().trim() ?? '').isNotEmpty)
        .toList();

    if (lowerQuery.isEmpty && activeTextNotes.isEmpty) {
      return SelectableText(
        text,
        onSelectionChanged: enableSelectionCapture
            ? (selection, _) {
                if (selection.isValid && !selection.isCollapsed) {
                  final start = selection.start.clamp(0, text.length);
                  final end = selection.end.clamp(0, text.length);
                  if (end > start && mounted) {
                    setState(() {
                      _selectedThesisTextSnippet = text.substring(start, end).trim();
                    });
                  }
                }
              }
            : null,
        style: TextStyle(
          fontFamily: 'serif',
          fontSize: fontSize,
          height: 1.65,
          color: const Color(0xFF1E293B),
        ),
      );
    }

    final len = text.length;
    final lowerText = text.toLowerCase();
    final List<({int start, int end, TextStyle style})> spansSpec = [];

    for (final n in activeTextNotes) {
      final needle = n['selectedText'].toString().trim().toLowerCase();
      if (needle.isEmpty) continue;
      final toolStr = (n['tool'] ?? '').toString().toLowerCase();
      Color markColor = const Color(0xFFFACC15);
      final hex = (n['colorHex'] ?? '').toString().replaceAll('#', '');
      if (hex.length == 6) {
        markColor = Color(0xFF000000 | (int.tryParse(hex, radix: 16) ?? 0xFACC15));
      }
      int pos = 0;
      while (pos < len) {
        final found = lowerText.indexOf(needle, pos);
        if (found == -1) break;
        final TextStyle annStyle;
        if (toolStr.contains('underline')) {
          annStyle = TextStyle(
            decoration: TextDecoration.underline,
            decorationColor: markColor,
            decorationThickness: 2.6,
            backgroundColor: markColor.withValues(alpha: 0.14),
          );
        } else if (toolStr.contains('strike')) {
          annStyle = const TextStyle(
            decoration: TextDecoration.lineThrough,
            decorationColor: Color(0xFFDC2626),
            decorationThickness: 2.2,
            backgroundColor: Color(0xFFFEE2E2),
          );
        } else {
          annStyle = TextStyle(
            backgroundColor: markColor.withValues(alpha: 0.42),
            color: const Color(0xFF0F172A),
          );
        }
        spansSpec.add((start: found, end: found + needle.length, style: annStyle));
        pos = found + needle.length;
      }
    }

    if (lowerQuery.isNotEmpty) {
      int pos = 0;
      while (pos < len) {
        final found = lowerText.indexOf(lowerQuery, pos);
        if (found == -1) break;
        spansSpec.add((
          start: found,
          end: found + lowerQuery.length,
          style: const TextStyle(
            backgroundColor: Color(0xFFFEF08A),
            color: Color(0xFF854D0E),
            fontWeight: FontWeight.bold,
          ),
        ));
        pos = found + lowerQuery.length;
      }
    }

    spansSpec.sort((a, b) => a.start.compareTo(b.start));
    final spans = <TextSpan>[];
    int cursor = 0;
    for (final s in spansSpec) {
      if (s.end <= cursor) continue;
      final effStart = s.start < cursor ? cursor : s.start;
      if (effStart > cursor) spans.add(TextSpan(text: text.substring(cursor, effStart)));
      spans.add(TextSpan(text: text.substring(effStart, s.end), style: s.style));
      cursor = s.end;
    }
    if (cursor < len) spans.add(TextSpan(text: text.substring(cursor)));

    return SelectableText.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'serif',
          fontSize: fontSize,
          height: 1.65,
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
                    _selectedThesisTextSnippet = text.substring(start, end).trim();
                  });
                }
              }
            }
          : null,
    );
  }

  Widget _buildThesisMiddlePdfPane() {
    final activeProf = InstitutionConfig.activeProfile;
    final c = _currentCandidate;
    final chapters = _getCandidateThesisChapters(c);
    final extractedPdfPages = (_cachedThesisPdfBytes != null && _cachedThesisPdfBytes!.isNotEmpty)
        ? ProposalPayloadRepository.extractProposalPages(_cachedThesisPdfBytes)
        : <String>[];
    final chapterTexts = chapters.map((ch) => '${ch['title'] ?? ''}\n${ch['content'] ?? ''}').toList();
    final searchablePages = (_isPdfMode && extractedPdfPages.isNotEmpty)
        ? extractedPdfPages
        : chapterTexts;
    final totalPages = _isPdfMode
        ? (extractedPdfPages.isNotEmpty ? extractedPdfPages.length : 8)
        : chapters.length;
    final clampedPage = _currentThesisPage.clamp(1, totalPages);
    final currentCh = chapters[(clampedPage - 1).clamp(0, chapters.length - 1)];
    final chapterText = currentCh['content'] as String;
    final activeSearchText = searchablePages.isNotEmpty
        ? searchablePages[(clampedPage - 1).clamp(0, searchablePages.length - 1)]
        : chapterText;
    final pdfByteLen = _cachedThesisPdfBytes?.length ?? 0;
    final sizeKb = pdfByteLen > 0 ? '${(pdfByteLen / 1024).toStringAsFixed(1)} KB' : 'Generating...';
    final pseudoHash = c.matricId.codeUnits.map((u) => u.toRadixString(16)).join().padRight(16, 'a').substring(0, 16);

    final filteredNotes = _examinerNotes.where((n) {
      if (_annotationFilter == 'Active') return n['resolved'] != true;
      if (_annotationFilter == 'Resolved') return n['resolved'] == true;
      return true;
    }).toList();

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
          // ROW 1: Mode Switcher [Authentic PDF Manuscript | Annotation Text Layer] + Export Annotated Supplement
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
                ElevatedButton.icon(
                  onPressed: () => _exportAnnotatedSupplement(c),
                  icon: const Icon(Icons.download_for_offline_rounded, size: 16),
                  label: const Text(
                    'Export Annotated Thesis Supplement (PDF)',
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

          // ROW 2: Reader Navigation, Zoom, Open, Print, Fullscreen, Search & Dock Toggle Toolbar
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    '${c.matricId}: Page $clampedPage/$totalPages',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.zoom_out),
                  onPressed: _thesisZoomPercent > 70
                      ? () => setState(() => _thesisZoomPercent -= 15)
                      : null,
                  tooltip: 'Zoom Out ($_thesisZoomPercent%)',
                ),
                Text('$_thesisZoomPercent%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.zoom_in),
                  onPressed: _thesisZoomPercent < 200
                      ? () => setState(() => _thesisZoomPercent += 15)
                      : null,
                  tooltip: 'Zoom In ($_thesisZoomPercent%)',
                ),
                const VerticalDivider(width: 14),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.chevron_left),
                  onPressed: clampedPage > 1 ? () => setState(() => _currentThesisPage = clampedPage - 1) : null,
                  tooltip: 'Previous Page',
                ),
                Text('Page $clampedPage of $totalPages', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.chevron_right),
                  onPressed: clampedPage < totalPages ? () => setState(() => _currentThesisPage = clampedPage + 1) : null,
                  tooltip: 'Next Page',
                ),
                const VerticalDivider(width: 14),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(_isThesisFitWidth ? Icons.fit_screen_outlined : Icons.photo_size_select_actual_outlined),
                  color: _isThesisFitWidth ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                  onPressed: () => setState(() {
                    _isThesisFitWidth = !_isThesisFitWidth;
                    _thesisZoomPercent = 100;
                  }),
                  tooltip: _isThesisFitWidth ? 'Switch to Fit Full Page' : 'Switch to Fit Width',
                ),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(_isContinuousScrollView ? Icons.view_day_outlined : Icons.menu_book_outlined),
                  color: _isContinuousScrollView ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
                  onPressed: () => setState(() => _isContinuousScrollView = !_isContinuousScrollView),
                  tooltip: _isContinuousScrollView ? 'Switch to Single Page Mode' : 'Switch to Continuous Scroll Mode',
                ),
                const VerticalDivider(width: 14),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.download_rounded),
                  onPressed: _downloadThesisManuscriptPdf,
                  tooltip: 'Download Original Thesis PDF',
                ),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.open_in_new_rounded),
                  onPressed: () {
                    if (_cachedThesisPdfBytes != null && _cachedThesisPdfBytes!.isNotEmpty) {
                      OrbitInAppPdfViewer.openInNewTab(
                        _cachedThesisPdfBytes!,
                        filename: c.proposalFileName,
                      );
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF0F2A4A),
                        content: Text('Opening ${c.proposalFileName} in new browser tab...'),
                      ),
                    );
                  },
                  tooltip: 'Open Thesis PDF in New Tab',
                ),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: const Icon(Icons.print_outlined),
                  onPressed: () {
                    if (_cachedThesisPdfBytes != null && _cachedThesisPdfBytes!.isNotEmpty) {
                      OrbitInAppPdfViewer.printDocument(
                        _cachedThesisPdfBytes!,
                        filename: c.proposalFileName,
                      );
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF0F2A4A),
                        content: Text('Opening print dialog for ${c.proposalFileName}...'),
                      ),
                    );
                  },
                  tooltip: 'Print Thesis PDF',
                ),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(_isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
                  color: _isFullscreen ? const Color(0xFF0284C7) : null,
                  onPressed: () => setState(() => _isFullscreen = !_isFullscreen),
                  tooltip: _isFullscreen ? 'Exit Fullscreen Desk' : 'Expand Fullscreen Desk',
                ),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(Icons.search, color: _showThesisSearchBar ? const Color(0xFF0284C7) : null),
                  onPressed: () => setState(() => _showThesisSearchBar = !_showThesisSearchBar),
                  tooltip: 'Search Thesis Manuscript',
                ),
                IconButton(
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                  icon: Icon(_showDockedExaminerReport ? Icons.view_sidebar : Icons.view_sidebar_outlined),
                  onPressed: () => setState(() {
                    _showDockedExaminerReport = !_showDockedExaminerReport;
                    if (_showDockedExaminerReport) {
                      _isReportPaneMinimized = false;
                    }
                  }),
                  tooltip: _showDockedExaminerReport ? 'Hide Examiner Report Dock' : 'Dock Examiner Report (PGR09)',
                ),
              ],
            ),
          ),
          const Divider(height: 14),

          // Live Interactive Search Bar + Matched Excerpt Preview Strip
          if (_showThesisSearchBar) ...[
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
                      const Icon(Icons.search, size: 18, color: Color(0xFF0F2A4A)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _thesisSearchController,
                          autofocus: true,
                          decoration: InputDecoration(
                            hintText: 'Type keyword to search live across all $totalPages pages (e.g., background, Strategic Agility)...',
                            hintStyle: const TextStyle(fontSize: 12),
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 4),
                          ),
                          onChanged: (val) => _performThesisSearch(val, searchablePages),
                          onSubmitted: (val) => _performThesisSearch(val, searchablePages),
                        ),
                      ),
                      if (_hasSearched) ...[
                        if (_searchMatchChapters.isNotEmpty)
                          Text(
                            '${_searchMatchIndex + 1} of ${_searchMatchChapters.length} matches (Page ${_searchMatchChapters[_searchMatchIndex]})',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                          )
                        else
                          const Text(
                            'No matches found',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                          ),
                        IconButton(
                          icon: const Icon(Icons.chevron_left, size: 18),
                          onPressed: _searchMatchChapters.isNotEmpty
                              ? () => setState(() {
                                    _searchMatchIndex = (_searchMatchIndex - 1 + _searchMatchChapters.length) % _searchMatchChapters.length;
                                    _currentThesisPage = _searchMatchChapters[_searchMatchIndex];
                                  })
                              : null,
                          tooltip: 'Previous match',
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right, size: 18),
                          onPressed: _searchMatchChapters.isNotEmpty
                              ? () => setState(() {
                                    _searchMatchIndex = (_searchMatchIndex + 1) % _searchMatchChapters.length;
                                    _currentThesisPage = _searchMatchChapters[_searchMatchIndex];
                                  })
                              : null,
                          tooltip: 'Next match',
                        ),
                      ],
                      IconButton(
                        icon: const Icon(Icons.search, size: 18),
                        onPressed: () => _performThesisSearch(_thesisSearchController.text, searchablePages),
                        tooltip: 'Execute Search',
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _thesisSearchController.clear();
                          _performThesisSearch('', searchablePages);
                          setState(() => _showThesisSearchBar = false);
                        },
                        tooltip: 'Close Search Bar',
                      ),
                    ],
                  ),
                  if (_hasSearched && _searchMatchChapters.isNotEmpty) ...[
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
                            child: _buildHighlightedThesisText(
                              'Page $clampedPage Match: "${_extractSearchSnippet(activeSearchText, _thesisSearchQuery)}"',
                              _thesisSearchQuery,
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

          // ROW 3: Interactive Annotation Toolbar + Non-Clipped Autosave & Save Annotations Bar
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
                              if (!_isPdfMode && _selectedThesisTextSnippet.trim().isNotEmpty) {
                                final sel = _selectedThesisTextSnippet.trim();
                                _examinerNotes.add({
                                  'id': 'EXM-ANN-${DateTime.now().microsecondsSinceEpoch}',
                                  'page': clampedPage,
                                  'tool': tool.label,
                                  'note': '${tool.label}: "$sel"',
                                  'selectedText': sel,
                                  'colorHex': _activeMarkupColorHex,
                                  'author': widget.examinerName ?? activeProf.displayName,
                                  'resolved': false,
                                });
                                _saveExaminerNotes(c);
                                _selectedThesisTextSnippet = '';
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
                              _examinerNotes.clear();
                              _saveExaminerNotes(c);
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
                          key: const ValueKey('examiner_save_annotations_btn'),
                          onPressed: () {
                            _pdfOverlayKey.currentState?.saveNow();
                            setState(() {
                              _saveExaminerNotes(c);
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: OrbitColors.success,
                                content: Text('Examiner annotations and visual highlights saved.'),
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

          // Thesis File Verification Metadata Strip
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
                      Text(c.proposalFileName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F2A4A))),
                      Text('$sizeKb · 6 Substantive Chapters', style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
                      Text('SHA-256: $pseudoHash...', style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFF0F2A4A))),
                    ],
                  ),
                ),
                const OrbitBadge(
                  label: 'Authentic Doctoral Thesis',
                  variant: OrbitBadgeVariant.success,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Manuscript Viewer Body (IndexedStack keeps PDF alive across mode switches)
          Expanded(
            child: IndexedStack(
              index: _isPdfMode ? 0 : 1,
              sizing: StackFit.expand,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF525659),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _cachedThesisPdfBytes != null && _cachedThesisPdfBytes!.isNotEmpty
                      ? OrbitPdfAnnotationOverlay(
                          key: _pdfOverlayKey,
                          storageScopeKey: 'EXM_${_currentAcademicId}_${c.matricId}',
                          currentPage: clampedPage,
                          activeTool: _activeTool,
                          isMarkupInteractive: _isPdfMarkupInteractive,
                          activeColorHex: _activeMarkupColorHex,
                          authorName: widget.examinerName ?? activeProf.displayName,
                          onToggleScrollMode: () => setState(() => _isPdfMarkupInteractive = false),
                          onAnnotationsChanged: () {
                            if (mounted) {
                              setState(() {
                                _saveExaminerNotes(c);
                              });
                            }
                          },
                          onMarkAdded: (tool, note, page) {
                            setState(() {
                              _examinerNotes.add({
                                'id': 'EXM-ANN-${DateTime.now().microsecondsSinceEpoch}',
                                'page': page,
                                'tool': tool.label,
                                'note': note,
                                'author': widget.examinerName ?? activeProf.displayName,
                                'resolved': false,
                              });
                              _saveExaminerNotes(c);
                            });
                          },
                          child: LayoutBuilder(
                            builder: (context, box) {
                              final targetH = box.hasBoundedHeight
                                  ? (box.maxHeight - 72).clamp(180.0, 1200.0)
                                  : 640.0;
                              return OrbitInAppPdfViewer(
                                bytes: _cachedThesisPdfBytes,
                                filename: c.proposalFileName,
                                initialPage: clampedPage,
                                zoomPercent: _thesisZoomPercent,
                                fitWidth: _isThesisFitWidth,
                                continuousScroll: _isContinuousScrollView,
                                searchHighlightQuery: _thesisSearchQuery,
                                isMarkupInteractive: _isPdfMarkupInteractive,
                                height: targetH,
                              );
                            },
                          ),
                        )
                      : Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(color: Colors.white),
                              const SizedBox(height: 12),
                              Text('Preparing ${c.proposalFileName}...', style: const TextStyle(fontSize: 12, color: Colors.white)),
                            ],
                          ),
                        ),
                ),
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
                      if (_selectedThesisTextSnippet.isNotEmpty)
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
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 320),
                                child: Text(
                                  'Selected: "${_selectedThesisTextSnippet.length > 55 ? "${_selectedThesisTextSnippet.substring(0, 55)}..." : _selectedThesisTextSnippet}"',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: () {
                                  final sel = _selectedThesisTextSnippet.trim();
                                  if (sel.isEmpty) return;
                                  setState(() {
                                    _examinerNotes.add({
                                      'id': 'EXM-ANN-${DateTime.now().microsecondsSinceEpoch}',
                                      'page': clampedPage,
                                      'tool': _activeTool.label,
                                      'note': '${_activeTool.label}: "$sel"',
                                      'selectedText': sel,
                                      'colorHex': _activeMarkupColorHex,
                                      'author': widget.examinerName ?? activeProf.displayName,
                                      'resolved': false,
                                    });
                                    _saveExaminerNotes(c);
                                    _selectedThesisTextSnippet = '';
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
                            ],
                          ),
                        ),
                      Expanded(
                        child: _isContinuousScrollView
                            ? ListView.separated(
                                itemCount: chapters.length,
                                separatorBuilder: (_, _) => const Divider(height: 28, thickness: 1.5, color: Color(0xFFCBD5E1)),
                                itemBuilder: (context, chIdx) {
                                  final ch = chapters[chIdx];
                                  final chNum = ch['chapter'] as int;
                                  final chNotes = filteredNotes.where((n) => n['page'] == chNum).toList();
                                  return Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: const Color(0xFFE2E8F0)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'CHAPTER $chNum · ${ch['pages']}',
                                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFF64748B)),
                                            ),
                                            Wrap(
                                              spacing: 6,
                                              children: [
                                                OutlinedButton.icon(
                                                  onPressed: () {
                                                    setState(() {
                                                      _examinerNotes.add({
                                                        'id': 'EXM-ANN-${DateTime.now().microsecondsSinceEpoch}',
                                                        'page': chNum,
                                                        'tool': _activeTool.label,
                                                        'note': '${_activeTool.label} remark logged on Chapter $chNum.',
                                                        'author': widget.examinerName ?? activeProf.displayName,
                                                        'resolved': false,
                                                      });
                                                      _saveExaminerNotes(c);
                                                    });
                                                  },
                                                  icon: Icon(_activeTool.icon, size: 13),
                                                  label: Text('Add ${_activeTool.label}', style: const TextStyle(fontSize: 11)),
                                                ),
                                                ElevatedButton.icon(
                                                  onPressed: () {
                                                    Clipboard.setData(ClipboardData(text: ch['content'] as String));
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(content: Text('Chapter $chNum authentic text copied to clipboard.')),
                                                    );
                                                  },
                                                  icon: const Icon(Icons.copy_rounded, size: 13),
                                                  label: const Text('Copy Text', style: TextStyle(fontSize: 11)),
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: const Color(0xFFF1F5F9),
                                                    foregroundColor: const Color(0xFF0F2A4A),
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const Divider(height: 16),
                                        _buildHighlightedThesisText(
                                          ch['content'] as String,
                                          _thesisSearchQuery,
                                          13.0 * (_thesisZoomPercent / 100),
                                          pageNotes: chNotes,
                                          enableSelectionCapture: true,
                                        ),
                                        if (chNotes.isNotEmpty) ...[
                                          const SizedBox(height: 12),
                                          Text('NOTES ON CHAPTER $chNum:', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                          ...chNotes.map((n) => Container(
                                                margin: const EdgeInsets.only(top: 4),
                                                padding: const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFFEF3C7),
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text('[${n['tool']}] ${n['note']} (by ${n['author']})', style: const TextStyle(fontSize: 11)),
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
                                          'CHAPTER ${currentCh['chapter']} · ${currentCh['pages']}',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0, color: Color(0xFF64748B)),
                                        ),
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            Clipboard.setData(ClipboardData(text: chapterText));
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Chapter ${currentCh['chapter']} authentic text copied to clipboard.')),
                                            );
                                          },
                                          icon: const Icon(Icons.copy_rounded, size: 13),
                                          label: const Text('Copy Chapter Text', style: TextStyle(fontSize: 11)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFF1F5F9),
                                            foregroundColor: const Color(0xFF0F2A4A),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 18),
                                    _buildHighlightedThesisText(
                                      chapterText,
                                      _thesisSearchQuery,
                                      13.0 * (_thesisZoomPercent / 100),
                                      pageNotes: filteredNotes.where((n) => n['page'] == currentCh['chapter']).toList(),
                                      enableSelectionCapture: true,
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

  Widget _buildThesisDockedPgr09Pane() {
    final activeProf = InstitutionConfig.activeProfile;
    final c = _currentCandidate;
    final examinerDisplay = widget.examinerName ?? activeProf.displayName;
    const rubricTemplate = OumRubricTemplates.vivaVoceQuantitative;
    final criteriaList = rubricTemplate.criteria;

    double totalScore = 0.0;
    for (final crit in criteriaList) {
      final rating = _examinerRubricScores[crit.id] ?? 4;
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
                      ? 'EXAMINER REPORT (PGR09) · UNDOCKED 2-PANE DESK'
                      : 'EXAMINER REPORT (PGR09)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!_isReportPaneMaximized)
                IconButton(
                  key: const ValueKey('examiner_report_minimize_btn'),
                  icon: const Icon(Icons.horizontal_rule_rounded, size: 18, color: Color(0xFF475569)),
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  onPressed: () => setState(() {
                    _isReportPaneMinimized = true;
                  }),
                  tooltip: 'Minimize Combined Thesis Viewer & Report Section',
                ),
              IconButton(
                key: const ValueKey('examiner_report_maximize_btn'),
                icon: Icon(
                  _isReportPaneMaximized ? Icons.close_fullscreen_rounded : Icons.crop_square_rounded,
                  size: 17,
                  color: const Color(0xFF0F2A4A),
                ),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                onPressed: _openUndockedCombinedExaminerDesk,
                tooltip: _isReportPaneMaximized
                    ? 'Dock Combined Viewer & Report Back to Tab'
                    : 'Maximize / Undock Thesis Viewer & Report Together (Full Screen)',
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18, color: Color(0xFF475569)),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                onPressed: () => setState(() {
                  _showDockedExaminerReport = false;
                  _isReportPaneMaximized = false;
                  _isReportPaneMinimized = false;
                }),
                tooltip: 'Hide Examiner Report Dock',
              ),
            ],
          ),
          const Divider(height: 14),

          // Metadata & Autosave Status Card (Mocked 1:1 from Assessor Workspace)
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
                    Text('Candidate: ${c.candidateName}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    OrbitBadge(
                      label: _isPgr09Locked ? 'FINAL REPORT LOCKED' : 'DRAFT IN PROGRESS',
                      variant: _isPgr09Locked ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text('Matric: ${c.matricId} · Form PGR09 Examiner Report', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                Text('Examiner: $examinerDisplay (${c.isInternalExaminer ? "Internal Examiner" : "External Examiner"})', style: const TextStyle(fontSize: 10.5, color: Color(0xFF0F2A4A), fontWeight: FontWeight.w600)),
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

          // Segmented Mode Switcher: [PGR09 Qualitative Form | Examination Rubric (15 Ctr)]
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
                          'PGR09 Qualitative Form',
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
                          'Examination Rubric (15 Ctr)',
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

          // Docked Body: Mode 0 (Qualitative PGR09) vs Mode 1 (Examination Rubric 15 Criteria)
          Expanded(
            child: _dockedReportMode == 0
                ? _buildDockedQualitativePgr09View(c, examinerDisplay)
                : _buildDockedExaminerRubricView(c, criteriaList, totalScore, percentage, outcome),
          ),
          const SizedBox(height: 10),

          if (_isPgr09Locked)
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
                      'Form PGR09 finalised and submitted by $examinerDisplay. Immutable record preserved.',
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
                      setState(() {
                        _recomputeExaminerRubricTotals();
                        _persistUnifiedExaminerState(c, isLocked: false);
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Form PGR09 Examiner Report draft saved successfully.')),
                      );
                    },
                    icon: const Icon(Icons.save_outlined, size: 15),
                    label: const Text('Save Draft', style: TextStyle(fontSize: 11.5)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _handleSubmitPgr09Form,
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

  Widget _buildDockedQualitativePgr09View(ExaminerCandidateCase c, String examinerDisplay) {
    const verdictOptions = [
      'Pass without Corrections',
      'Minor Corrections (up to 3 months)',
      'Major Corrections (6 to 12 months)',
      'Re-examination / Resubmission Required',
    ];
    final safeVerdict = verdictOptions.contains(_calculatedVerdict) ? _calculatedVerdict : verdictOptions.first;

    return ListView(
      children: [
        _buildDockedSectionEditor(
          title: '1. Chapter-by-Chapter Evaluation',
          subtitle: 'Scholarly assessment across Chapters 1 to 6.',
          controller: _chapterCommentsController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '2. Specific Strengths of the Thesis',
          subtitle: 'Key contributions, theoretical depth, and methodological rigor.',
          controller: _strengthsController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '3. Weaknesses & Areas for Refinement',
          subtitle: 'Areas requiring clarification, stylistic tightening, or revision.',
          controller: _weaknessesController,
        ),
        const SizedBox(height: 10),
        _buildDockedSectionEditor(
          title: '4. Compulsory Post-Viva Amendments',
          subtitle: 'Mandatory corrections candidate must fulfill before Senate clearance.',
          controller: _amendmentsController,
          isCompulsory: true,
        ),
        const SizedBox(height: 12),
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
              const Text('5. Recommended Examination Outcome (Verdict):', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                key: ValueKey(safeVerdict),
                initialValue: safeVerdict,
                isExpanded: true,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF1E293B)),
                items: const [
                  DropdownMenuItem(value: 'Pass without Corrections', child: Text('Category 1: Pass without Corrections', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Minor Corrections (up to 3 months)', child: Text('Category 2: Minor Corrections (≤ 3 months)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Major Corrections (6 to 12 months)', child: Text('Category 3: Major Corrections (6–12 months)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Re-examination / Resubmission Required', child: Text('Category 4: Re-examination Required', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: _isPgr09Locked
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _calculatedVerdict = val);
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
            Pgr09ExaminerReportModal.show(
              context,
              report: Pgr09ExaminerReport(
                id: 'PGR09-${c.matricId}',
                examinerId: _currentAcademicId,
                examinerName: examinerDisplay,
                examinerAffiliation: c.faculty,
                candidateId: c.matricId,
                candidateName: c.candidateName,
                programme: c.programme,
                thesisTitle: c.thesisTitle,
              ),
            );
          },
          icon: const Icon(Icons.open_in_full_rounded, size: 14),
          label: const Text('Open Fullscreen Form PGR09', style: TextStyle(fontSize: 11.5)),
          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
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

  Widget _buildDockedExaminerRubricView(
    ExaminerCandidateCase c,
    List<RubricCriterion> criteriaList,
    double totalScore,
    String percentage,
    String outcome,
  ) {
    return ListView(
      children: [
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
                  const Text('Total Weighted Score (15 Criteria):', style: TextStyle(fontSize: 11.5, color: Color(0xFF475569), fontWeight: FontWeight.w600)),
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
        const Text('Examination Rubric 15 Criteria (Synced with Examination Rubric Tab):', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
        const SizedBox(height: 6),
        ...criteriaList.map((crit) {
          final key = crit.id;
          final currentVal = _examinerRubricScores[key] ?? 4;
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
                        'Item ${crit.number}: ${crit.name}',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      ),
                    ),
                    Text(
                      '$weightedItemScore / $maxItemScore pts (wt: ${crit.weight.toStringAsFixed(2)})',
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
                      onTap: _isPgr09Locked
                          ? null
                          : () {
                              setState(() {
                                _examinerRubricScores[key] = scoreVal;
                                _recomputeExaminerRubricTotals();
                                _persistUnifiedExaminerState(c, isLocked: _isPgr09Locked);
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

  void _downloadThesisManuscriptPdf() {
    final c = _currentCandidate;
    if (_cachedThesisPdfBytes != null && _cachedThesisPdfBytes!.isNotEmpty) {
      exportBytesToBrowser(
        filename: c.proposalFileName,
        bytes: _cachedThesisPdfBytes!,
        mimeType: 'application/pdf',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: OrbitColors.success,
          content: Text('Doctoral Thesis PDF (${c.proposalFileName}) downloaded successfully.'),
        ),
      );
      return;
    }

    final chapters = _getCandidateThesisChapters(c);
    exportFileToBrowser(
      filename: 'OUM_PhD_Thesis_${c.matricId}_${c.candidateName.replaceAll(" ", "_")}.txt',
      content: '''================================================================================
OPEN UNIVERSITY MALAYSIA (OUM)
OUM GRADUATE CENTRE (OUMGC)
DOCTORAL DISSERTATION ARCHIVE
================================================================================
CANDIDATE: ${c.candidateName}
MATRIC NO: ${c.matricId}
PROGRAMME: ${c.programme}
TITLE: ${c.thesisTitle}
SUPERVISORY COMMITTEE: ${c.supervisoryCommittee}
INTERNAL EXAMINER: ${c.internalExaminer}
EXTERNAL EXAMINER: ${c.externalExaminer1}
================================================================================

${chapters.map((ch) => '${ch['content']}\n\n').join('\n')}
================================================================================
END OF MANUSCRIPT · ARCHIVED IN ORBIT REPOSITORY
================================================================================''',
      mimeType: 'text/plain',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Doctoral Thesis Manuscript downloaded successfully.'),
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 4: EXAMINATION RUBRIC (PGR09-A — Two-Way Synced)
  // -------------------------------------------------------------
  Widget _buildRubricTab() {
    final c = _currentCandidate;
    if (!_isAppointmentAccepted) {
      return AcademicGatedContent(
        title: 'Thesis Examination Rubric Form PGR09-A Locked',
        message: 'The official 15-criterion doctoral evaluation scorecard will be unlocked upon formal appointment confirmation.',
        onAcceptOffer: () => _handleAcceptAppointment(c),
      );
    }

    return AcademicRubricScorecard(
      title: 'Form PGR09 Thesis Examination Rubric Scorecard',
      subtitle: 'Quantitative Research Viva Voce Evaluation (15 Criteria · 100 Pts)',
      template: OumRubricTemplates.vivaVoceQuantitative,
      candidateName: c.candidateName,
      candidateId: c.matricId,
      assessorId: _currentAcademicId,
      programme: c.programme,
      faculty: c.faculty,
      researchTitle: c.thesisTitle,
      externalScores: _examinerRubricScores,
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
          _examinerRubricScores = Map<String, int>.from(scores);
          _currentScore = score;
          _calculatedVerdict = verdict;
          _pgr09DraftSavedAt = DateTime.now();
        });
      },
      onSaveDraft: () {
        setState(() {
          _persistUnifiedExaminerState(c, isLocked: false);
        });
      },
      onSubmitEvaluation: () {
        setState(() {
          _isPgr09Locked = true;
          _persistUnifiedExaminerState(c, isLocked: true);
        });
      },
    );
  }

  // -------------------------------------------------------------
  // TAB 5: EXAMINER REPORTS (PGR09-B QUALITATIVE — Auto-Saved)
  // -------------------------------------------------------------
  Widget _buildExaminerReportsTab() {
    final c = _currentCandidate;
    final activeProf = InstitutionConfig.activeProfile;

    if (!_isAppointmentAccepted) {
      return AcademicGatedContent(
        title: 'Examiner Comment Report Form PGR09-B Locked',
        message: 'Form PGR09-B qualitative thesis evaluation entries are locked until appointment acceptance.',
        onAcceptOffer: () => _handleAcceptAppointment(c),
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
                    'FORM PGR09 QUALITATIVE THESIS EXAMINATION REPORT',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F2A4A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Candidate: ${c.candidateName} (${c.matricId}) · Live Synced Score: ${_currentScore.toStringAsFixed(1)} / 100 · $_calculatedVerdict',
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
          title: '1. CHAPTER-BY-CHAPTER EVALUATION & SCHOLARLY ASSESSMENT',
          prompt: 'Assess theoretical grounding, analytical depth, and originality across all chapters.',
          controller: _chapterCommentsController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '2. SPECIFIC STRENGTHS OF THE THESIS',
          prompt: 'Highlight substantial scientific contributions, methodological innovations, and publishable findings.',
          controller: _strengthsController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '3. WEAKNESSES & AREAS FOR REFINEMENT',
          prompt: 'Detail any theoretical gaps, empirical ambiguities, or formatting deficiencies.',
          controller: _weaknessesController,
        ),
        const SizedBox(height: OrbitSpacing.md),
        _buildQualitativeSectionCard(
          title: '4. COMPULSORY POST-VIVA AMENDMENTS',
          prompt: 'Detail all MUST-DO corrections that the candidate has to fulfill prior to final Senate dissertation clearance.',
          controller: _amendmentsController,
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
                setState(() {
                  _persistUnifiedExaminerState(c, isLocked: _isPgr09Locked);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Form PGR09 Examiner Report draft saved successfully.')),
                );
              },
              icon: const Icon(Icons.save_outlined, size: 16),
              label: const Text('Save Draft'),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
            ),
            OutlinedButton.icon(
              onPressed: () {
                Pgr09ExaminerReportModal.show(
                  context,
                  report: Pgr09ExaminerReport(
                    id: 'PGR09-${c.matricId}',
                    examinerId: _currentAcademicId,
                    examinerName: widget.examinerName ?? activeProf.displayName,
                    examinerAffiliation: c.faculty,
                    candidateId: c.matricId,
                    candidateName: c.candidateName,
                    programme: c.programme,
                    thesisTitle: c.thesisTitle,
                  ),
                );
              },
              icon: const Icon(Icons.rate_review_outlined, size: 16),
              label: const Text('Open Form PGR09 Examiner Report'),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
            ),
            ElevatedButton.icon(
              onPressed: _handleSubmitPgr09Form,
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Submit PGR09 Form'),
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

  void _handleSubmitPgr09Form() {
    final c = _currentCandidate;
    final activeProf = InstitutionConfig.activeProfile;
    setState(() {
      _isPgr09Locked = true;
      _persistUnifiedExaminerState(c, isLocked: true);
    });

    OrbitNotificationService.instance.addNotification(
      OrbitNotificationItem(
        id: 'NOTIF-PGR09-SUB-${DateTime.now().millisecondsSinceEpoch}',
        personaId: 'manager',
        title: 'Form PGR09 Examiner Report Submitted',
        message: '${c.isInternalExaminer ? "Internal Examiner" : "External Examiner"} ${activeProf.displayName} has formally submitted Form PGR09 for candidate ${c.candidateName} (${c.matricId}). Score: ${_currentScore.toStringAsFixed(1)} / 100, Verdict: $_calculatedVerdict.',
        timestamp: DateTime.now(),
        destinationRoute: 'pd_viva_operations',
        targetEntityId: c.matricId,
        requiredRole: 'manager',
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: OrbitColors.success,
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Form PGR09 Examiner Report successfully submitted and transmitted to OUMGC Examination Committee & Chairperson.',
              ),
            ),
          ],
        ),
        duration: Duration(seconds: 4),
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
                    color: isCompulsory ? const Color(0xFFBE123C) : const Color(0xFF0F2A4A),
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

  // -------------------------------------------------------------
  // TAB 6: REFERENCE DOCUMENTS (Uniform with Assessor Workspace)
  // -------------------------------------------------------------
  Widget _buildReferenceDocumentsTab() {
    final c = _currentCandidate;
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
                  Text('GUIDE FOR DOCTORAL THESIS EXAMINATION (READ-ONLY REFERENCE)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A))),
                  SizedBox(height: 2),
                  Text('This serves strictly as an institutional Senate grading rulebook for Form PGR09. Input is not required here.', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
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
                          id: 'ETHICS-REF-${c.matricId}',
                          candidateId: c.matricId,
                          candidateName: c.candidateName,
                          projectTitle: c.thesisTitle,
                          programme: c.programme,
                          supervisorName: c.supervisoryCommittee.split('·').first.trim(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.policy_outlined, size: 16),
                    label: const Text('View Ethics Application Form Reference'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(backgroundColor: OrbitColors.blueHorizon, content: Text('Downloading complete Guide for Doctoral Thesis Examination (PDF)...')),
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
                  Padding(padding: EdgeInsets.all(12), child: Text('Examination Dimension', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                  Padding(padding: EdgeInsets.all(12), child: Text('Minor Corrections (Band)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                  Padding(padding: EdgeInsets.all(12), child: Text('Major Corrections (Band)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                  Padding(padding: EdgeInsets.all(12), child: Text('Resubmission / Re-viva (Band)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                ],
              ),
              _buildReferenceTableRow(
                '1. Originality & Contribution',
                'Thesis makes clear and distinct contributions to knowledge. Empirical insights are verified.',
                'Contributions are marginal or derivative of existing standard models. Requires substantial theoretical depth.',
                'No discernible contribution to scientific knowledge or practical field application.',
              ),
              _buildReferenceTableRow(
                '2. Methodology & Validation',
                'Methodological design is rigorous and well-controlled with robust statistical/simulation proofs.',
                'Methodology has gaps in sampling, threat validation, or control parameters.',
                'Methodology is fundamentally flawed or inappropriate for the research questions.',
              ),
              _buildReferenceTableRow(
                '3. Discussion & Critical Synthesis',
                'Scholarly discussion demonstrates mature synthesis of literature and critical self-evaluation.',
                'Discussion is descriptive rather than analytical. Weak comparison with benchmark literature.',
                'Discussion fails to interpret empirical findings or answer research hypotheses.',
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
              _buildRefDocItem('Form PGR09 Viva Voce Thesis Examination Rubric Specifications', 'PDF · 520 KB'),
              const Divider(height: 16),
              _buildRefDocItem('MQA Doctoral Candidature Standards Framework', 'PDF · 2.1 MB'),
              const Divider(height: 16),
              _buildRefDocItem('Research Ethics Dossier Reference Manual', 'PDF · 820 KB', onAction: () {
                ResearchEthicsDossierModal.show(
                  context,
                  record: ResearchEthicsApplicationRecord(
                    id: 'ETHICS-REF-${c.matricId}',
                    candidateId: c.matricId,
                    candidateName: c.candidateName,
                    projectTitle: c.thesisTitle,
                    programme: c.programme,
                    supervisorName: c.supervisoryCommittee.split('·').first.trim(),
                  ),
                );
              }),
            ],
          ),
        ),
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

  void _showVivaRescheduleDialog() {
    final activeProf = InstitutionConfig.activeProfile;
    final c = _currentCandidate;
    final supParts = c.supervisoryCommittee.split('·').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    final mainSup = supParts.isNotEmpty ? supParts.first.split('(').first.trim() : 'Prof. Dr. Ahmad Zaidi';
    final coSup = supParts.length > 1 ? supParts[1].split('(').first.trim() : 'Assoc. Prof. Dr. Zabeda Abdul Hamid';
    final examinerDisplay = widget.examinerName?.isNotEmpty == true ? widget.examinerName! : activeProf.displayName;
    final roleTitle = c.isInternalExaminer ? 'Internal Examiner' : 'External Examiner';

    final parties = <SessionPanelParty>[
      SessionPanelParty(
        name: c.candidateName,
        role: 'Candidate',
        personaId: 'candidate_siti_hajar',
        email: '${c.candidateName.toLowerCase().replaceAll(" ", "")}@oum.edu.my',
      ),
      SessionPanelParty(
        name: mainSup,
        role: 'Main Supervisor',
        personaId: mainSup.toLowerCase().contains('zaidi') ? 'supervisor_ahmad_zaidi' : 'supervisor_hamzah',
        email: 'main.supervisor@oum.edu.my',
      ),
      SessionPanelParty(
        name: coSup,
        role: 'Co-Supervisor',
        personaId: 'co_supervisor_noraini',
        email: 'co.supervisor@oum.edu.my',
      ),
      SessionPanelParty(
        name: examinerDisplay,
        role: roleTitle,
        personaId: activeProf.id,
        email: activeProf.email,
      ),
      SessionPanelParty(
        name: c.externalExaminer1.split('(').first.trim(),
        role: 'External Examiner 1',
        personaId: 'pd_david_wong',
        email: 'external.examiner1@upm.edu.my',
      ),
      SessionPanelParty(
        name: c.chairperson.split('(').first.trim(),
        role: 'Chairperson',
        personaId: c.chairperson.toLowerCase().contains('nusrah') ? 'pd_nusrah' : 'manager',
        email: 'chairperson@oum.edu.my',
      ),
    ];

    ProposeThreeDatesRescheduleModal.show(
      context,
      candidateId: c.candidateId,
      candidateMatric: c.matricId,
      candidateName: c.candidateName,
      programme: c.programme,
      faculty: c.faculty,
      sessionType: 'Viva Voce',
      currentDateText: SessionRescheduleHubService.instance
              .getConfirmedOverride(candidateId: c.matricId, candidateName: c.candidateName)
              ?.confirmedDateText ??
          c.sessionDateText,
      currentTimeText: SessionRescheduleHubService.instance
              .getConfirmedOverride(candidateId: c.matricId, candidateName: c.candidateName)
              ?.confirmedTimeText ??
          c.sessionTime,
      googleMeetUrl: c.googleMeetUrl,
      requestedByName: examinerDisplay,
      requestedByRole: roleTitle,
      involvedParties: parties,
      initialDate1: DateTime(2026, 12, 1),
      initialDate2: DateTime(2026, 12, 8),
      initialDate3: DateTime(2026, 12, 15),
      onSubmitted: (_) => setState(() {}),
    );
  }
}
