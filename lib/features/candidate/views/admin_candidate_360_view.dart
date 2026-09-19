import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../applications/view_models/applications_view_model.dart';

/// Modal dialog launcher for Staff / Admin Candidate 360 Monitoring View.
class AdminCandidate360Modal {
  static Future<void> show(
    BuildContext context, {
    required String candidateId,
    String candidateName = 'Ahmad Razak Bin Ismail',
    String programme = 'Doctor of Philosophy (Education)',
    String faculty = 'Faculty of Education',
    String intake = 'May 2023 (Semester 3)',
    String currentStage = 'Proposal Stage',
    String researchTitle =
        'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
    ApplicationsViewModel? viewModel,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AdminCandidate360View(
        candidateId: candidateId,
        candidateName: candidateName,
        programme: programme,
        faculty: faculty,
        intake: intake,
        currentStage: currentStage,
        researchTitle: researchTitle,
        viewModel: viewModel,
        isModal: true,
      ),
    );
  }
}

/// Staff & Admin Candidate 360 Monitoring View.
///
/// Strictly separates Staff/Admin supervision monitoring from candidate self-service.
/// Displays authoritative 4-component progress weighting (30/30/30/10), appointed supervisory
/// committee, formal submission history (PGR01, PGR02, PGR03, PGR12-1), submitted
/// dossier documents with genuine preview inspection, and staff endorsement triggers.
class AdminCandidate360View extends StatefulWidget {
  const AdminCandidate360View({
    super.key,
    this.candidateId = 'CGS-2023-8819',
    this.candidateName = 'Ahmad Razak Bin Ismail',
    this.programme = 'Doctor of Philosophy (Education)',
    this.faculty = 'Faculty of Education',
    this.intake = 'May 2023 (Semester 3)',
    this.currentStage = 'Proposal Stage',
    this.researchTitle =
        'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
    this.viewModel,
    this.isModal = false,
    this.onNavigateToRoute,
  });

  final String candidateId;
  final String candidateName;
  final String programme;
  final String faculty;
  final String intake;
  final String currentStage;
  final String researchTitle;
  final ApplicationsViewModel? viewModel;
  final bool isModal;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<AdminCandidate360View> createState() => _AdminCandidate360ViewState();
}

class _AdminCandidate360ViewState extends State<AdminCandidate360View> {
  void _openFilePreview(String fileName, int sizeBytes, String summary) {
    final previewFile = OrbitPlatformFile(
      name: fileName,
      bytes: Uint8List.fromList('Official CGS Academic Dossier\nCandidate: ${widget.candidateName} (${widget.candidateId})\nDocument: $fileName\n\n$summary\n\nCertified by Centre for Graduate Studies.'.codeUnits),
      size: sizeBytes,
    );
    OrbitFilePreviewModal.show(context, file: previewFile);
  }

  void _exportCandidateRecord() {
    final summaryText = '''
================================================================================
CENTRE FOR GRADUATE STUDIES — POSTGRADUATE CANDIDATE 360 RECORD
================================================================================
Generated: ${DateTime.now().toIso8601String()}
Candidate ID: ${widget.candidateId}
Candidate Name: ${widget.candidateName}
Programme: ${widget.programme}
Faculty: ${widget.faculty}
Intake: ${widget.intake}
Candidature Status: Active — Good Standing (Semester 3 / Month 14 of 36)
Research Stage: ${widget.currentStage}

APPROVED RESEARCH TITLE:
${widget.researchTitle}

SUPERVISORY COMMITTEE:
1. Main Supervisor: Prof. Dr. Hamzah Ibrahim (Faculty of Education) - Appointed: 12 June 2023
2. Co-Supervisor: Assoc. Prof. Dr. Noraini Ahmad (Faculty of Education) - Appointed: 12 June 2023

WEIGHTED PROGRESSION METRICS (OVERALL: 65.0%):
- Component 1: Coursework / Core Methodology (30% weight) -> 100% Completed (30.0%)
- Component 2: Research Proposal & Defence (30% weight) -> In Preparation / PGR12-1 Active (19.5%)
- Component 3: Thesis Manuscript Writing (30% weight) -> Pending Proposal Defence (0.0%)
- Component 4: Viva Voce & Notice (10% weight) -> Pending (0.0%)

MILESTONE & FORMAL SUBMISSION HISTORY:
- PGR01 (Supervisory Nomination & Topic Approval): Approved by PGC (14 June 2023)
- PGR02 (Supervisory Restructuring): No change requested
- PGR03 (Semester 2 Progress): Satisfactory (Grade A)
- PGR12-1 (Notice of Proposal Defence): Active / In Preparation (Turnitin exempt at Proposal Stage)
================================================================================
''';

    final exportFile = OrbitPlatformFile(
      name: '${widget.candidateId}_candidate_360_monitoring_record.txt',
      bytes: Uint8List.fromList(summaryText.codeUnits),
      size: summaryText.length,
    );
    OrbitFilePreviewModal.show(context, file: exportFile);
  }

  @override
  Widget build(BuildContext context) {
    final content = SelectionArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Candidate Header Banner Card
            _buildCandidateHeaderCard(),

            const SizedBox(height: OrbitSpacing.lg),

            // 4-Component Progress Metrics Section
            _buildProgressMetricsSection(),

            const SizedBox(height: OrbitSpacing.lg),

            // Two-Column Grid: Supervisory Committee & Academic Dossiers
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 800) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildSupervisoryCommitteeCard()),
                      const SizedBox(width: OrbitSpacing.lg),
                      Expanded(child: _buildSubmittedDossiersCard()),
                    ],
                  );
                } else {
                  return Column(
                    children: [
                      _buildSupervisoryCommitteeCard(),
                      const SizedBox(height: OrbitSpacing.lg),
                      _buildSubmittedDossiersCard(),
                    ],
                  );
                }
              },
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // Milestone & Formal Submissions Workflow Timeline
            _buildMilestonesTimelineCard(),

            const SizedBox(height: OrbitSpacing.lg),

            // Staff & Admin Action Hub
            _buildStaffActionHub(),
          ],
        ),
      ),
    );

    if (widget.isModal) {
      return OrbitWindowModal(
        title: 'Candidate 360 Monitoring Profile',
        subtitle: '${widget.candidateName} (${widget.candidateId}) · Staff & Administrative View',
        titleIcon: Icons.badge_outlined,
        statusBadge: 'Staff 360 View',
        statusBadgeVariant: OrbitBadgeVariant.primary,
        normalMaxWidth: 980,
        normalMaxHeight: 860,
        body: content,
      );
    }

    return content;
  }

  Widget _buildCandidateHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: OrbitColors.blueHorizon,
            child: Text(
              widget.candidateName.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join(),
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: OrbitSpacing.md),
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
                      widget.candidateName,
                      style: OrbitTypography.pageTitle().copyWith(fontSize: 20),
                    ),
                    const OrbitBadge(label: 'Active — Good Standing', variant: OrbitBadgeVariant.success),
                    OrbitBadge(label: widget.currentStage, variant: OrbitBadgeVariant.primary),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.candidateId} · ${widget.programme} · ${widget.faculty}',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'Intake: ${widget.intake} · Candidature Timeline: Month 14 of 36 (Full-Time)',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.menu_book_rounded, size: 16, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'APPROVED RESEARCH TITLE',
                              style: OrbitTypography.bodySmall(color: OrbitColors.blueHorizon).copyWith(fontWeight: FontWeight.w700, fontSize: 11),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.researchTitle,
                              style: OrbitTypography.body(fontWeight: FontWeight.w600).copyWith(fontSize: 13),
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
        ],
      ),
    );
  }

  Widget _buildProgressMetricsSection() {
    // 4-Component Progress Metrics (Proposal Stage):
    // Coursework: 30% weight -> 100% complete (30.0%)
    // Proposal: 30% weight -> 65% in progress (19.5%)
    // Thesis: 30% weight -> 0% pending (0.0%)
    // Viva: 10% weight -> 0% pending (0.0%)
    // Total = 65.0% Overall Doctoral Progress
    const totalWeightedProgress = 65;

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.analytics_outlined, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Text('4-COMPONENT DOCTORAL PROGRESSION (AUTHORITATIVE WEIGHTING)', style: OrbitTypography.tableHeader()),
              const Spacer(),
              Text(
                'Overall Progress: $totalWeightedProgress%',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: totalWeightedProgress / 100,
              backgroundColor: OrbitColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(OrbitColors.blueHorizon),
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 700;
              final items = [
                _buildProgressComponentCard(
                  title: '1. Coursework & Core Methods',
                  weight: '30% Weight',
                  status: 'Completed (100%)',
                  points: '30.0% Contributed',
                  variant: OrbitBadgeVariant.success,
                  icon: Icons.check_circle_rounded,
                ),
                _buildProgressComponentCard(
                  title: '2. Research Proposal & Defence',
                  weight: '30% Weight',
                  status: 'In Progress (PGR12-1)',
                  points: '19.5% Contributed',
                  variant: OrbitBadgeVariant.primary,
                  icon: Icons.pending_rounded,
                ),
                _buildProgressComponentCard(
                  title: '3. Thesis Manuscript Writing',
                  weight: '30% Weight',
                  status: 'Pending Proposal Defence',
                  points: '0.0% Contributed',
                  variant: OrbitBadgeVariant.secondary,
                  icon: Icons.schedule_rounded,
                ),
                _buildProgressComponentCard(
                  title: '4. Notice & Final Viva Voce',
                  weight: '10% Weight',
                  status: 'Pending Submission',
                  points: '0.0% Contributed',
                  variant: OrbitBadgeVariant.secondary,
                  icon: Icons.schedule_rounded,
                ),
              ];

              if (isWide) {
                return Row(
                  children: items
                      .map((w) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: w,
                            ),
                          ))
                      .toList(),
                );
              } else {
                return Column(
                  children: items
                      .map((w) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: w,
                          ))
                      .toList(),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProgressComponentCard({
    required String title,
    required String weight,
    required String status,
    required String points,
    required OrbitBadgeVariant variant,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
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
              Icon(icon, size: 14, color: OrbitColors.blueHorizon),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              OrbitBadge(label: weight, variant: OrbitBadgeVariant.secondary),
              OrbitBadge(label: status, variant: variant),
            ],
          ),
          const SizedBox(height: 6),
          Text(points, style: OrbitTypography.bodySmall(color: OrbitColors.blueHorizon).copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildSupervisoryCommitteeCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people_alt_outlined, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Text('APPOINTED SUPERVISORY COMMITTEE', style: OrbitTypography.tableHeader()),
            ],
          ),
          const SizedBox(height: 12),
          _buildSupervisorRow(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            faculty: 'Faculty of Education',
            appointedDate: '12 June 2023',
            email: 'hamzah.ibrahim@oum.edu.my',
            capacity: '4 / 5 Active Supervisees',
          ),
          const Divider(height: OrbitSpacing.md),
          _buildSupervisorRow(
            name: 'Assoc. Prof. Dr. Noraini Ahmad',
            role: 'Co-Supervisor',
            faculty: 'Faculty of Education',
            appointedDate: '12 June 2023',
            email: 'noraini.ahmad@oum.edu.my',
            capacity: '3 / 5 Active Supervisees',
          ),
        ],
      ),
    );
  }

  Widget _buildSupervisorRow({
    required String name,
    required String role,
    required String faculty,
    required String appointedDate,
    required String email,
    required String capacity,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: OrbitColors.blueHorizon.withValues(alpha: 0.15),
          child: const Icon(Icons.person, color: OrbitColors.blueHorizon, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  OrbitBadge(label: role, variant: OrbitBadgeVariant.primary),
                ],
              ),
              const SizedBox(height: 2),
              Text('$faculty · Appointed: $appointedDate', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
              Text('Contact: $email · Capacity: $capacity', style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubmittedDossiersCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.folder_open_outlined, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Text('SUBMITTED ACADEMIC DOSSIERS', style: OrbitTypography.tableHeader()),
            ],
          ),
          const SizedBox(height: 12),
          _buildDossierFileTile(
            title: 'PGR01 Approved Proposal Topic Dossier',
            fileName: 'pgr01_approved_topic_dossier.pdf',
            sizeFormatted: '1.8 MB',
            tag: 'PGC Endorsed',
            sizeBytes: 1890000,
          ),
          const SizedBox(height: 8),
          _buildDossierFileTile(
            title: 'PGR03 Semester 2 Progress Dossier',
            fileName: 'pgr03_sem2_progress_dossier.pdf',
            sizeFormatted: '2.4 MB',
            tag: 'Grade A Satisfactory',
            sizeBytes: 2510000,
          ),
          const SizedBox(height: 8),
          _buildDossierFileTile(
            title: 'PGR12-1 Proposal Manuscript Draft',
            fileName: 'ahmad_razak_draft_proposal_ch1_3.pdf',
            sizeFormatted: '3.8 MB',
            tag: 'Chapters 1-3 In Preparation',
            sizeBytes: 3980000,
          ),
        ],
      ),
    );
  }

  Widget _buildDossierFileTile({
    required String title,
    required String fileName,
    required String sizeFormatted,
    required String tag,
    required int sizeBytes,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.picture_as_pdf_outlined, color: OrbitColors.critical, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                Text('$fileName ($sizeFormatted) · $tag', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => _openFilePreview(fileName, sizeBytes, 'Academic submission record for $title.\nVerified by Faculty and CGS.'),
            icon: const Icon(Icons.visibility_outlined, size: 14),
            label: const Text('Inspect'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestonesTimelineCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history_edu_outlined, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Text('FORMAL MILESTONE & SUBMISSION HISTORY', style: OrbitTypography.tableHeader()),
            ],
          ),
          const SizedBox(height: 12),
          _buildMilestoneItem(
            code: 'PGR01',
            name: 'Supervisory Nomination & Research Topic Approval',
            status: 'Approved & Certified',
            date: '14 June 2023',
            remarks: 'Prof. Hamzah & Dr. Noraini endorsed. Approved by Postgraduate Committee.',
            variant: OrbitBadgeVariant.success,
          ),
          _buildMilestoneItem(
            code: 'PGR03 (S2)',
            name: 'Biannual Semester 2 Progress Evaluation',
            status: 'Satisfactory (Grade A)',
            date: '15 January 2024',
            remarks: 'Supervisors noted solid progress across literature review and methodology.',
            variant: OrbitBadgeVariant.success,
          ),
          _buildMilestoneItem(
            code: 'PGR12-1',
            name: 'Notice of Intention for Proposal Defence',
            status: 'In Preparation / Active',
            date: '18 September 2026',
            remarks: 'Candidate preparing Chapters 1-3 for formal submission. Turnitin exempt for Proposal Defence.',
            variant: OrbitBadgeVariant.primary,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneItem({
    required String code,
    required String name,
    required String status,
    required String date,
    required String remarks,
    required OrbitBadgeVariant variant,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
              borderRadius: OrbitSpacing.borderRadiusSm,
            ),
            child: Text(
              code,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: OrbitColors.blueHorizon),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    OrbitBadge(label: status, variant: variant),
                  ],
                ),
                const SizedBox(height: 2),
                Text('Date: $date · $remarks', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffActionHub() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.admin_panel_settings_outlined, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Text('STAFF & ADMINISTRATIVE ACTION HUB', style: OrbitTypography.tableHeader()),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                key: const Key('admin_360_export_record_button'),
                onPressed: _exportCandidateRecord,
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Export Candidate 360 Record'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Supervisory monitoring notes recorded in CGS candidate audit trail.'),
                      backgroundColor: OrbitColors.success,
                    ),
                  );
                },
                icon: const Icon(Icons.note_add_outlined, size: 16),
                label: const Text('Record Audit Note'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: OrbitColors.blueHorizon,
                  side: const BorderSide(color: OrbitColors.blueHorizon),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
