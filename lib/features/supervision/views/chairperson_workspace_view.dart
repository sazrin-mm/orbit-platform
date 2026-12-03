// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../shared/services/window_launcher/window_launcher.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../applications/models/application_models.dart';
import '../../applications/view_models/applications_view_model.dart';
import 'widgets/pgr12_1_proposal_viewer_modal.dart';
import '../../../canonical/services/proposal_payload_repository.dart';
import '../../../shared/widgets/orbit_floating_window_scaffold.dart';
import '../../../shared/widgets/orbit_rich_editor_box.dart';
import '../../../canonical/services/session_reschedule_hub_service.dart';
import '../../../shared/widgets/session_reschedule_modals.dart';

/// Assessor & Examiner preliminary evaluation model.
class _AssessorPreliminaryReport {
  final String assessorName;
  final String role;
  final String institution;
  final String formCode; // PGR11-1 for PD, PGR09 for Viva
  final String status;
  final String submissionDate;
  final String verdict;
  final String? grade; // Excellent, Good, Satisfactory, Unsatisfactory (Viva)
  final double overallScore;
  final Map<String, String> sectionRatings;
  final String keyStrengths;
  final String specificAmendments;
  final String recommendations;
  final List<String> attachedFiles;

  const _AssessorPreliminaryReport({
    required this.assessorName,
    required this.role,
    required this.institution,
    required this.formCode,
    required this.status,
    required this.submissionDate,
    required this.verdict,
    this.grade,
    required this.overallScore,
    required this.sectionRatings,
    required this.keyStrengths,
    required this.specificAmendments,
    required this.recommendations,
    this.attachedFiles = const [],
  });
}

/// Chaired session case model for Proposal Defence & Viva Voce.
class _ChairedSessionCase {
  _ChairedSessionCase({
    required this.id,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.sessionType,
    required this.date,
    required this.time,
    required this.supervisor,
    required this.googleMeetUrl,
    required this.meetingCode,
    required this.assessorReports,
    required this.manuscriptTitle,
    required this.manuscriptWordCount,
    required this.turnitinSimilarity,
    this.reportSubmitted = false,
    this.reportDecision,
    this.submissionDate,
    this.attachedReports = const [],
  });

  final String id;
  final String candidateName;
  final String candidateId;
  final String programme;
  final String faculty;
  final String sessionType;
  final String date;
  final String time;
  final String supervisor;
  final String googleMeetUrl;
  final String meetingCode;
  final List<_AssessorPreliminaryReport> assessorReports;
  final String manuscriptTitle;
  final int manuscriptWordCount;
  final String turnitinSimilarity;
  bool reportSubmitted;
  String? reportDecision;
  String? submissionDate;
  List<String> attachedReports;
}

/// Chairperson Workspace & Digital Report Submission View.
///
/// Dedicated operational environment for appointed Chairpersons (e.g. Dr. Nusrah binti Samat):
/// - Inspection of preliminary assessor/examiner reports (PGR11-1 & PGR09) with internal assessors strictly listed first (#1)
/// - One-click Join Live Session (Google Meet) with Quorum & Boardroom tools
/// - Submission of authoritative digital Chairperson Reports matching official OUM forms:
///     * Form PGR11-2 for Proposal Defence
///     * Form PGR09-1 for Viva Voce
/// - Full Rich Text Formatting Toolbar with simple mathematical formulas & drag-and-drop file attachments
/// - Unified Academic Commitments & Responsibilities Hub (Dr. Nusrah Multi-Role Tracker) with horizontally scrollable role filters
/// - Floating window system: Maximize, Minimize (non-blocking back page), Free Drag & Resize, and 2nd Screen Pop Out
class ChairpersonWorkspaceView extends StatefulWidget {
  const ChairpersonWorkspaceView({
    super.key,
    required this.viewModel,
    this.chairpersonName,
    this.chairpersonId,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final String? chairpersonName;
  final String? chairpersonId;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<ChairpersonWorkspaceView> createState() => _ChairpersonWorkspaceViewState();
}

class _ChairpersonWorkspaceViewState extends State<ChairpersonWorkspaceView> {
  int _selectedTab = 0;
  late List<_ChairedSessionCase> _chairedCases;

  @override
  void initState() {
    super.initState();
    _chairedCases = [
      _ChairedSessionCase(
        id: 'CHAIR-001',
        candidateName: 'Farhana binti Jalal',
        candidateId: 'CGS-2026-DBA-0812',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management (FBM)',
        sessionType: 'Proposal Defence',
        date: '12 Nov 2026',
        time: '10:00 AM',
        supervisor: 'Prof. Dr. Ahmad Zaidi (Main Supervisor) · Assoc. Prof. Dr. Noraini Ahmad (Co-Supervisor)',
        googleMeetUrl: 'https://meet.google.com/oum-fbm-prop-farhana',
        meetingCode: 'oum-fbm-prop-farhana',
        manuscriptTitle: 'DIGITAL LEADERSHIP, ORGANISATIONAL CULTURE AND PERFORMANCE IN MALAYSIAN FINANCIAL INSTITUTIONS',
        manuscriptWordCount: 29840,
        turnitinSimilarity: '11% Similarity (Cleared)',
        reportSubmitted: false,
        attachedReports: [
          'PGR11-2_Annotated_Proposal_Feedback_Draft.pdf (2.1 MB)',
        ],
        // Internal Assessor is ALWAYS listed first as Assessor 1
        assessorReports: [
          const _AssessorPreliminaryReport(
            assessorName: 'Assoc. Prof. Dr. Zahir bin Osman',
            role: 'Internal Assessor 1 (OUM)',
            institution: 'Open University Malaysia (OUM)',
            formCode: 'PGR11-1',
            status: 'Preliminary Report Received',
            submissionDate: '08 Nov 2026',
            verdict: 'Passed with Minor Corrections (3 Months)',
            overallScore: 4.5,
            sectionRatings: {
              'Title of Research Proposal': '4.5 / 5.0 (Appropriate scope and variable demarcation)',
              'Background of the Study': '4.5 / 5.0 (Comprehensive analysis of digital banking shifts)',
              'Problem Statement & Objectives': '4.3 / 5.0 (Clear theoretical gaps identified)',
              'Significance of the Study': '4.6 / 5.0 (Contributes to Bank Negara digital guidelines)',
              'Literature Review & Citations': '4.4 / 5.0 (Well synthesized theoretical framework)',
              'Methodology': '4.4 / 5.0 (PLS-SEM sampling protocol sound)',
            },
            keyStrengths: 'Strong conceptualization of digital transformation in retail banking with rigorous methodology.',
            specificAmendments: '1. Refine operational definitions for digital agility.\n2. Ensure PLS-SEM multigroup analysis is elaborated.',
            recommendations: 'Candidate is well prepared for Proposal Defence. Minor refinements to be incorporated.',
            attachedFiles: ['PGR11-1_Preliminary_Assessor1_AP_Dr_Zahir.pdf (1.9 MB)'],
          ),
          const _AssessorPreliminaryReport(
            assessorName: 'Prof. Dr. Kenneth Tan',
            role: 'External Assessor 2 (UM)',
            institution: 'Universiti Malaya (UM)',
            formCode: 'PGR11-1',
            status: 'Preliminary Report Received',
            submissionDate: '07 Nov 2026',
            verdict: 'Passed with Minor Corrections (3 Months)',
            overallScore: 4.3,
            sectionRatings: {
              'Title of Research Proposal': '4.4 / 5.0 (Concise, aligns with banking leadership)',
              'Background of the Study': '4.3 / 5.0 (Good contextualization of post-pandemic trends)',
              'Problem Statement & Objectives': '4.2 / 5.0 (Clear research questions)',
              'Significance of the Study': '4.5 / 5.0 (High practical significance for fintech & banking)',
              'Literature Review & Citations': '4.1 / 5.0 (Adequate recent literature included)',
              'Methodology': '4.2 / 5.0 (Stratified sampling justification sound)',
            },
            keyStrengths: 'High practical relevance to financial sector leadership and technological readiness.',
            specificAmendments: '1. Include G*Power justification.\n2. Add 2024-2026 empirical citations.',
            recommendations: 'Recommend passing with minor corrections.',
            attachedFiles: ['PGR11-1_Preliminary_Assessor2_Prof_Dr_Kenneth.pdf (2.1 MB)'],
          ),
        ],
      ),
      _ChairedSessionCase(
        id: 'CHAIR-002',
        candidateName: 'Michael Lim Wei Keat',
        candidateId: 'CGS-2026-PHD-0442',
        programme: 'Doctor of Philosophy (Business Administration) - PhD (BA)',
        faculty: 'Faculty of Business and Management (FBM)',
        sessionType: 'Viva Voce',
        date: '26 Nov 2026',
        time: '02:30 PM',
        supervisor: 'Assoc. Prof. Dr. Roslan bin Samsudin',
        googleMeetUrl: 'https://meet.google.com/oum-fbm-viva-lim',
        meetingCode: 'oum-fbm-viva-lim',
        manuscriptTitle: 'Corporate Governance, ESG Disclosures and Cost of Capital Among Bursa Malaysia Listed Entities',
        manuscriptWordCount: 76400,
        turnitinSimilarity: '12% Similarity (Cleared)',
        reportSubmitted: false,
        attachedReports: [
          'PGR09-1_Chairperson_Viva_Report_Draft.pdf (3.0 MB)',
        ],
        // Internal Examiner is ALWAYS listed first as Examiner 1
        assessorReports: [
          const _AssessorPreliminaryReport(
            assessorName: 'Dr. Vighnarajah',
            role: 'Internal Examiner 1 (OUM)',
            institution: 'Open University Malaysia (OUM)',
            formCode: 'PGR09',
            status: 'Preliminary Report Received',
            submissionDate: '20 Nov 2026',
            verdict: 'Category 1: Passed without amendments',
            grade: 'Distinction / Excellent',
            overallScore: 4.8,
            sectionRatings: {
              'Chapter 1 (Introduction)': '4.8 / 5.0 (Exemplary problem statement & corporate context)',
              'Chapter 2 (Literature Review)': '4.7 / 5.0 (Thorough grounding in Agency and Stakeholder theories)',
              'Chapter 3 (Methodology)': '4.8 / 5.0 (Dynamic panel GMM estimation robust)',
              'Chapter 4 (Findings)': '4.9 / 5.0 (Clear empirical econometric tables)',
              'Chapter 5 (Discussion & Recommendations)': '4.7 / 5.0 (Direct policy relevance for Bursa Malaysia & Securities Commission)',
            },
            keyStrengths: 'Outstanding econometric rigor in ESG reporting and financial cost modeling.',
            specificAmendments: 'Minor formatting of regression footnote tables.',
            recommendations: 'Recommend Category 1 pass without amendments.',
            attachedFiles: ['PGR09_Examiner1_Internal_Dr_Vighnarajah.pdf (2.2 MB)'],
          ),
          const _AssessorPreliminaryReport(
            assessorName: 'Prof. Dr. David Wong',
            role: 'External Examiner 2 (UPM)',
            institution: 'Universiti Putra Malaysia (UPM)',
            formCode: 'PGR09',
            status: 'Preliminary Report Received',
            submissionDate: '21 Nov 2026',
            verdict: 'Category 2: Acceptable subject to Minor modifications (3 Months)',
            grade: 'Good',
            overallScore: 4.5,
            sectionRatings: {
              'Chapter 1 (Introduction)': '4.5 / 5.0 (Clear scope on sustainability reporting)',
              'Chapter 2 (Literature Review)': '4.5 / 5.0 (Extensive literature on ESG disclosures)',
              'Chapter 3 (Methodology)': '4.4 / 5.0 (Panel dataset sample size adequate)',
              'Chapter 4 (Findings)': '4.6 / 5.0 (Solid econometric evidence)',
              'Chapter 5 (Discussion & Recommendations)': '4.4 / 5.0 (Practical implications for capital markets)',
            },
            keyStrengths: 'Timely study on ESG mandate compliance and debt cost reduction.',
            specificAmendments: '1. Harmonize Bursa ESG guide references with 2025 updates.\n2. Add sensitivity analysis for SME board.',
            recommendations: 'Recommend Category 2 with 3 months minor modifications.',
            attachedFiles: ['PGR09_Examiner2_External_Prof_Dr_David.pdf (2.5 MB)'],
          ),
          const _AssessorPreliminaryReport(
            assessorName: 'Assoc. Prof. Dr. Ahmad Zabidi',
            role: 'External Examiner 3 (UM)',
            institution: 'Universiti Malaya (UM)',
            formCode: 'PGR09',
            status: 'Preliminary Report Received',
            submissionDate: '22 Nov 2026',
            verdict: 'Category 2: Acceptable subject to Minor modifications (3 Months)',
            grade: 'Good',
            overallScore: 4.4,
            sectionRatings: {
              'Chapter 1 (Introduction)': '4.4 / 5.0 (Sound research motivation)',
              'Chapter 2 (Literature Review)': '4.4 / 5.0 (Comprehensive conceptual mapping)',
              'Chapter 3 (Methodology)': '4.3 / 5.0 (Reliable data sources and validation)',
              'Chapter 4 (Findings)': '4.5 / 5.0 (Detailed regression outputs)',
              'Chapter 5 (Discussion & Recommendations)': '4.4 / 5.0 (Actionable governance recommendations)',
            },
            keyStrengths: 'High relevance to national corporate governance guidelines.',
            specificAmendments: '1. Standardize APA style citations in Chapter 2.\n2. Clarify endogeneity test results in Chapter 4.',
            recommendations: 'Recommend Category 2 with minor modifications within 3 months.',
            attachedFiles: ['PGR09_Examiner3_External_AP_Dr_Ahmad_Zabidi.pdf (2.0 MB)'],
          ),
        ],
      ),
      _ChairedSessionCase(
        id: 'CHAIR-003',
        candidateName: 'Ramesh A/L Surianarayanan',
        candidateId: 'CGS02193629',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management (FBM)',
        sessionType: 'Proposal Defence',
        date: '15 Oct 2026',
        time: '10:00 AM',
        supervisor: 'Dr. Abdul Mutalib bin Mohamed Azim',
        googleMeetUrl: 'https://meet.google.com/oum-cgs-prop3',
        meetingCode: 'oum-cgs-prop3',
        manuscriptTitle: 'Impact of Agile Management Methodologies on FinTech Adoption in Malaysia',
        manuscriptWordCount: 15200,
        turnitinSimilarity: '9% Similarity (Cleared)',
        reportSubmitted: true,
        reportDecision: 'Passed with Minor corrections (up to 3 months)',
        submissionDate: '15 Oct 2026',
        attachedReports: [
          'PGR11-2_Final_Signed_Chairperson_Report.pdf (2.2 MB)',
        ],
        // Internal Assessor listed first as Assessor 1
        assessorReports: [
          const _AssessorPreliminaryReport(
            assessorName: 'Dr. Leong Mei',
            role: 'Internal Assessor 1 (OUM)',
            institution: 'Open University Malaysia (OUM)',
            formCode: 'PGR11-1',
            status: 'Preliminary Report Received',
            submissionDate: '13 Oct 2026',
            verdict: 'Passed with Minor Corrections (3 Months)',
            overallScore: 4.4,
            sectionRatings: {
              'Title of Research Proposal': '4.6 / 5.0',
              'Background & Problem': '4.4 / 5.0',
              'Methodology': '4.3 / 5.0',
            },
            keyStrengths: 'Strong quantitative sampling from regulated FinTech operators.',
            specificAmendments: 'Refine SEM measurement model specifications.',
            recommendations: 'Pass with minor corrections.',
            attachedFiles: ['PGR11-1_Preliminary_Assessor1_Dr_Leong.pdf (1.5 MB)'],
          ),
          const _AssessorPreliminaryReport(
            assessorName: 'Assoc. Prof. Dr. Zahir bin Osman',
            role: 'External Assessor 2 (IIUM)',
            institution: 'International Islamic University Malaysia',
            formCode: 'PGR11-1',
            status: 'Preliminary Report Received',
            submissionDate: '12 Oct 2026',
            verdict: 'Passed with Minor Corrections (3 Months)',
            overallScore: 4.3,
            sectionRatings: {
              'Title of Research Proposal': '4.5 / 5.0',
              'Background & Problem': '4.3 / 5.0',
              'Methodology': '4.2 / 5.0',
            },
            keyStrengths: 'Clear application of Agile governance in financial services.',
            specificAmendments: 'Enhance fintech regulatory framework references.',
            recommendations: 'Pass with minor corrections.',
            attachedFiles: ['PGR11-1_Preliminary_Assessor2_AP_Dr_Zahir.pdf (1.7 MB)'],
          ),
        ],
      ),
    ];
  }

  String get _currentChairpersonDisplayName {
    if (widget.chairpersonName != null && widget.chairpersonName!.isNotEmpty) {
      return widget.chairpersonName!;
    }
    return InstitutionConfig.activeProfile.displayName;
  }

  void _openPreliminaryReportModal(_AssessorPreliminaryReport report, _ChairedSessionCase session) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.12),
      barrierDismissible: false,
      builder: (ctx) => _PreliminaryReportDetailsModal(report: report, session: session),
    );
  }

  void _joinLiveSession(_ChairedSessionCase c) {
    launchWebWindow(c.googleMeetUrl, 'OUM_LIVE_SESSION_${c.meetingCode}', 'width=1280,height=800');

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.12),
      barrierDismissible: false,
      builder: (ctx) => _ChairpersonLiveBoardroomModal(
        sessionCase: c,
        chairpersonName: _currentChairpersonDisplayName,
        onOpenDigitalReport: () {
          Navigator.of(ctx).pop();
          _openReconstructedReportModal(c);
        },
      ),
    );
  }

  void _openReconstructedReportModal(_ChairedSessionCase c) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.12),
      barrierDismissible: false,
      builder: (ctx) => _ReconstructedChairpersonReportModal(
        sessionCase: c,
        chairpersonName: _currentChairpersonDisplayName,
        onSubmit: (decision, notes) {
          setState(() {
            c.reportSubmitted = true;
            c.reportDecision = decision;
            c.submissionDate = DateTime.now().toLocal().toString().split(' ').first;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Official Chairperson Report (${c.sessionType == "Viva Voce" ? "Form PGR09-1" : "Form PGR11-2"}) successfully endorsed and submitted. Digitally deposited into OUMGC & PGC Secretariat records.',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              backgroundColor: OrbitColors.success,
              duration: const Duration(seconds: 4),
            ),
          );
        },
      ),
    );
  }

  Future<void> _previewManuscript(_ChairedSessionCase c) async {
    if (c.sessionType == 'Proposal Defence') {
      final isSazrin = c.candidateId == 'CGS-2026-PROP' || c.candidateName.toLowerCase().contains('sazrin');
      final appId = isSazrin ? 'APP-2026-SAZRIN-PGR12-1' : 'APP-${c.candidateId}-PGR12-1';
      var propFile = ProposalPayloadRepository.getProposalFileForCandidate(
        c.candidateId,
        applicationId: appId,
      );
      if (isSazrin && (propFile.bytes == null || propFile.bytes!.length < 2500)) {
        final loaded = await ProposalPayloadRepository.loadAuthoritativeProposalFromAsset(
          applicationId: appId,
          candidateId: 'CGS-2026-PROP',
        );
        if (loaded != null) {
          propFile = loaded;
        }
      }
      if (!mounted) return;
      Pgr12_1ProposalViewerModal.show(
        context,
        candidateName: c.candidateName,
        candidateId: c.candidateId,
        applicationId: appId,
        programme: c.programme,
        faculty: c.faculty,
        researchTitle: c.manuscriptTitle,
        documentName: propFile.name,
        documentSize: propFile.formattedSize,
        proposalFile: propFile,
        applicationStage: ApplicationStage.readyForPgc,
      );
      return;
    }

    OrbitFilePreviewModal.show(
      context,
      file: OrbitPlatformFile(
        name: 'Thesis_Manuscript_${c.candidateId}.pdf',
        size: 4820480,
        extension: 'pdf',
        bytes: Uint8List(0),
      ),
    );
  }

  void _openChairpersonRescheduleModal(_ChairedSessionCase c) {
    final override = SessionRescheduleHubService.instance.getConfirmedOverride(
      candidateId: c.candidateId,
      candidateName: c.candidateName,
    );
    final supParts = c.supervisor.split('·').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    final mainSup = supParts.isNotEmpty ? supParts.first.split('(').first.trim() : 'Prof. Dr. Ahmad Zaidi';
    final coSup = supParts.length > 1 ? supParts[1].split('(').first.trim() : 'Assoc. Prof. Dr. Noraini Ahmad';

    final parties = <SessionPanelParty>[
      SessionPanelParty(
        name: c.candidateName,
        role: 'Candidate',
        personaId: c.candidateName.toLowerCase().contains('sazrin') ? 'candidate_sazrin' : 'candidate_ahmad',
        email: '${c.candidateName.split(" ").first.toLowerCase()}@oum.edu.my',
      ),
      SessionPanelParty(
        name: mainSup,
        role: 'Main Supervisor',
        personaId: mainSup.toLowerCase().contains('zaidi') ? 'supervisor_ahmad_zaidi' : 'supervisor_hamzah',
        email: 'main.supervisor@oum.edu.my',
      ),
      if (supParts.length > 1)
        SessionPanelParty(
          name: coSup,
          role: 'Co-Supervisor',
          personaId: 'co_supervisor_noraini',
          email: 'co.supervisor@oum.edu.my',
        ),
      for (final rep in c.assessorReports)
        SessionPanelParty(
          name: rep.assessorName,
          role: rep.role.split('(').first.trim(),
          personaId: rep.assessorName.toLowerCase().contains('david')
              ? 'pd_david_wong'
              : 'assessor_zabeda',
          email: '${rep.assessorName.split(" ").last.toLowerCase()}@oum.edu.my',
        ),
      SessionPanelParty(
        name: _currentChairpersonDisplayName,
        role: 'Chairperson',
        personaId: InstitutionConfig.activeProfile.id,
        email: InstitutionConfig.activeProfile.email,
      ),
    ];

    ProposeThreeDatesRescheduleModal.show(
      context,
      candidateId: c.candidateId,
      candidateMatric: c.candidateId,
      candidateName: c.candidateName,
      programme: c.programme,
      faculty: c.faculty,
      sessionType: c.sessionType,
      currentDateText: override?.confirmedDateText ?? c.date,
      currentTimeText: override?.confirmedTimeText ?? c.time,
      googleMeetUrl: override?.googleMeetUrl ?? c.googleMeetUrl,
      requestedByName: _currentChairpersonDisplayName,
      requestedByRole: 'Chairperson',
      involvedParties: parties,
      initialDate1: DateTime(2026, 12, 4),
      initialDate2: DateTime(2026, 12, 8),
      initialDate3: DateTime(2026, 12, 18),
      onSubmitted: (_) => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: SessionRescheduleHubService.instance,
      builder: (context, _) {
        final pendingCases = _chairedCases.where((c) => !c.reportSubmitted).toList();
        final completedCases = _chairedCases.where((c) => c.reportSubmitted).toList();

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildMetricsBar(
                  pendingCount: pendingCases.length,
                  completedCount: completedCases.length,
                ),
                const SizedBox(height: 24),
                _buildTabs(),
                const SizedBox(height: 16),
                if (_selectedTab == 0) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.shield_outlined, color: Color(0xFF1D4ED8), size: 22),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Academic Governance & Conflict of Interest (COI) Integrity Policy',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E40AF)),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Under OUM Academic Degree Regulations (Clause 4.2), any academician appointed as an Assessor or Supervisor is strictly precluded from chairing that examinee\'s session. Chaired sessions shown above are conflict-free appointments formally endorsed post-PGC recommendation & MJPAU statutory confirmation.',
                                style: TextStyle(fontSize: 12, color: Color(0xFF1E3A8A), height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (pendingCases.isEmpty)
                    _buildEmptyState('No pending chaired sessions requiring report submission.')
                  else
                    ...pendingCases.map((c) => _buildSessionCard(c, isPending: true)),
                ] else ...[
                  if (completedCases.isEmpty)
                    _buildEmptyState('No completed and signed reports yet.')
                  else
                    ...completedCases.map((c) => _buildSessionCard(c, isPending: false)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.how_to_reg, color: OrbitColors.blueHorizon, size: 36),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Chairperson Workspace & Deliberation Centre',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(width: 10),
                    const OrbitBadge(label: 'OFFICIAL APPOINTMENT', variant: OrbitBadgeVariant.primary),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Appointed Chairperson: $_currentChairpersonDisplayName • Centre for Graduate Studies (OUMGC)',
                  style: const TextStyle(fontSize: 13, color: OrbitColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsBar({required int pendingCount, required int completedCount}) {
    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            label: 'Assigned Chaired Sessions',
            count: _chairedCases.length.toString(),
            subtext: 'Proposal Defence & Viva Voce Sessions',
            icon: Icons.event_available_rounded,
            color: const Color(0xFF2563EB),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildMetricTile(
            label: 'Pending Digital Reports',
            count: pendingCount.toString(),
            subtext: 'Requires Chairperson submission & signature',
            icon: Icons.pending_actions_rounded,
            color: const Color(0xFFD97706),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildMetricTile(
            label: 'Completed & Transmitted',
            count: completedCount.toString(),
            subtext: 'Transmitted to OUMGC & PGC Secretariat',
            icon: Icons.check_circle_outline_rounded,
            color: const Color(0xFF16A34A),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String count,
    required String subtext,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                const SizedBox(height: 2),
                Text(count, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                Text(subtext, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          _buildTabItem(index: 0, label: 'Active & Upcoming Sessions'),
          const SizedBox(width: 24),
          _buildTabItem(index: 1, label: 'Completed & Signed Reports'),
        ],
      ),
    );
  }

  Widget _buildTabItem({required int index, required String label}) {
    final isSelected = _selectedTab == index;
    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? OrbitColors.blueHorizon : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? OrbitColors.blueHorizon : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(40),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          const Icon(Icons.inbox_rounded, size: 48, color: Color(0xFFCBD5E1)),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(fontSize: 14, color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  Widget _buildSessionCard(_ChairedSessionCase c, {required bool isPending}) {
    final isViva = c.sessionType == 'Viva Voce';
    final typeBadgeColor = isViva ? const Color(0xFFD97706) : const Color(0xFF2563EB);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Header: Type badge, Candidate name & date
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: typeBadgeColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: typeBadgeColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    c.sessionType,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: typeBadgeColor),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            c.candidateName,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '(${c.candidateId})',
                            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${c.programme} • ${c.faculty}',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Builder(
                      builder: (_) {
                        final override = SessionRescheduleHubService.instance.getConfirmedOverride(
                          candidateId: c.candidateId,
                          candidateName: c.candidateName,
                        );
                        final effectiveDate = override?.confirmedDateText ?? c.date;
                        final effectiveTime = override?.confirmedTimeText ?? c.time;
                        return Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded, size: 14, color: Color(0xFF64748B)),
                            const SizedBox(width: 6),
                            Text(
                              '$effectiveDate at $effectiveTime',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                            ),
                            if (override != null) ...[
                              const SizedBox(width: 6),
                              const OrbitBadge(label: 'Rescheduled', variant: OrbitBadgeVariant.success),
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Builder(
                      builder: (_) {
                        final ticket = SessionRescheduleHubService.instance.getLatestTicketForCandidate(
                          candidateId: c.candidateId,
                          candidateName: c.candidateName,
                        );
                        if (ticket != null && ticket.isPending) {
                          return const OrbitBadge(
                            label: 'Reschedule Pending OUMGC AI Match',
                            variant: OrbitBadgeVariant.warning,
                          );
                        }
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: c.reportSubmitted
                                ? const Color(0xFF16A34A).withValues(alpha: 0.1)
                                : const Color(0xFFD97706).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            c.reportSubmitted ? 'Report Submitted & Certified' : 'Pending Chairperson Report',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.reportSubmitted ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Research Title Container
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Research Title: ',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF475569)),
                      ),
                      Expanded(
                        child: Text(
                          '"${c.manuscriptTitle}"',
                          style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0284C7).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Body Word Count: ${c.manuscriptWordCount} words',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF0369A1)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          c.turnitinSimilarity,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF15803D)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Supervisors
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Supervisory Committee: ',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
                ),
                Expanded(
                  child: Text(
                    c.supervisor,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Preliminary Reports List (Internal Assessor is ALWAYS listed first)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.assignment_outlined, size: 16, color: Color(0xFF0F172A)),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Assessor / Examiner Preliminary Reports & Submissions (${c.sessionType == "Viva Voce" ? "Form PGR09" : "Form PGR11-1"}):',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        'Institutional Governance: Internal Assessor/Examiner is designated #1',
                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...c.assessorReports.map(
                    (report) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: report.role.contains('Internal')
                                  ? const Color(0xFF16A34A).withValues(alpha: 0.15)
                                  : const Color(0xFF2563EB).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              report.role.contains('Internal') ? 'INTERNAL #1' : 'EXTERNAL #2',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: report.role.contains('Internal') ? const Color(0xFF15803D) : const Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${report.assessorName} (${report.role} • ${report.institution})',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                                ),
                                Text(
                                  'Status: ${report.status} • Recommended Verdict: ${report.verdict}',
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0284C7),
                              side: const BorderSide(color: Color(0xFF38BDF8)),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            icon: const Icon(Icons.visibility_outlined, size: 14),
                            label: Text(
                              'View Preliminary Report (${report.formCode})',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                            onPressed: () => _openPreliminaryReportModal(report, c),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Pending Reschedule Progress Tracker (Disappears automatically once approved by OUMGC Admin)
            PendingRescheduleTrackerCard(
              candidateId: c.candidateId,
              candidateName: c.candidateName,
              actorName: _currentChairpersonDisplayName,
              actorRole: 'Chairperson',
              compact: true,
            ),

            // Action Buttons: Google Meet + Apply for Reschedule + Review Manuscript + Submit Chairperson Report
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.video_call_rounded, size: 18),
                      label: const Text(
                        'Join Live Session (Google Meet)',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                      ),
                      onPressed: () => _joinLiveSession(c),
                    ),
                    if (!c.reportSubmitted)
                      OutlinedButton.icon(
                        key: ValueKey('chairperson_apply_reschedule_btn_${c.candidateId}'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F2A4A),
                          side: const BorderSide(color: Color(0xFF0F2A4A)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.edit_calendar_outlined, size: 15),
                        label: const Text(
                          'Apply for Reschedule (Propose 3 Dates)',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => _openChairpersonRescheduleModal(c),
                      ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: OrbitColors.blueHorizon,
                        side: const BorderSide(color: OrbitColors.blueHorizon),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.description_outlined, size: 15),
                      label: const Text('Review Manuscript', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      onPressed: () => _previewManuscript(c),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.reportSubmitted ? const Color(0xFF059669) : OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: Icon(c.reportSubmitted ? Icons.check_circle_rounded : Icons.edit_document, size: 15),
                      label: Text(
                        c.reportSubmitted
                            ? 'View Submitted ${isViva ? "PGR09-1" : "PGR11-2"}'
                            : 'Submit ${isViva ? "PGR09-1 (Viva)" : "PGR11-2 (PD)"} Report',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                      onPressed: () => _openReconstructedReportModal(c),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal dialog displaying assessor's preliminary evaluation report (PGR11-1 or PGR09).
///
/// Wrapped in `OrbitFloatingWindowScaffold` with rich text formatting, math tools, and attachments.
class _PreliminaryReportDetailsModal extends StatelessWidget {
  final _AssessorPreliminaryReport report;
  final _ChairedSessionCase session;

  const _PreliminaryReportDetailsModal({required this.report, required this.session});

  @override
  Widget build(BuildContext context) {
    return OrbitFloatingWindowScaffold(
      title: '${report.formCode} Assessor Preliminary Report: ${report.assessorName}',
      subtitle: '${session.sessionType} Candidate: ${session.candidateName} (${session.candidateId})',
      popOutUrl: 'preliminary_report?code=${report.formCode}&assessor=${Uri.encodeComponent(report.assessorName)}',
      initialWidth: 1050,
      initialHeight: 760,
      headerLeading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF2563EB).withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(Icons.rate_review_rounded, color: Color(0xFF60A5FA), size: 16),
      ),
      bottomBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(13)),
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.download_rounded, size: 15),
              label: Text('Download Certified ${report.formCode} (PDF)'),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: OrbitColors.success,
                    content: Text('Downloading certified preliminary report: ${report.formCode}_${report.assessorName.replaceAll(" ", "_")}.pdf'),
                  ),
                );
              },
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section A: Assessor Snapshot
            _buildSectionHeader('SECTION A: ASSESSOR / EXAMINER CREDENTIALS & SUBMISSION'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(report.assessorName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                        Text('${report.role} • ${report.institution}', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                        const SizedBox(height: 4),
                        Text('Submitted on: ${report.submissionDate}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF16A34A).withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('RECOMMENDED VERDICT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF15803D))),
                        const SizedBox(height: 2),
                        Text(report.verdict, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF15803D))),
                        if (report.grade != null)
                          Text('Academic Grade: ${report.grade}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF047857))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Section B: Detailed Rubric Scores
            _buildSectionHeader('SECTION B: EVALUATION CRITERIA & RUBRIC SCORES (${report.formCode})'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: report.sectionRatings.entries.map((e) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(e.key, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                        ),
                        Expanded(
                          flex: 4,
                          child: Text(e.value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0284C7))),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // Section C: Strengths & Specific Amendments with Rich Editor & Formulas
            _buildSectionHeader('SECTION C: DETAILED OBSERVATIONS & REQUIRED AMENDMENTS'),
            const SizedBox(height: 8),
            OrbitRichEditorBox(
              controller: TextEditingController(
                text: 'KEY STRENGTHS:\n${report.keyStrengths}\n\nSPECIFIC AMENDMENTS REQUIRED:\n${report.specificAmendments}\n\nRECOMMENDATIONS:\n${report.recommendations}',
              ),
              label: 'Assessor Formatted Observations & Formula Notes',
              initialAttachments: report.attachedFiles,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        title,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: 0.5),
      ),
    );
  }
}

/// Modal for Join Live Session (Google Meet) & Deliberation Boardroom.
class _ChairpersonLiveBoardroomModal extends StatefulWidget {
  final _ChairedSessionCase sessionCase;
  final String chairpersonName;
  final VoidCallback onOpenDigitalReport;

  const _ChairpersonLiveBoardroomModal({
    required this.sessionCase,
    required this.chairpersonName,
    required this.onOpenDigitalReport,
  });

  @override
  State<_ChairpersonLiveBoardroomModal> createState() => _ChairpersonLiveBoardroomModalState();
}

class _ChairpersonLiveBoardroomModalState extends State<_ChairpersonLiveBoardroomModal> {
  final Map<String, bool> _attendanceMap = {
    'Chairperson': true,
    'Internal Assessor / Examiner (#1)': true,
    'External Assessor / Examiner (#2)': true,
    'Main Supervisor': true,
    'Candidate': true,
  };

  void _copyMeetingLink() {
    Clipboard.setData(ClipboardData(text: widget.sessionCase.googleMeetUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Meeting link copied to clipboard.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.sessionCase;

    return OrbitFloatingWindowScaffold(
      title: 'Chairperson Live Boardroom: ${c.candidateName}',
      subtitle: '${c.sessionType} • Live Deliberation with Google Meet Integration',
      popOutUrl: 'live_boardroom?meeting=${c.meetingCode}',
      initialWidth: 950,
      initialHeight: 700,
      headerLeading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF16A34A).withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(Icons.videocam_rounded, color: Color(0xFF4ADE80), size: 16),
      ),
      bottomBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(13)),
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Dismiss Boardroom'),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              ),
              icon: const Icon(Icons.rate_review_rounded, size: 16),
              label: Text('Open Official Chairperson Report (${c.sessionType == "Viva Voce" ? "PGR09-1" : "PGR11-2"})'),
              onPressed: widget.onOpenDigitalReport,
            ),
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Google Meet Call Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.video_call_rounded, color: Color(0xFF4ADE80), size: 36),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Google Meet Examination Session Active',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Meeting Room: ${c.googleMeetUrl}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF93C5FD)),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text('Relaunch Meet Tab'),
                    onPressed: () => launchWebWindow(c.googleMeetUrl, 'MEET_${c.meetingCode}', 'width=1280,height=800'),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, color: Colors.white70),
                    tooltip: 'Copy Link',
                    onPressed: _copyMeetingLink,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quorum & Attendance Checklist
            const Text(
              'Live Session Quorum & Committee Roll Call:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: _attendanceMap.entries.map((e) {
                  return CheckboxListTile(
                    title: Text(e.key, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      e.key == 'Chairperson'
                          ? widget.chairpersonName
                          : (e.key.contains('#1')
                              ? c.assessorReports.first.assessorName
                              : (e.key.contains('#2') && c.assessorReports.length > 1 ? c.assessorReports[1].assessorName : c.supervisor)),
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                    ),
                    value: e.value,
                    dense: true,
                    activeColor: const Color(0xFF16A34A),
                    onChanged: (v) => setState(() => _attendanceMap[e.key] = v ?? true),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // Timekeeper & Deliberation Flow
            const Text(
              'Session Agenda & Timekeeper Guidance:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildTimeTile('Candidate Presentation', '20 mins', Icons.present_to_all_rounded, const Color(0xFF2563EB)),
                const SizedBox(width: 10),
                _buildTimeTile('Questions & Answers', '40 mins', Icons.forum_rounded, const Color(0xFFD97706)),
                const SizedBox(width: 10),
                _buildTimeTile('Committee Deliberation', '15 mins', Icons.gavel_rounded, const Color(0xFF7C3AED)),
                const SizedBox(width: 10),
                _buildTimeTile('Verdict Announcement', '5 mins', Icons.campaign_rounded, const Color(0xFF16A34A)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeTile(String title, String duration, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(title, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(duration, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
          ],
        ),
      ),
    );
  }
}

/// Official Reconstructed Chairperson Report Modal (Form PGR11-2 for PD & Form PGR09-1 for Viva).
///
/// Fully incorporates:
/// - Exact OUM sections and parts from local docx templates
/// - Full rich text formatting toolbar (TinyMCE) with simple math formula tools
/// - Drag-and-drop file attachments
/// - Internal assessor listed #1 in attendance and reviewer assignments
/// - Floating window scaffold with maximize, minimize, free drag & resize, and 2nd screen pop out
class _ReconstructedChairpersonReportModal extends StatefulWidget {
  final _ChairedSessionCase sessionCase;
  final String chairpersonName;
  final void Function(String decision, String notes) onSubmit;

  const _ReconstructedChairpersonReportModal({
    required this.sessionCase,
    required this.chairpersonName,
    required this.onSubmit,
  });

  @override
  State<_ReconstructedChairpersonReportModal> createState() => _ReconstructedChairpersonReportModalState();
}

class _ReconstructedChairpersonReportModalState extends State<_ReconstructedChairpersonReportModal> {
  late TextEditingController _suggestedTitleController;
  late TextEditingController _reviewerNameController;
  late TextEditingController _submissionDateController;
  bool _signedDeclaration = true;

  // PGR11-2 Controllers
  final TextEditingController _pdTitleFeedbackController = TextEditingController();
  final TextEditingController _pdBackgroundController = TextEditingController();
  final TextEditingController _pdProblemObjectivesController = TextEditingController();
  final TextEditingController _pdSignificanceController = TextEditingController();
  final TextEditingController _pdLitReviewController = TextEditingController();
  final TextEditingController _pdMethodologyController = TextEditingController();
  final TextEditingController _pdRecommendationsController = TextEditingController();
  final TextEditingController _pdNextPresentationController = TextEditingController();

  // PGR09-1 Controllers
  final TextEditingController _vivaCh1Controller = TextEditingController();
  final TextEditingController _vivaCh2Controller = TextEditingController();
  final TextEditingController _vivaCh3Controller = TextEditingController();
  final TextEditingController _vivaCh4Controller = TextEditingController();
  final TextEditingController _vivaCh5Controller = TextEditingController();
  final TextEditingController _vivaOverallController = TextEditingController();

  late String _selectedPdResult;
  late String _selectedVivaVerdict;
  late String _selectedVivaGrade;
  late List<String> _reportAttachments;

  final List<String> _pdResultOptions = [
    'Passed without corrections',
    'Passed with Minor corrections (up to 3 months)',
    'Passed with Major corrections (up to 6 months)',
    'Resubmission (within 12 months)',
    'Fail / Terminate Candidature',
  ];

  final List<String> _vivaVerdictOptions = [
    'Thesis/Dissertation is acceptable without amendments',
    'Thesis/Dissertation is acceptable subject to Minor modifications being made (up to 3 months)',
    'Thesis/Dissertation is acceptable subject to Major modifications being made (up to 6 months)',
    'Thesis requires re-submission and re-viva (within 12 months)',
    'Fail',
  ];

  final List<String> _vivaGradeOptions = [
    'Excellent',
    'Good',
    'Satisfactory',
    'Unsatisfactory',
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.sessionCase;

    _suggestedTitleController = TextEditingController(text: c.manuscriptTitle);
    // Internal assessor is ALWAYS assigned as Reviewer #1
    _reviewerNameController = TextEditingController(
      text: c.assessorReports.isNotEmpty ? '${c.assessorReports.first.assessorName} (${c.assessorReports.first.role})' : 'Assessor Panel',
    );
    _submissionDateController = TextEditingController(text: c.date);
    _reportAttachments = List<String>.from(c.attachedReports);

    _selectedPdResult = _pdResultOptions[1];
    _selectedVivaVerdict = _vivaVerdictOptions[1];
    _selectedVivaGrade = _vivaGradeOptions[1];

    _pdTitleFeedbackController.text =
        'The proposed research title is conceptually sound and demarcates the independent and dependent constructs appropriately.';
    _pdBackgroundController.text =
        'Background of the study is well grounded in Malaysian public sector productivity reforms and post-pandemic civil service governance.';
    _pdProblemObjectivesController.text =
        'The problem statement articulates practical and theoretical gaps clearly. Research questions 1 to 4 align directly with the proposed research objectives.';
    _pdSignificanceController.text =
        'High significance for JPA, public policy practitioners, and institutional theory contributions.';
    _pdLitReviewController.text =
        'Literature review synthesizes JD-R and PSM models thoroughly. Candidate must add recent peer-reviewed indexed studies (2024-2026).';
    _pdMethodologyController.text =
        'Sampling frame across federal ministries requires formal stratified sampling justification and G*Power sample adequacy calculation in Chapter 3.';
    _pdRecommendationsController.text =
        '1. Strengthen sampling frame justification.\n2. Incorporate 2024-2026 indexed empirical articles.\n3. Complete ethical clearance submission with OUMGC.';
    _pdNextPresentationController.text = '(-)';

    _vivaCh1Controller.text =
        'Overall Assessment: Commendable.\nProblem Statement: Clear and logically argued.\nObjectives & Questions: Rigorous.\nDefinitions: Clearly operationalized.';
    _vivaCh2Controller.text =
        'Theoretical Framework: Well conceptualized.\nPast Studies: Comprehensive synthesis of secondary school leadership.\nStructure & Relevance: Fully aligned.';
    _vivaCh3Controller.text =
        'Population & Subject Selection: Appropriate.\nMethodology: Mixed-method explanatory sequential design executed with high rigor.\nValidity: Construct validity confirmed.';
    _vivaCh4Controller.text =
        'Findings: Qualitative themes triangulate effectively with quantitative SEM path coefficients.';
    _vivaCh5Controller.text =
        'Discussion & Recommendations: Thoughtful implications for the Ministry of Education Malaysia.';
    _vivaOverallController.text =
        'Candidate defended doctoral thesis with high composure and deep domain mastery. Recommend Category 2 with 3 months minor modifications.';
  }

  @override
  void dispose() {
    _suggestedTitleController.dispose();
    _reviewerNameController.dispose();
    _submissionDateController.dispose();
    _pdTitleFeedbackController.dispose();
    _pdBackgroundController.dispose();
    _pdProblemObjectivesController.dispose();
    _pdSignificanceController.dispose();
    _pdLitReviewController.dispose();
    _pdMethodologyController.dispose();
    _pdRecommendationsController.dispose();
    _pdNextPresentationController.dispose();
    _vivaCh1Controller.dispose();
    _vivaCh2Controller.dispose();
    _vivaCh3Controller.dispose();
    _vivaCh4Controller.dispose();
    _vivaCh5Controller.dispose();
    _vivaOverallController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!_signedDeclaration) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: OrbitColors.error,
          content: Text('Please verify and check the digital certification declaration.'),
        ),
      );
      return;
    }
    widget.sessionCase.attachedReports = List<String>.from(_reportAttachments);
    final decision = widget.sessionCase.sessionType == 'Viva Voce'
        ? '$_selectedVivaVerdict (Grade: $_selectedVivaGrade)'
        : _selectedPdResult;
    widget.onSubmit(decision, 'Certified by ${widget.chairpersonName}');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.sessionCase;
    final isViva = c.sessionType == 'Viva Voce';

    return OrbitFloatingWindowScaffold(
      title: isViva
          ? 'CHAIRPERSON OFFICIAL REPORT — FORM PGR09-1 (VIVA VOCE)'
          : 'CHAIRPERSON OFFICIAL REPORT — FORM PGR11-2 (PROPOSAL DEFENCE)',
      subtitle: 'Open University Malaysia • Centre for Graduate Studies (OUMGC) • Chaired by: ${widget.chairpersonName}',
      popOutUrl: 'chairperson_report?type=${isViva ? "viva" : "pd"}&id=${c.id}',
      initialWidth: 1120,
      initialHeight: 800,
      headerLeading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF2563EB).withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(Icons.assignment_turned_in_rounded, color: Color(0xFF60A5FA), size: 16),
      ),
      bottomBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(13)),
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.verified_rounded, size: 18),
              label: Text(
                'Endorse & Submit Official Report (${isViva ? "PGR09-1" : "PGR11-2"})',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              onPressed: _handleSubmit,
            ),
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PART A: CANDIDATE & RESEARCH TITLE DETAILS
            _buildSectionTitle('PART A: CANDIDATE & RESEARCH TITLE DETAILS'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Candidate Name', c.candidateName),
                  _buildDetailRow('Matric / Candidate ID', c.candidateId),
                  _buildDetailRow('Degree Programme', c.programme),
                  _buildDetailRow('Faculty / Institute', c.faculty),
                  _buildDetailRow('Examination Type', c.sessionType),
                  _buildDetailRow('Session Date & Mode', '${c.date} at ${c.time} (via GOOGLE MEET)'),
                  _buildDetailRow('Research Title (Original)', c.manuscriptTitle),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(
                        width: 200,
                        child: Text(
                          'Suggested Title (If amended):',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _suggestedTitleController,
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            fillColor: Colors.white,
                            filled: true,
                          ),
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // PART B: EVALUATION FEEDBACK WITH RICH FORMATTING & FORMULAS
            _buildSectionTitle(isViva ? 'PART B: VIVA VOCE CHAPTER-BY-CHAPTER EVALUATION' : 'PART B: PROPOSAL DEFENCE FEEDBACK (FORM PGR11-2)'),
            const SizedBox(height: 4),
            Text(
              isViva
                  ? 'Complete chapter-by-chapter evaluation and recommendations for thesis modifications using rich text formatting and formulas:'
                  : 'Complete official feedback sections for the research proposal according to official Form PGR11-2 with rich formatting and formula tools:',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),

            if (!isViva) ...[
              OrbitRichEditorBox(controller: _pdTitleFeedbackController, label: '1. Title of Research Proposal'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _pdBackgroundController, label: '2. Background of the Study'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _pdProblemObjectivesController, label: '3. Problem Statement, Objectives and Research Questions'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _pdSignificanceController, label: '4. Significance of the Study'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _pdLitReviewController, label: '5. Literature Review and Citations/References'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _pdMethodologyController, label: '6. Research Methodology and Design'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _pdRecommendationsController, label: '7. Specific Recommendations for Improvement'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _pdNextPresentationController, label: '8. Suggestions for Next Presentation (If resubmission is required)'),
            ] else ...[
              OrbitRichEditorBox(controller: _vivaCh1Controller, label: 'Chapter 1: Introduction (Problem, Objectives, Definitions)'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _vivaCh2Controller, label: 'Chapter 2: Literature Review & Theoretical Framework'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _vivaCh3Controller, label: 'Chapter 3: Research Methodology & Instrument Validity'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _vivaCh4Controller, label: 'Chapter 4: Findings, Data Analysis & Statistical Triangulation'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _vivaCh5Controller, label: 'Chapter 5: Discussion, Practical Implications & Future Work'),
              const SizedBox(height: 16),
              OrbitRichEditorBox(controller: _vivaOverallController, label: 'Overall Viva Voce Oral Defence Performance & Deliberation Synthesis'),
            ],

            const SizedBox(height: 24),

            // PART C: RESULTS & AMENDMENT ENDORSEMENT
            _buildSectionTitle('PART C: COMMITTEE DELIBERATION RESULT & ENDORSEMENT'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isViva) ...[
                    const Text('Official Proposal Defence Result (Select one):', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    ..._pdResultOptions.map((opt) => RadioListTile<String>(
                          value: opt,
                          groupValue: _selectedPdResult,
                          dense: true,
                          title: Text(opt, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          onChanged: (val) => setState(() => _selectedPdResult = val ?? opt),
                        )),
                  ] else ...[
                    const Text('Official Viva Voce Result (Select one):', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    ..._vivaVerdictOptions.map((opt) => RadioListTile<String>(
                          value: opt,
                          groupValue: _selectedVivaVerdict,
                          dense: true,
                          title: Text(opt, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          onChanged: (val) => setState(() => _selectedVivaVerdict = val ?? opt),
                        )),
                    const Divider(height: 20),
                    const Text('Candidate Academic Grading (Official scale):', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      children: _vivaGradeOptions.map((grd) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Radio<String>(
                                value: grd,
                                groupValue: _selectedVivaGrade,
                                onChanged: (val) => setState(() => _selectedVivaGrade = val ?? grd),
                              ),
                              Text(grd, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                            ],
                          )).toList(),
                    ),
                  ],
                  const Divider(height: 24),
                  Row(
                    children: [
                      const Text(
                        'Designated Reviewer for Amendments (PGR11-3 / PGR09-2 Verification):',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1E3A8A)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _reviewerNameController,
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            fillColor: Colors.white,
                            filled: true,
                          ),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // PART D: COMMITTEE CERTIFICATION & ATTENDANCE SIGN-OFF
            _buildSectionTitle('PART D: COMMITTEE CERTIFICATION & ATTENDANCE SIGN-OFF'),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'We certify that the report attached is agreed upon during the ${c.sessionType} Committee Meeting for the above student on ${c.date}, via GOOGLE MEET.',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF1E3A8A)),
                  ),
                  const SizedBox(height: 12),

                  // Official Attendance Table (Internal Assessor/Examiner is ALWAYS #1)
                  Table(
                    border: TableBorder.all(color: const Color(0xFFCBD5E1)),
                    columnWidths: const {
                      0: FlexColumnWidth(2.0),
                      1: FlexColumnWidth(3.2),
                      2: FlexColumnWidth(2.2),
                    },
                    children: [
                      const TableRow(
                        decoration: BoxDecoration(color: Color(0xFFE2E8F0)),
                        children: [
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Membership Role', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Academic Name & Affiliation', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Session Attendance & Verification', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                      TableRow(
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Chairperson', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text('${widget.chairpersonName} (OUMGC)', style: const TextStyle(fontSize: 12)),
                          ),
                          const Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('via GOOGLE MEET (Certified)', style: TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                      TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              'Assessor / Examiner 1 (Internal #1)',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF15803D)),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              c.assessorReports.isNotEmpty ? '${c.assessorReports.first.assessorName} (${c.assessorReports.first.institution})' : 'Internal Assessor',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('via GOOGLE MEET (Verified)', style: TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                      if (c.assessorReports.length > 1)
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                'Assessor / Examiner 2 (External #2)',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF1D4ED8)),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text('${c.assessorReports[1].assessorName} (${c.assessorReports[1].institution})', style: const TextStyle(fontSize: 12)),
                            ),
                            const Padding(
                              padding: EdgeInsets.all(8),
                              child: Text('via GOOGLE MEET (Verified)', style: TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      if (c.assessorReports.length > 2)
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                'Examiner 3 (External #3)',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF1D4ED8)),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text('${c.assessorReports[2].assessorName} (${c.assessorReports[2].institution})', style: const TextStyle(fontSize: 12)),
                            ),
                            const Padding(
                              padding: EdgeInsets.all(8),
                              child: Text('via GOOGLE MEET (Verified)', style: TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      TableRow(
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Invitation: Supervisory Committee', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(c.supervisor, style: const TextStyle(fontSize: 12)),
                          ),
                          const Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('via GOOGLE MEET (Attended)', style: TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Digital Sign-Off
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _signedDeclaration,
                          onChanged: (v) => setState(() => _signedDeclaration = v ?? true),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Digital Signature: Certified and signed by Chairperson ${widget.chairpersonName} on ${DateTime.now().toLocal().toString().split(" ").first}. Official copy automatically deposited into Candidate Vault, OUMGC Records, and PGC Master Paper.',
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF166534), fontWeight: FontWeight.w700),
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
    );
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1E3A8A).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        title,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: Color(0xFF1E3A8A), letterSpacing: 0.5),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 200,
            child: Text(
              '$label:',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
            ),
          ),
        ],
      ),
    );
  }
}

