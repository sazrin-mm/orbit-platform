import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';

/// Tab 3 of Application Case Workspace: Academic Review, Supervisor Endorsement, and Conflict Routing.
class CaseAcademicReviewTab extends StatelessWidget {
  const CaseAcademicReviewTab({
    super.key,
    required this.application,
    this.supervisors,
  });

  final ApplicationCase application;
  final List<AcademicSupervisor>? supervisors;

  @override
  Widget build(BuildContext context) {
    final isPgr01 = application.applicationType == ApplicationType.pgr01Nomination;
    final isPgr02 = application.applicationType == ApplicationType.pgr02Change;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Conflict of Interest & Routing Banner (If Conflict detected)
          if (application.hasConflictRouting) ...[
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: BoxDecoration(
                color: OrbitColors.warningLight,
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.warningBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.alt_route_rounded, color: OrbitColors.warning, size: 22),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Governance Conflict Routing Engaged',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: OrbitColors.warning,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          application.conflictRoutingExplanation ??
                              'Main Supervisor is also Programme Director. Academic review routed directly to Faculty Dean to prevent self-review.',
                          style: OrbitTypography.bodySmall(),
                        ),
                      ],
                    ),
                  ),
                  const OrbitBadge(
                    label: 'Routed to Dean',
                    variant: OrbitBadgeVariant.warning,
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.xl),
          ],

          // Supervisor Endorsement Card
          OrbitCard(
            title: isPgr01
                ? 'Proposed Supervisor Acceptance Endorsement'
                : 'Main Supervisor Academic Verification & Recommendation',
            subtitle: isPgr01
                ? 'Supervisory acceptance of candidate, research scope and workload allocation'
                : 'Supervisory clearance, readiness endorsement and assessment nomination',
            titleIcon: Icons.verified_outlined,
            headerAction: const OrbitBadge(
              label: 'Endorsed',
              variant: OrbitBadgeVariant.success,
              showDot: true,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_pin_circle_outlined, size: 18, color: OrbitColors.blueHorizon),
                    const SizedBox(width: OrbitSpacing.sm),
                    Text(
                      application.supervisors.isNotEmpty
                          ? application.supervisors.first.name
                          : 'Supervisor Nominee',
                      style: OrbitTypography.sectionTitle(),
                    ),
                    const Spacer(),
                    Text(
                      'Endorsed: ${application.submittedDate}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.md),
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Text(
                    isPgr01
                        ? '"I accept the nomination to supervise ${application.candidateName} for the ${application.programme}. I confirm my supervisory capacity is within institutional limits and the proposed research area aligns with my domain expertise."'
                        : '"I have reviewed the academic submission dossier for ${application.candidateName}. The research scope, methodology and documentation satisfy departmental quality standards. I formally recommend this application for governance clearance."',
                    style: OrbitTypography.body().copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // Faculty / Programme Review Card
          if (isPgr01 || isPgr02) ...[
            OrbitCard(
              title: application.hasConflictRouting
                  ? 'Faculty Dean Endorsement (Conflict Route)'
                  : 'Programme Director Recommendation',
              subtitle: application.hasConflictRouting
                  ? 'Independent Dean review executed due to supervisor holding Programme Director position'
                  : 'Programme Director academic suitability recommendation and workload verification',
              titleIcon: Icons.domain_verification_outlined,
              headerAction: const OrbitBadge(
                label: 'Faculty Endorsed',
                variant: OrbitBadgeVariant.success,
                showDot: true,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.account_balance_outlined, size: 18, color: OrbitColors.blueHorizon),
                      const SizedBox(width: OrbitSpacing.sm),
                      Expanded(
                        child: Text(
                          application.hasConflictRouting
                              ? 'Dean / Deputy Dean (${application.faculty})'
                              : 'Programme Director (${application.faculty})',
                          style: OrbitTypography.sectionTitle(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbitSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: OrbitColors.surfaceSubdued,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: OrbitColors.border),
                    ),
                    child: Text(
                      '"The Faculty confirms academic merit, supervisory capacity and departmental suitability for ${application.candidateName}. Recommended for PGC approval."',
                      style: OrbitTypography.body().copyWith(
                        fontStyle: FontStyle.italic,
                        color: OrbitColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // PGR12-1 & PGR12-2 Governance Cards
            // 2. Programme Director Academic Verification & Endorsement Card
            Builder(
              builder: (context) {
                final isPdEndorsed = application.stage == ApplicationStage.oumgcVerification ||
                    application.stage == ApplicationStage.readyForPgc ||
                    application.stage == ApplicationStage.submittedToPgc ||
                    application.stage == ApplicationStage.approved ||
                    application.committeePaperStatus.toLowerCase().contains('endorsed') ||
                    application.timeline.any((t) =>
                        t.title.toLowerCase().contains('programme director') ||
                        t.title.toLowerCase().contains('pd endorsed'));

                final isPgcEndorsed = application.stage == ApplicationStage.submittedToPgc ||
                    application.stage == ApplicationStage.approved;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OrbitCard(
                      title: 'Programme Director Academic Verification & Endorsement',
                      subtitle: 'Programme Director academic verification and endorsement of supervisor readiness and proposal defence readiness',
                      titleIcon: Icons.domain_verification_outlined,
                      headerAction: isPdEndorsed
                          ? const OrbitBadge(
                              label: 'PD Endorsed',
                              variant: OrbitBadgeVariant.success,
                              showDot: true,
                            )
                          : const OrbitBadge(
                              label: 'Pending PD Review',
                              variant: OrbitBadgeVariant.warning,
                              showDot: true,
                            ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.account_balance_outlined, size: 18, color: OrbitColors.blueHorizon),
                              const SizedBox(width: OrbitSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Programme Director (${application.faculty}) — Dr. Nusrah binti Samat',
                                  style: OrbitTypography.sectionTitle(),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: OrbitSpacing.md),
                          Container(
                            padding: const EdgeInsets.all(OrbitSpacing.md),
                            decoration: BoxDecoration(
                              color: OrbitColors.surfaceSubdued,
                              borderRadius: OrbitSpacing.borderRadiusSm,
                              border: Border.all(color: OrbitColors.border),
                            ),
                            child: Text(
                              isPdEndorsed
                                  ? '"I have reviewed the supervisor readiness endorsement, proposal manuscript, and external assessor panel nominations for ${application.candidateName}. As Programme Director, I formally endorse this submission for OUMGC administrative verification and PGC consideration."'
                                  : '"Awaiting Programme Director academic verification and endorsement for ${application.candidateName}."',
                              style: OrbitTypography.body().copyWith(
                                fontStyle: FontStyle.italic,
                                color: OrbitColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: OrbitSpacing.xl),

                    // 3. PGC Recommendation & Endorsement Card (Option A preferred)
                    OrbitCard(
                      title: 'PGC Recommendation & Endorsement',
                      subtitle: 'Postgraduate Committee consideration and recommendation of proposal defence assessor appointment',
                      titleIcon: Icons.verified_user_outlined,
                      headerAction: isPgcEndorsed
                          ? const OrbitBadge(
                              label: 'PGC Recommended',
                              variant: OrbitBadgeVariant.success,
                              showDot: true,
                            )
                          : const OrbitBadge(
                              label: 'Pending PGC Review',
                              variant: OrbitBadgeVariant.neutral,
                              showDot: false,
                            ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.groups_outlined, size: 18, color: OrbitColors.blueHorizon),
                              const SizedBox(width: OrbitSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Postgraduate Committee (PGC)',
                                  style: OrbitTypography.sectionTitle(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: OrbitSpacing.md),
                          Container(
                            padding: const EdgeInsets.all(OrbitSpacing.md),
                            decoration: BoxDecoration(
                              color: OrbitColors.surfaceSubdued,
                              borderRadius: OrbitSpacing.borderRadiusSm,
                              border: Border.all(color: OrbitColors.border),
                            ),
                            child: Text(
                              isPgcEndorsed
                                  ? '"The Postgraduate Committee (PGC) has considered and recommended/endorsed the proposal defence assessor appointment for ${application.candidateName}. The case proceeds to the applicable MJPAU approval/endorsement stage."'
                                  : '"Pending OUMGC administrative verification and preparation for Postgraduate Committee (PGC) consideration."',
                              style: OrbitTypography.body().copyWith(
                                fontStyle: FontStyle.italic,
                                color: isPgcEndorsed ? OrbitColors.textPrimary : OrbitColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
