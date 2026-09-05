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
  });

  final ApplicationCase application;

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
          OrbitCard(
            title: (isPgr01 || isPgr02)
                ? (application.hasConflictRouting
                    ? 'Faculty Dean Endorsement (Conflict Route)'
                    : 'Programme Director Recommendation')
                : 'Faculty Recommendation & Endorsement',
            subtitle: (isPgr01 || isPgr02)
                ? (application.hasConflictRouting
                    ? 'Independent Dean review executed due to supervisor holding Programme Director position'
                    : 'Programme Director academic suitability recommendation and workload verification')
                : 'Institutional academic leadership verification and resource commitment',
            titleIcon: Icons.domain_verification_outlined,
            headerAction: OrbitBadge(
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
                    Text(
                      application.hasConflictRouting
                          ? 'Dean / Deputy Dean (${application.faculty})'
                          : ((isPgr01 || isPgr02)
                              ? 'Programme Director (${application.faculty})'
                              : 'Dean / Deputy Dean (${application.faculty})'),
                      style: OrbitTypography.sectionTitle(),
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
        ],
      ),
    );
  }
}
