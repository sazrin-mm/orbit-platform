import '../../auth/doctoral_workspace.dart';
import 'package:flutter/material.dart';
import '../../supervision/views/widgets/synthetic_supervision_panel.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/models/application_models.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../../supervision/models/academic_report_forms.dart';
import '../models/candidate_models.dart';
import 'widgets/daily_inspiration_card.dart';
import 'widgets/pgr01_submission_modal.dart';
import 'widgets/pgr02_submission_modal.dart';
import 'widgets/pgr12_1_submission_modal.dart';
import 'widgets/pgr12_2_submission_modal.dart';
import 'widgets/progress_update_modal.dart';
import 'widgets/supervisor_details_modal.dart';
import 'widgets/title_change_modal.dart';
import '../../../canonical/services/session_reschedule_hub_service.dart';
import '../../../shared/widgets/session_reschedule_modals.dart';

/// Authoritative Candidate Portal for ORBIT V1.
///
/// Refactored to represent Candidate 360 ("MY CANDIDATURE" / "MY RESEARCH JOURNEY"):
/// 1. Candidate / Candidature Summary (Photo, Identity, Approved Title, Committee, Title Change action)
/// 2. My Next Action (Stage-Aware: Apply for Proposal Defence PGR12-1 for Ahmad Razak)
/// 3. My Applications & Submissions (Active in-flight priority, historical drill-down)
/// 4. Upcoming / Confirmed Session (OUMGC established session info or clean placeholder)
/// 5. Research Journey Milestones (Core academic lifecycle progression)
/// 6. Supervisory Committee Details ([View Supervisor Details])
/// 7. Recent Announcements ([View All] -> Resources)
class CandidatePortalView extends StatefulWidget {
  const CandidatePortalView({
    super.key,
    required this.viewModel,
    this.syntheticSupervision,
    this.candidateId = 'CGS-2023-8819',
    this.candidateName = 'Ahmad Razak Bin Ismail',
    this.candidateEmail = 'ahmad.razak@oum.edu.my',
    this.programme = 'Doctor of Philosophy (Education)',
    this.faculty = 'Faculty of Education',
    this.intake = 'May 2023 (Semester 7)',
    this.confirmedSessionDate,
    this.confirmedSessionTime,
    this.confirmedSessionMeetUrl,
    this.correctionDueDate,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final SyntheticSupervisionSession? syntheticSupervision;
  final String candidateId;
  final String candidateName;
  final String candidateEmail;
  final String programme;
  final String faculty;
  final String intake;
  final String? confirmedSessionDate;
  final String? confirmedSessionTime;
  final String? confirmedSessionMeetUrl;
  final String? correctionDueDate;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<CandidatePortalView> createState() => _CandidatePortalViewState();
}

class _CandidatePortalViewState extends State<CandidatePortalView> {
  late String _currentResearchTitle;
  List<AcademicSupervisor> _supervisors = const [];

  List<AcademicSupervisor> get _effectiveSupervisors {
    if (_isSazrin) {
      final hasZaidi = _supervisors.any((s) => s.name.contains('Zaidi'));
      final hasZabeda = _supervisors.any((s) => s.name.contains('Zabeda'));
      if (hasZaidi && hasZabeda) return _supervisors;
      return [
        if (hasZaidi)
          _supervisors.firstWhere((s) => s.name.contains('Zaidi'))
        else
          const AcademicSupervisor(
            name: 'Prof. Dr. Ahmad Zaidi',
            canonicalAcademicId: 'supervisor_ahmad_zaidi',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM Academic',
            institutionName: 'Open University Malaysia',
            email: 'ahmad_zaidi@oum.edu.my',
            qualification: 'PhD in Human Resource Management',
            expertiseKeywords: [
              'Human Resource Management',
              'Job Performance',
              'Public Sector',
              'Organisational Behaviour'
            ],
            mainSupervisionCount: 5,
            coSupervisionCount: 2,
            hasFullCv: true,
            cvDocumentUrl: 'CV_Prof_Ahmad_Zaidi.pdf',
            coiStatus: 'COI Declaration Complete',
            coiDeclarationCleared: true,
            isExternalEligible: false,
          ),
        const AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          canonicalAcademicId: 'assessor_zabeda',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM Academic',
          institutionName: 'Open University Malaysia',
          email: 'zabeda@oum.edu.my',
          qualification: 'PhD in Management (UKM)',
          expertiseKeywords: [
            'Strategic Management',
            'Public Sector Governance',
            'Organizational Leadership'
          ],
          mainSupervisionCount: 2,
          coSupervisionCount: 4,
          hasFullCv: true,
          cvDocumentUrl: 'CV_AssocProf_Zabeda.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: false,
        ),
      ];
    }
    if (_isAhmadRazak) {
      final hasHamzah = _supervisors.any((s) => s.name.contains('Hamzah'));
      final hasNoraini = _supervisors.any((s) => s.name.contains('Noraini'));
      if (hasHamzah && hasNoraini) return _supervisors;
      return [
        if (hasHamzah)
          _supervisors.firstWhere((s) => s.name.contains('Hamzah'))
        else
          const AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            canonicalAcademicId: 'supervisor_hamzah',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Educational Leadership (UM)',
            expertiseKeywords: ['Educational Leadership', 'Teacher Competency', 'Digital Pedagogy'],
            mainSupervisionCount: 3,
            coSupervisionCount: 1,
            hasFullCv: true,
            cvDocumentUrl: 'CV_Prof_Hamzah_Ibrahim.pdf',
            coiStatus: 'COI Declaration Complete',
            coiDeclarationCleared: true,
            isExternalEligible: true,
          ),
        const AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Noraini Ahmad',
          canonicalAcademicId: 'co_supervisor_noraini',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'noraini.ahmad@oum.edu.my',
          qualification: 'PhD in Curriculum and Instruction (UKM)',
          expertiseKeywords: ['Curriculum Design', 'Instructional Technology', 'Teacher Training'],
          mainSupervisionCount: 2,
          coSupervisionCount: 4,
          hasFullCv: true,
          cvDocumentUrl: 'CV_AssocProf_Noraini_Ahmad.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: true,
        ),
      ];
    }
    return _supervisors;
  }
  late String _currentStage;
  late String _currentSemester;

  CandidateLifecycleStage get _lifecycleStage {
    return widget.viewModel.resolveCandidateLifecycleStage(
      widget.candidateId,
      supervisors: _supervisors.isNotEmpty ? _supervisors : null,
    );
  }

  bool get _isProposalDefencePassed {
    final stage = _lifecycleStage;
    return stage == CandidateLifecycleStage.thesisVivaPreparation ||
        stage == CandidateLifecycleStage.vivaInFlight ||
        stage == CandidateLifecycleStage.vivaScheduled ||
        stage == CandidateLifecycleStage.postVivaCorrection ||
        stage == CandidateLifecycleStage.completed;
  }

  bool get _isPreResearch =>
      _lifecycleStage == CandidateLifecycleStage.preResearch;

  String? get _confirmedSessionDate => widget.confirmedSessionDate;
  String? get _confirmedSessionTime => widget.confirmedSessionTime;
  String? get _confirmedSessionMeetUrl => widget.confirmedSessionMeetUrl;
  String? get _correctionDueDate => widget.correctionDueDate;

  bool get _isSazrin =>
      widget.candidateId == 'CGS-2026-PROP' ||
      widget.candidateId == 'candidate_sazrin' ||
      widget.candidateId == 'CAND-SAZRIN-MOHD' ||
      widget.candidateName.toLowerCase().contains('sazrin');

  bool get _isAhmadRazak =>
      widget.candidateId == 'CGS-2023-8819' ||
      widget.candidateId == 'CGS-2021-4412' ||
      widget.candidateId == 'candidate_ahmad' ||
      widget.candidateName.toLowerCase().contains('ahmad razak');

  @override
  void initState() {
    super.initState();
    _initCandidateState();
  }

  @override
  void didUpdateWidget(covariant CandidatePortalView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.candidateId != widget.candidateId ||
        oldWidget.candidateName != widget.candidateName ||
        oldWidget.programme != widget.programme) {
      _initCandidateState();
    }
  }

  void _initCandidateState() {
    final isSazrin = widget.candidateId == 'CGS-2026-PROP' ||
        widget.candidateId == 'candidate_sazrin' ||
        widget.candidateId == 'CAND-SAZRIN-MOHD' ||
        widget.candidateName.toLowerCase().contains('sazrin');
    if (isSazrin) {
      _currentResearchTitle =
          'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA';
      _currentStage = 'Proposal Development Stage';
      _currentSemester = 'Semester 2';
      _supervisors = const [
        AcademicSupervisor(
          name: 'Prof. Dr. Ahmad Zaidi',
          canonicalAcademicId: 'supervisor_ahmad_zaidi',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM Academic',
          institutionName: 'Open University Malaysia',
          email: 'ahmad_zaidi@oum.edu.my',
          qualification: 'PhD in Human Resource Management',
          expertiseKeywords: [
            'Human Resource Management',
            'Job Performance',
            'Public Sector',
            'Organisational Behaviour'
          ],
          mainSupervisionCount: 5,
          coSupervisionCount: 2,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Ahmad_Zaidi.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: false,
        ),
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          canonicalAcademicId: 'assessor_zabeda',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM Academic',
          institutionName: 'Open University Malaysia',
          email: 'zabeda@oum.edu.my',
          qualification: 'PhD in Management (UKM)',
          expertiseKeywords: [
            'Strategic Management',
            'Public Sector Governance',
            'Organizational Leadership'
          ],
          mainSupervisionCount: 2,
          coSupervisionCount: 4,
          hasFullCv: true,
          cvDocumentUrl: 'CV_AssocProf_Zabeda.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: false,
        ),
      ];
      return;
    }

    final stage = _lifecycleStage;
    if (stage == CandidateLifecycleStage.preResearch) {
      _currentResearchTitle =
          'An Investigation into Self-Directed Learning Frameworks in Malaysian Online Distance Education';
      _supervisors = const [];
      _currentStage = 'Supervisor Nomination / Pre-Research Stage';
      _currentSemester = 'Semester 1';
    } else if (stage == CandidateLifecycleStage.thesisVivaPreparation ||
        stage == CandidateLifecycleStage.vivaInFlight ||
        stage == CandidateLifecycleStage.vivaScheduled ||
        stage == CandidateLifecycleStage.postVivaCorrection) {
      _currentResearchTitle =
          'AI-Driven Adaptive Learning in Malaysian Higher Education';
      _currentStage = 'Thesis Examination & Viva Voce (PGR12-2)';
      _currentSemester = 'Semester 10';
      _supervisors = const [
        AcademicSupervisor(
          name: 'Prof. Dr. Hamzah Ibrahim',
          canonicalAcademicId: 'supervisor_hamzah',
          role: 'Main Supervisor',
          affiliation: 'External',
          qualification: 'PhD in Educational Leadership',
          mainSupervisionCount: 4,
          coSupervisionCount: 1,
          hasFullCv: true,
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Noraini Ahmad',
          canonicalAcademicId: 'co_supervisor_noraini',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'noraini.ahmad@oum.edu.my',
          qualification: 'PhD in Curriculum & Instruction',
          mainSupervisionCount: 2,
          coSupervisionCount: 3,
          hasFullCv: true,
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ];
    } else {
      _currentResearchTitle =
          'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms';
      _currentStage = 'Proposal Stage';
      _currentSemester = 'Semester 3';
      _supervisors = const [
        AcademicSupervisor(
          name: 'Prof. Dr. Hamzah Ibrahim',
          canonicalAcademicId: 'supervisor_hamzah',
          role: 'Main Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'hamzah.ibrahim@oum.edu.my',
          qualification: 'PhD in Educational Leadership (UM)',
          expertiseKeywords: ['Educational Leadership', 'Digital Pedagogy'],
          mainSupervisionCount: 3,
          coSupervisionCount: 1,
          hasFullCv: true,
          cvDocumentUrl: 'CV_Prof_Hamzah_Ibrahim.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
        AcademicSupervisor(
          name: 'Assoc. Prof. Dr. Noraini Ahmad',
          canonicalAcademicId: 'co_supervisor_noraini',
          role: 'Co-Supervisor',
          affiliation: 'Internal OUM',
          institutionName: 'Open University Malaysia',
          email: 'noraini.ahmad@oum.edu.my',
          qualification: 'PhD in Curriculum & Instruction (UKM)',
          expertiseKeywords: ['Curriculum Design', 'Quantitative Methods'],
          mainSupervisionCount: 2,
          coSupervisionCount: 3,
          hasFullCv: true,
          cvDocumentUrl: 'CV_AssocProf_Noraini.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
        ),
      ];
    }
  }

  void _openPgr01Modal() {
    Pgr01SubmissionModal.show(
      context,
      viewModel: widget.viewModel,
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      candidateEmail: widget.candidateEmail,
      programme: widget.programme,
      faculty: widget.faculty,
      initialTitle: _currentResearchTitle,
    );
  }

  void _openPgr02Modal() {
    Pgr02SubmissionModal.show(
      context,
      viewModel: widget.viewModel,
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      candidateEmail: widget.candidateEmail,
      programme: widget.programme,
      faculty: widget.faculty,
      currentTitle: _currentResearchTitle,
      currentSupervisors: _supervisors,
    );
  }

  void _openProgressUpdateModal() {
    final effectiveCandId = _isSazrin ? 'CGS-2026-PROP' : (_isAhmadRazak ? 'CGS-2023-8819' : widget.candidateId);
    final progress = ResearchWritingProgress.progressForCandidate(effectiveCandId);
    ProgressUpdateModal.show(
      context,
      currentProgress: progress,
      onProgressUpdated: (_) => setState(() {}),
    );
  }

  void _openPgr12_1Modal({String? applicationId, bool? isReadOnly, int? resubmissionVersion}) {
    final isSazrin = _isSazrin;
    final isAhmad = _isAhmadRazak;
    final effectiveCandId = isSazrin
        ? 'CGS-2026-PROP'
        : isAhmad
            ? 'CGS-2023-8819'
            : widget.candidateId;
    final effectiveAppId = applicationId ??
        (isSazrin
            ? widget.viewModel.applications
                .where((a) =>
                    (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1') &&
                    a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
                    (resubmissionVersion != null && resubmissionVersion > 1
                        ? a.resubmissionVersion == resubmissionVersion
                        : !a.isReturnedResubmission))
                .firstOrNull
                ?.id
            : isAhmad
                ? widget.viewModel.applications
                    .where((a) =>
                        (a.candidateId == 'CGS-2023-8819' || a.id == 'APP-2026-AHMAD-PGR12-1') &&
                        a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
                        (resubmissionVersion != null && resubmissionVersion > 1
                            ? a.resubmissionVersion == resubmissionVersion
                            : !a.isReturnedResubmission))
                    .firstOrNull
                    ?.id
                : null);
    final candidateReadOnly = isReadOnly ??
        widget.viewModel.isPgr12_1CandidateReadOnly(
          effectiveCandId,
          applicationId: effectiveAppId,
        );

    // Business rule: Candidate proposal writing progress must be 100% before initiating PGR12-1
    // (No supervisor endorsement required prior to candidate submission)
    if (!candidateReadOnly) {
      final writingProgress = ResearchWritingProgress.progressForCandidate(effectiveCandId);
      if (writingProgress.progressPercent < 100) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.lock_clock_outlined, color: Color(0xFFD97706)),
                SizedBox(width: 8),
                Text('PGR12-1 Application Restricted', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            content: Text(
              'Application for Form PGR12-1 Proposal Defence is restricted until research proposal writing progress is completed to 100% across Chapters 1–3 and formatting.\n\nYour current reported progress is ${writingProgress.progressPercent}%.\n\nPlease update your proposal writing progress to 100% to proceed. (Supervisor endorsement of progress is not required prior to candidate submission; supervisor verification will be conducted when evaluating Form PGR12-1).',
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _openProgressUpdateModal();
                },
                icon: const Icon(Icons.edit_note_rounded, size: 16),
                label: const Text('Update Progress to 100% Now'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
        return;
      }
    }
    Pgr121SubmissionModal.show(
      context,
      viewModel: widget.viewModel,
      candidateId: effectiveCandId,
      candidateName: widget.candidateName,
      candidateEmail: widget.candidateEmail,
      programme: widget.programme,
      faculty: widget.faculty,
      researchTitle: _currentResearchTitle,
      supervisors: _effectiveSupervisors,
      isReadOnly: candidateReadOnly,
      resubmissionVersion: resubmissionVersion ?? 1,
      applicationId: effectiveAppId,
    );
  }

  void _openPgr12_2Modal() {
    Pgr122SubmissionModal.show(
      context,
      viewModel: widget.viewModel,
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      candidateEmail: widget.candidateEmail,
      programme: widget.programme,
      faculty: widget.faculty,
      thesisTitle: _currentResearchTitle,
      supervisors: _supervisors,
      isProposalDefenceCompleted: _isProposalDefencePassed,
    );
  }

  void _openTitleChangeModal() {
    TitleChangeModal.show(
      context,
      viewModel: widget.viewModel,
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      currentApprovedTitle: _currentResearchTitle,
      onTitleSubmitted: (newTitle) {
        // Workflow record created without immediately overwriting authoritative approved title
        setState(() {});
      },
    );
  }

  void _openSupervisorDetailsModal() {
    SupervisorDetailsModal.show(
      context,
      supervisors: _effectiveSupervisors,
      candidateName: widget.candidateName,
      candidateId: widget.candidateId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final verified = DoctoralWorkspaceScope.maybeOf(context);
    if (verified != null) return DoctoralWorkspaceRecords(scope: verified);
    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.viewModel,
        SessionRescheduleHubService.instance,
      ]),
      builder: (context, _) {
        final isSazrin = _isSazrin;
        final isAhmad = _isAhmadRazak;
        final effectiveCandId = isSazrin
            ? 'CGS-2026-PROP'
            : isAhmad
                ? 'CGS-2023-8819'
                : widget.candidateId;
        final candidateApps = widget.viewModel.getApplicationsForCandidate(effectiveCandId);

        // Resolve active in-flight application:
        // A historical application (approved/rejected) or completed PGR01 when supervisors
        // are already appointed does not drive the candidate's active next action.
        ApplicationCase? activeApp;
        if (isSazrin) {
          final rev = widget.viewModel.applications.where((a) =>
              (a.candidateId == 'CGS-2026-PROP' ||
               a.candidateId == 'candidate_sazrin' ||
               a.candidateId == 'CAND-SAZRIN-MOHD' ||
               a.id.contains('SAZRIN')) &&
              a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
              a.isReturnedResubmission &&
              a.resubmissionVersion >= 2).firstOrNull;
          activeApp = rev ?? widget.viewModel.applications.where((a) =>
              (a.candidateId == 'CGS-2026-PROP' ||
               a.candidateId == 'candidate_sazrin' ||
               a.candidateId == 'CAND-SAZRIN-MOHD' ||
               a.id == 'APP-2026-SAZRIN-PGR12-1') &&
              a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
              !a.isReturnedResubmission).firstOrNull;
          if (activeApp != null && !candidateApps.any((a) => a.id == activeApp!.id)) {
            candidateApps.add(activeApp);
          }
        } else {
          for (final app in candidateApps) {
            if (app.stage == ApplicationStage.approved || app.stage == ApplicationStage.rejected) {
              continue;
            }
            if (_supervisors.isNotEmpty && app.applicationType == ApplicationType.pgr01Nomination) {
              continue;
            }
            activeApp = app;
            break;
          }
        }

        // Title and supervisors synchronization from active case if present
        if (activeApp != null) {
          if (activeApp.titleControl.activeTitle.isNotEmpty) {
            _currentResearchTitle = activeApp.titleControl.activeTitle;
          }
          if (activeApp.supervisors.isNotEmpty) {
            _supervisors = List<AcademicSupervisor>.from(activeApp.supervisors);
          }
        }

        if (_isSazrin && !_supervisors.any((s) => s.name.contains('Zabeda'))) {
          _supervisors = [
            if (_supervisors.isNotEmpty) _supervisors.first,
            const AcademicSupervisor(
              name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
              canonicalAcademicId: 'assessor_zabeda',
              role: 'Co-Supervisor',
              affiliation: 'Internal OUM Academic',
              institutionName: 'Open University Malaysia',
              email: 'zabeda@oum.edu.my',
              qualification: 'PhD in Management (UKM)',
              expertiseKeywords: [
                'Strategic Management',
                'Public Sector Governance',
                'Organizational Leadership'
              ],
              mainSupervisionCount: 2,
              coSupervisionCount: 4,
              hasFullCv: true,
              cvDocumentUrl: 'CV_AssocProf_Zabeda.pdf',
              coiStatus: 'COI Declaration Complete',
              coiDeclarationCleared: true,
              isExternalEligible: false,
            ),
          ];
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 960;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Top Candidature Summary & Daily Inspiration Header
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 7,
                          child: _buildCandidatureSummaryCard(isWide),
                        ),
                        const SizedBox(width: OrbitSpacing.lg),
                        Expanded(
                          flex: 3,
                          child: DailyInspirationCard(
                            key: const Key('daily-inspiration-card'),
                            candidateId: widget.candidateId,
                            candidateStage: _currentStage,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _buildCandidatureSummaryCard(isWide),
                    const SizedBox(height: OrbitSpacing.md),
                    DailyInspirationCard(
                      key: const Key('daily-inspiration-card'),
                      candidateId: widget.candidateId,
                      candidateStage: _currentStage,
                    ),
                  ],

                  const SizedBox(height: OrbitSpacing.lg),

                  // 2. Stage-Aware Research Writing Progress (PGR03)
                  _buildWritingProgressCard(isWide),

                  const SizedBox(height: OrbitSpacing.lg),

                  // 3. My Next Action Banner (Stage-Aware Gating)
                  _buildNextActionCard(activeApp, isWide),

                  const SizedBox(height: OrbitSpacing.lg),

                  // 4. Main Operational Sections (Split on wide screens)
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildApplicationsOverviewCard(candidateApps, activeApp),
                              const SizedBox(height: OrbitSpacing.lg),
                              _buildCandidatureTimelineCard(candidateApps),
                            ],
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.lg),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildCandidateCalendarCard(),
                              const SizedBox(height: OrbitSpacing.lg),
                              _buildConfirmedDatesCard(),
                              const SizedBox(height: OrbitSpacing.lg),
                              _buildSupervisoryCommitteeCard(),
                              const SizedBox(height: OrbitSpacing.lg),
                              _buildRecentAnnouncementsCard(),
                              const SizedBox(height: OrbitSpacing.lg),
                              _buildQuickFormsCard(),
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _buildApplicationsOverviewCard(candidateApps, activeApp),
                    const SizedBox(height: OrbitSpacing.lg),
                    _buildCandidateCalendarCard(),
                    const SizedBox(height: OrbitSpacing.lg),
                    _buildConfirmedDatesCard(),
                    const SizedBox(height: OrbitSpacing.lg),
                    _buildSupervisoryCommitteeCard(),
                    const SizedBox(height: OrbitSpacing.lg),
                    _buildRecentAnnouncementsCard(),
                    const SizedBox(height: OrbitSpacing.lg),
                    _buildCandidatureTimelineCard(candidateApps),
                    const SizedBox(height: OrbitSpacing.lg),
                    _buildQuickFormsCard(),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// 1. Candidature Summary Card (Candidate 360 Header)
  Widget _buildCandidatureSummaryCard(bool isWide) {
    return OrbitCard(
      key: const Key('candidate-summary-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: OrbitColors.primaryGradient,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                ),
                alignment: Alignment.center,
                child: Text(
                  widget.candidateName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.candidateName,
                            style: OrbitTypography.pageTitle(color: OrbitColors.textPrimary).copyWith(fontSize: 20),
                          ),
                        ),
                        const OrbitBadge(label: 'Doctoral Candidate', variant: OrbitBadgeVariant.primary),
                        if (_isSazrin) ...[
                          const SizedBox(width: OrbitSpacing.sm),
                          OutlinedButton.icon(
                            key: const ValueKey('reset_sazrin_pgr12_1_simulation_button'),
                            onPressed: () {
                              widget.viewModel.resetSazrinPgr12_1Simulation();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Sazrin PGR12-1 Simulation Reset successfully.'),
                                  backgroundColor: OrbitColors.success,
                                ),
                              );
                            },
                            icon: const Icon(Icons.restart_alt, size: 14, color: OrbitColors.primary),
                            label: const Text('Reset Simulation', style: TextStyle(fontSize: 12, color: OrbitColors.primary)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              side: const BorderSide(color: OrbitColors.primary),
                            ),
                          ),
                        ] else if (_isAhmadRazak) ...[
                          const SizedBox(width: OrbitSpacing.sm),
                          OutlinedButton.icon(
                            key: const ValueKey('reset_ahmad_razak_pgr12_1_simulation_button'),
                            onPressed: () {
                              widget.viewModel.resetAhmadRazakPgr12_1Simulation();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Ahmad Razak PGR12-1 Simulation Reset successfully.'),
                                  backgroundColor: OrbitColors.success,
                                ),
                              );
                            },
                            icon: const Icon(Icons.restart_alt, size: 14, color: OrbitColors.primary),
                            label: const Text('Reset Simulation', style: TextStyle(fontSize: 12, color: OrbitColors.primary)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              side: const BorderSide(color: OrbitColors.primary),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.candidateId} · ${widget.programme} · ${widget.faculty}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: OrbitSpacing.md),
            child: Divider(color: OrbitColors.border),
          ),

          // Metadata Grid
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              _buildMetaItem('Intake / Cohort', widget.intake, Icons.calendar_today_outlined),
              _buildMetaItem('Current Semester', _currentSemester, Icons.school_outlined),
              _buildMetaItem('Current Research Stage', _currentStage, Icons.timeline_outlined),
              _buildMetaItem('Candidature Status', _supervisors.isEmpty ? 'Pre-Research Candidate' : 'Active Doctoral Candidate', Icons.check_circle_outline_rounded),
              _buildMetaItem(
                'Main Supervisor',
                _supervisors.isNotEmpty ? _supervisors.first.name : 'Not Yet Appointed',
                Icons.supervisor_account_outlined,
              ),
              _buildMetaItem(
                'Co-Supervisor(s)',
                _supervisors.length > 1 ? _supervisors.skip(1).map((s) => s.name).join(', ') : 'None',
                Icons.people_outline,
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Research Title Box (Proposed vs Approved)
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.menu_book_outlined, size: 20, color: OrbitColors.blueHorizon),
                const SizedBox(width: 10),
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
                            (_isPreResearch || _supervisors.isEmpty)
                                ? 'PROPOSED RESEARCH TITLE'
                                : 'CURRENT APPROVED RESEARCH TITLE',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: OrbitColors.textMuted,
                              letterSpacing: 0.5,
                            ),
                          ),
                          if (!_isPreResearch && _supervisors.isNotEmpty)
                            const OrbitBadge(label: 'Authoritative', variant: OrbitBadgeVariant.success),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _currentResearchTitle,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: OrbitColors.textPrimary,
                          height: 1.3,
                        ),
                      ),
                      if (!_isPreResearch && _supervisors.isNotEmpty) ...[
                        const SizedBox(height: OrbitSpacing.sm),
                        OutlinedButton.icon(
                          onPressed: _openTitleChangeModal,
                          icon: const Icon(Icons.edit_note_rounded, size: 16),
                          label: const Text('Apply for Title Change'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: OrbitColors.blueHorizon,
                            side: const BorderSide(color: OrbitColors.border),
                          ),
                        ),
                      ],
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

  Widget _buildMetaItem(String label, String value, IconData icon) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: OrbitColors.blueHorizon),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
              Text(
                value,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 2. Stage-Aware Research Writing Progress Card (PGR03)
  Widget _buildWritingProgressCard(bool isWide) {
    if (_supervisors.isEmpty) {
      return OrbitCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                  ),
                  child: const Icon(Icons.school_outlined, size: 18, color: OrbitColors.blueHorizon),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PRE-RESEARCH STAGE — SUPERVISOR NOMINATION REQUIRED (PGR01)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: OrbitColors.blueHorizon,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'Doctoral Lifecycle Initiation · Appointed supervisory committee required prior to PGR03 progress tracking',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const OrbitBadge(
                  label: 'PGR01 Required',
                  variant: OrbitBadgeVariant.warning,
                ),
              ],
            ),
            const SizedBox(height: OrbitSpacing.md),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: const LinearProgressIndicator(
                      value: 0.0,
                      minHeight: 10,
                      backgroundColor: OrbitColors.border,
                      valueColor: AlwaysStoppedAnimation<Color>(OrbitColors.blueHorizon),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                const Text(
                  '0%',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: OrbitColors.blueHorizon,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Status: Candidate in pre-research intake. Please browse academic directory and submit PGR01 Supervisor Nomination.',
              style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary, fontStyle: FontStyle.italic),
            ),
          ],
        ),
      );
    }

    final progress = ResearchWritingProgress.progressForCandidate(widget.candidateId);
    final isProposal = progress.stageTitle.contains('PROPOSAL');

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isWide)
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                  ),
                  child: const Icon(Icons.auto_stories_outlined, size: 18, color: OrbitColors.blueHorizon),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        progress.stageTitle,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: OrbitColors.blueHorizon,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'PGR03 Candidate Research Progress Reporting · ${isProposal ? "Proposal Development Stage" : "Thesis / Viva Stage"}',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OrbitBadge(
                  label: progress.supervisorVerificationStatus,
                  variant: progress.isSupervisorVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                ),
                const SizedBox(width: OrbitSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () {
                    ProgressUpdateModal.show(
                      context,
                      currentProgress: progress,
                      onProgressUpdated: (_) => setState(() {}),
                    );
                  },
                  icon: const Icon(Icons.edit_note_rounded, size: 16),
                  label: const Text('Update Progress'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    side: const BorderSide(color: OrbitColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                      ),
                      child: const Icon(Icons.auto_stories_outlined, size: 18, color: OrbitColors.blueHorizon),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        progress.stageTitle,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: OrbitColors.blueHorizon,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    OrbitBadge(
                      label: progress.supervisorVerificationStatus,
                      variant: progress.isSupervisorVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'PGR03 Candidate Research Progress Reporting · ${isProposal ? "Proposal Development Stage" : "Thesis / Viva Stage"}',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ProgressUpdateModal.show(
                        context,
                        currentProgress: progress,
                        onProgressUpdated: (_) => setState(() {}),
                      );
                    },
                    icon: const Icon(Icons.edit_note_rounded, size: 16),
                    label: const Text('Update Progress'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OrbitColors.blueHorizon,
                      side: const BorderSide(color: OrbitColors.border),
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: OrbitSpacing.md),
          // Progress bar and percentage
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress.progressPercent / 100.0,
                    minHeight: 10,
                    backgroundColor: OrbitColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(OrbitColors.blueHorizon),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                '${progress.progressPercent}%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: OrbitColors.blueHorizon,
                ),
              ),
            ],
          ),
          if (isProposal) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _buildProgressMiniChip('Ch1 (30%)', '${progress.chapter1Contribution.toStringAsFixed(1)}% / 30%'),
                _buildProgressMiniChip('Ch2 (30%)', '${progress.chapter2Contribution.toStringAsFixed(1)}% / 30%'),
                _buildProgressMiniChip('Ch3 (30%)', '${progress.chapter3Contribution.toStringAsFixed(1)}% / 30%'),
                _buildProgressMiniChip('Formatting (10%)', '${progress.formattingReferenceContribution.toStringAsFixed(1)}% / 10%'),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'Current Note: ${progress.progressNote}',
                  style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary, fontStyle: FontStyle.italic),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Last Updated: ${progress.updatedAt.day}/${progress.updatedAt.month}/${progress.updatedAt.year}',
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressMiniChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
          ),
        ],
      ),
    );
  }

  /// 3. Stage-Aware "My Next Action" Card
  Widget _buildNextActionCard(ApplicationCase? activeApp, bool isWide) {
    String actionTitle;
    String actionDesc;
    Widget actionButton;
    OrbitBadgeVariant badgeVariant;

    final pdOutcome = widget.viewModel.getOfficialProposalDefenceOutcome(widget.candidateId);
    final isResubmission = pdOutcome == Pgr11_1AssessmentResult.resubmission;

    if (isResubmission) {
      actionTitle = 'Apply for Re-Proposal Defence (Re-PD)';
      actionDesc =
          'Official Proposal Defence outcome: Resubmission. You may apply for Re-PD (Revision 2) through your Main Supervisor.';
      badgeVariant = OrbitBadgeVariant.warning;
      actionButton = ElevatedButton.icon(
        key: const ValueKey('apply_for_re_pd_action_button'),
        onPressed: () {
          widget.viewModel.createPgr12_1ResubmissionRevision(widget.candidateId);
          _openPgr12_1Modal(isReadOnly: false, resubmissionVersion: 2);
        },
        icon: const Icon(Icons.replay_rounded, size: 16),
        label: const Text('Apply for Re-PD'),
        style: ElevatedButton.styleFrom(
          backgroundColor: OrbitColors.warning,
          foregroundColor: Colors.black,
        ),
      );
    } else if (activeApp == null) {
      if (_supervisors.isEmpty) {
        actionTitle = 'Submit Supervisor Nomination (PGR01)';
        actionDesc =
            'You are eligible to nominate your Main Supervisor and optional Co-Supervisor for Programme Director review.';
        badgeVariant = OrbitBadgeVariant.primary;
        actionButton = ElevatedButton.icon(
          onPressed: _openPgr01Modal,
          icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
          label: const Text('Nominate Supervisor (PGR01)'),
          style: ElevatedButton.styleFrom(
            backgroundColor: OrbitColors.blueHorizon,
            foregroundColor: Colors.white,
          ),
        );
      } else if (!_isProposalDefencePassed) {
        final isReadOnly = widget.viewModel.isPgr12_1CandidateReadOnly(widget.candidateId);

        if (isReadOnly) {
          actionTitle = 'Proposal Defence (PGR12-1) Endorsed';
          actionDesc =
              'PGR12-1 has been endorsed by Programme Director. The submission is read-only.';
          badgeVariant = OrbitBadgeVariant.success;
          actionButton = ElevatedButton.icon(
            key: const ValueKey('view_submitted_pgr12_1_action_button'),
            onPressed: () => _openPgr12_1Modal(isReadOnly: true),
            icon: const Icon(Icons.visibility_outlined, size: 16),
            label: const Text('View Submitted PGR12-1'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
            ),
          );
        } else {
          final effectiveId = _isSazrin ? 'CGS-2026-PROP' : (_isAhmadRazak ? 'CGS-2023-8819' : widget.candidateId);
          final progress = ResearchWritingProgress.progressForCandidate(effectiveId);
          final isProgressCompleted = progress.progressPercent >= 100;

          if (!isProgressCompleted) {
            actionTitle = 'Update Proposal Writing Progress (PGR03 Prerequisite)';
            actionDesc =
                'PGR12-1 Application Restricted: You must report 100% proposal writing progress before initiating Form PGR12-1 (Current progress: ${progress.progressPercent}%).';
            badgeVariant = OrbitBadgeVariant.warning;
            actionButton = ElevatedButton.icon(
              onPressed: _openProgressUpdateModal,
              icon: const Icon(Icons.edit_note_rounded, size: 16),
              label: const Text('Update Proposal Progress (Required)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.warning,
                foregroundColor: Colors.black,
              ),
            );
          } else {
            actionTitle = 'Apply for Proposal Defence (PGR12-1)';
            actionDesc =
                'Your supervisory committee is appointed. You may submit your Research Proposal (Chapters 1–3) and formatting checklist when ready.';
            badgeVariant = OrbitBadgeVariant.primary;
            actionButton = ElevatedButton.icon(
              onPressed: _openPgr12_1Modal,
              icon: const Icon(Icons.assignment_outlined, size: 16),
              label: const Text('Apply for Proposal Defence (PGR12-1)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrbitColors.blueHorizon,
                foregroundColor: Colors.white,
              ),
            );
          }
        }
      } else {
        actionTitle = 'Apply for Viva Voce (PGR12-2)';
        actionDesc =
            'Proposal Defence completed. You may submit your completed doctoral examination thesis for Viva Voce.';
        badgeVariant = OrbitBadgeVariant.violet;
        actionButton = ElevatedButton.icon(
          onPressed: _openPgr12_2Modal,
          icon: const Icon(Icons.gavel_outlined, size: 16),
          label: const Text('Apply for Viva Voce (PGR12-2)'),
          style: ElevatedButton.styleFrom(
            backgroundColor: OrbitColors.muniraViolet,
            foregroundColor: Colors.white,
          ),
        );
      }
    } else if (activeApp.stage == ApplicationStage.facultyReview) {
      actionTitle = 'Await Academic Review (Programme Director)';
      actionDesc =
          'Your ${activeApp.applicationType.label} is under review by Programme Director (${widget.programme}).';
      badgeVariant = OrbitBadgeVariant.warning;
      actionButton = OutlinedButton.icon(
        key: const ValueKey('view_submitted_pgr12_1_action_button'),
        onPressed: () => _openPgr12_1Modal(applicationId: activeApp.id, isReadOnly: true),
        icon: const Icon(Icons.visibility_outlined, size: 16),
        label: const Text('View Submitted PGR12-1'),
      );
    } else if (activeApp.stage == ApplicationStage.supervisorVerification) {
      actionTitle = 'View Submitted PGR12-1';
      actionDesc = 'PGR12-1 submitted — awaiting supervisor verification.';
      badgeVariant = OrbitBadgeVariant.warning;
      actionButton = ElevatedButton.icon(
        key: const ValueKey('view_submitted_pgr12_1_action_button'),
        onPressed: () => _openPgr12_1Modal(applicationId: activeApp.id, isReadOnly: true),
        icon: const Icon(Icons.visibility_outlined, size: 16),
        label: const Text('View Submitted PGR12-1'),
        style: ElevatedButton.styleFrom(
          backgroundColor: OrbitColors.blueHorizon,
          foregroundColor: Colors.white,
        ),
      );
    } else if (activeApp.stage == ApplicationStage.oumgcVerification) {
      actionTitle = 'Await OUMGC Administrative Verification';
      actionDesc =
          'Programme Director has endorsed your application. OUMGC is conducting administrative dossier verification.';
      badgeVariant = OrbitBadgeVariant.info;
      actionButton = OutlinedButton.icon(
        key: const ValueKey('view_submitted_pgr12_1_action_button'),
        onPressed: () => _openPgr12_1Modal(applicationId: activeApp.id, isReadOnly: true),
        icon: const Icon(Icons.visibility_outlined, size: 16),
        label: const Text('View Submitted PGR12-1'),
      );
    } else if (activeApp.stage == ApplicationStage.readyForPgc ||
        activeApp.stage == ApplicationStage.submittedToPgc) {
      actionTitle = 'Await PGC / MJPAU Committee Deliberation';
      actionDesc =
          'Your case is fully verified and scheduled for formal postgraduate committee endorsement.';
      badgeVariant = OrbitBadgeVariant.success;
      actionButton = OutlinedButton.icon(
        key: const ValueKey('view_submitted_pgr12_1_action_button'),
        onPressed: () => _openPgr12_1Modal(applicationId: activeApp.id, isReadOnly: true),
        icon: const Icon(Icons.visibility_outlined, size: 16),
        label: const Text('View Submitted PGR12-1'),
      );
    } else if (activeApp.stage == ApplicationStage.returnedForAction) {
      if (activeApp.applicationType == ApplicationType.pgr12_1ProposalDefence) {
        final isFormattingAmendment = activeApp.blockerReason?.toLowerCase().contains('formatting') == true ||
            activeApp.blockerReason?.toLowerCase().contains('amend') == true ||
            activeApp.blockerReason?.toLowerCase().contains('criteria') == true;
        actionTitle = isFormattingAmendment
            ? 'Formatting Amendment Required (Direct to OUMGC Admin)'
            : 'PGR12-1 returned for action';
        actionDesc =
            'Application returned: ${activeApp.blockerReason ?? "Please check feedback and resubmit."}';
        badgeVariant = OrbitBadgeVariant.warning;
        actionButton = ElevatedButton.icon(
          key: const ValueKey('reapply_for_proposal_defence_button'),
          onPressed: () {
            widget.viewModel.createPgr12_1ResubmissionRevision(widget.candidateId);
            _openPgr12_1Modal(isReadOnly: false, resubmissionVersion: 2, applicationId: activeApp.id);
          },
          icon: Icon(isFormattingAmendment ? Icons.upload_file_rounded : Icons.replay_rounded, size: 16),
          label: Text(isFormattingAmendment ? 'Deposit Amended Manuscript' : 'Reapply for Proposal Defence'),
          style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.warning, foregroundColor: Colors.black),
        );
      } else {
        actionTitle = 'Action Required: Clarification / Revision';
        actionDesc =
            'Application returned: ${activeApp.blockerReason ?? "Please check feedback and resubmit."}';
        badgeVariant = OrbitBadgeVariant.critical;
        actionButton = ElevatedButton.icon(
          onPressed: () {
            if (activeApp.applicationType == ApplicationType.pgr01Nomination) {
              _openPgr01Modal();
            } else if (activeApp.applicationType == ApplicationType.pgr02Change) {
              _openPgr02Modal();
            } else if (activeApp.applicationType == ApplicationType.pgr12_1ProposalDefence) {
              _openPgr12_1Modal();
            } else {
              _openPgr12_2Modal();
            }
          },
          icon: const Icon(Icons.edit_note_rounded, size: 16),
          label: const Text('Update & Resubmit'),
          style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.critical, foregroundColor: Colors.white),
        );
      }
    } else if (activeApp.stage == ApplicationStage.draft) {
      if (activeApp.applicationType == ApplicationType.pgr12_2VivaVoce) {
        actionTitle = 'Action Required: Actual Word Count Required (PGR12-2)';
        actionDesc = activeApp.blockerReason != null
            ? '${activeApp.blockerReason}: Candidate must record Actual Word Count and complete submission for Viva Voce examination.'
            : 'Actual Word Count must be recorded before candidate final submission for Viva Voce examination.';
        badgeVariant = OrbitBadgeVariant.warning;
        actionButton = ElevatedButton.icon(
          onPressed: _openPgr12_2Modal,
          icon: const Icon(Icons.gavel_outlined, size: 16),
          label: const Text('Complete PGR12-2 Submission'),
          style: ElevatedButton.styleFrom(
            backgroundColor: OrbitColors.muniraViolet,
            foregroundColor: Colors.white,
          ),
        );
      } else {
        actionTitle = 'Action Required: Complete Draft Submission';
        actionDesc = activeApp.blockerReason ?? 'Complete candidate submission.';
        badgeVariant = OrbitBadgeVariant.warning;
        actionButton = ElevatedButton.icon(
          onPressed: _openPgr12_1Modal,
          icon: const Icon(Icons.assignment_outlined, size: 16),
          label: const Text('Complete Submission'),
          style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.blueHorizon, foregroundColor: Colors.white),
        );
      }
    } else {
      final isReadOnly = widget.viewModel.isPgr12_1CandidateReadOnly(widget.candidateId);
      final pdOutcome = widget.viewModel.getOfficialProposalDefenceOutcome(widget.candidateId);
      final isResubmission = pdOutcome == Pgr11_1AssessmentResult.resubmission;

      if (isResubmission) {
        actionTitle = 'Apply for Re-Proposal Defence (Re-PD)';
        actionDesc =
            'Official Proposal Defence outcome: Resubmission. You may apply for Re-PD (Revision 2) through your Main Supervisor.';
        badgeVariant = OrbitBadgeVariant.warning;
        actionButton = ElevatedButton.icon(
          key: const ValueKey('apply_for_re_pd_action_button'),
          onPressed: () {
            widget.viewModel.createPgr12_1ResubmissionRevision(widget.candidateId);
            _openPgr12_1Modal(isReadOnly: false, resubmissionVersion: 2);
          },
          icon: const Icon(Icons.replay_rounded, size: 16),
          label: const Text('Apply for Re-PD'),
          style: ElevatedButton.styleFrom(
            backgroundColor: OrbitColors.warning,
            foregroundColor: Colors.black,
          ),
        );
      } else if (isReadOnly) {
        actionTitle = 'View Submitted PGR12-1';
        if (activeApp.stage == ApplicationStage.readyForPgc) {
          actionDesc = 'PGR12-1 verified & Ready for PGC review.';
          badgeVariant = OrbitBadgeVariant.success;
        } else if (activeApp.stage == ApplicationStage.oumgcVerification) {
          actionDesc = 'PGR12-1 endorsed by Programme Director — awaiting OUMGC verification.';
          badgeVariant = OrbitBadgeVariant.info;
        } else if (activeApp.stage == ApplicationStage.facultyReview) {
          actionDesc = 'PGR12-1 endorsed by Supervisor — awaiting Programme Director review.';
          badgeVariant = OrbitBadgeVariant.warning;
        } else {
          actionDesc = 'PGR12-1 submitted — awaiting supervisor verification.';
          badgeVariant = OrbitBadgeVariant.warning;
        }
        actionButton = ElevatedButton.icon(
          key: const ValueKey('view_submitted_pgr12_1_action_button'),
          onPressed: () => _openPgr12_1Modal(
            isReadOnly: true,
          ),
          icon: const Icon(Icons.visibility_outlined, size: 16),
          label: const Text('View Submitted PGR12-1'),
          style: ElevatedButton.styleFrom(
            backgroundColor: OrbitColors.blueHorizon,
            foregroundColor: Colors.white,
          ),
        );
      } else {
        final effectiveId = _isSazrin ? 'CGS-2026-PROP' : (_isAhmadRazak ? 'CGS-2023-8819' : widget.candidateId);
        final progress = ResearchWritingProgress.progressForCandidate(effectiveId);
        final isProgressCompleted = progress.progressPercent >= 100;

        if (!isProgressCompleted) {
          actionTitle = 'Update Proposal Writing Progress (PGR03 Prerequisite)';
          actionDesc =
              'PGR12-1 Application Restricted: You must update and report 100% research proposal writing progress across Chapters 1–3 and formatting before initiating Form PGR12-1 (Current progress: ${progress.progressPercent}%).';
          badgeVariant = OrbitBadgeVariant.warning;
          actionButton = ElevatedButton.icon(
            key: const ValueKey('apply_for_proposal_defence_pgr12_1_button'),
            onPressed: _openProgressUpdateModal,
            icon: const Icon(Icons.edit_note_rounded, size: 16),
            label: const Text('Update Proposal Progress (Required)'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.warning,
              foregroundColor: Colors.black,
            ),
          );
        } else {
          actionTitle = 'Apply for Proposal Defence (PGR12-1)';
          actionDesc =
              'Proposal writing progress completed (100%). You may submit your Research Proposal when chapters 1-3 are ready.';
          badgeVariant = OrbitBadgeVariant.primary;
          actionButton = ElevatedButton.icon(
            key: const ValueKey('apply_for_proposal_defence_pgr12_1_button'),
            onPressed: () => _openPgr12_1Modal(isReadOnly: false),
            icon: const Icon(Icons.assignment_outlined, size: 16),
            label: const Text('Apply for Proposal Defence (PGR12-1)'),
            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.blueHorizon, foregroundColor: Colors.white),
          );
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: OrbitColors.blueHorizon.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: isWide
          ? Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.bolt_rounded, color: OrbitColors.blueHorizon, size: 24),
                ),
                const SizedBox(width: OrbitSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          const Text('MY NEXT ACTION',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: OrbitColors.blueHorizon,
                                letterSpacing: 0.8,
                              )),
                          OrbitBadge(label: activeApp?.stage.label ?? 'Action Available', variant: badgeVariant),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        actionTitle,
                        style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        actionDesc,
                        style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: OrbitSpacing.md),
                actionButton,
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
                        color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.bolt_rounded, color: OrbitColors.blueHorizon, size: 20),
                    ),
                    const SizedBox(width: 8),
                    const Text('MY NEXT ACTION',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: OrbitColors.blueHorizon,
                          letterSpacing: 0.8,
                        )),
                    const SizedBox(width: 8),
                    OrbitBadge(label: activeApp?.stage.label ?? 'Action Available', variant: badgeVariant),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.sm),
                Text(
                  actionTitle,
                  style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  actionDesc,
                  style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                ),
                const SizedBox(height: OrbitSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: actionButton,
                ),
              ],
            ),
    );
  }

  /// 4. Applications Overview Card (Active Work Priority & History Separation)
  Widget _buildApplicationsOverviewCard(List<ApplicationCase> apps, ApplicationCase? activeApp) {
    // Deduplicate applications by unique case ID so no record appears multiple times
    final uniqueApps = {for (var a in apps) a.id: a}.values.toList();

    // Separate active candidate applications vs historical applications
    // A historical application is one that is approved/rejected, OR if it is PGR01 when supervisors are already appointed.
    final historicalApps = <ApplicationCase>[];
    final activeSubmittedApps = <ApplicationCase>[];

    for (final app in uniqueApps) {
      if (app.stage == ApplicationStage.approved || app.stage == ApplicationStage.rejected) {
        historicalApps.add(app);
      } else if (_supervisors.isNotEmpty && app.applicationType == ApplicationType.pgr01Nomination) {
        historicalApps.add(app);
      } else {
        activeSubmittedApps.add(app);
      }
    }

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text('MY APPLICATIONS & SUBMISSIONS', style: OrbitTypography.sectionTitle())),
              const SizedBox(width: 8),
              OrbitBadge(label: '${uniqueApps.length} Total Records', variant: OrbitBadgeVariant.neutral),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Prioritised active candidature processes and formal governance submission tracking',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
          ),
          const Divider(height: OrbitSpacing.lg),

          // 1. ACTIVE / IN-FLIGHT APPLICATIONS (Rendered if active cases exist)
          if (activeSubmittedApps.isNotEmpty) ...[
            Text('ACTIVE IN-FLIGHT APPLICATIONS', style: OrbitTypography.tableHeader()),
            const SizedBox(height: 8),
            ...activeSubmittedApps.map((app) => _buildApplicationItem(app, isHistorical: false)),
            const SizedBox(height: OrbitSpacing.md),
          ] else if (_supervisors.isEmpty) ...[
            // Pre-research candidate with no supervisor appointed
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.blueHorizon.withValues(alpha: 0.05),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.person_add_alt_1_outlined, size: 18, color: OrbitColors.blueHorizon),
                          SizedBox(width: 6),
                          Text(
                            'CURRENT CANDIDATURE PROCESS',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
                          ),
                        ],
                      ),
                      const OrbitBadge(label: 'Action Required / In Preparation', variant: OrbitBadgeVariant.warning),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'PGR01 — Supervisor Nomination Application',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _currentResearchTitle,
                    style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pre-Research Stage · Nominate Main and optional Co-Supervisor for Programme Director review.',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _openPgr01Modal,
                    icon: const Icon(Icons.open_in_new_rounded, size: 14),
                    label: const Text('Open Application'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OrbitColors.blueHorizon,
                      side: const BorderSide(color: OrbitColors.blueHorizon),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ] else ...[
            // Candidate with appointed supervisors and no active submission yet
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.blueHorizon.withValues(alpha: 0.05),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.assignment_turned_in_outlined, size: 18, color: OrbitColors.blueHorizon),
                          SizedBox(width: 6),
                          Text(
                            'CURRENT CANDIDATURE PROCESS',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
                          ),
                        ],
                      ),
                      const OrbitBadge(label: 'In Preparation / Ready to Submit', variant: OrbitBadgeVariant.primary),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isProposalDefencePassed
                        ? 'PGR12-2 — Viva Voce Application'
                        : 'PGR12-1 — Proposal Defence Application',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _currentResearchTitle,
                    style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isProposalDefencePassed
                        ? 'Doctoral Thesis Submission · Submit full thesis dissertation with Turnitin report when ready.'
                        : 'Supervisors Appointed · Submit Research Proposal (Chapters 1–3) when ready.',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      if (_isProposalDefencePassed) {
                        _openPgr12_2Modal();
                      } else {
                        final isReadOnly = widget.viewModel.isPgr12_1CandidateReadOnly(widget.candidateId);
                        _openPgr12_1Modal(isReadOnly: isReadOnly);
                      }
                    },
                    icon: Icon(
                      widget.viewModel.isPgr12_1CandidateReadOnly(widget.candidateId)
                          ? Icons.visibility_outlined
                          : Icons.open_in_new_rounded,
                      size: 14,
                    ),
                    label: Text(
                      widget.viewModel.isPgr12_1CandidateReadOnly(widget.candidateId)
                          ? 'View Submitted PGR12-1'
                          : 'Open Application',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OrbitColors.blueHorizon,
                      side: const BorderSide(color: OrbitColors.blueHorizon),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],

          // Historical and additional application records
          if (historicalApps.isNotEmpty) ...[
            Text('APPLICATION HISTORY & GOVERNANCE OUTCOMES', style: OrbitTypography.tableHeader()),
            const SizedBox(height: 8),
            ...historicalApps.map((app) => _buildApplicationItem(app, isHistorical: true)),
          ],
        ],
      ),
    );
  }

  Widget _buildApplicationItem(ApplicationCase app, {bool isHistorical = false}) {
    final isPgr01Historical = _supervisors.isNotEmpty && app.applicationType == ApplicationType.pgr01Nomination;
    final isPgr12_1 = app.applicationType == ApplicationType.pgr12_1ProposalDefence;
    final isReadOnly = widget.viewModel.isPgr12_1CandidateReadOnly(widget.candidateId, applicationId: app.id);

    return InkWell(
      onTap: isPgr12_1
          ? () => _openPgr12_1Modal(applicationId: app.id, isReadOnly: isReadOnly)
          : null,
      borderRadius: OrbitSpacing.borderRadiusMd,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(OrbitSpacing.md),
        decoration: BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: OrbitSpacing.borderRadiusMd,
          border: Border.all(color: OrbitColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(app.applicationType.icon, size: 18, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${app.applicationType.formCode} — ${app.applicationType.label}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                OrbitBadge(
                  label: isPgr01Historical ? 'Supervisors Appointed (Historical)' : app.stage.label,
                  variant: isPgr01Historical ? OrbitBadgeVariant.success : app.stage.badgeVariant,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              app.titleControl.activeTitle,
              style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Ref: ${app.orbitCaseRef}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                if (isPgr12_1)
                  Text(
                    isReadOnly ? 'View Submitted PGR12-1' : 'Open PGR12-1',
                    style: const TextStyle(fontSize: 11, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                  ),
                Text('Date: ${app.submittedDate}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 5. Candidate Calendar & Upcoming Events Card
  Widget _buildCandidateCalendarCard() {
    final List<CandidateCalendarEvent> upcomingEvents;
    if (_isPreResearch || _supervisors.isEmpty) {
      upcomingEvents = const [
        CandidateCalendarEvent(
          id: 'cal-pre-1',
          title: 'PGR01 Supervisor Nomination Window (Semester 1)',
          date: '30 Sep 2026',
          time: '11:59 PM (MYT)',
          category: 'Supervisor Nomination',
          status: 'Pending Action',
          description: 'Nominate Main Supervisor and optional Co-Supervisor(s) via PGR01.',
        ),
        CandidateCalendarEvent(
          id: 'cal-pre-2',
          title: 'Postgraduate Colloquium & Orientation Series',
          date: '24 Oct 2026',
          time: '10:00 AM - 12:00 PM (MYT)',
          category: 'Academic Induction',
          status: 'Upcoming',
        ),
      ];
    } else if (_lifecycleStage == CandidateLifecycleStage.thesisVivaPreparation ||
        _lifecycleStage == CandidateLifecycleStage.vivaInFlight ||
        _lifecycleStage == CandidateLifecycleStage.vivaScheduled ||
        _lifecycleStage == CandidateLifecycleStage.postVivaCorrection) {
      // Thesis / Viva Stage: Pre-PD events suppressed. Clean empty state rendered when no Viva is scheduled.
      upcomingEvents = const [];
    } else {
      final isSazrin = widget.candidateId == 'CGS-2026-PROP' ||
          widget.candidateName.toLowerCase().contains('sazrin');
      final pgr12App = widget.viewModel.applications.where((a) =>
          (a.candidateId == widget.candidateId ||
           (isSazrin && (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1'))) &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
          !a.isReturnedResubmission).firstOrNull;

      String cal2Status = 'Pending Action';
      String cal2Desc = 'Submit Chapters 1–3 and formatting checklist via PGR12-1.';
      if (pgr12App != null) {
        if (pgr12App.stage == ApplicationStage.draft) {
          cal2Status = 'Draft Saved';
          cal2Desc = 'PGR12-1 draft saved. Submit Chapters 1–3 and formatting checklist when ready.';
        } else {
          cal2Status = 'Submitted';
          if (pgr12App.stage == ApplicationStage.readyForPgc) {
            cal2Desc = 'PGR12-1 verified & Ready for PGC review.';
          } else if (pgr12App.stage == ApplicationStage.oumgcVerification) {
            cal2Desc = 'PGR12-1 endorsed — awaiting OUMGC administrative verification.';
          } else if (pgr12App.stage == ApplicationStage.facultyReview) {
            cal2Desc = 'PGR12-1 verified — under review by Programme Director.';
          } else {
            cal2Desc = 'PGR12-1 submitted — awaiting supervisor verification.';
          }
        }
      }

      upcomingEvents = [
        CandidateCalendarEvent(
          id: 'cal-1',
          title: 'Supervision Meeting (PGR12-1 Readiness Review)',
          date: '22 Sep 2026',
          time: '02:30 PM - 03:30 PM (MYT)',
          category: 'Supervision Meeting',
          status: 'Confirmed',
          meetUrl: isSazrin
              ? 'https://meet.google.com/oum-sup-ahmad-zaidi-sazrin'
              : 'https://meet.google.com/oum-sup-hamzah-ahmad',
        ),
        CandidateCalendarEvent(
          id: 'cal-2',
          title: 'PGR12-1 Proposal Defence Application Deadline (Nov Session)',
          date: '30 Sep 2026',
          time: '11:59 PM (MYT)',
          category: 'Candidature Deadline',
          status: cal2Status,
          description: cal2Desc,
        ),
        CandidateCalendarEvent(
          id: 'cal-3',
          title: 'PGR03 Bi-Annual Progress Report Cycle',
          date: '15 Oct 2026',
          time: '05:00 PM (MYT)',
          category: 'PGR03 Progress Report',
          status: 'Upcoming',
        ),
        CandidateCalendarEvent(
          id: 'cal-4',
          title: 'Tentative Proposal Defence Session Window',
          date: '15 Nov 2026 - 20 Nov 2026',
          time: 'Official Schedule Pending',
          category: 'Proposal Defence',
          status: 'Upcoming',
        ),
      ];
    }

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.event_outlined, size: 18, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text('MY CALENDAR / UPCOMING', style: OrbitTypography.sectionTitle(), overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ),
              if (_supervisors.isNotEmpty && !_isPreResearch)
                TextButton(
                  onPressed: () => widget.onNavigateToRoute?.call('candidate_supervision'),
                  child: const Text('Supervision Schedule', style: TextStyle(fontSize: 11)),
                )
              else
                TextButton(
                  onPressed: () => widget.onNavigateToRoute?.call('academic_directory'),
                  child: const Text('Supervisor Directory', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Personalised doctoral milestones, supervision meetings, and submission deadlines',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
          ),
          const Divider(height: OrbitSpacing.lg),
          if (upcomingEvents.isEmpty)
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Icon(Icons.event_note_outlined, color: OrbitColors.textMuted, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No Upcoming Examination Sessions Scheduled',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'No upcoming Viva Voce examination session or candidature deadline has been scheduled for this stage.',
                          style: TextStyle(fontSize: 11.5, color: OrbitColors.textMuted, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
          ...upcomingEvents.map((evt) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: evt.status == 'Confirmed'
                            ? OrbitColors.success.withValues(alpha: 0.1)
                            : (evt.status == 'Pending Action'
                                ? OrbitColors.warning.withValues(alpha: 0.1)
                                : OrbitColors.blueHorizon.withValues(alpha: 0.1)),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        evt.category == 'Supervision Meeting'
                            ? Icons.video_camera_front_outlined
                            : (evt.category == 'Candidature Deadline'
                                ? Icons.timer_outlined
                                : Icons.event_note_outlined),
                        size: 16,
                        color: evt.status == 'Confirmed'
                            ? OrbitColors.success
                            : (evt.status == 'Pending Action' ? OrbitColors.warning : OrbitColors.blueHorizon),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  evt.title,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              OrbitBadge(
                                label: evt.status,
                                variant: evt.status == 'Confirmed'
                                    ? OrbitBadgeVariant.success
                                    : (evt.status == 'Pending Action'
                                        ? OrbitBadgeVariant.warning
                                        : OrbitBadgeVariant.neutral),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${evt.date} · ${evt.time}',
                                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
                              ),
                              if (evt.meetUrl != null)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.videocam_outlined, size: 12, color: OrbitColors.blueHorizon),
                                    SizedBox(width: 2),
                                    Text(
                                      'Google Meet',
                                      style: TextStyle(fontSize: 11, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  /// 4. Candidature History / Main Research Journey Milestones
  Widget _buildCandidatureTimelineCard(List<ApplicationCase> apps) {
    // Milestones representing authoritatively established research lifecycle
    final List<Map<String, dynamic>> milestones;
    if (_isPreResearch || _supervisors.isEmpty) {
      milestones = [
        {
          'title': 'Doctoral Candidature Enrolment',
          'desc': 'Enrolled in ${widget.programme}, ${widget.faculty}.',
          'date': '15 Sep 2024',
          'isDone': true,
          'actor': 'OUM Admissions & Graduate Centre',
        },
        {
          'title': 'Supervisory Nomination (PGR01)',
          'desc': 'Nominate Main Supervisor and optional Co-Supervisor.',
          'date': 'Current Action',
          'isDone': false,
          'isCurrent': true,
          'actor': 'Candidate / Programme Director',
        },
        {
          'title': 'Supervisory Committee Appointed',
          'desc': 'Formal approval and appointment of Supervisory Committee.',
          'date': 'Pending PGR01',
          'isDone': false,
          'actor': 'Postgraduate Committee (PGC)',
        },
        {
          'title': 'Proposal Defence Application (PGR12-1)',
          'desc': 'Submission of Research Proposal Chapters 1-3 for oral defence.',
          'date': 'Pending Supervisors',
          'isDone': false,
          'actor': 'Candidate / Main Supervisor Verification',
        },
        {
          'title': 'Proposal Defence Conducted',
          'desc': 'Oral presentation before appointed internal/external assessors.',
          'date': 'Upcoming',
          'isDone': false,
          'actor': 'OUMGC Examination Panel',
        },
        {
          'title': 'Thesis Stage & Viva Voce (PGR12-2)',
          'desc': 'Full thesis submission with Turnitin and oral examination.',
          'date': 'Pending Proposal Completion',
          'isDone': false,
          'actor': 'MJPAU Appointed Board of Examiners',
        },
      ];
    } else if (_lifecycleStage == CandidateLifecycleStage.thesisVivaPreparation ||
        _lifecycleStage == CandidateLifecycleStage.vivaInFlight ||
        _lifecycleStage == CandidateLifecycleStage.vivaScheduled ||
        _lifecycleStage == CandidateLifecycleStage.postVivaCorrection) {
      milestones = [
        {
          'title': 'Doctoral Candidature Enrolment',
          'desc': 'Enrolled in ${widget.programme}, ${widget.faculty}.',
          'date': 'Completed',
          'isDone': true,
          'actor': 'OUM Admissions & Graduate Centre',
        },
        {
          'title': 'Supervisory Committee Appointed',
          'desc': 'Main Supervisor: Prof. Dr. Hamzah Ibrahim · Co-Supervisor: Assoc. Prof. Dr. Noraini Ahmad.',
          'date': 'Completed',
          'isDone': true,
          'actor': 'Postgraduate Committee (PGC)',
        },
        {
          'title': 'Proposal Defence Application (PGR12-1)',
          'desc': 'Submission of Research Proposal Chapters 1-3 for oral defence.',
          'date': 'Completed / Cleared',
          'isDone': true,
          'actor': 'Candidate / Main Supervisor Verification',
        },
        {
          'title': 'Proposal Defence Conducted',
          'desc': 'Oral presentation before appointed internal/external assessors.',
          'date': 'Completed / Cleared',
          'isDone': true,
          'actor': 'OUMGC Examination Panel',
        },
        {
          'title': 'Proposal Stage Completed',
          'desc': 'Official endorsement of Proposal Defence outcome and requirements cleared.',
          'date': 'Completed / Cleared',
          'isDone': true,
          'actor': 'MJPAU Committee',
        },
        {
          'title': 'Thesis Stage & Viva Voce (PGR12-2)',
          'desc': 'Full thesis submission with Turnitin (<30%) and oral examination.',
          'date': 'Current Action',
          'isDone': false,
          'isCurrent': true,
          'actor': 'MJPAU Appointed Board of Examiners',
        },
      ];
    } else {
      final isSazrin = widget.candidateId == 'CGS-2026-PROP' ||
          widget.candidateName.toLowerCase().contains('sazrin');
      final enrollDate = isSazrin ? '15 Jan 2026' : '15 May 2023';
      final apptDate = isSazrin ? '18 Feb 2026' : '14 Aug 2023';
      final supSummary = _supervisors.isNotEmpty
          ? _supervisors.map((s) => '${s.role}: ${s.name}').join(' · ')
          : 'Pending Committee Appointment';

      milestones = [
        {
          'title': 'Doctoral Candidature Enrolment',
          'desc': 'Enrolled in ${widget.programme}, ${widget.faculty}.',
          'date': enrollDate,
          'isDone': true,
          'actor': 'OUM Admissions & Graduate Centre',
        },
        {
          'title': 'Supervisory Committee Appointed',
          'desc': supSummary,
          'date': apptDate,
          'isDone': true,
          'actor': 'Postgraduate Committee (PGC)',
        },
        {
          'title': 'Proposal Defence Application (PGR12-1)',
          'desc': 'Submission of Research Proposal Chapters 1-3 for oral defence.',
          'date': 'Current Action',
          'isDone': false,
          'isCurrent': true,
          'actor': 'Candidate / Main Supervisor Verification',
        },
        {
          'title': 'Proposal Defence Conducted',
          'desc': 'Oral presentation before appointed internal/external assessors.',
          'date': 'Upcoming (Awaiting PGR12-1)',
          'isDone': false,
          'actor': 'OUMGC Examination Panel',
        },
        {
          'title': 'Proposal Stage Completed',
          'desc': 'Official endorsement of Proposal Defence outcome.',
          'date': 'Pending Defence',
          'isDone': false,
          'actor': 'MJPAU Committee',
        },
        {
          'title': 'Thesis Stage & Viva Voce (PGR12-2)',
          'desc': 'Full thesis submission with Turnitin (<30%) and oral examination.',
          'date': 'Pending Proposal Completion',
          'isDone': false,
          'actor': 'MJPAU Appointed Board of Examiners',
        },
      ];
    }

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('CANDIDATURE HISTORY & OFFICIAL OUTCOMES', style: OrbitTypography.sectionTitle())),
              const SizedBox(width: 8),
              const OrbitBadge(label: 'Research Journey', variant: OrbitBadgeVariant.primary),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Main research milestones tracking doctoral candidature progression',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
          ),
          const Divider(height: OrbitSpacing.lg),
          ...milestones.map((m) {
            final isDone = m['isDone'] == true;
            final isCurrent = m['isCurrent'] == true;

            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: isDone
                              ? OrbitColors.success
                              : (isCurrent ? OrbitColors.blueHorizon : OrbitColors.textDisabled),
                          shape: BoxShape.circle,
                        ),
                      ),
                      Container(width: 1.5, height: 38, color: OrbitColors.border),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                m['title'] as String,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isCurrent || isDone ? FontWeight.w700 : FontWeight.w500,
                                  color: isDone
                                      ? OrbitColors.textPrimary
                                      : (isCurrent ? OrbitColors.blueHorizon : OrbitColors.textMuted),
                                ),
                              ),
                            ),
                            Text(
                              m['date'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                color: isCurrent ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          m['desc'] as String,
                          style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary, height: 1.25),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Authority: ${m['actor']}',
                          style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  void _openCandidateRescheduleModal({
    required String effectiveSessionType,
    required String currentDate,
    required String currentTime,
    required String currentMeetUrl,
  }) {
    final sups = _effectiveSupervisors;
    final mainSup = sups.isNotEmpty ? sups.first.name : 'Prof. Dr. Ahmad Zaidi';
    final coSup = sups.length > 1 ? sups[1].name : 'Assoc. Prof. Dr. Noraini Ahmad';

    final parties = <SessionPanelParty>[
      SessionPanelParty(
        name: widget.candidateName,
        role: 'Candidate',
        personaId: _isSazrin
            ? 'candidate_sazrin'
            : (_isAhmadRazak ? 'candidate_ahmad' : 'candidate_siti_hajar'),
        email: widget.candidateEmail,
      ),
      SessionPanelParty(
        name: mainSup,
        role: 'Main Supervisor',
        personaId: mainSup.toLowerCase().contains('zaidi')
            ? 'supervisor_ahmad_zaidi'
            : 'supervisor_hamzah',
        email: sups.isNotEmpty && sups.first.email != null
            ? sups.first.email!
            : 'main.supervisor@oum.edu.my',
      ),
      SessionPanelParty(
        name: coSup,
        role: 'Co-Supervisor',
        personaId: 'co_supervisor_noraini',
        email: 'noraini.ahmad@oum.edu.my',
      ),
      SessionPanelParty(
        name: _isSazrin ? 'Dr. Nusrah binti Samat' : 'Prof. Dr. Siti Rahmah',
        role: effectiveSessionType == 'Viva Voce' ? 'Internal Examiner' : 'Internal Assessor',
        personaId: 'pd_nusrah',
        email: 'nusrah_samat@oum.edu.my',
      ),
      SessionPanelParty(
        name: _isSazrin
            ? 'Assoc. Prof. Dr. Zabeda Abdul Hamid'
            : 'Prof. Dr. David Wong',
        role: effectiveSessionType == 'Viva Voce' ? 'External Examiner' : 'External Assessor',
        personaId: _isSazrin ? 'assessor_zabeda' : 'pd_david_wong',
        email: _isSazrin ? 'zabeda@iium.edu.my' : 'david.wong@upm.edu.my',
      ),
      SessionPanelParty(
        name: _isSazrin
            ? 'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal'
            : 'Assoc. Prof. Dr. Harvinder Kaur',
        role: 'Chairperson',
        personaId: _isSazrin ? 'manager' : 'pd_harvinder',
        email: 'chairperson@oum.edu.my',
      ),
    ];

    ProposeThreeDatesRescheduleModal.show(
      context,
      candidateId: widget.candidateId,
      candidateMatric: widget.candidateId,
      candidateName: widget.candidateName,
      programme: widget.programme,
      faculty: widget.faculty,
      sessionType: effectiveSessionType,
      currentDateText: currentDate,
      currentTimeText: currentTime,
      googleMeetUrl: currentMeetUrl,
      requestedByName: widget.candidateName,
      requestedByRole: 'Candidate',
      involvedParties: parties,
      initialDate1: DateTime(2026, 12, 3),
      initialDate2: DateTime(2026, 12, 8),
      initialDate3: DateTime(2026, 12, 17),
      onSubmitted: (_) => setState(() {}),
    );
  }

  /// 5. Confirmed Session Dates & Deadlines Card
  Widget _buildConfirmedDatesCard() {
    final override = SessionRescheduleHubService.instance.getConfirmedOverride(
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
    );
    final latestTicket = SessionRescheduleHubService.instance.getLatestTicketForCandidate(
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
    );

    final effectiveDate = override?.confirmedDateText ?? _confirmedSessionDate;
    final effectiveTime = override?.confirmedTimeText ?? _confirmedSessionTime;
    final effectiveMeet = override?.googleMeetUrl ?? _confirmedSessionMeetUrl;
    final effectiveType = override?.sessionType ??
        (_isProposalDefencePassed ? 'Viva Voce' : 'Proposal Defence');

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('CONFIRMED SESSIONS & DATES', style: OrbitTypography.sectionTitle())),
              const SizedBox(width: 8),
              OrbitBadge(
                label: override != null
                    ? 'Rescheduled & Confirmed'
                    : (latestTicket != null && latestTicket.isPending
                        ? 'Reschedule Pending'
                        : (effectiveDate != null ? 'Official' : 'Pending Schedule')),
                variant: override != null
                    ? OrbitBadgeVariant.success
                    : (latestTicket != null && latestTicket.isPending
                        ? OrbitBadgeVariant.warning
                        : (effectiveDate != null ? OrbitBadgeVariant.info : OrbitBadgeVariant.neutral)),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          if (effectiveDate != null)
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.blueHorizon.withValues(alpha: 0.06),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.event_available_outlined, color: OrbitColors.blueHorizon, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$effectiveType Session Confirmed',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: OrbitColors.blueHorizon),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Date: $effectiveDate', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  if (effectiveTime != null)
                    Text('Time: $effectiveTime', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                  if (effectiveMeet != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () {},
                      child: Row(
                        children: [
                          const Icon(Icons.video_call_outlined, color: OrbitColors.success, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              effectiveMeet,
                              style: const TextStyle(fontSize: 11.5, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.event_note_outlined, color: OrbitColors.textMuted, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'No Upcoming Examination Sessions Scheduled',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isProposalDefencePassed
                              ? 'Your Viva Voce examination session date, time, and Google Meet link will appear here once scheduled by OUMGC.'
                              : 'Your Proposal Defence session date, time, and Google Meet link will appear here once scheduled by OUMGC.',
                          style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          PendingRescheduleTrackerCard(
            candidateId: widget.candidateId,
            candidateName: widget.candidateName,
            actorName: widget.candidateName,
            actorRole: 'Candidate',
            compact: true,
          ),
          if (!_isPreResearch && _effectiveSupervisors.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('candidate_apply_reschedule_btn'),
                onPressed: () => _openCandidateRescheduleModal(
                  effectiveSessionType: effectiveType,
                  currentDate: effectiveDate ?? (_isSazrin ? '04 Nov 2026' : '25 Nov 2026'),
                  currentTime: effectiveTime ?? '10:00 AM - 12:00 PM',
                  currentMeetUrl: effectiveMeet ??
                      (_isSazrin
                          ? 'https://meet.google.com/oum-dba-sazrin'
                          : 'https://meet.google.com/oum-pd-viva'),
                ),
                icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                label: const Text(
                  'Apply for Reschedule (Propose 3 Dates)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F2A4A),
                  side: const BorderSide(color: Color(0xFF0F2A4A)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ),
          ],
          if (_correctionDueDate != null) ...[
            const SizedBox(height: OrbitSpacing.md),
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.sm),
              decoration: BoxDecoration(
                color: OrbitColors.warning.withValues(alpha: 0.1),
                borderRadius: OrbitSpacing.borderRadiusSm,
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer_outlined, color: OrbitColors.warning, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Correction Submission Due: $_correctionDueDate',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.warning),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 6. Supervisory Committee Card with [View Supervisor Details]
  Widget _buildSupervisoryCommitteeCard() {
    if (widget.syntheticSupervision case final session?) {
      return SyntheticSupervisionPanel(
        session: session,
        surface: SupervisionSurface.candidate,
        title: 'My Supervisory Committee',
        onOpenWorkspace: widget.onNavigateToRoute == null
            ? null
            : () => widget.onNavigateToRoute!('candidate_supervision'),
      );
    }
    final effectiveList = _effectiveSupervisors;
    if (effectiveList.isEmpty) {
      return OrbitCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('MY SUPERVISORY COMMITTEE', style: OrbitTypography.sectionTitle()),
            const SizedBox(height: OrbitSpacing.sm),
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.person_search_outlined, color: OrbitColors.blueHorizon, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No Supervisors Appointed Yet',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'You are in the Pre-Research stage. Browse the academic directory and submit your PGR01 nomination to appoint your supervisory committee.',
                    style: TextStyle(fontSize: 11.5, color: OrbitColors.textMuted, height: 1.3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openPgr01Modal,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                label: const Text('Nominate Supervisor (PGR01)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('MY SUPERVISORY COMMITTEE', style: OrbitTypography.sectionTitle())),
              TextButton(
                onPressed: _openPgr02Modal,
                child: const Text('Change (PGR02)', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          ...effectiveList.map((s) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: s.role.contains('Main') ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                      child: Text(
                        s.name.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join(),
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          Text(
                            s.institutionName != null
                                ? '${s.role} · ${s.displayCategory} · ${s.institutionName}'
                                : '${s.role} · ${s.displayCategory}',
                            style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openSupervisorDetailsModal,
              icon: const Icon(Icons.badge_outlined, size: 16),
              label: const Text('View Supervisor Details'),
              style: OutlinedButton.styleFrom(
                foregroundColor: OrbitColors.blueHorizon,
                side: const BorderSide(color: OrbitColors.border),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 7. Recent Announcements Card
  Widget _buildRecentAnnouncementsCard() {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('RECENT ANNOUNCEMENTS', style: OrbitTypography.sectionTitle())),
              TextButton(
                onPressed: () => widget.onNavigateToRoute?.call('candidate_resources'),
                child: const Text('View All', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.sm + 2),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.campaign_outlined, size: 16, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Proposal Defence Window (Nov 2026)',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ),
                    const OrbitBadge(label: 'Notice', variant: OrbitBadgeVariant.info),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Submit PGR12-1 before 30 September 2026 for November session scheduling. Turnitin not required for PD.',
                  style: TextStyle(fontSize: 11, color: OrbitColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 8. Quick Form Launchers Card
  Widget _buildQuickFormsCard() {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('DOCTORAL APPLICATION FORMS', style: OrbitTypography.sectionTitle()),
          const SizedBox(height: OrbitSpacing.md),
          _buildFormLaunchTile(
            code: 'PGR01',
            title: 'Supervisor Nomination',
            subtitle: _supervisors.isEmpty
                ? 'Action Required · Nominate Main & Co-Supervisors'
                : 'Supervisors Appointed (14 Aug 2023)',
            icon: Icons.person_add_alt_1_outlined,
            onTap: _openPgr01Modal,
          ),
          _buildFormLaunchTile(
            code: 'PGR02',
            title: 'Supervisor Change / Addition',
            subtitle: _supervisors.isEmpty
                ? 'Requires appointed supervisor'
                : 'Request change or addition of supervisor',
            icon: Icons.published_with_changes_outlined,
            isGated: _supervisors.isEmpty,
            onTap: () {
              if (_supervisors.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('PGR02 requires an appointed supervisor committee. Please submit PGR01 first.'),
                    backgroundColor: OrbitColors.warning,
                  ),
                );
              } else {
                _openPgr02Modal();
              }
            },
          ),
          Builder(
            builder: (context) {
              final isSazrin = _isSazrin;
              final isAhmad = _isAhmadRazak;
              final effectiveCandId = isSazrin
                  ? 'CGS-2026-PROP'
                  : isAhmad
                      ? 'CGS-2023-8819'
                      : widget.candidateId;

              final pgr12App = isSazrin
                  ? widget.viewModel.applications.where((a) =>
                      (a.candidateId == 'CGS-2026-PROP' ||
                       a.candidateId == 'candidate_sazrin' ||
                       a.candidateId == 'CAND-SAZRIN-MOHD' ||
                       a.id == 'APP-2026-SAZRIN-PGR12-1') &&
                      a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
                      !a.isReturnedResubmission).firstOrNull
                  : isAhmad
                      ? widget.viewModel.applications.where((a) =>
                          (a.candidateId == 'CGS-2023-8819' ||
                           a.candidateId == 'CGS-2021-4412' ||
                           a.candidateId == 'candidate_ahmad' ||
                           a.id == 'APP-2026-AHMAD-PGR12-1') &&
                          a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
                          !a.isReturnedResubmission).firstOrNull
                      : widget.viewModel.applications.where((a) =>
                          a.candidateId == widget.candidateId &&
                          a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
                          !a.isReturnedResubmission).firstOrNull;

              final isSubmittedInFlight = pgr12App != null &&
                  pgr12App.stage != ApplicationStage.draft &&
                  pgr12App.stage != ApplicationStage.returnedForAction &&
                  pgr12App.stage != ApplicationStage.returnedForAmendment;

              final isReadOnly = isSubmittedInFlight ||
                  widget.viewModel.isPgr12_1CandidateReadOnly(
                    effectiveCandId,
                    applicationId: pgr12App?.id,
                  );
              final pdOutcome = widget.viewModel.getOfficialProposalDefenceOutcome(effectiveCandId);
              final isResubmission = pdOutcome == Pgr11_1AssessmentResult.resubmission;
              final isReturnedForAction = pgr12App?.stage == ApplicationStage.returnedForAction;

              String title;
              String subtitle;
              VoidCallback onTap;

              if (isResubmission || isReturnedForAction) {
                title = 'Reapply for Proposal Defence';
                subtitle = isReturnedForAction
                    ? 'PGR12-1 returned for action · Create Revision 2'
                    : 'Official Outcome: Resubmission · Create Revision 2';
                onTap = () {
                  widget.viewModel.createPgr12_1ResubmissionRevision(effectiveCandId);
                  _openPgr12_1Modal(isReadOnly: false, resubmissionVersion: 2);
                };
              } else if (isSubmittedInFlight || isReadOnly) {
                title = 'View Submitted PGR12-1';
                subtitle = pgr12App?.stage == ApplicationStage.readyForPgc
                    ? 'PGR12-1 verified & Ready for PGC review.'
                    : 'PGR12-1 submitted — awaiting supervisor verification.';
                onTap = () => _openPgr12_1Modal(
                      applicationId: pgr12App?.id,
                      isReadOnly: true,
                    );
              } else if (_effectiveSupervisors.isEmpty) {
                title = 'Proposal Defence Application';
                subtitle = 'Requires appointed supervisor';
                onTap = () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('PGR12-1 requires an appointed supervisor committee.'),
                      backgroundColor: OrbitColors.warning,
                    ),
                  );
                };
              } else {
                title = 'Proposal Defence Application';
                subtitle = 'In Preparation · Submit Chapters 1–3';
                onTap = () => _openPgr12_1Modal(isReadOnly: false);
              }

              return _buildFormLaunchTile(
                code: 'PGR12-1',
                title: title,
                subtitle: subtitle,
                icon: (isResubmission || isReturnedForAction)
                    ? Icons.replay_rounded
                    : ((isSubmittedInFlight || isReadOnly)
                        ? Icons.visibility_outlined
                        : Icons.assignment_outlined),
                isGated: !isSubmittedInFlight && !isReadOnly && _effectiveSupervisors.isEmpty,
                onTap: onTap,
              );
            },
          ),
          _buildFormLaunchTile(
            code: 'PGR12-2',
            title: 'Viva Voce Application',
            subtitle: 'Submit Examination Thesis (Chapters 1–5 Final Manuscript)',
            icon: Icons.gavel_outlined,
            onTap: _openPgr12_2Modal,
            isGated: false,
          ),
        ],
      ),
    );
  }

  Widget _buildFormLaunchTile({
    required String code,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    bool isGated = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isGated ? OrbitColors.surfaceSubdued.withValues(alpha: 0.5) : OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: OrbitSpacing.borderRadiusMd,
            side: const BorderSide(color: OrbitColors.border),
          ),
          leading: Icon(icon, color: isGated ? OrbitColors.textMuted : OrbitColors.blueHorizon, size: 20),
          title: Row(
            children: [
              Text(code, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isGated) ...[
                const SizedBox(width: 6),
                const OrbitBadge(label: 'Gated', variant: OrbitBadgeVariant.neutral),
              ],
            ],
          ),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
          trailing: Icon(
            isGated ? Icons.lock_outline : Icons.chevron_right_rounded,
            size: 18,
            color: isGated ? OrbitColors.textMuted : OrbitColors.blueHorizon,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
