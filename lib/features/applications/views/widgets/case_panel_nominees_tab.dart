import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../models/application_models.dart';

/// Tab 5 of Application Case Workspace: Panel Nominee Matrix, Credentials, and COI Clearance.
class CasePanelNomineesTab extends StatelessWidget {
  const CasePanelNomineesTab({
    super.key,
    required this.application,
  });

  final ApplicationCase application;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // If supervisors exist (PGR01/PGR02)
          if (application.supervisors.isNotEmpty) ...[
            OrbitCard(
              title: 'Supervisory Committee Nominees (PGR01 / PGR02)',
              subtitle: 'Supervisory committee appointment matrix, capacity verification and eligibility',
              titleIcon: Icons.groups_outlined,
              headerAction: OrbitBadge(
                label: '${application.supervisors.length} Nominees',
                variant: OrbitBadgeVariant.primary,
              ),
              child: Column(
                children: [
                  ...application.supervisors.map((sup) => _buildSupervisorPanelTile(context, sup)),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.xl),
          ],

          // If examiner/assessor nominees exist (PGR12-1 / PGR12-2)
          if (application.nominees.isNotEmpty) ...[
            OrbitCard(
              title: 'Examination & Assessment Panel Nominees (PGR12-1 / PGR12-2)',
              subtitle: 'Proposed external and internal assessors/examiners with CV & COI verification',
              titleIcon: Icons.school_outlined,
              headerAction: OrbitBadge(
                label: '${application.nominees.length} Nominees',
                variant: OrbitBadgeVariant.violet,
              ),
              child: Column(
                children: [
                  ...application.nominees.map((nom) => _buildNomineePanelTile(context, nom)),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.xl),
          ],

          // MQA & COI Governance Clearance Standard
          _buildGovernanceRulesCard(),
        ],
      ),
    );
  }

  Widget _buildSupervisorPanelTile(BuildContext context, AcademicSupervisor sup) {
    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                child: const Icon(Icons.person_outline, color: OrbitColors.blueHorizon),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sup.name, style: OrbitTypography.sectionTitle()),
                    Text(
                      '${sup.qualification} · ${sup.institutionName}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              OrbitBadge(label: sup.role, variant: OrbitBadgeVariant.primary),
              const SizedBox(width: 6),
              OrbitBadge(
                label: sup.coiStatus,
                variant: sup.coiDeclarationCleared ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Expertise Match: ${sup.expertiseKeywords.join(", ")}',
                  style: OrbitTypography.bodySmall(),
                ),
              ),
              Text(
                'Active Load: ${sup.mainSupervisionCount} Main · ${sup.coSupervisionCount} Co (Cap <= 5)',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNomineePanelTile(BuildContext context, ExaminerNominee nom) {
    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: OrbitColors.muniraViolet.withValues(alpha: 0.1),
                child: const Icon(Icons.school_outlined, color: OrbitColors.muniraViolet),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nom.name, style: OrbitTypography.sectionTitle()),
                    Text(
                      '${nom.designation} · ${nom.institution} (${nom.qualification})',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              OrbitBadge(label: nom.role, variant: OrbitBadgeVariant.violet),
              const SizedBox(width: 6),
              OrbitBadge(
                label: nom.isCvAttached ? 'CV Attached' : 'CV Missing',
                variant: nom.isCvAttached ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.sm),
          Text(
            'Domain Expertise: ${nom.expertise}',
            style: OrbitTypography.bodySmall(),
          ),
          if (nom.isPriorPdAssessor) ...[
            const SizedBox(height: OrbitSpacing.xs),
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.sm),
              decoration: BoxDecoration(
                color: OrbitColors.warningLight,
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.warningBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.history_rounded, size: 16, color: OrbitColors.warning),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Continuity Record: ${nom.continuityRationale ?? "Assessed Proposal Defence. PGC to determine independent appointment."}',
                      style: const TextStyle(fontSize: 11.5, color: OrbitColors.warning, fontWeight: FontWeight.w600),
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

  Widget _buildGovernanceRulesCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Panel Eligibility & Conflict of Interest (COI) Standards',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '• Conflict of Interest (COI) Clearance: Nominees must declare any personal, commercial, or joint research relationships with the Candidate or Supervisory Committee.\n• Minimum Academic Qualification: Nominees must hold an equivalent or higher doctorate degree in the relevant subject domain.\n• Staff Candidate Governance Rule: For staff Candidates, PD Assessors and Viva Examiners must be external where the approved configured governance rule applies.',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
