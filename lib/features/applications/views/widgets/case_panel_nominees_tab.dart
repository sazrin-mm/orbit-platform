import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';
import '../../models/application_models.dart';

/// Tab 5 of Application Case Workspace: Panel Nominee Matrix, Credentials, and COI Clearance.
class CasePanelNomineesTab extends StatelessWidget {
  const CasePanelNomineesTab({
    super.key,
    required this.application,
  });

  final ApplicationCase application;

  List<ExaminerNominee> _resolveNominees(ApplicationCase app) {
    if (app.isHistorical ||
        app.applicationType == ApplicationType.pgr01Nomination ||
        app.id == 'APP-2026-SAZRIN-PGR01' ||
        app.id.contains('PGR01')) {
      return const [];
    }

    final isSazrinPgr12 = app.id == 'APP-2026-SAZRIN-PGR12-1' ||
        (app.candidateId == 'CGS-2026-PROP' &&
            app.applicationType == ApplicationType.pgr12_1ProposalDefence);
    if (!isSazrinPgr12) {
      return app.nominees;
    }

    final nominees = List<ExaminerNominee>.from(app.nominees);
    final hasKenneth = nominees.any((n) => n.name.toLowerCase().contains('kenneth'));
    final hasZabeda = nominees.any((n) => n.name.toLowerCase().contains('zabeda'));

    const kennethNominee = ExaminerNominee(
      name: 'Prof. Dr. Kenneth Tan',
      role: 'External Assessor',
      institution: 'Universiti Malaya',
      designation: 'Professor',
      qualification: 'PhD in Strategic Human Resource Management & Public Governance',
      expertise: 'Public Sector Workforce Productivity, Job Performance Appraisal Systems, Strategic Human Resource Management',
      isCvAttached: true,
      cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
      coiStatus: 'COI Declaration Complete',
      isCoiCleared: true,
      nominationSource: 'Main Supervisor',
      email: 'kenneth.tan@um.edu.my',
      phone: '+60 12-334 4112',
      governanceStatus: 'Verified & Appointed',
      remarks: 'Appointment record: APT-ASSESSOR-KENNETH-SAZRIN. Category: External Academic.',
      isExternal: true,
    );

    const zabedaNominee = ExaminerNominee(
      name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      role: 'External Assessor',
      institution: 'International Islamic University Malaysia',
      designation: 'Associate Professor',
      qualification: 'PhD in Business Administration / Management',
      expertise: 'Public Sector Management, Job Performance, Organisational Behaviour',
      isCvAttached: true,
      cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
      coiStatus: 'COI Declaration Complete',
      isCoiCleared: true,
      nominationSource: 'Main Supervisor',
      email: 'zabeda@iium.edu.my',
      phone: '+60 19-332 1109',
      governanceStatus: 'Verified & Appointed',
      remarks: 'Appointment record: APT-ASSESSOR-ZABEDA-SAZRIN. Category: External Academic.',
      isExternal: true,
    );

    if (!hasKenneth && !hasZabeda) {
      return [kennethNominee, zabedaNominee];
    }
    if (!hasKenneth) {
      return [kennethNominee, ...nominees];
    }
    if (!hasZabeda) {
      return [...nominees, zabedaNominee];
    }

    return nominees.map((n) {
      if (n.name.toLowerCase().contains('zabeda') && n.cvFileName != 'CV_Assoc_Prof_Dr_Zabeda.pdf') {
        return ExaminerNominee(
          name: n.name,
          role: n.role,
          institution: n.institution,
          designation: n.designation,
          qualification: n.qualification,
          expertise: n.expertise,
          isCvAttached: n.isCvAttached,
          cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
          coiStatus: n.coiStatus,
          isCoiCleared: n.isCoiCleared,
          coiDetails: n.coiDetails,
          isPriorPdAssessor: n.isPriorPdAssessor,
          continuityRationale: n.continuityRationale,
          nominationSource: n.nominationSource,
          email: n.email,
          phone: n.phone,
          remarks: n.remarks,
          submittedAt: n.submittedAt,
          governanceStatus: n.governanceStatus,
          isExternal: n.isExternal,
        );
      }
      return n;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveNominees = _resolveNominees(application);
    final isDefenceOrViva = application.applicationType == ApplicationType.pgr12_1ProposalDefence ||
        application.applicationType == ApplicationType.pgr12_2VivaVoce ||
        application.formCode.contains('PGR12');

    // Examination & Assessment Panel Nominees card (active nominees for PGR12-1 / PGR12-2)
    final assessmentPanelCard = effectiveNominees.isNotEmpty
        ? OrbitCard(
            title: 'Examination & Assessment Panel Nominees (${application.formCode})',
            subtitle: 'Proposed external and internal assessors/examiners with CV & COI verification',
            titleIcon: Icons.school_outlined,
            headerAction: OrbitBadge(
              label: '${effectiveNominees.length} Nominees',
              variant: OrbitBadgeVariant.violet,
            ),
            child: Column(
              children: [
                ...effectiveNominees.map((nom) => _buildNomineePanelTile(context, nom)),
              ],
            ),
          )
        : null;

    // Supervisory Committee card (endorsed & approved beforehand for PGR12-1 / PGR12-2)
    final supervisorsCard = application.supervisors.isNotEmpty
        ? OrbitCard(
            title: isDefenceOrViva
                ? 'Appointed Supervisory Committee (Approved)'
                : 'Supervisory Committee Nominees (${application.formCode})',
            subtitle: isDefenceOrViva
                ? 'Officially endorsed and approved supervisory committee (Appointed prior to ${application.formCode})'
                : 'Supervisory committee appointment matrix, capacity verification and eligibility',
            titleIcon: Icons.groups_outlined,
            headerAction: OrbitBadge(
              label: isDefenceOrViva
                  ? '${application.supervisors.length} Appointed'
                  : '${application.supervisors.length} Nominees',
              variant: isDefenceOrViva ? OrbitBadgeVariant.success : OrbitBadgeVariant.primary,
            ),
            child: Column(
              children: [
                ...application.supervisors.map((sup) => _buildSupervisorPanelTile(context, sup, isApproved: isDefenceOrViva)),
              ],
            ),
          )
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // For PGR12-1 / PGR12-2, active application nominees are the Assessment Panel Nominees
          if (isDefenceOrViva) ...[
            if (assessmentPanelCard != null) ...[
              assessmentPanelCard,
              const SizedBox(height: OrbitSpacing.xl),
            ],
            if (supervisorsCard != null) ...[
              supervisorsCard,
              const SizedBox(height: OrbitSpacing.xl),
            ],
          ] else ...[
            if (supervisorsCard != null) ...[
              supervisorsCard,
              const SizedBox(height: OrbitSpacing.xl),
            ],
            if (assessmentPanelCard != null) ...[
              assessmentPanelCard,
              const SizedBox(height: OrbitSpacing.xl),
            ],
          ],

          // MQA & COI Governance Clearance Standard
          _buildGovernanceRulesCard(),
        ],
      ),
    );
  }

  Widget _buildSupervisorPanelTile(BuildContext context, AcademicSupervisor sup, {bool isApproved = false}) {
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
                      '${sup.qualification} · ${sup.displayInstitutionName}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              OrbitBadge(label: sup.role, variant: OrbitBadgeVariant.primary),
              if (isApproved) ...[
                const SizedBox(width: 6),
                const OrbitBadge(
                  label: 'Appointed & Approved',
                  variant: OrbitBadgeVariant.success,
                  showDot: true,
                ),
              ],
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
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: OrbitColors.primary,
                  side: const BorderSide(color: OrbitColors.primary, width: 1.2),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: const Size(0, 28),
                ),
                icon: const Icon(Icons.description_outlined, size: 14),
                label: const Text('View/Download CV', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                onPressed: () {
                  AssessorCvViewerModal.show(
                    context,
                    name: nom.name,
                    cvFileName: nom.cvFileName,
                    institution: nom.institution,
                    qualification: nom.qualification,
                    expertise: nom.expertise,
                  );
                },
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
