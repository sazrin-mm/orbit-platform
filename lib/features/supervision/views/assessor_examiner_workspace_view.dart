import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../../candidate/views/admin_candidate_360_view.dart';
import '../models/academic_profile_models.dart';
import '../models/supervisee_models.dart';

enum EvaluationType {
  proposalDefence('Proposal Defence Assessor', 'PGR11-1', 300.0),
  vivaVoceInternal('Viva Voce Internal Examiner', 'PGR09-1', 700.0),
  vivaVoceExternal('Viva Voce External Examiner', 'PGR09-1', 700.0);

  const EvaluationType(this.label, this.formCode, this.honorariumAmount);
  final String label;
  final String formCode;
  final double honorariumAmount;
}

enum EvaluationStatus {
  pendingDeclaration('Pending COI Declaration', OrbitBadgeVariant.warning),
  inReading('Reading Period Active', OrbitBadgeVariant.primary),
  reportDrafting('Report In Progress', OrbitBadgeVariant.info),
  reportSubmitted('Report Submitted', OrbitBadgeVariant.success),
  recused('Recused (Conflict of Interest)', OrbitBadgeVariant.critical),
  completedPaid('Honorarium Dispatched', OrbitBadgeVariant.success);

  const EvaluationStatus(this.label, this.badgeVariant);
  final String label;
  final OrbitBadgeVariant badgeVariant;
}

enum HonorariumStatus {
  pendingSubmission('Pending Report Submission', OrbitBadgeVariant.neutral),
  verifiedPendingPgc('Report Verified · Pending FPC', OrbitBadgeVariant.warning),
  pgcEndorsed('FPC Endorsed · Queued for Finance', OrbitBadgeVariant.primary),
  paid('Dispatched to Bank Account', OrbitBadgeVariant.success);

  const HonorariumStatus(this.label, this.badgeVariant);
  final String label;
  final OrbitBadgeVariant badgeVariant;
}

class AssessmentDocketItem {
  AssessmentDocketItem({
    required this.id,
    required this.candidateId,
    required this.candidateName,
    this.supervisorName,
    required this.programme,
    required this.faculty,
    required this.researchTitle,
    required this.evaluationType,
    required this.assignedDate,
    required this.dossierAccessDeadline,
    required this.status,
    required this.honorariumStatus,
    this.hasDeclaredNoCoi = false,
    this.recusalReason,
    this.overallRecommendation,
    this.evaluationScore,
    this.writtenFeedback,
    this.submittedAt,
    this.paymentVoucherRef,
  });

  final String id;
  final String candidateId;
  final String candidateName;
  final String? supervisorName;
  final String programme;
  final String faculty;
  final String researchTitle;
  final EvaluationType evaluationType;
  final DateTime assignedDate;
  final DateTime dossierAccessDeadline;
  EvaluationStatus status;
  HonorariumStatus honorariumStatus;
  bool hasDeclaredNoCoi;
  String? recusalReason;
  String? overallRecommendation;
  double? evaluationScore;
  String? writtenFeedback;
  DateTime? submittedAt;
  String? paymentVoucherRef;

  int get totalDurationDays => dossierAccessDeadline.difference(assignedDate).inDays;
  int get remainingDays => dossierAccessDeadline.difference(DateTime.now()).inDays;
  bool get isUrgent => remainingDays <= 7 && status == EvaluationStatus.inReading;
}

/// Assessor & Examiner Workspace View for ORBIT V1 (Wave 2).
class AssessorExaminerWorkspaceView extends StatefulWidget {
  const AssessorExaminerWorkspaceView({
    super.key,
    required this.viewModel,
    this.assessorName,
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final String? assessorName;
  final ValueChanged<String>? onNavigateToRoute;

  /// Confirmed 1 calendar-month deadline calculation from assignment / dossier dispatch date
  static DateTime calculateDueOneCalendarMonth(DateTime from) {
    final nextMonth = from.month == 12 ? 1 : from.month + 1;
    final nextYear = from.month == 12 ? from.year + 1 : from.year;
    final daysInNextMonth = DateTime(nextYear, nextMonth + 1, 0).day;
    final targetDay = from.day > daysInNextMonth ? daysInNextMonth : from.day;
    return DateTime(nextYear, nextMonth, targetDay, from.hour, from.minute, from.second);
  }

  @override
  State<AssessorExaminerWorkspaceView> createState() => _AssessorExaminerWorkspaceViewState();
}

class _AssessorExaminerWorkspaceViewState extends State<AssessorExaminerWorkspaceView> {
  int _selectedTab = 0; // 0: Active Evaluations, 1: Reading Clocks, 2: Honorarium & Payment Pipeline

  late List<AssessmentDocketItem> _docketItems;

  String get _activeAssessorName =>
      widget.assessorName ?? InstitutionConfig.activeProfile.displayName;

  @override
  void initState() {
    super.initState();
    _initSampleDocket();
  }

  void _initSampleDocket() {
    final now = DateTime.now();
    _docketItems = [
      AssessmentDocketItem(
        id: 'ASM-2026-001',
        candidateId: 'CGS-2023-8822',
        candidateName: 'Siti Sarah Binti Mansor',
        supervisorName: 'Assoc. Prof. Dr. Noraini Ahmad',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        researchTitle: 'Pedagogical Digital Readiness and STEM Integration in Malaysian Secondary Schools',
        evaluationType: EvaluationType.proposalDefence,
        assignedDate: now.subtract(const Duration(days: 16)),
        dossierAccessDeadline: AssessorExaminerWorkspaceView.calculateDueOneCalendarMonth(now.subtract(const Duration(days: 16))),
        status: EvaluationStatus.inReading,
        honorariumStatus: HonorariumStatus.pendingSubmission,
        hasDeclaredNoCoi: true,
      ),
      AssessmentDocketItem(
        id: 'EXM-2026-002',
        candidateId: 'CGS-2022-7741',
        candidateName: 'David Tan Wei Lun',
        supervisorName: 'Prof. Dr. Zainal Abidin',
        programme: 'Doctor of Business Administration (DBA)',
        faculty: 'Faculty of Business and Management',
        researchTitle: 'Dynamic Capabilities and Supply Chain Resilience in Malaysian SME Manufacturing',
        evaluationType: EvaluationType.vivaVoceInternal,
        assignedDate: now.subtract(const Duration(days: 14)),
        dossierAccessDeadline: AssessorExaminerWorkspaceView.calculateDueOneCalendarMonth(now.subtract(const Duration(days: 14))),
        status: EvaluationStatus.inReading,
        honorariumStatus: HonorariumStatus.pendingSubmission,
        hasDeclaredNoCoi: true,
      ),
      AssessmentDocketItem(
        id: 'ASM-2026-003',
        candidateId: 'CGS-2023-9901',
        candidateName: 'Grace Wong Ling',
        supervisorName: 'Prof. Dr. David Wong',
        programme: 'Doctor of Philosophy (Information Technology)',
        faculty: 'Faculty of Technology & Applied Sciences',
        researchTitle: 'Machine Learning Frameworks for Adaptive Assessment in Distance Education',
        evaluationType: EvaluationType.proposalDefence,
        assignedDate: now.subtract(const Duration(days: 8)),
        dossierAccessDeadline: AssessorExaminerWorkspaceView.calculateDueOneCalendarMonth(now.subtract(const Duration(days: 8))),
        status: EvaluationStatus.inReading,
        honorariumStatus: HonorariumStatus.pendingSubmission,
        hasDeclaredNoCoi: true,
      ),
      AssessmentDocketItem(
        id: 'EXM-2026-004',
        candidateId: 'CGS-2021-5509',
        candidateName: 'Tan Kok Wah',
        supervisorName: 'Prof. Dr. Rosli bin Hashim',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        researchTitle: 'Adult Learner Self-Regulation in Asynchronous Online Academic Environments',
        evaluationType: EvaluationType.vivaVoceInternal,
        assignedDate: now.subtract(const Duration(days: 45)),
        dossierAccessDeadline: AssessorExaminerWorkspaceView.calculateDueOneCalendarMonth(now.subtract(const Duration(days: 45))),
        status: EvaluationStatus.completedPaid,
        honorariumStatus: HonorariumStatus.paid,
        hasDeclaredNoCoi: true,
        overallRecommendation: 'Pass with Minor Corrections (3 Months)',
        evaluationScore: 84.0,
        writtenFeedback: 'Excellent empirical methodology. Minor editorial refinement on chapter 4 required.',
        submittedAt: now.subtract(const Duration(days: 20)),
        paymentVoucherRef: 'PV-OUM-2026-8831',
      ),
      AssessmentDocketItem(
        id: 'COI-2026-005',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        researchTitle: 'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
        evaluationType: EvaluationType.proposalDefence,
        assignedDate: now.subtract(const Duration(days: 5)),
        dossierAccessDeadline: AssessorExaminerWorkspaceView.calculateDueOneCalendarMonth(now.subtract(const Duration(days: 5))),
        status: EvaluationStatus.recused,
        honorariumStatus: HonorariumStatus.pendingSubmission,
        hasDeclaredNoCoi: false,
        recusalReason: 'Conflict of Interest — Supervisor cannot assess/examine own candidate',
      ),
    ];
  }

  void _showCoiDeclarationDialog(AssessmentDocketItem item) {
    bool noCo1 = false;
    bool noCo2 = false;
    bool noCo3 = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final allChecked = noCo1 && noCo2 && noCo3;

          return Dialog(
            backgroundColor: OrbitColors.surface,
            shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Padding(
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.gavel_rounded, color: OrbitColors.blueHorizon, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Conflict of Interest (COI) & Impartiality Declaration',
                            style: OrbitTypography.sectionTitle(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    Text(
                      'Candidate: ${item.candidateName} (${item.candidateId})\nRole: ${item.evaluationType.label}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    const Text(
                      'Please declare and confirm impartiality before accessing the research dossier:',
                      style: TextStyle(fontSize: 12, color: OrbitColors.textSecondary),
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    CheckboxListTile(
                      value: noCo1,
                      onChanged: (v) => setDialogState(() => noCo1 = v ?? false),
                      title: const Text('I have no personal, familial, or financial relationship with the candidate.', style: TextStyle(fontSize: 12)),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    CheckboxListTile(
                      value: noCo2,
                      onChanged: (v) => setDialogState(() => noCo2 = v ?? false),
                      title: const Text('I have not co-authored publications or collaborated on research projects with the candidate within the last 5 years.', style: TextStyle(fontSize: 12)),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    CheckboxListTile(
                      value: noCo3,
                      onChanged: (v) => setDialogState(() => noCo3 = v ?? false),
                      title: const Text('I have no conflict of interest that would compromise objective and impartial academic assessment.', style: TextStyle(fontSize: 12)),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: OrbitSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            _showRecusalDialog(item);
                          },
                          icon: const Icon(Icons.block, size: 16, color: OrbitColors.error),
                          label: const Text('Recuse Due to Conflict', style: TextStyle(color: OrbitColors.error)),
                        ),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: allChecked
                                  ? () {
                                      setState(() {
                                        item.hasDeclaredNoCoi = true;
                                        item.status = EvaluationStatus.inReading;
                                      });
                                      Navigator.of(context).pop();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          backgroundColor: OrbitColors.success,
                                          content: Text('COI declaration recorded. Research dossier unlocked.'),
                                        ),
                                      );
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: OrbitColors.blueHorizon,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Accept & Proceed'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showRecusalDialog(AssessmentDocketItem item) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Formal Recusal from Evaluation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Candidate: ${item.candidateName} (${item.candidateId})'),
            const SizedBox(height: 10),
            const Text('Please state the formal reason for recusal (e.g. prior co-authorship, departmental conflict):', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Enter recusal justification...'),
            ),
          ],
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.error, foregroundColor: Colors.white),
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              setState(() {
                item.status = EvaluationStatus.recused;
                item.recusalReason = controller.text.trim();
              });
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(backgroundColor: OrbitColors.error, content: Text('Recusal logged. Secretariat notified to assign alternative assessor.')),
              );
            },
            child: const Text('Confirm Recusal'),
          ),
        ],
      ),
    );
  }

  void _showEvaluationSubmissionModal(AssessmentDocketItem item) {
    final feedbackController = TextEditingController(text: item.writtenFeedback ?? '');
    String selectedOutcome = item.overallRecommendation ?? (item.evaluationType == EvaluationType.proposalDefence ? 'Pass without correction' : 'Pass with Minor Corrections (3 Months)');
    double score = item.evaluationScore ?? 80.0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Dialog(
            backgroundColor: OrbitColors.surface,
            shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820, maxHeight: 720),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.lg),
                    decoration: const BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                      border: Border(bottom: BorderSide(color: OrbitColors.border)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.assignment_turned_in_outlined, color: OrbitColors.blueHorizon, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Official Evaluation Report: ${item.evaluationType.formCode}', style: OrbitTypography.sectionTitle()),
                              Text('Candidate: ${item.candidateName} (${item.candidateId}) · Role: ${item.evaluationType.label}', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                            ],
                          ),
                        ),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).pop()),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(OrbitSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OrbitCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('EVALUATION RUBRIC & RECOMMENDATION', style: OrbitTypography.subsectionTitle()),
                                const SizedBox(height: OrbitSpacing.md),
                                DropdownButtonFormField<String>(
                                  initialValue: selectedOutcome,
                                  decoration: const InputDecoration(labelText: 'Overall Academic Recommendation', border: OutlineInputBorder()),
                                  items: [
                                    const DropdownMenuItem(value: 'Pass without correction', child: Text('Pass without correction (Clear Pass)')),
                                    const DropdownMenuItem(value: 'Pass with Minor Corrections (3 Months)', child: Text('Pass with Minor Corrections (3 Months deadline)')),
                                    const DropdownMenuItem(value: 'Major Corrections (6 Months)', child: Text('Major Corrections (6 Months deadline)')),
                                    const DropdownMenuItem(value: 'Re-defence / Re-examination', child: Text('Re-defence / Re-examination required')),
                                    const DropdownMenuItem(value: 'Fail', child: Text('Fail (Unsatisfactory)')),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) setModalState(() => selectedOutcome = v);
                                  },
                                ),
                                const SizedBox(height: OrbitSpacing.md),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Overall Evaluator Marks (%):', style: TextStyle(fontWeight: FontWeight.w700)),
                                    Text('${score.toStringAsFixed(0)}%', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon)),
                                  ],
                                ),
                                Slider(
                                  value: score,
                                  min: 0,
                                  max: 100,
                                  divisions: 100,
                                  label: '${score.toStringAsFixed(0)}%',
                                  onChanged: (v) => setModalState(() => score = v),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: OrbitSpacing.md),
                          OrbitCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('DETAILED ACADEMIC FEEDBACK & REQUIRED AMENDMENTS', style: OrbitTypography.subsectionTitle()),
                                const SizedBox(height: OrbitSpacing.sm),
                                TextField(
                                  controller: feedbackController,
                                  maxLines: 8,
                                  decoration: const InputDecoration(
                                    border: OutlineInputBorder(),
                                    hintText: 'Provide comprehensive assessment on theoretical foundation, methodology rigor, statistical validity, and specific required corrections...',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
                    decoration: const BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
                      border: Border(top: BorderSide(color: OrbitColors.border)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Builder(
                          builder: (context) {
                            final profile = AcademicProfileRepository.getProfileByName(_activeAssessorName);
                            final isEligible = InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(profile.academicCategory);
                            if (isEligible) {
                              return Text('Honorarium upon submission: RM ${item.evaluationType.honorariumAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700, color: OrbitColors.success, fontSize: 12));
                            }
                            return const Text('Salaried OUM Faculty Duty (No Honorarium)', style: TextStyle(fontWeight: FontWeight.w600, color: OrbitColors.textSecondary, fontSize: 12));
                          },
                        ),
                        Row(
                          children: [
                            OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Save Draft')),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: () {
                                setState(() {
                                  item.status = EvaluationStatus.reportSubmitted;
                                  item.honorariumStatus = HonorariumStatus.verifiedPendingPgc;
                                  item.overallRecommendation = selectedOutcome;
                                  item.evaluationScore = score;
                                  item.writtenFeedback = feedbackController.text.trim();
                                  item.submittedAt = DateTime.now();
                                });
                                Navigator.of(context).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: OrbitColors.success,
                                    content: Text('Evaluation report submitted and queued for Faculty PG Committee review.'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.send_rounded, size: 16),
                              label: const Text('Submit Official Report'),
                              style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.blueHorizon, foregroundColor: Colors.white),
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
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeDocket = _docketItems;
    final profile = AcademicProfileRepository.getProfileByName(_activeAssessorName);
    final isExternal = InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(profile.academicCategory);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          _buildAssessorHeader(),

          const SizedBox(height: OrbitSpacing.lg),

          // Workspace Tab Switcher
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: OrbitColors.border)),
            ),
            child: Row(
              children: [
                _buildTabButton(0, 'Active Evaluations (${activeDocket.length})', Icons.assignment_outlined),
                _buildTabButton(1, 'Reading Clocks & Deadlines', Icons.timer_outlined),
                if (isExternal)
                  _buildTabButton(2, 'Honorarium & Payment Pipeline', Icons.account_balance_wallet_outlined),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Tab Content
          if (_selectedTab == 0)
            _buildActiveEvaluationsTab(activeDocket)
          else if (_selectedTab == 1)
            _buildReadingClocksTab(activeDocket)
          else if (isExternal)
            _buildHonorariumTab()
          else
            _buildActiveEvaluationsTab(activeDocket),
        ],
      ),
    );
  }

  Widget _buildAssessorHeader() {
    final profile = AcademicProfileRepository.getProfileByName(_activeAssessorName);

    return OrbitCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: OrbitColors.purpleGradient,
              borderRadius: OrbitSpacing.borderRadiusMd,
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.gavel_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: OrbitSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Assessor & Thesis Examiner Workspace',
                      style: OrbitTypography.pageTitle().copyWith(fontSize: 20),
                    ),
                    const SizedBox(width: 8),
                    OrbitBadge(
                      label: profile.academicRank,
                      variant: OrbitBadgeVariant.secondary,
                    ),
                    const SizedBox(width: 8),
                    OrbitBadge(
                      label: 'Assessor & Examiner Verified',
                      variant: OrbitBadgeVariant.success,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Academic Identity: $_activeAssessorName · Official Reading Clocks, COI Clearance & Honorarium Governance',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(int index, String label, IconData icon) {
    final isSelected = _selectedTab == index;
    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? OrbitColors.blueHorizon : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textMuted),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveEvaluationsTab(List<AssessmentDocketItem> docket) {
    return Column(
      children: docket.map((item) {
        final isRecused = item.status == EvaluationStatus.recused;

        return Container(
          margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
          child: OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    OrbitBadge(label: item.evaluationType.formCode, variant: OrbitBadgeVariant.primary),
                    const SizedBox(width: 8),
                    Text(item.evaluationType.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const Spacer(),
                    OrbitBadge(label: item.status.label, variant: item.status.badgeVariant),
                    const SizedBox(width: 8),
                    OrbitBadge(
                      label: '${item.remainingDays}d remaining',
                      variant: item.isUrgent ? OrbitBadgeVariant.critical : OrbitBadgeVariant.secondary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(item.candidateName, style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: 2),
                Text(
                  '${item.candidateId} · ${item.programme} · ${item.faculty}'
                  '${item.supervisorName != null ? ' · Supervisor: ${item.supervisorName}' : ''}',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
                const SizedBox(height: 6),
                Text('Research Title: ${item.researchTitle}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary)),
                if (isRecused && item.recusalReason != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: OrbitColors.critical.withValues(alpha: 0.08),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.gavel_rounded, color: OrbitColors.critical, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'RECUSAL ENFORCED: ${item.recusalReason!}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.critical),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (InstitutionalHonorariumPolicy.isAcademicEligibleForHonorarium(
                        AcademicProfileRepository.getProfileByName(_activeAssessorName).academicCategory))
                      Row(
                        children: [
                          const Icon(Icons.monetization_on_outlined, size: 16, color: OrbitColors.success),
                          const SizedBox(width: 4),
                          Text('Honorarium: RM ${item.evaluationType.honorariumAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: OrbitColors.success)),
                          const SizedBox(width: 16),
                          OrbitBadge(label: item.honorariumStatus.label, variant: item.honorariumStatus.badgeVariant),
                        ],
                      )
                    else
                      const SizedBox.shrink(),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () {
                            AdminCandidate360Modal.show(
                              context,
                              candidateId: item.candidateId,
                              candidateName: item.candidateName,
                              programme: item.programme,
                              faculty: item.faculty,
                              intake: 'Authoritative',
                              currentStage: item.evaluationType.label,
                              researchTitle: item.researchTitle,
                              viewModel: widget.viewModel,
                            );
                          },
                          child: const Text('360 Profile'),
                        ),
                        if (isRecused)
                          const Chip(
                            label: Text('Ineligible to Assess (COI)', style: TextStyle(fontSize: 11, color: OrbitColors.critical)),
                            backgroundColor: OrbitColors.surfaceSubdued,
                          )
                        else if (!item.hasDeclaredNoCoi)
                          ElevatedButton.icon(
                            onPressed: () => _showCoiDeclarationDialog(item),
                            icon: const Icon(Icons.verified_user_outlined, size: 16),
                            label: const Text('COI Declaration'),
                            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.warning, foregroundColor: Colors.black87),
                          )
                        else if (item.status == EvaluationStatus.inReading || item.status == EvaluationStatus.reportDrafting)
                          ElevatedButton.icon(
                            onPressed: () => _showEvaluationSubmissionModal(item),
                            icon: const Icon(Icons.rate_review_outlined, size: 16),
                            label: const Text('Submit Evaluation Report'),
                            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.blueHorizon, foregroundColor: Colors.white),
                          )
                        else if (item.status == EvaluationStatus.reportSubmitted)
                          ElevatedButton.icon(
                            onPressed: () => _showEvaluationSubmissionModal(item),
                            icon: const Icon(Icons.edit_note, size: 16),
                            label: const Text('View/Update Report'),
                            style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.success, foregroundColor: Colors.white),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReadingClocksTab(List<AssessmentDocketItem> docket) {
    return Column(
      children: docket.map((item) {
        final totalDays = item.dossierAccessDeadline.difference(item.assignedDate).inDays;
        final elapsedDays = DateTime.now().difference(item.assignedDate).inDays.clamp(0, totalDays);
        final progressFraction = totalDays > 0 ? (elapsedDays / totalDays).clamp(0.0, 1.0) : 1.0;

        return Container(
          margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
          child: OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${item.evaluationType.label} Reading Period', style: OrbitTypography.subsectionTitle()),
                    OrbitBadge(
                      label: item.remainingDays >= 0 ? '${item.remainingDays} Days Left' : 'Overdue',
                      variant: item.remainingDays < 7 ? OrbitBadgeVariant.critical : OrbitBadgeVariant.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Candidate: ${item.candidateName} (${item.candidateId})'
                  '${item.supervisorName != null ? ' · Supervisor: ${item.supervisorName}' : ''}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Reading Period: 1 Month · Due ${item.dossierAccessDeadline.day}/${item.dossierAccessDeadline.month}/${item.dossierAccessDeadline.year} · ${item.remainingDays} Days Remaining',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                    ),
                    Text(
                      'Assigned: ${item.assignedDate.day}/${item.assignedDate.month}/${item.assignedDate.year}',
                      style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progressFraction,
                    minHeight: 8,
                    backgroundColor: OrbitColors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(item.isUrgent ? OrbitColors.error : OrbitColors.blueHorizon),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHonorariumTab() {
    final paidTotal = _docketItems
        .where((i) => i.honorariumStatus == HonorariumStatus.paid)
        .fold(0.0, (sum, i) => sum + i.evaluationType.honorariumAmount);
    final pendingTotal = _docketItems
        .where((i) => i.honorariumStatus != HonorariumStatus.paid)
        .fold(0.0, (sum, i) => sum + i.evaluationType.honorariumAmount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TOTAL HONORARIUM PAID', style: OrbitTypography.tableHeader(color: OrbitColors.success)),
                    const SizedBox(height: 6),
                    Text('RM ${paidTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: OrbitColors.success)),
                    const SizedBox(height: 4),
                    const Text('Dispatched directly to verified payment account', style: TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PENDING DISBURSEMENT', style: OrbitTypography.tableHeader(color: OrbitColors.warning)),
                    const SizedBox(height: 6),
                    Text('RM ${pendingTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: OrbitColors.warning)),
                    const SizedBox(height: 4),
                    const Text('Upon FPC endorsement & Finance verification', style: TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: OrbitSpacing.lg),
        OrbitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('HONORARIUM CLAIMS & DISBURSEMENT LEDGER', style: OrbitTypography.subsectionTitle()),
              const SizedBox(height: OrbitSpacing.md),
              Table(
                columnWidths: const {
                  0: FlexColumnWidth(1.2),
                  1: FlexColumnWidth(2.0),
                  2: FlexColumnWidth(1.8),
                  3: FlexColumnWidth(1.2),
                  4: FlexColumnWidth(1.8),
                  5: FlexColumnWidth(1.4),
                },
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: OrbitColors.surfaceSubdued, border: Border(bottom: BorderSide(color: OrbitColors.border))),
                    children: [
                      _buildTableHeaderCell('Claim ID'),
                      _buildTableHeaderCell('Candidate / Examination'),
                      _buildTableHeaderCell('Evaluation Role'),
                      _buildTableHeaderCell('Amount'),
                      _buildTableHeaderCell('Disbursement Status'),
                      _buildTableHeaderCell('Voucher Ref'),
                    ],
                  ),
                  ..._docketItems.map((item) => TableRow(
                        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: OrbitColors.borderSubtle))),
                        children: [
                          Padding(padding: const EdgeInsets.all(8), child: Text(item.id, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5))),
                          Padding(padding: const EdgeInsets.all(8), child: Text('${item.candidateName}\n(${item.candidateId})', style: const TextStyle(fontSize: 11.5))),
                          Padding(padding: const EdgeInsets.all(8), child: Text(item.evaluationType.label, style: const TextStyle(fontSize: 11.5))),
                          Padding(padding: const EdgeInsets.all(8), child: Text('RM ${item.evaluationType.honorariumAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5, color: OrbitColors.success))),
                          Padding(padding: const EdgeInsets.all(8), child: OrbitBadge(label: item.honorariumStatus.label, variant: item.honorariumStatus.badgeVariant)),
                          Padding(padding: const EdgeInsets.all(8), child: Text(item.paymentVoucherRef ?? '—', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted))),
                        ],
                      )),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTableHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Text(text, style: OrbitTypography.tableHeader()),
    );
  }
}
