import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../../candidate/models/candidate_models.dart';
import '../../../candidate/views/admin_candidate_360_view.dart';
import 'pgr12_1_supervisor_endorsement_modal.dart';
import 'pgr12_2_supervisor_endorsement_modal.dart';

/// Drawer / panel displaying detailed supervision information for a selected supervisee.
class SuperviseeDetailDrawer extends StatelessWidget {
  const SuperviseeDetailDrawer({
    super.key,
    required this.viewModel,
    required this.candidateName,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.intake,
    required this.researchTitle,
    required this.currentStage,
    required this.supervisors,
    required this.supervisorName,
    required this.onClose,
  });

  final ApplicationsViewModel viewModel;
  final String candidateName;
  final String candidateId;
  final String programme;
  final String faculty;
  final String intake;
  final String researchTitle;
  final String currentStage;
  final List<AcademicSupervisor> supervisors;
  final String supervisorName;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final candidateApps = viewModel.getApplicationsForCandidate(candidateId);
    final pendingApp = candidateApps.where(
      (a) => a.stage == ApplicationStage.supervisorVerification ||
          a.waitingWith == WaitingWithParty.supervisor,
    ).firstOrNull;

    return Container(
      width: 480,
      decoration: const BoxDecoration(
        color: OrbitColors.surface,
        border: Border(left: BorderSide(color: OrbitColors.border)),
      ),
      child: Column(
        children: [
          // Drawer Header
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            decoration: const BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              border: Border(bottom: BorderSide(color: OrbitColors.border)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: OrbitColors.blueHorizon,
                  child: Text(
                    candidateName.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join(),
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(candidateName, style: OrbitTypography.subsectionTitle()),
                      const SizedBox(height: 2),
                      Text('$candidateId · $programme', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    AdminCandidate360Modal.show(
                      context,
                      candidateId: candidateId,
                      candidateName: candidateName,
                      programme: programme,
                      faculty: faculty,
                      intake: intake,
                      currentStage: currentStage,
                      researchTitle: researchTitle,
                      viewModel: viewModel,
                    );
                  },
                  icon: const Icon(Icons.badge_outlined, size: 14),
                  label: const Text('360 Profile'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onClose,
                ),
              ],
            ),
          ),

          // Drawer Content
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              children: [
                // Pending Supervisor Action Banner if available
                if (pendingApp != null) ...[
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.warning.withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(color: OrbitColors.warning.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.pending_actions_rounded, color: OrbitColors.warning, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ACTION REQUIRED: ${pendingApp.applicationType.label.toUpperCase()}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: OrbitColors.warning),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Candidate has submitted dossier for your readiness endorsement.',
                          style: const TextStyle(fontSize: 12, color: OrbitColors.textPrimary),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: () {
                            if (pendingApp.applicationType == ApplicationType.pgr12_1ProposalDefence) {
                              Pgr121SupervisorEndorsementModal.show(
                                context,
                                viewModel: viewModel,
                                applicationCase: pendingApp,
                                supervisorName: supervisorName,
                              );
                            } else if (pendingApp.applicationType == ApplicationType.pgr12_2VivaVoce) {
                              Pgr122SupervisorEndorsementModal.show(
                                context,
                                viewModel: viewModel,
                                applicationCase: pendingApp,
                                supervisorName: supervisorName,
                              );
                            }
                          },
                          icon: const Icon(Icons.rate_review_outlined, size: 16),
                          label: const Text('Review & Endorse Readiness'),
                          style: ElevatedButton.styleFrom(backgroundColor: OrbitColors.blueHorizon, foregroundColor: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                ],

                // 1. Candidature Info
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CANDIDATURE SUMMARY', style: OrbitTypography.subsectionTitle()),
                      const SizedBox(height: OrbitSpacing.sm),
                      _buildInfoRow('Student ID', candidateId),
                      _buildInfoRow('Programme', programme),
                      _buildInfoRow('Faculty', faculty),
                      _buildInfoRow('Intake Cohort', intake),
                      _buildInfoRow('Current Stage', currentStage),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.md),

                // 2. Active Research Title
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('RESEARCH TITLE', style: OrbitTypography.subsectionTitle()),
                      const SizedBox(height: OrbitSpacing.sm),
                      Text(researchTitle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.textPrimary)),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.md),

                // 3. Supervisory Arrangement
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('SUPERVISORY COMMITTEE', style: OrbitTypography.subsectionTitle()),
                      const SizedBox(height: OrbitSpacing.sm),
                      ...supervisors.map((s) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                OrbitBadge(
                                  label: s.role,
                                  variant: s.role.contains('Main') ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.md),

                // 4. PGR03 Research Writing Progress (Candidate 360 Monitoring)
                Builder(
                  builder: (context) {
                    final progress = ResearchWritingProgress.currentSessionProgress;
                    return OrbitCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    const Icon(Icons.auto_stories_outlined, size: 18, color: OrbitColors.blueHorizon),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'PGR03 RESEARCH WRITING PROGRESS',
                                        style: OrbitTypography.subsectionTitle(),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              OrbitBadge(
                                label: progress.supervisorVerificationStatus,
                                variant: progress.isSupervisorVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                              ),
                            ],
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Overall Proposal Progress', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              Text(
                                '${progress.progressPercent}%',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress.progressPercent / 100.0,
                              minHeight: 8,
                              backgroundColor: OrbitColors.border,
                              valueColor: const AlwaysStoppedAnimation<Color>(OrbitColors.blueHorizon),
                            ),
                          ),
                          const SizedBox(height: OrbitSpacing.md),
                          Text('COMPONENT BREAKDOWN (30/30/30/10 WEIGHTING)', style: OrbitTypography.tableHeader(color: OrbitColors.blueHorizon)),
                          const SizedBox(height: 6),
                          _buildProgressComponentRow('Chapter 1', '${progress.chapter1CompletionPercent}%', '${progress.chapter1Contribution.toStringAsFixed(1)} / 30%'),
                          _buildProgressComponentRow('Chapter 2', '${progress.chapter2CompletionPercent}%', '${progress.chapter2Contribution.toStringAsFixed(1)} / 30%'),
                          _buildProgressComponentRow('Chapter 3', '${progress.chapter3CompletionPercent}%', '${progress.chapter3Contribution.toStringAsFixed(1)} / 30%'),
                          _buildProgressComponentRow('Formatting / References', '${progress.formattingReferenceCompletionPercent}%', '${progress.formattingReferenceContribution.toStringAsFixed(1)} / 10%'),
                          const SizedBox(height: OrbitSpacing.sm),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: OrbitColors.surfaceSubdued,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: OrbitColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Candidate Note: ${progress.progressNote}',
                                  style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary, fontStyle: FontStyle.italic),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Last Updated: ${progress.updatedAt.day}/${progress.updatedAt.month}/${progress.updatedAt.year} · Source: ${progress.supervisorVerificationStatus}',
                                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: OrbitSpacing.md),

                // 5. Candidate Applications Dossier
                OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('APPLICATION DOSSIER HISTORY', style: OrbitTypography.subsectionTitle()),
                      const SizedBox(height: OrbitSpacing.sm),
                      if (candidateApps.isEmpty)
                        const Text('No application records found.', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted))
                      else
                        ...candidateApps.map((a) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(a.applicationType.icon, size: 18, color: OrbitColors.blueHorizon),
                              title: Text('${a.applicationType.formCode} — ${a.applicationType.label}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                              subtitle: Text('Stage: ${a.stage.label} · Ref: ${a.orbitCaseRef}', style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                              trailing: OrbitBadge(label: a.stage.label, variant: a.stage.badgeVariant),
                            )),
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

  Widget _buildProgressComponentRow(String label, String percent, String contribution) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          Text(percent, style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Text(
              contribution,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
