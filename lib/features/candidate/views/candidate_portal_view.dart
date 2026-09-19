import 'package:flutter/material.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/models/application_models.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../models/candidate_models.dart';
import 'widgets/pgr01_submission_modal.dart';
import 'widgets/pgr02_submission_modal.dart';
import 'widgets/pgr12_1_submission_modal.dart';
import 'widgets/pgr12_2_submission_modal.dart';
import 'widgets/progress_update_modal.dart';
import 'widgets/supervisor_details_modal.dart';
import 'widgets/title_change_modal.dart';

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
  late List<AcademicSupervisor> _supervisors;
  final bool _isProposalDefencePassed = false;
  late String _currentStage;
  late String _currentSemester;

  bool get _isPreResearch =>
      widget.candidateId == 'CGS-2024-9102' ||
      widget.candidateName.toLowerCase().contains('aisyah') ||
      widget.candidateName.toLowerCase().contains('siti');

  String? get _confirmedSessionDate => widget.confirmedSessionDate;
  String? get _confirmedSessionTime => widget.confirmedSessionTime;
  String? get _confirmedSessionMeetUrl => widget.confirmedSessionMeetUrl;
  String? get _correctionDueDate => widget.correctionDueDate;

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
    if (_isPreResearch) {
      _currentResearchTitle =
          'An Investigation into Self-Directed Learning Frameworks in Malaysian Online Distance Education';
      _supervisors = const [];
      _currentStage = 'Supervisor Nomination / Pre-Research Stage';
      _currentSemester = 'Semester 1';
    } else {
      _currentResearchTitle =
          'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms';
      _currentStage = 'Proposal Stage';
      _currentSemester = 'Semester 3';
      _supervisors = const [
        AcademicSupervisor(
          name: 'Prof. Dr. Hamzah Ibrahim',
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

  void _openPgr12_1Modal() {
    Pgr121SubmissionModal.show(
      context,
      viewModel: widget.viewModel,
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      candidateEmail: widget.candidateEmail,
      programme: widget.programme,
      faculty: widget.faculty,
      researchTitle: _currentResearchTitle,
      supervisors: _supervisors,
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
      supervisors: _supervisors,
      candidateName: widget.candidateName,
      candidateId: widget.candidateId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final candidateApps = widget.viewModel.getApplicationsForCandidate(widget.candidateId);

        // Resolve active in-flight application:
        // A historical application (approved/rejected) or completed PGR01 when supervisors
        // are already appointed does not drive the candidate's active next action.
        ApplicationCase? activeApp;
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

        // Title and supervisors synchronization from active case if present
        if (activeApp != null) {
          if (activeApp.titleControl.activeTitle.isNotEmpty) {
            _currentResearchTitle = activeApp.titleControl.activeTitle;
          }
          if (activeApp.supervisors.isNotEmpty) {
            _supervisors = activeApp.supervisors;
          }
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 960;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Top Candidature Summary Banner
                  _buildCandidatureSummaryCard(isWide),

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
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.menu_book_outlined, size: 20, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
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
                                if (!_isPreResearch && _supervisors.isNotEmpty) ...[
                                  const Spacer(),
                                  const OrbitBadge(label: 'Authoritative', variant: OrbitBadgeVariant.success),
                                ],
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
                          ],
                        ),
                      ),
                      if (!_isPreResearch && _supervisors.isNotEmpty) ...[
                        const SizedBox(width: OrbitSpacing.md),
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
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.menu_book_outlined, size: 18, color: OrbitColors.blueHorizon),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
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
                          ),
                          if (!_isPreResearch && _supervisors.isNotEmpty)
                            const OrbitBadge(label: 'Authoritative', variant: OrbitBadgeVariant.success),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _currentResearchTitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: OrbitColors.textPrimary,
                          height: 1.3,
                        ),
                      ),
                      if (!_isPreResearch && _supervisors.isNotEmpty) ...[
                        const SizedBox(height: OrbitSpacing.sm),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _openTitleChangeModal,
                            icon: const Icon(Icons.edit_note_rounded, size: 16),
                            label: const Text('Apply for Title Change'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: OrbitColors.blueHorizon,
                              side: const BorderSide(color: OrbitColors.border),
                            ),
                          ),
                        ),
                      ],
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
      children: [
        Icon(icon, size: 16, color: OrbitColors.blueHorizon),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
            Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary)),
          ],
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

    final progress = ResearchWritingProgress.currentSessionProgress;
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

    if (activeApp == null) {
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
        onPressed: null,
        icon: const Icon(Icons.hourglass_top_rounded, size: 16),
        label: const Text('Under Review'),
      );
    } else if (activeApp.stage == ApplicationStage.supervisorVerification) {
      actionTitle = 'Await Supervisor Readiness Endorsement';
      actionDesc =
          'Your application dossier has been submitted to your Main Supervisor for academic readiness verification.';
      badgeVariant = OrbitBadgeVariant.warning;
      actionButton = OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.pending_actions_rounded, size: 16),
        label: const Text('Awaiting Supervisor'),
      );
    } else if (activeApp.stage == ApplicationStage.oumgcVerification) {
      actionTitle = 'Await OUMGC Administrative Verification';
      actionDesc =
          'Programme Director has endorsed your application. OUMGC is conducting administrative dossier verification.';
      badgeVariant = OrbitBadgeVariant.info;
      actionButton = OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.verified_outlined, size: 16),
        label: const Text('OUMGC Verification'),
      );
    } else if (activeApp.stage == ApplicationStage.readyForPgc ||
        activeApp.stage == ApplicationStage.submittedToPgc) {
      actionTitle = 'Await PGC / MJPAU Committee Deliberation';
      actionDesc =
          'Your case is fully verified and scheduled for formal postgraduate committee endorsement.';
      badgeVariant = OrbitBadgeVariant.success;
      actionButton = OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.account_balance_outlined, size: 16),
        label: const Text('Staged for Committee'),
      );
    } else if (activeApp.stage == ApplicationStage.returnedForAction) {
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
    } else {
      actionTitle = 'Apply for Proposal Defence (PGR12-1)';
      actionDesc =
          'Your supervisor nomination is confirmed. You may submit your Research Proposal when chapters 1-3 are ready.';
      badgeVariant = OrbitBadgeVariant.primary;
      actionButton = ElevatedButton.icon(
        onPressed: _openPgr12_1Modal,
        icon: const Icon(Icons.assignment_outlined, size: 16),
        label: const Text('Apply for Proposal Defence (PGR12-1)'),
        style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.blueHorizon, foregroundColor: Colors.white),
      );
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
                      Row(
                        children: [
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
    // Separate active candidate applications vs historical applications
    // A historical application is one that is approved/rejected, OR if it is PGR01 when supervisors are already appointed.
    final historicalApps = <ApplicationCase>[];
    final activeSubmittedApps = <ApplicationCase>[];

    for (final app in apps) {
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
              OrbitBadge(label: '${apps.length} Total Records', variant: OrbitBadgeVariant.neutral),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Prioritised active candidature processes and formal governance submission tracking',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
          ),
          const Divider(height: OrbitSpacing.lg),

          // 1. ACTIVE / CURRENT CANDIDATURE PROCESS
          if (activeApp != null && activeSubmittedApps.contains(activeApp)) ...[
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
                  Row(
                    children: [
                      const Icon(Icons.pending_actions_rounded, size: 18, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 6),
                      const Text(
                        'ACTIVE / IN-FLIGHT SUBMISSION',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
                      ),
                      const Spacer(),
                      OrbitBadge(label: activeApp.stage.label, variant: activeApp.stage.badgeVariant),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${activeApp.applicationType.formCode} — ${activeApp.applicationType.label}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activeApp.titleControl.activeTitle,
                    style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Submitted: ${activeApp.submittedDate} · Case Ref: ${activeApp.orbitCaseRef}',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                  ),
                ],
              ),
            ),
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
            // Ahmad Razak: Proposal Stage candidate with appointed supervisors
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
                  const Text(
                    'PGR12-1 — Proposal Defence Application',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _currentResearchTitle,
                    style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Supervisors Appointed (14 Aug 2023) · Submit Research Proposal (Chapters 1–3) when ready.',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _openPgr12_1Modal,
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
          ],

          // Active in-flight cases list (if any)
          if (activeSubmittedApps.isNotEmpty) ...[
            Text('ACTIVE IN-FLIGHT APPLICATIONS', style: OrbitTypography.tableHeader()),
            const SizedBox(height: 8),
            ...activeSubmittedApps.map((app) => _buildApplicationItem(app, isHistorical: false)),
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

    return Container(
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
          Row(
            children: [
              Icon(app.applicationType.icon, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${app.applicationType.formCode} — ${app.applicationType.label}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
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
          Row(
            children: [
              Text('Ref: ${app.orbitCaseRef}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
              const Spacer(),
              Text('Date: ${app.submittedDate}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }

  /// 5. Candidate Calendar & Upcoming Events Card
  Widget _buildCandidateCalendarCard() {
    final List<CandidateCalendarEvent> upcomingEvents = (_isPreResearch || _supervisors.isEmpty)
        ? const [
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
          ]
        : const [
            CandidateCalendarEvent(
              id: 'cal-1',
              title: 'Supervision Meeting (PGR12-1 Readiness Review)',
              date: '22 Sep 2026',
              time: '02:30 PM - 03:30 PM (MYT)',
              category: 'Supervision Meeting',
              status: 'Confirmed',
              meetUrl: 'https://meet.google.com/oum-sup-hamzah-ahmad',
            ),
            CandidateCalendarEvent(
              id: 'cal-2',
              title: 'PGR12-1 Proposal Defence Application Deadline (Nov Session)',
              date: '30 Sep 2026',
              time: '11:59 PM (MYT)',
              category: 'Candidature Deadline',
              status: 'Pending Action',
              description: 'Submit Chapters 1–3 and formatting checklist via PGR12-1.',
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
    final milestones = _supervisors.isEmpty
        ? [
            {
              'title': 'Doctoral Candidature Enrolment',
              'desc': 'Enrolled in Doctor of Philosophy (Education), Faculty of Education.',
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
              'actor': 'Senate Board of Examiners',
            },
          ]
        : [
            {
              'title': 'Doctoral Candidature Enrolment',
              'desc': 'Enrolled in Doctor of Philosophy (Education), Faculty of Education.',
              'date': '15 May 2023',
              'isDone': true,
              'actor': 'OUM Admissions & Graduate Centre',
            },
            {
              'title': 'Supervisory Committee Appointed',
              'desc': 'Main Supervisor: Prof. Dr. Hamzah Ibrahim · Co-Supervisor: Assoc. Prof. Dr. Noraini Ahmad.',
              'date': '14 Aug 2023',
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
              'desc': 'Official endorsement of Proposal Defence outcome (PGR11-3).',
              'date': 'Pending Defence',
              'isDone': false,
              'actor': 'MJPAU Senate Committee',
            },
            {
              'title': 'Thesis Stage & Viva Voce (PGR12-2)',
              'desc': 'Full thesis submission with Turnitin (<30%) and oral examination.',
              'date': 'Pending Proposal Completion',
              'isDone': false,
              'actor': 'Senate Board of Examiners',
            },
          ];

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

  /// 5. Confirmed Session Dates & Deadlines Card
  Widget _buildConfirmedDatesCard() {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('CONFIRMED SESSIONS & DATES', style: OrbitTypography.sectionTitle())),
              const SizedBox(width: 8),
              OrbitBadge(
                label: _confirmedSessionDate != null ? 'Official' : 'Pending Schedule',
                variant: _confirmedSessionDate != null ? OrbitBadgeVariant.info : OrbitBadgeVariant.neutral,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          if (_confirmedSessionDate != null)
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
                    children: const [
                      Icon(Icons.event_available_outlined, color: OrbitColors.blueHorizon, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Proposal Defence Session Confirmed',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: OrbitColors.blueHorizon),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Date: $_confirmedSessionDate', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  if (_confirmedSessionTime != null)
                    Text('Time: $_confirmedSessionTime', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
                  if (_confirmedSessionMeetUrl != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () {},
                      child: Row(
                        children: [
                          const Icon(Icons.video_call_outlined, color: OrbitColors.success, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _confirmedSessionMeetUrl!,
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
                      children: const [
                        Text(
                          'No Upcoming Examination Sessions Scheduled',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Your Proposal Defence session date, time, and Google Meet link will appear here once scheduled by OUMGC.',
                          style: TextStyle(fontSize: 11.5, color: OrbitColors.textMuted, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
    if (_supervisors.isEmpty) {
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
          ..._supervisors.map((s) => Container(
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
                          Text('${s.role} · ${s.institutionName}',
                              style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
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
          _buildFormLaunchTile(
            code: 'PGR12-1',
            title: 'Proposal Defence Application',
            subtitle: _supervisors.isEmpty
                ? 'Requires appointed supervisor'
                : 'In Preparation · Submit Chapters 1–3',
            icon: Icons.assignment_outlined,
            isGated: _supervisors.isEmpty,
            onTap: () {
              if (_supervisors.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('PGR12-1 requires an appointed supervisor committee.'),
                    backgroundColor: OrbitColors.warning,
                  ),
                );
              } else {
                _openPgr12_1Modal();
              }
            },
          ),
          _buildFormLaunchTile(
            code: 'PGR12-2',
            title: 'Viva Voce Application',
            subtitle: 'Submit Examination Thesis (Proposal complete required)',
            icon: Icons.gavel_outlined,
            onTap: _openPgr12_2Modal,
            isGated: true,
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
