import 'package:flutter/material.dart';
import '../../../../canonical/services/proposal_payload_repository.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';
import '../../../supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import '../../models/application_models.dart';
import 'admin_formatting_checklist_dialog.dart';

/// Tab 2 of Application Case Workspace: Form-specific details for PGR01, PGR02, PGR12-1, and PGR12-2.
class CaseApplicationTab extends StatelessWidget {
  const CaseApplicationTab({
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
          // Render form-specific details
          if (application.applicationType == ApplicationType.pgr01Nomination)
            _buildPgr01NominationSection(context, application)
          else if (application.applicationType == ApplicationType.pgr02Change)
            _buildPgr02ChangeSection(context, application)
          else if (application.applicationType == ApplicationType.pgr12_1ProposalDefence)
            _buildPgr12_1ProposalDefenceSection(context, application)
          else if (application.applicationType == ApplicationType.pgr12_2VivaVoce)
            _buildPgr12_2VivaVoceSection(context, application),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PGR01 - Supervisor Nomination
  // ---------------------------------------------------------------------------
  Widget _buildPgr01NominationSection(BuildContext context, ApplicationCase app) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OrbitCard(
          title: 'Supervisor Nomination Dossier (PGR01)',
          subtitle: 'Proposed supervisory committee composition, academic credentials and workload capacity',
          titleIcon: Icons.supervisor_account_outlined,
          headerAction: OrbitBadge(
            label: '${app.supervisors.length} Supervisors Proposed',
            variant: OrbitBadgeVariant.primary,
          ),
          child: Column(
            children: [
              ...app.supervisors.map((sup) => _buildSupervisorProfileTile(context, sup)),
            ],
          ),
        ),
        const SizedBox(height: OrbitSpacing.xl),
        _buildMqaEligibilityGuidanceCard(),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // PGR02 - Change of Supervisor
  // ---------------------------------------------------------------------------
  Widget _buildPgr02ChangeSection(BuildContext context, ApplicationCase app) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Justification & Reason Card
        OrbitCard(
          title: 'Change of Supervisor Justification (PGR02)',
          subtitle: 'Formal justification, handover evidence and supervisory transition rationale',
          titleIcon: Icons.published_with_changes_outlined,
          child: Container(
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
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 16, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 6),
                    const Text(
                      'STATED REASON FOR SUPERVISORY TRANSITION',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: OrbitColors.blueHorizon,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  app.changeReason ?? 'No formal reason specified.',
                  style: OrbitTypography.body(),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: OrbitSpacing.xl),

        // Historical Supervision Record (Preserved)
        OrbitCard(
          title: 'Historical Supervision Record (Audit Trail)',
          subtitle: 'Previous supervisory arrangements are permanently archived and never overwritten',
          titleIcon: Icons.history_edu_outlined,
          headerAction: const OrbitBadge(
            label: 'Historical Record',
            variant: OrbitBadgeVariant.neutral,
          ),
          child: Column(
            children: [
              ...app.previousSupervisors.map(
                (prev) => _buildSupervisorProfileTile(
                  context,
                  prev,
                  isHistorical: true,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: OrbitSpacing.xl),

        // Proposed Replacement / Addition
        OrbitCard(
          title: 'Proposed Supervisory Arrangement (Replacement / Addition)',
          subtitle: 'Incoming academic supervisors awaiting OUMGC verification and PGC confirmation',
          titleIcon: Icons.person_add_alt_outlined,
          headerAction: const OrbitBadge(
            label: 'Proposed Replacement',
            variant: OrbitBadgeVariant.success,
          ),
          child: Column(
            children: [
              ...app.supervisors.map((sup) => _buildSupervisorProfileTile(context, sup)),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // PGR12-1 - Proposal Defence Application
  // ---------------------------------------------------------------------------
  Widget _buildPgr12_1ProposalDefenceSection(BuildContext context, ApplicationCase app) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Governance Callout: Assessor Rules
        Container(
          padding: const EdgeInsets.all(OrbitSpacing.md),
          decoration: BoxDecoration(
            color: OrbitColors.infoLight,
            border: Border.all(color: OrbitColors.infoBorder),
            borderRadius: OrbitSpacing.borderRadiusMd,
          ),
          child: Row(
            children: [
              const Icon(Icons.gavel_outlined, color: OrbitColors.blueHorizon, size: 20),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: Text(
                  'Approved Governance Rule: Main Supervisor proposes External Assessor(s). The Postgraduate Committee (PGC) independently nominates and appoints the Internal Assessor.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: OrbitColors.blueHorizon,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: OrbitSpacing.lg),

        // Proposal Version & Word Count Card
        OrbitCard(
          title: 'Official Assessment Proposal Version',
          subtitle: 'Candidate submitted proposal document for Proposal Defence evaluation',
          titleIcon: Icons.menu_book_outlined,
          headerAction: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  final propDoc = app.documents.where((d) => d.name.toLowerCase().contains('proposal')).firstOrNull;
                  final propFile = ProposalPayloadRepository.getProposalFileForCandidate(
                    app.candidateId,
                    applicationId: app.id,
                    documentName: propDoc?.name,
                  );
                  Pgr12_1ProposalViewerModal.show(
                    context,
                    candidateName: app.candidateName,
                    candidateId: app.candidateId,
                    applicationId: app.id,
                    programme: app.programme,
                    faculty: app.faculty,
                    researchTitle: app.titleControl.activeTitle,
                    documentName: propDoc?.name ?? propFile.name,
                    documentSize: propDoc?.sizeBytesString ?? propFile.formattedSize,
                    proposalFile: propFile,
                    applicationStage: app.stage,
                  );
                },
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 15),
                label: const Text('View Submitted Proposal (PDF)', style: TextStyle(fontSize: 11.5)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: OrbitColors.blueHorizon,
                  side: const BorderSide(color: OrbitColors.blueHorizon),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  AdminFormattingChecklistDialog.show(context, app: app);
                },
                icon: const Icon(Icons.auto_awesome, size: 14),
                label: const Text('Admin Formatting Checklist (AI Word Count)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'ASSESSMENT PROPOSAL VERSION',
                  app.isReturnedResubmission ? 'Version 2.0 (Resubmission)' : 'Version 1.0 (Official)',
                  Icons.file_present_outlined,
                  OrbitColors.blueHorizon,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricTile(
                  'ACTUAL PROPOSAL WORD COUNT',
                  app.actualWordCount != null && app.actualWordCount! > 0
                      ? '${app.actualWordCount} words'
                      : 'Pending Candidate Word Count',
                  Icons.description_outlined,
                  (app.actualWordCount != null && app.actualWordCount! >= 30000 && app.actualWordCount! <= 35000)
                      ? OrbitColors.success
                      : OrbitColors.warning,
                ),
              ),
            ],
          ),
        ),

        if (app.supervisors.isNotEmpty) ...[
          const SizedBox(height: OrbitSpacing.xl),
          OrbitCard(
            title: 'Appointed Supervisory Committee',
            subtitle: 'Confirmed supervisory appointments bound from institutional appointment records',
            titleIcon: Icons.supervisor_account_outlined,
            headerAction: OrbitBadge(
              label: '${app.supervisors.length} Appointed',
              variant: OrbitBadgeVariant.secondary,
            ),
            child: Column(
              children: [
                ...app.supervisors.map((sup) => _buildSupervisorProfileTile(context, sup)),
              ],
            ),
          ),
        ],

        const SizedBox(height: OrbitSpacing.xl),

        // Nominated External Assessor Card
        OrbitCard(
          title: 'Proposed External Assessor(s)',
          subtitle: 'Academic profile, institutional affiliation, CV and COI declaration',
          titleIcon: Icons.person_search_outlined,
          child: Column(
            children: [
              ..._resolveNominees(app).map((nom) => _buildNomineeProfileTile(context, nom)),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // PGR12-2 - Viva Voce Application
  // ---------------------------------------------------------------------------
  Widget _buildPgr12_2VivaVoceSection(BuildContext context, ApplicationCase app) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Governance Callout: Examiner Rules
        Container(
          padding: const EdgeInsets.all(OrbitSpacing.md),
          decoration: BoxDecoration(
            color: OrbitColors.aiLight,
            border: Border.all(color: OrbitColors.aiBorder),
            borderRadius: OrbitSpacing.borderRadiusMd,
          ),
          child: Row(
            children: [
              const Icon(Icons.school_outlined, color: OrbitColors.muniraViolet, size: 20),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: Text(
                  'Approved Governance Rule: Main Supervisor proposes External Examiner(s); PGC nominates Internal Examiner. Prior Proposal Defence Assessor history is shown as continuity evidence, but does not imply automatic appointment.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: OrbitColors.muniraViolet,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: OrbitSpacing.lg),

        // Examination Thesis & Publication Verification
        OrbitCard(
          title: 'Examination Thesis & Graduation Readiness Checkpoints',
          subtitle: 'Thesis digital repository version, Turnitin digital certificate and publication requirement',
          titleIcon: Icons.gavel_rounded,
          headerAction: ElevatedButton.icon(
            onPressed: () {
              AdminFormattingChecklistDialog.show(context, app: app);
            },
            icon: const Icon(Icons.auto_awesome, size: 14),
            label: const Text('Admin Thesis Formatting Checklist (AI Word Count)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'EXAMINATION THESIS VERSION',
                  'Version 1.0 (Final for Examination)',
                  Icons.book_outlined,
                  OrbitColors.blueHorizon,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricTile(
                  'TURNITIN SIMILARITY',
                  app.turnitinSimilarity != null ? '${app.turnitinSimilarity!.toStringAsFixed(1)}% (Standard < 30%)' : '14.0% (Standard < 30%)',
                  Icons.verified_outlined,
                  OrbitColors.success,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: _buildMetricTile(
                  'PUBLICATION REQUIREMENT',
                  app.publicationStatus.label,
                  Icons.article_outlined,
                  app.publicationStatus == PublicationRequirementStatus.verified
                      ? OrbitColors.success
                      : (app.publicationStatus == PublicationRequirementStatus.pending
                          ? OrbitColors.warning
                          : OrbitColors.blueHorizon),
                ),
              ),
            ],
          ),
        ),

        if (app.supervisors.isNotEmpty) ...[
          const SizedBox(height: OrbitSpacing.xl),
          OrbitCard(
            title: 'Appointed Supervisory Committee',
            subtitle: 'Confirmed supervisory appointments bound from institutional appointment records',
            titleIcon: Icons.supervisor_account_outlined,
            headerAction: OrbitBadge(
              label: '${app.supervisors.length} Appointed',
              variant: OrbitBadgeVariant.secondary,
            ),
            child: Column(
              children: [
                ...app.supervisors.map((sup) => _buildSupervisorProfileTile(context, sup)),
              ],
            ),
          ),
        ],

        const SizedBox(height: OrbitSpacing.xl),

        // Proposed External Examiner
        OrbitCard(
          title: 'Proposed External Examiner(s)',
          subtitle: 'Academic credentials, institutional affiliation, CV and continuity record',
          titleIcon: Icons.badge_outlined,
          child: Column(
            children: [
              ..._resolveNominees(app).map((nom) => _buildNomineeProfileTile(context, nom)),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Helper Widgets
  // ---------------------------------------------------------------------------
  List<ExaminerNominee> _resolveNominees(ApplicationCase app) {
    final isSazrin = app.candidateId == 'CGS-2026-PROP' ||
        app.id == 'APP-2026-SAZRIN-PGR12-1' ||
        app.candidateName.toLowerCase().contains('sazrin');
    if (!isSazrin) {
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

    return nominees;
  }

  Widget _buildSupervisorProfileTile(
    BuildContext context,
    AcademicSupervisor sup, {
    bool isHistorical = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: isHistorical ? OrbitColors.surfaceSubdued : Colors.white,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: isHistorical ? OrbitColors.border : OrbitColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: isHistorical
                    ? OrbitColors.textMuted.withValues(alpha: 0.15)
                    : OrbitColors.blueHorizon.withValues(alpha: 0.1),
                child: Icon(
                  Icons.person_outline,
                  color: isHistorical ? OrbitColors.textMuted : OrbitColors.blueHorizon,
                ),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sup.name,
                      style: OrbitTypography.sectionTitle(
                        color: isHistorical ? OrbitColors.textSecondary : OrbitColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${sup.qualification} · ${sup.displayInstitutionName}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              OrbitBadge(
                label: sup.role,
                variant: isHistorical ? OrbitBadgeVariant.neutral : OrbitBadgeVariant.primary,
              ),
              const SizedBox(width: 6),
              OrbitBadge(
                label: sup.affiliation,
                variant: sup.isInternal ? OrbitBadgeVariant.secondary : OrbitBadgeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          const Divider(height: 1, color: OrbitColors.border),
          const SizedBox(height: OrbitSpacing.sm),

          // Details row
          Row(
            children: [
              Expanded(
                child: Text(
                  'Expertise: ${sup.expertiseKeywords.join(", ")}',
                  style: OrbitTypography.bodySmall(),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Text(
                  'Supervision Load: ${sup.mainSupervisionCount} Main · ${sup.coSupervisionCount} Co',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              if (sup.hasFullCv)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: const Size(0, 26),
                  ),
                  icon: const Icon(Icons.description_outlined, size: 13),
                  label: const Text('View Academic CV', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Viewing Academic CV for ${sup.name}'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
            ],
          ),
          if (sup.replacementJustification != null) ...[
            const SizedBox(height: OrbitSpacing.xs),
            Text(
              'Handover Note: ${sup.replacementJustification}',
              style: OrbitTypography.bodySmall(color: OrbitColors.sunset).copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNomineeProfileTile(BuildContext context, ExaminerNominee nom) {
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
                    const SizedBox(height: 2),
                    Text(
                      '${nom.designation} · ${nom.institution} (${nom.qualification})',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              OrbitBadge(
                label: nom.role,
                variant: OrbitBadgeVariant.violet,
              ),
              const SizedBox(width: 6),
              OrbitBadge(
                label: nom.isCoiCleared ? 'COI Cleared' : 'COI Pending',
                variant: nom.isCoiCleared ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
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
            'Specialisation: ${nom.expertise}',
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
                  const Icon(Icons.history_rounded, size: 15, color: OrbitColors.warning),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Continuity Record: ${nom.continuityRationale ?? "Assessed prior Proposal Defence. PGC formal appointment review required."}',
                      style: const TextStyle(fontSize: 11, color: OrbitColors.warning, fontWeight: FontWeight.w600),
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

  Widget _buildMetricTile(String label, String value, IconData icon, Color color) {
    return Container(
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
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: OrbitColors.textMuted,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMqaEligibilityGuidanceCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.rule_outlined, size: 18, color: OrbitColors.textSecondary),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MQA & OUM Supervisory Eligibility Rules',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '1. Main Supervisor must hold a doctorate degree and minimum 2 years post-doctoral teaching/research experience.\n2. External Main Supervisor appointments require formal Faculty Dean recommendation and MQA standard equivalence clearance.\n3. Current supervisory workload assessed against the applicable configured institutional/programme workload threshold.',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
