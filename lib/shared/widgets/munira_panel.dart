import 'package:flutter/material.dart';
import '../../config/institution_config.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import 'orbit_badge.dart';

/// Embedded MUNIRA launcher and slide-over panel preview.
///
/// MUNIRA = Multifunctional University Navigation, Intelligence & Research Assistant
/// Role: Enterprise Digital Research Officer
class MuniraPanel extends StatefulWidget {
  const MuniraPanel({
    super.key,
    required this.onClose,
  });

  final VoidCallback onClose;

  static void show(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'MUNIRA Assistant',
      barrierColor: Colors.black.withValues(alpha: 0.3),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, anim1, anim2) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: 440,
              height: double.infinity,
              child: MuniraPanel(
                onClose: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: anim1,
            curve: Curves.easeOutCubic,
          )),
          child: child,
        );
      },
    );
  }

  @override
  State<MuniraPanel> createState() => _MuniraPanelState();
}

class _MuniraPanelState extends State<MuniraPanel> {
  final TextEditingController _promptController = TextEditingController();
  String? _activeAnswerTitle;
  String? _activeAnswerContent;
  bool _isGenerating = false;

  List<Map<String, String>> get _suggestedPrompts {
    if (InstitutionConfig.activeProfile.isCandidate) {
      return const [
        {
          'prompt': 'What should I do next?',
          'title': 'Candidature Next Action Guidance',
          'response':
              'Based on your active candidature (Doctor of Philosophy in Education, Semester 7):\n\n'
                  '• Your Supervisory Committee (Prof. Dr. Hamzah Ibrahim & Assoc. Prof. Dr. Noraini Ahmad) is fully appointed.\n'
                  '• Your current research stage is Proposal Stage.\n'
                  '• Immediate Next Step: Finalise your research proposal chapters 1-3 with your supervisors and apply for Proposal Defence via PGR12-1.\n'
                  '• Note: Turnitin originality report is NOT required for PGR12-1 Proposal Defence.',
        },
        {
          'prompt': 'How do I apply for Proposal Defence?',
          'title': 'PGR12-1 Proposal Defence Application Procedure',
          'response':
              'To apply for Proposal Defence:\n\n'
                  '1. Go to My Candidature > Home and click "Apply for Proposal Defence (PGR12-1)".\n'
                  '2. Verify your approved Research Proposal Title (max 16 words).\n'
                  '3. Upload your Research Proposal Manuscript (PDF, Chapters 1-3) or provide an accessible Google Drive link.\n'
                  '4. Attach your completed Proposal Formatting Checklist.\n'
                  '5. Complete the candidate declaration and submit.\n\n'
                  'Your Main Supervisor will verify readiness and propose assessors before forwarding to the Programme Director and OUMGC.',
        },
        {
          'prompt': 'What documents do I need for PGR12-1?',
          'title': 'PGR12-1 Required Documentation',
          'response':
              'For PGR12-1 Proposal Defence, you require:\n\n'
                  '1. Research Proposal Manuscript (PDF containing Chapters 1-3: Introduction, Literature Review, and Research Methodology with References).\n'
                  '2. Proposal Formatting Checklist (verifying font, margins, spacing, APA citation style).\n\n'
                  'Important Rule: Turnitin Similarity Report is NOT required for Proposal Defence submission.',
        },
        {
          'prompt': 'Explain the Proposal Defence process.',
          'title': 'OUMGC Proposal Defence Lifecycle',
          'response':
              'The Proposal Defence workflow comprises:\n\n'
                  '1. Candidate Submission (PGR12-1)\n'
                  '2. Main Supervisor Readiness Endorsement & Assessor Nomination\n'
                  '3. Programme Director Faculty Review & Endorsement\n'
                  '4. OUMGC Secretariat Eligibility Verification\n'
                  '5. PGC Review & Endorsement\n'
                  '6. MJPAU Final Approval\n'
                  '7. OUMGC Official Session Scheduling & Panel Notice\n'
                  '8. Oral Defence Presentation & Outcome Release (PGR11-3)',
        },
        {
          'prompt': 'How do I request a change of supervisor?',
          'title': 'PGR02 Supervisor Change Guide',
          'response':
              'If you need to change or add a supervisor:\n\n'
                  '1. Go to My Candidature > Home and locate Quick Forms > "Request Supervisor Change (PGR02)".\n'
                  '2. Specify your proposed Main or Co-Supervisor.\n'
                  '3. Provide a clear academic or methodological justification.\n'
                  '4. Submit for Programme Director review and PGC/MJPAU governance approval.',
        },
        {
          'prompt': 'When can I apply for Viva?',
          'title': 'PGR12-2 Viva Voce Eligibility Gating',
          'response':
              'Viva Voce (PGR12-2) becomes available ONLY after you have successfully passed your Proposal Defence (PGR12-1), completed your full doctoral thesis manuscript, and obtained a Turnitin Similarity Index report strictly below 30% (< 30%).',
        },
        {
          'prompt': 'Show my upcoming deadlines.',
          'title': 'Candidate Key Deadlines & Schedule',
          'response':
              'Current deadlines for your candidature (Ahmad Razak Bin Ismail, CGS-2023-8819):\n\n'
                  '• Proposal Submission Window: Open (Target Defence: Current Semester)\n'
                  '• Semester 7 Progress Update: Due to Main Supervisor via Draft Submission Tray\n'
                  '• Official Defence Session: Awaiting PGR12-1 submission and OUMGC scheduling.',
        },
        {
          'prompt': 'Where can I find the Proposal / Thesis formatting guide?',
          'title': 'OUM Thesis & Formatting Resources',
          'response':
              'You can access all official formatting documents in the Resources section:\n\n'
                  '• Go to Resources > Knowledge Centre > Proposal / Thesis Formatting Guide\n'
                  '• Download: OUM Doctoral Thesis Formatting Guidelines (PDF)\n'
                  '• Download: Proposal Formatting Checklist & Title Page Template (DOCX)',
        },
      ];
    }

    if (InstitutionConfig.activeProfile.isSupervisor || InstitutionConfig.activeProfile.isCoSupervisor) {
      return const [
        {
          'prompt': 'What supervisee actions require my attention?',
          'title': 'Supervisory Actions Triage',
          'response':
              'As Main Supervisor, your current action queue includes:\n\n'
                  '• 1 Pending Proposal Defence Endorsement (PGR12-1) for Ahmad Razak Bin Ismail.\n'
                  '• 1 Supervisee in Proposal Correction Stage (Chong Mei Ling, 62 days remaining).\n'
                  '• 1 PGR03 Progress Verification submitted by candidate.\n\n'
                  'Action: Open My Supervisees Docket > Verify Progress or Review & Endorse.',
        },
        {
          'prompt': 'How do I verify PGR03 progress with 30/30/30/10 weighting?',
          'title': 'PGR03 Progress Verification Guide',
          'response':
              'Under OUM Academic Regulations, PGR03 proposal writing progress is weighted as:\n\n'
                  '• Chapter 1 (Introduction & Objectives): 30%\n'
                  '• Chapter 2 (Literature Review & Framework): 30%\n'
                  '• Chapter 3 (Research Methodology): 30%\n'
                  '• Formatting & References: 10%\n\n'
                  'You can independently adjust chapter completion sliders to certify supervisor rating or return for revision.',
        },
        {
          'prompt': 'What is my current supervisory capacity limit?',
          'title': 'MQA & OUM Supervisory Workload Policy',
          'response':
              'Under MQA Standards for Postgraduate Studies and OUM regulations:\n\n'
                  '• Professor / Assoc. Professor Maximum Doctoral Capacity: 5 Main Supervisees / 10 Total (including Co-Supervision).\n'
                  '• Master\'s candidates are tracked separately and not counted in V1 doctoral quotas.',
        },
      ];
    }

    if (InstitutionConfig.activeProfile.isAssessor || InstitutionConfig.activeProfile.isExaminer) {
      return const [
        {
          'prompt': 'What are the official reading clock durations?',
          'title': 'Evaluation Reading Clock Standards',
          'response':
              'Official OUM evaluation timelines:\n\n'
                  '• Proposal Defence Assessment (PGR11-1): 30 Days (1 Month).\n'
                  '• Viva Voce Thesis Examination (PGR09-1): 60 Days (2 Months).\n\n'
                  'Assessor reports must be submitted before the countdown expires to ensure timely panel scheduling.',
        },
        {
          'prompt': 'How does honorarium payment work?',
          'title': 'Honorarium Disbursement Pipeline',
          'response':
              'Honorarium fee schedule:\n\n'
                  '• Proposal Defence Assessor: RM 250.00\n'
                  '• Viva Voce Internal Examiner: RM 800.00\n'
                  '• Viva Voce External Examiner: RM 1,200.00\n\n'
                  'Pipeline: Submit Report -> Verified by CGS Secretariat -> Endorsed by Faculty PG Committee -> Dispatched to Verified Bank Account.',
        },
      ];
    }

    if (InstitutionConfig.activeProfile.isProgrammeDirector) {
      return const [
        {
          'prompt': 'What cases need Programme Director endorsement?',
          'title': 'Programme Director Decision Queue',
          'response':
              'You have cases awaiting academic endorsement:\n\n'
                  '• PGR01 Supervisor Nominations awaiting qualification and workload verification.\n'
                  '• PGR12-1 Proposal Defence submissions awaiting assessor panel vetting.\n'
                  '• PGR12-2 Viva Voce submissions awaiting thesis examiner vetting.\n\n'
                  'Open PD Action Centre to review dossiers and issue official faculty decisions.',
        },
      ];
    }

    return const [
      {
        'prompt': 'What needs my attention today?',
        'title': 'Daily Manager Triage Summary',
        'response':
            'Today you have 34 active items requiring attention:\n\n'
                '• 4 Examiner Reports are overdue (>14 days past evaluation deadline).\n'
                '• 3 Assessor Reports are overdue for Proposal Defence candidates.\n'
                '• 11 Candidates have major/minor corrections due within 30 days.\n'
                '• 8 Candidates are approaching maximum study period thresholds in Semester 10+.\n\n'
                'Recommendation: Prioritise the 4 overdue Examiner Reports to unblock pending Viva scheduling.',
      },
      {
        'prompt': 'Which Viva cases are delayed?',
        'title': 'Viva Schedule Delay Analysis',
        'response':
            '3 Viva Voce cases are currently delayed waiting for external examiner feedback:\n\n'
                '1. CGS-2022-4412 (Priya Subramaniam, PhD IT) — Overdue 12 days (Assoc. Prof. Dr. K. Lim).\n'
                '2. CGS-2021-3904 (David Tan, DBA) — Overdue 8 days (Prof. Dr. M. Yusof).\n'
                '3. CGS-2023-1102 (Siti Sarah, PhD Edu) — External report received, awaiting chairperson appointment.',
      },
      {
        'prompt': 'Show Candidates at maximum study period risk.',
        'title': 'Maximum Candidature Risk Cohort',
        'response':
            '8 candidates are flagged at critical candidature duration (>5 years PhD / >3 years Master):\n\n'
                '• 5 PhD Candidates currently in Semester 12 (Formal extension appeal pending PGC endorsement).\n'
                '• 3 Master Candidates nearing final submission deadline in 45 days.\n\n'
                'Suggested Action: Trigger automated supervisor notice and schedule PGC case review.',
      },
      {
        'prompt': "Explain this month's PD/Viva performance.",
        'title': "Monthly PD & Viva Performance Brief",
        'response':
            'PD/Viva session completion is tracking at 64.7% of annual target (97 completed out of 150 target YTD).\n\n'
                '• Average turnaround from thesis submission to Viva notice: 28.5 days (Target benchmark: ≤30 days).\n'
                '• Panel report compliance rate: 84.5% on-time submission.\n'
                '• Candidate progression on-track index: 89.2%.',
      },
    ];
  }

  void _selectPrompt(Map<String, String> item) {
    setState(() {
      _promptController.text = item['prompt']!;
      _isGenerating = true;
      _activeAnswerTitle = null;
      _activeAnswerContent = null;
    });

    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _activeAnswerTitle = item['title'];
        _activeAnswerContent = item['response'];
      });
    });
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: OrbitColors.surface,
        border: Border(
          left: BorderSide(color: OrbitColors.border, width: 1),
        ),
        boxShadow: OrbitSpacing.popoverShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // MUNIRA Header
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            decoration: const BoxDecoration(
              gradient: OrbitColors.muniraGradient,
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(OrbitSpacing.xs),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: OrbitSpacing.borderRadiusMd,
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'MUNIRA',
                                    style: OrbitTypography.sectionTitle(
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Enterprise Digital Research Officer',
                                    style: OrbitTypography.bodySmall(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: widget.onClose,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        splashRadius: 20,
                        tooltip: 'Close MUNIRA',
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbitSpacing.sm),
                  Text(
                    'Multifunctional University Navigation, Intelligence & Research Assistant',
                    style: OrbitTypography.bodySmall(
                      color: Colors.white.withValues(alpha: 0.75),
                    ).copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ),

          // Prototype Notice Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.md,
              vertical: OrbitSpacing.xs + 2,
            ),
            color: OrbitColors.aiLight,
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: OrbitColors.muniraViolet,
                ),
                const SizedBox(width: OrbitSpacing.xs),
                Expanded(
                  child: Text(
                    'Preview mode: Sample prompts demonstrate intelligence queries.',
                    style: OrbitTypography.bodySmall(
                      color: OrbitColors.muniraViolet,
                    ).copyWith(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),

          // Main Interactive Body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              children: [
                Text(
                  InstitutionConfig.activeProfile.isCandidate
                      ? 'Suggested Candidate Queries'
                      : 'Suggested Manager Directives',
                  style: OrbitTypography.subsectionTitle(
                    color: OrbitColors.textPrimary,
                  ),
                ),
                const SizedBox(height: OrbitSpacing.sm),
                ..._suggestedPrompts.map((item) {
                  final isSelected = _promptController.text == item['prompt'];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: OrbitSpacing.xs + 2),
                    child: InkWell(
                      onTap: () => _selectPrompt(item),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: OrbitSpacing.md,
                          vertical: OrbitSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? OrbitColors.aiLight
                              : OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(
                            color: isSelected
                                ? OrbitColors.muniraViolet
                                : OrbitColors.border,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 14,
                              color: OrbitColors.muniraViolet,
                            ),
                            const SizedBox(width: OrbitSpacing.xs + 2),
                            Expanded(
                              child: Text(
                                item['prompt']!,
                                style: OrbitTypography.body(
                                  color: OrbitColors.textPrimary,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ).copyWith(fontSize: 12.5),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: OrbitColors.textDisabled,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                const SizedBox(height: OrbitSpacing.lg),

                // Response Area
                if (_isGenerating)
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.xl),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              OrbitColors.muniraViolet,
                            ),
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Text(
                          'MUNIRA is querying OUM research intelligence...',
                          style: OrbitTypography.bodySmall(
                            color: OrbitColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_activeAnswerTitle != null &&
                    _activeAnswerContent != null)
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.surface,
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(
                        color: OrbitColors.muniraViolet.withValues(alpha: 0.3),
                        width: 1,
                      ),
                      boxShadow: OrbitSpacing.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const OrbitBadge(
                              label: 'AI Synthesis',
                              variant: OrbitBadgeVariant.violet,
                              icon: Icons.auto_awesome_rounded,
                            ),
                            const Spacer(),
                            Text(
                              'Just now',
                              style: OrbitTypography.bodySmall(
                                color: OrbitColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.sm),
                        Text(
                          _activeAnswerTitle!,
                          style: OrbitTypography.subsectionTitle(
                            color: OrbitColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.xs),
                        Text(
                          _activeAnswerContent!,
                          style: OrbitTypography.body(
                            color: OrbitColors.textSecondary,
                          ).copyWith(fontSize: 13, height: 1.5),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Bottom Input Field
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: const BoxDecoration(
              color: OrbitColors.surface,
              border: Border(
                top: BorderSide(color: OrbitColors.border, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promptController,
                    decoration: InputDecoration(
                      hintText: 'Ask MUNIRA a research query...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: OrbitColors.muniraViolet,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(
                          Icons.send_rounded,
                          size: 18,
                          color: OrbitColors.muniraViolet,
                        ),
                        onPressed: () {
                          if (_promptController.text.isNotEmpty) {
                            _selectPrompt({
                              'prompt': _promptController.text,
                              'title': 'Ad-hoc Management Query',
                              'response':
                                  'Query processed: "${_promptController.text}". In future milestones, live neural synthesis will connect to institutional records.',
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
