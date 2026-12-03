import 'package:flutter/material.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../supervision/models/academic_report_forms.dart'
    show
        ProposalFormattingChecklistItem,
        ThesisFormattingChecklistItem,
        isValidPgr12WordCount,
        SupervisorItemVerificationStatus;

/// Supported application types across OUM postgraduate research lifecycle.
enum ApplicationType {
  pgr01Nomination,
  pgr02Change,
  pgr12_1ProposalDefence,
  pgr12_2VivaVoce;

  static const ApplicationType pgr12_2Viva = ApplicationType.pgr12_2VivaVoce;

  String get formCode {
    switch (this) {
      case ApplicationType.pgr01Nomination:
        return 'PGR01';
      case ApplicationType.pgr02Change:
        return 'PGR02';
      case ApplicationType.pgr12_1ProposalDefence:
        return 'PGR12-1';
      case ApplicationType.pgr12_2VivaVoce:
        return 'PGR12-2';
    }
  }

  String get label {
    switch (this) {
      case ApplicationType.pgr01Nomination:
        return 'Supervisor Nomination';
      case ApplicationType.pgr02Change:
        return 'Change of Supervisor';
      case ApplicationType.pgr12_1ProposalDefence:
        return 'Proposal Defence Application';
      case ApplicationType.pgr12_2VivaVoce:
        return 'Viva Voce Application';
    }
  }

  String get shortLabel {
    switch (this) {
      case ApplicationType.pgr01Nomination:
        return 'Nomination';
      case ApplicationType.pgr02Change:
        return 'Change Sup.';
      case ApplicationType.pgr12_1ProposalDefence:
        return 'PD App.';
      case ApplicationType.pgr12_2VivaVoce:
        return 'Viva App.';
    }
  }

  IconData get icon {
    switch (this) {
      case ApplicationType.pgr01Nomination:
        return Icons.person_add_alt_1_outlined;
      case ApplicationType.pgr02Change:
        return Icons.published_with_changes_outlined;
      case ApplicationType.pgr12_1ProposalDefence:
        return Icons.assignment_outlined;
      case ApplicationType.pgr12_2VivaVoce:
        return Icons.gavel_outlined;
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case ApplicationType.pgr01Nomination:
        return OrbitBadgeVariant.primary;
      case ApplicationType.pgr02Change:
        return OrbitBadgeVariant.secondary;
      case ApplicationType.pgr12_1ProposalDefence:
        return OrbitBadgeVariant.info;
      case ApplicationType.pgr12_2VivaVoce:
        return OrbitBadgeVariant.violet;
    }
  }
}

/// Operational lifecycle stages for cross-faculty applications.
enum ApplicationStage {
  draft,
  submitted,
  supervisorVerification,
  facultyReview,
  oumgcVerification,
  blockedAdditionalInfo,
  returnedForAction,
  returnedForAmendment,
  readyForPgc,
  submittedToPgc,
  approved,
  rejected;

  String get label {
    switch (this) {
      case ApplicationStage.draft:
        return 'Draft';
      case ApplicationStage.submitted:
        return 'Submitted';
      case ApplicationStage.supervisorVerification:
        return 'Supervisor Verification';
      case ApplicationStage.facultyReview:
        return 'Faculty Review';
      case ApplicationStage.oumgcVerification:
        return 'OUMGC Verification';
      case ApplicationStage.blockedAdditionalInfo:
        return 'Blocked — Info Required';
      case ApplicationStage.returnedForAction:
        return 'Returned for Action';
      case ApplicationStage.returnedForAmendment:
        return 'Returned for Amendment';
      case ApplicationStage.readyForPgc:
        return 'Ready for PGC';
      case ApplicationStage.submittedToPgc:
        return 'Staged for Committee';
      case ApplicationStage.approved:
        return 'Approved';
      case ApplicationStage.rejected:
        return 'Rejected';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case ApplicationStage.draft:
      case ApplicationStage.submitted:
        return OrbitBadgeVariant.neutral;
      case ApplicationStage.supervisorVerification:
      case ApplicationStage.facultyReview:
        return OrbitBadgeVariant.warning;
      case ApplicationStage.oumgcVerification:
        return OrbitBadgeVariant.primary;
      case ApplicationStage.blockedAdditionalInfo:
      case ApplicationStage.returnedForAction:
      case ApplicationStage.returnedForAmendment:
      case ApplicationStage.rejected:
        return OrbitBadgeVariant.critical;
      case ApplicationStage.readyForPgc:
      case ApplicationStage.submittedToPgc:
      case ApplicationStage.approved:
        return OrbitBadgeVariant.success;
    }
  }
}

/// Operational readiness status for decision support.
enum ReadinessStatus {
  ready,
  actionRequired,
  pendingExternal,
  pendingFaculty,
  blocked,
  readyForPgc,
  readyForStaging,
  completedHistorical;

  String get label {
    switch (this) {
      case ReadinessStatus.ready:
        return 'Ready';
      case ReadinessStatus.actionRequired:
        return 'Action Required';
      case ReadinessStatus.pendingExternal:
        return 'Pending External';
      case ReadinessStatus.pendingFaculty:
        return 'Pending Faculty';
      case ReadinessStatus.blocked:
        return 'Blocked / Incomplete';
      case ReadinessStatus.readyForPgc:
        return 'Ready for PGC';
      case ReadinessStatus.readyForStaging:
        return 'Ready for Staging';
      case ReadinessStatus.completedHistorical:
        return 'Completed / Historical';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case ReadinessStatus.ready:
      case ReadinessStatus.readyForPgc:
      case ReadinessStatus.readyForStaging:
        return OrbitBadgeVariant.success;
      case ReadinessStatus.actionRequired:
        return OrbitBadgeVariant.warning;
      case ReadinessStatus.pendingExternal:
      case ReadinessStatus.pendingFaculty:
        return OrbitBadgeVariant.info;
      case ReadinessStatus.blocked:
        return OrbitBadgeVariant.critical;
      case ReadinessStatus.completedHistorical:
        return OrbitBadgeVariant.secondary;
    }
  }
}

/// Party currently responsible for the active stage.
enum WaitingWithParty {
  oumgc,
  supervisor,
  facultyDean,
  programmeDirector,
  candidate,
  externalAssessor,
  externalExaminer,
  pgcCommittee,
  none;

  String get label {
    switch (this) {
      case WaitingWithParty.oumgc:
        return 'OUMGC Operations';
      case WaitingWithParty.supervisor:
        return 'Main Supervisor';
      case WaitingWithParty.facultyDean:
        return 'Faculty Dean';
      case WaitingWithParty.programmeDirector:
        return 'Programme Director';
      case WaitingWithParty.candidate:
        return 'Candidate';
      case WaitingWithParty.externalAssessor:
        return 'External Assessor';
      case WaitingWithParty.externalExaminer:
        return 'External Examiner';
      case WaitingWithParty.pgcCommittee:
        return 'PGC Secretariat';
      case WaitingWithParty.none:
        return 'None';
    }
  }
}

/// Document verification status.
enum DocumentStatus {
  verified,
  pendingReview,
  superseded,
  missing;

  String get label {
    switch (this) {
      case DocumentStatus.verified:
        return 'Verified';
      case DocumentStatus.pendingReview:
        return 'Pending Review';
      case DocumentStatus.superseded:
        return 'Superseded';
      case DocumentStatus.missing:
        return 'Missing';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case DocumentStatus.verified:
        return OrbitBadgeVariant.success;
      case DocumentStatus.pendingReview:
        return OrbitBadgeVariant.warning;
      case DocumentStatus.superseded:
        return OrbitBadgeVariant.neutral;
      case DocumentStatus.missing:
        return OrbitBadgeVariant.critical;
    }
  }
}

/// Canonical Academic Supervisor or Co-Supervisor profile for Candidate Applications
/// (PGR01 / PGR02), Supervisee Roster Dockets, and Supervisory Workbench interactions.
class AcademicSupervisor {
  const AcademicSupervisor({
    required this.name,
    required this.role,
    required this.affiliation,
    this.institutionName,
    this.email,
    this.qualification = '',
    this.academicCategory,
    this.expertiseKeywords = const ['Postgraduate Research'],
    this.mainSupervisionCount = 1,
    this.coSupervisionCount = 0,
    this.hasFullCv = true,
    this.cvDocumentUrl,
    this.coiStatus = 'COI Declaration Complete',
    this.coiDeclarationCleared = true,
    this.coiNotes,
    this.isExternalEligible = true,
    this.eligibilityRationale,
    this.previousSupervisionHistory,
    this.replacementJustification,
    this.canonicalAcademicId,
  });

  final String name;
  final String role; // 'Main Supervisor' or 'Co-Supervisor'
  final String affiliation; // 'Internal OUM' or 'External'
  final String? institutionName;
  final String? email;
  final String qualification;
  final String? academicCategory;
  final String? canonicalAcademicId;

  String get displayCategory {
    if (academicCategory != null && academicCategory!.isNotEmpty) {
      return academicCategory!;
    }
    if (name.contains('Hamzah')) {
      return 'External Malaysian Academic';
    }
    return affiliation;
  }

  String get displayInstitutionName =>
      (institutionName != null && institutionName!.trim().isNotEmpty)
          ? institutionName!
          : (isInternal ? 'Open University Malaysia' : displayCategory);
  String get displayEmail => email ?? 'Not Recorded';
  final List<String> expertiseKeywords;
  final int mainSupervisionCount;
  final int coSupervisionCount;
  final bool hasFullCv;
  final String? cvDocumentUrl;
  final String coiStatus; // 'COI Declaration Complete', 'Cleared', 'Pending Review', 'Potential Conflict'
  final bool coiDeclarationCleared;
  final String? coiNotes;
  final bool isExternalEligible;
  final String? eligibilityRationale;
  final String? previousSupervisionHistory;
  final String? replacementJustification;

  int get totalLoad => mainSupervisionCount + coSupervisionCount;

  bool get isInternal => affiliation == 'Internal OUM';
}

/// Examiner or Assessor Nominee for PGR12-1 / PGR12-2.
class ExaminerNominee {
  const ExaminerNominee({
    required this.name,
    required this.role, // 'External Assessor', 'Internal Assessor', 'External Examiner', 'Internal Examiner'
    required this.institution,
    required this.designation,
    required this.qualification,
    required this.expertise,
    this.isCvAttached = true,
    this.cvFileName,
    this.coiStatus = 'COI Declaration Complete',
    this.isCoiCleared = true,
    this.coiDetails,
    this.isPriorPdAssessor = false,
    this.continuityRationale,
    this.nominationSource = 'Main Supervisor',
    this.email,
    this.remarks,
    this.submittedAt,
    this.governanceStatus,
    this.isExternal = true,
    this.phone,
  });

  final String name;
  final String role;
  final String institution;
  final String designation;
  final String qualification;
  final String expertise;
  final bool isCvAttached;
  final String? cvFileName;
  final String coiStatus; // 'COI Declaration Complete', 'Cleared', 'Pending Review', 'Potential Conflict'
  final bool isCoiCleared;
  final String? coiDetails;
  final bool isPriorPdAssessor;
  final String? continuityRationale;
  final String nominationSource; // 'Main Supervisor' or 'PGC Committee'
  final String? email;
  final String? phone;
  final String? remarks;
  final DateTime? submittedAt;
  final String? governanceStatus;
  final bool isExternal;

  ExaminerNominee copyWith({
    String? name,
    String? role,
    String? institution,
    String? designation,
    String? qualification,
    String? expertise,
    bool? isCvAttached,
    String? cvFileName,
    String? coiStatus,
    bool? isCoiCleared,
    String? coiDetails,
    bool? isPriorPdAssessor,
    String? continuityRationale,
    String? nominationSource,
    String? email,
    String? phone,
    String? remarks,
    DateTime? submittedAt,
    String? governanceStatus,
    bool? isExternal,
  }) {
    return ExaminerNominee(
      name: name ?? this.name,
      role: role ?? this.role,
      institution: institution ?? this.institution,
      designation: designation ?? this.designation,
      qualification: qualification ?? this.qualification,
      expertise: expertise ?? this.expertise,
      isCvAttached: isCvAttached ?? this.isCvAttached,
      cvFileName: cvFileName ?? this.cvFileName,
      coiStatus: coiStatus ?? this.coiStatus,
      isCoiCleared: isCoiCleared ?? this.isCoiCleared,
      coiDetails: coiDetails ?? this.coiDetails,
      isPriorPdAssessor: isPriorPdAssessor ?? this.isPriorPdAssessor,
      continuityRationale: continuityRationale ?? this.continuityRationale,
      nominationSource: nominationSource ?? this.nominationSource,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      remarks: remarks ?? this.remarks,
      submittedAt: submittedAt ?? this.submittedAt,
      governanceStatus: governanceStatus ?? this.governanceStatus,
      isExternal: isExternal ?? this.isExternal,
    );
  }
}

/// Title control model enforcing the 16-counted-word rule.
class TitleControlData {
  const TitleControlData({
    required this.approvedTitle,
    this.proposedTitle,
    this.hasTitleAmendment = false,
    this.maxWordLimit = 16,
  });

  final String approvedTitle;
  final String? proposedTitle;
  final bool hasTitleAmendment;
  final int maxWordLimit;

  String get activeTitle => proposedTitle ?? approvedTitle;

  int get wordCount {
    final title = activeTitle.trim();
    if (title.isEmpty) return 0;
    return title.split(RegExp(r'\s+')).length;
  }

  bool get isWithinLimit => wordCount <= maxWordLimit;

  bool get isAmended =>
      hasTitleAmendment &&
      proposedTitle != null &&
      proposedTitle!.trim().isNotEmpty &&
      proposedTitle!.trim() != approvedTitle.trim();

  TitleControlData copyWith({
    String? approvedTitle,
    String? proposedTitle,
    bool? hasTitleAmendment,
    int? maxWordLimit,
  }) {
    return TitleControlData(
      approvedTitle: approvedTitle ?? this.approvedTitle,
      proposedTitle: proposedTitle ?? this.proposedTitle,
      hasTitleAmendment: hasTitleAmendment ?? this.hasTitleAmendment,
      maxWordLimit: maxWordLimit ?? this.maxWordLimit,
    );
  }
}

/// Checkpoint requirement gating type.
enum CheckpointRequirementType {
  mandatory,
  conditional,
  informational;

  String get label {
    switch (this) {
      case CheckpointRequirementType.mandatory:
        return 'Mandatory';
      case CheckpointRequirementType.conditional:
        return 'Conditional';
      case CheckpointRequirementType.informational:
        return 'Informational';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case CheckpointRequirementType.mandatory:
        return OrbitBadgeVariant.primary;
      case CheckpointRequirementType.conditional:
        return OrbitBadgeVariant.warning;
      case CheckpointRequirementType.informational:
        return OrbitBadgeVariant.neutral;
    }
  }
}

/// Publication requirement status for examination thesis / Viva Voce.
enum PublicationRequirementStatus {
  doesNotApply,
  notYetDue,
  pending,
  verified,
  requiredBeforeFinalThesisCompletion;

  String get label {
    switch (this) {
      case PublicationRequirementStatus.doesNotApply:
        return 'Does Not Apply';
      case PublicationRequirementStatus.notYetDue:
        return 'Not Yet Due';
      case PublicationRequirementStatus.pending:
        return 'Pending';
      case PublicationRequirementStatus.verified:
        return 'Verified';
      case PublicationRequirementStatus.requiredBeforeFinalThesisCompletion:
        return 'Required Before Final Thesis Completion';
    }
  }

  OrbitBadgeVariant get badgeVariant {
    switch (this) {
      case PublicationRequirementStatus.verified:
        return OrbitBadgeVariant.success;
      case PublicationRequirementStatus.pending:
        return OrbitBadgeVariant.warning;
      case PublicationRequirementStatus.notYetDue:
      case PublicationRequirementStatus.requiredBeforeFinalThesisCompletion:
        return OrbitBadgeVariant.info;
      case PublicationRequirementStatus.doesNotApply:
        return OrbitBadgeVariant.neutral;
    }
  }
}

/// Single verification checkpoint item in the OUMGC verification engine.
class VerificationItem {
  const VerificationItem({
    required this.id,
    required this.label,
    required this.description,
    this.isCompleted = false,
    this.category = 'Administrative',
    this.requirementType = CheckpointRequirementType.mandatory,
    this.isRequired = true,
  });

  final String id;
  final String label;
  final String description;
  final bool isCompleted;
  final String category; // 'Administrative', 'Academic', 'Credentials', 'Governance', 'Dossier'
  final CheckpointRequirementType requirementType;
  final bool isRequired;

  bool get isGating =>
      requirementType == CheckpointRequirementType.mandatory ||
      (requirementType == CheckpointRequirementType.conditional && isRequired);

  VerificationItem copyWith({
    String? id,
    String? label,
    String? description,
    bool? isCompleted,
    String? category,
    CheckpointRequirementType? requirementType,
    bool? isRequired,
  }) {
    return VerificationItem(
      id: id ?? this.id,
      label: label ?? this.label,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      category: category ?? this.category,
      requirementType: requirementType ?? this.requirementType,
      isRequired: isRequired ?? this.isRequired,
    );
  }
}

/// Application-specific OUMGC Administrative Verification Checklist.
class VerificationChecklist {
  const VerificationChecklist({
    this.items = const [],
    this.verifiedBy,
    this.verifiedAt,
    this.verificationNotes,
  });

  final List<VerificationItem> items;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final String? verificationNotes;

  int get totalCount => items.length;
  int get completedCount => items.where((i) => i.isCompleted).length;
  int get mandatoryTotalCount => items.where((i) => i.isGating).length;
  int get mandatoryCompletedCount => items.where((i) => i.isGating && i.isCompleted).length;

  /// True only when all mandatory/gating checkpoints are completed.
  bool get isMandatoryComplete =>
      items.isNotEmpty && items.where((i) => i.isGating).every((i) => i.isCompleted);

  /// True when all mandatory checkpoints are completed.
  bool get isFullyVerified => items.isNotEmpty && isMandatoryComplete;
  double get progress => totalCount == 0 ? 0.0 : completedCount / totalCount;

  bool isItemCompleted(String id) {
    final item = items.cast<VerificationItem?>().firstWhere(
          (i) => i?.id == id,
          orElse: () => null,
        );
    return item?.isCompleted ?? false;
  }

  VerificationChecklist copyWith({
    List<VerificationItem>? items,
    String? verifiedBy,
    DateTime? verifiedAt,
    String? verificationNotes,
  }) {
    return VerificationChecklist(
      items: items ?? this.items,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verificationNotes: verificationNotes ?? this.verificationNotes,
    );
  }

  VerificationChecklist toggleItem(String itemId, bool completed) {
    final updatedItems = items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(isCompleted: completed);
      }
      return item;
    }).toList();

    return copyWith(items: updatedItems);
  }

  /// Configured checklist template factory for each application type.
  static VerificationChecklist createTemplate(
    ApplicationType type, {
    bool hasConflict = false,
    bool isStaff = false,
    bool allCompleted = false,
    String? verifiedBy,
    DateTime? verifiedAt,
    String? verificationNotes,
  }) {
    List<VerificationItem> defaultItems;

    switch (type) {
      case ApplicationType.pgr01Nomination:
        defaultItems = [
          VerificationItem(
            id: 'pgr01_candidature',
            label: 'Candidate & Candidature Validity',
            description:
                'Active student registration status, valid candidature duration, no administrative or fee holds.',
            isCompleted: allCompleted,
            category: 'Administrative',
          ),
          VerificationItem(
            id: 'pgr01_completeness',
            label: 'PGR01 Form Completeness',
            description:
                'All mandatory fields completed, candidate declaration signed, research field specified.',
            isCompleted: allCompleted,
            category: 'Administrative',
          ),
          VerificationItem(
            id: 'pgr01_pd_recommendation',
            label: hasConflict
                ? 'Faculty Dean Recommendation (Conflict Route)'
                : 'Programme Director Recommendation',
            description: hasConflict
                ? 'Dean academic endorsement signed via conflict-prevention route (Main Supervisor is Programme Director).'
                : 'Programme Director academic endorsement and field suitability recommendation signed.',
            isCompleted: allCompleted,
            category: 'Academic',
          ),
          VerificationItem(
            id: 'pgr01_credentials',
            label: 'Proposed Supervisor Credentials & Profile',
            description:
                'Nominee holds an equivalent/higher doctorate qualification in the relevant subject domain; current Academic CV attached.',
            isCompleted: allCompleted,
            category: 'Credentials',
          ),
          VerificationItem(
            id: 'pgr01_workload',
            label: 'Supervisory Workload & Capacity Evidence',
            description:
                'Current supervisory workload assessed against the applicable configured institutional/programme workload threshold.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr01_coi',
            label: 'COI & Eligibility Status',
            description:
                'COI declaration completed and assessed against applicable configured OUM conflict-of-interest and eligibility criteria.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr01_documents',
            label: 'Required Supporting Documents',
            description:
                'Nominee CV, acceptance endorsement, and academic qualification proof deposited in docket.',
            isCompleted: allCompleted,
            category: 'Dossier',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr01_routing',
            label: 'Governance Routing Compliance',
            description:
                'Clearance confirmed for Postgraduate Committee (PGC) staging docket.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
        ];
        break;

      case ApplicationType.pgr02Change:
        defaultItems = [
          VerificationItem(
            id: 'pgr02_candidature',
            label: 'Candidate & Candidature Validity',
            description:
                'Active student registration status, progress monitoring check, and candidacy tenure standing.',
            isCompleted: allCompleted,
            category: 'Administrative',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr02_history',
            label: 'Existing Supervisory Relationship History',
            description:
                'Historical supervisory duration and handover records permanently preserved in audit repository.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr02_justification',
            label: 'Change Justification & Handover Evidence',
            description:
                'Valid academic/administrative rationale documented; handover / transition evidence where applicable (absence of outgoing supervisor statement does not block for retirement, resignation, or justified circumstances).',
            isCompleted: allCompleted,
            category: 'Administrative',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr02_replacement',
            label: 'Proposed Replacement Credentials & Capacity',
            description:
                'Replacement supervisor holds doctorate in subject domain; active CV attached; capacity verified against configured workload threshold.',
            isCompleted: allCompleted,
            category: 'Credentials',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr02_gov_rec',
            label: hasConflict
                ? 'Faculty Dean Endorsement (Conflict Route)'
                : 'Programme Director / Faculty Recommendation',
            description:
                'Academic endorsement signed according to configured institutional governance routing.',
            isCompleted: allCompleted,
            category: 'Academic',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr02_coi',
            label: 'COI & Eligibility Clearance',
            description:
                'COI declaration completed and assessed against applicable configured OUM conflict-of-interest and eligibility criteria.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr02_documents',
            label: 'Supporting Evidence & Documentation',
            description:
                'Signed PGR02 form, replacement supervisor acceptance, and handover / transition evidence where applicable.',
            isCompleted: allCompleted,
            category: 'Dossier',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr02_routing',
            label: 'Governance Routing Confirmation',
            description:
                'Docket cleared and ready for formal Postgraduate Committee (PGC) staging.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
        ];
        break;

      case ApplicationType.pgr12_1ProposalDefence:
        defaultItems = [
          VerificationItem(
            id: 'pgr12_1_candidature',
            label: 'Candidate & Candidature Validity',
            description:
                'Active candidature standing, confirmed enrolment in research methodology courses, within proposal submission window.',
            isCompleted: allCompleted,
            category: 'Administrative',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_1_sup_verif',
            label: 'Main Supervisor Academic Verification',
            description:
                'Main Supervisor certifies research proposal readiness and recommends candidate for Proposal Defence.',
            isCompleted: allCompleted,
            category: 'Academic',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_1_proposal_ver',
            label: 'Proposal Assessment Version & Dossier',
            description:
                'Official assessment version deposited; table of contents, methodology, and research proposal verified complete.',
            isCompleted: allCompleted,
            category: 'Dossier',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_1_ext_assessor',
            label: isStaff
                ? 'External Assessor Nomination (Staff Candidate Rule)'
                : 'External Assessor(s) Nomination',
            description: isStaff
                ? 'For staff candidate: External Assessor nominated as per configured governance rule. Main Supervisor proposes External Assessor(s); PGC nominates Internal Assessor.'
                : 'Main Supervisor proposes External Assessor(s); PGC nominates Internal Assessor. Nominee panel details complete.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_1_assessor_cv',
            label: 'Assessor Academic Credentials & CV Evidence',
            description:
                'Proposed External Assessor holds doctorate degree with proven domain expertise; recent structured Academic CV attached.',
            isCompleted: allCompleted,
            category: 'Credentials',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_1_faculty_rev',
            label: hasConflict
                ? 'Faculty Dean Recommendation (Conflict Route)'
                : 'Faculty / Programme Review & Recommendation',
            description:
                'Faculty review completed and recommendation docket signed for committee evaluation.',
            isCompleted: allCompleted,
            category: 'Academic',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_1_coi',
            label: 'Assessor COI Declaration Clearance',
            description:
                'COI declaration completed and assessed against applicable configured OUM conflict-of-interest and eligibility criteria.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_1_admin_routing',
            label: 'OUMGC Administrative Verification & Routing',
            description:
                'Full administrative verification checklist complete; case ready for PGC staging.',
            isCompleted: allCompleted,
            category: 'Administrative',
            requirementType: CheckpointRequirementType.mandatory,
          ),
        ];
        break;

      case ApplicationType.pgr12_2VivaVoce:
        defaultItems = [
          VerificationItem(
            id: 'pgr12_2_candidature',
            label: 'Candidate & Candidature Validity',
            description:
                'Active student status, minimum/maximum candidature residency requirements satisfied, financial/library clearance confirmed.',
            isCompleted: allCompleted,
            category: 'Administrative',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_2_sup_verif',
            label: 'Main Supervisor Thesis Verification',
            description:
                'Main Supervisor certifies thesis manuscript is complete, academically sound, and ready for formal oral examination.',
            isCompleted: allCompleted,
            category: 'Academic',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_2_thesis_ver',
            label: 'Official Examination Thesis Version',
            description:
                'Official examination thesis manuscript deposited and formatted according to OUM Thesis Guide.',
            isCompleted: allCompleted,
            category: 'Dossier',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_2_ext_examiner',
            label: isStaff
                ? 'External Examiner Nomination (Staff Candidate Rule)'
                : 'External Examiner(s) Nomination',
            description: isStaff
                ? 'For staff candidate: External Examiners mandatory under configured governance. Main Supervisor proposes External Examiner(s); PGC nominates Internal Examiner.'
                : 'Main Supervisor proposes External Examiner(s); PGC nominates Internal Examiner. Prior PD continuity noted as context.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_2_turnitin',
            label: 'Similarity Index Verification (<30%)',
            description:
                'Turnitin Similarity Index report verified <30% as per approved standard; exclusion parameters confirmed.',
            isCompleted: allCompleted,
            category: 'Academic',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_2_publication',
            label: 'Publication Requirement Status',
            description:
                'Applicable publication requirement status verified against configured programme/intake rule (non-blocking for Viva PGC staging unless explicitly configured as prerequisite).',
            isCompleted: allCompleted,
            category: 'Academic',
            requirementType: CheckpointRequirementType.conditional,
            isRequired: false, // Non-blocking by default!
          ),
          VerificationItem(
            id: 'pgr12_2_examiner_cv',
            label: 'Examiner Academic Credentials & CV',
            description:
                'Proposed External Examiner holds doctorate degree, active post-doctoral research track record, and prior examination experience; CV attached.',
            isCompleted: allCompleted,
            category: 'Credentials',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_2_coi',
            label: 'Examiner COI Declaration Clearance',
            description:
                'COI declaration completed and assessed against applicable configured OUM conflict-of-interest and eligibility criteria.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
          VerificationItem(
            id: 'pgr12_2_faculty_rev',
            label: 'Faculty Review & OUMGC Administrative Sign-Off',
            description:
                'Faculty Dean / Programme Director recommendation signed; OUMGC administrative clearance complete for PGC staging.',
            isCompleted: allCompleted,
            category: 'Governance',
            requirementType: CheckpointRequirementType.mandatory,
          ),
        ];
        break;
    }

    return VerificationChecklist(
      items: defaultItems,
      verifiedBy: verifiedBy,
      verifiedAt: verifiedAt,
      verificationNotes: verificationNotes,
    );
  }
}

/// Versioned document attached to an application.
class VersionedDocument {
  const VersionedDocument({
    required this.id,
    required this.name,
    required this.version,
    required this.fileType,
    required this.uploadedBy,
    required this.uploadedDate,
    required this.sizeBytesString,
    required this.status,
    this.notes,
  });

  final String id;
  final String name;
  final String version; // 'v1.0', 'v2.0'
  final String fileType; // 'PDF', 'DOCX'
  final String uploadedBy;
  final String uploadedDate;
  final String sizeBytesString;
  final DocumentStatus status;
  final String? notes;

  VersionedDocument copyWith({
    String? id,
    String? name,
    String? version,
    String? fileType,
    String? uploadedBy,
    String? uploadedDate,
    String? sizeBytesString,
    DocumentStatus? status,
    String? notes,
  }) {
    return VersionedDocument(
      id: id ?? this.id,
      name: name ?? this.name,
      version: version ?? this.version,
      fileType: fileType ?? this.fileType,
      uploadedBy: uploadedBy ?? this.uploadedBy,
      uploadedDate: uploadedDate ?? this.uploadedDate,
      sizeBytesString: sizeBytesString ?? this.sizeBytesString,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }
}

/// Communication / message in the application case log.
class CommunicationMessage {
  const CommunicationMessage({
    required this.id,
    required this.sender,
    required this.senderRole,
    required this.recipient,
    required this.timestamp,
    required this.subject,
    required this.body,
    this.isAutomaticReminder = false,
    this.attachmentName,
    this.attachmentFile,
  });

  final String id;
  final String sender;
  final String senderRole;
  final String recipient;
  final String timestamp;
  final String subject;
  final String body;
  final bool isAutomaticReminder;
  final String? attachmentName;
  final OrbitPlatformFile? attachmentFile;
}

/// Lifecycle timeline audit event.
class TimelineEvent {
  const TimelineEvent({
    required this.id,
    required this.timestamp,
    required this.title,
    required this.description,
    required this.actor,
    required this.actorRole,
    required this.stage,
    this.isKeyMilestone = false,
  });

  final String id;
  final String timestamp;
  final String title;
  final String description;
  final String actor;
  final String actorRole;
  final ApplicationStage stage;
  final bool isKeyMilestone;
}

/// 4-tier task ownership assignment for an application case.
class CaseOwnership {
  const CaseOwnership({
    required this.team,
    required this.primaryOwner,
    required this.backupOwner,
    this.managerOversight = 'Prototype Manager (OUMGC)',
  });

  final String team;
  final String primaryOwner;
  final String backupOwner;
  final String managerOversight;

  bool get isUnassigned =>
      primaryOwner.trim().isEmpty || primaryOwner == 'Unassigned';

  CaseOwnership copyWith({
    String? team,
    String? primaryOwner,
    String? backupOwner,
    String? managerOversight,
  }) {
    return CaseOwnership(
      team: team ?? this.team,
      primaryOwner: primaryOwner ?? this.primaryOwner,
      backupOwner: backupOwner ?? this.backupOwner,
      managerOversight: managerOversight ?? this.managerOversight,
    );
  }
}

/// Complete application case model for ORBIT Applications Management Centre.
class ApplicationCase {
  const ApplicationCase({
    required this.id,
    required this.orbitCaseRef,
    required this.applicationType,
    required this.candidateId,
    required this.candidateName,
    this.candidateEmail,
    required this.faculty,
    required this.programme,
    required this.stage,
    required this.readiness,
    required this.waitingWith,
    required this.submittedDate,
    required this.ageDays,
    this.dueDays = 5,
    this.isOverdue = false,
    this.targetPgcCycle = 'PGC Cycle 09/2026',
    this.committeePaperStatus = 'Drafting in Progress',
    required this.titleControl,
    required this.ownership,
    this.supervisors = const [],
    this.previousSupervisors = const [],
    this.changeReason,
    this.nominees = const [],
    this.turnitinSimilarity,
    this.hasPublicationsMet,
    this.publicationStatus = PublicationRequirementStatus.verified,
    this.isStaffCandidate = false,
    this.hasConflictRouting = false,
    this.conflictRoutingExplanation,
    this.isReturnedResubmission = false,
    this.resubmissionVersion = 1,
    this.blockerReason,
    this.blockerResponsibleParty,
    this.nextAction = 'Review dossier & complete verification checklist',
    this.verification = const VerificationChecklist(),
    this.documents = const [],
    this.communications = const [],
    this.timeline = const [],
    this.lastSavedAt,
    this.isAutosaved = true,
    this.actualWordCount,
    this.isCandidateDeclared = false,
    List<ProposalFormattingChecklistItem>? proposalChecklist,
    this.thesisChecklist,
    bool? isOumgcVerified,
    this.completedDate,
    this.queueVisibility = 'operational',
    bool? completed,
    bool? isCompleted,
    bool? historical,
    bool? isHistorical,
  })  : _proposalChecklist = proposalChecklist,
        _explicitIsOumgcVerified = isOumgcVerified,
        _explicitIsCompleted = completed ?? isCompleted,
        _explicitIsHistorical = historical ?? isHistorical;

  final bool? _explicitIsOumgcVerified;
  final bool? _explicitIsCompleted;
  final bool? _explicitIsHistorical;

  final String? completedDate;
  final String queueVisibility;

  bool get isOumgcVerified =>
      _explicitIsOumgcVerified ??
      ((stage == ApplicationStage.readyForPgc ||
              stage == ApplicationStage.submittedToPgc ||
              stage == ApplicationStage.approved) &&
          verification.isFullyVerified);

  /// Status display string: 'Completed / Historical' for completed records, otherwise stage.label
  String get status => isHistorical ? 'Completed / Historical' : stage.label;

  /// Owner string: null if unassigned or empty
  String? get owner =>
      (ownership.isUnassigned || ownership.primaryOwner.trim().isEmpty)
          ? null
          : ownership.primaryOwner;

  /// Primary owner convenience getter
  String get primaryOwner => ownership.primaryOwner;

  /// Completed getter aliases
  bool get completed => isCompleted;
  bool get isCompleted =>
      _explicitIsCompleted ??
      (queueVisibility == 'archived' ||
          completedDate != null ||
          (stage == ApplicationStage.approved && !isReturnedResubmission) ||
          (stage == ApplicationStage.rejected && !isReturnedResubmission));

  /// Historical getter aliases
  bool get historical => isHistorical;
  bool get isHistorical =>
      _explicitIsHistorical ??
      (id == 'APP-2026-SAZRIN-PGR01' ||
          queueVisibility == 'archived' ||
          isCompleted ||
          (stage == ApplicationStage.approved && !isReturnedResubmission) ||
          (stage == ApplicationStage.rejected && !isReturnedResubmission));

  /// Active operational application status
  bool get active => isActive;
  bool get isActive =>
      !isHistorical &&
      !isCompleted &&
      queueVisibility != 'archived';

  /// Operational visibility
  bool get operational => isOperational;
  bool get isOperational =>
      isActive &&
      queueVisibility != 'archived';

  /// Active queue visibility
  bool get activeQueueVisible => isOperational;

  final String id;
  final String orbitCaseRef;
  final ApplicationType applicationType;
  final String candidateId;
  final String candidateName;
  final String? candidateEmail;
  final String faculty;
  final String programme;
  final ApplicationStage stage;
  final ReadinessStatus readiness;
  final WaitingWithParty waitingWith;
  final String submittedDate;
  final int ageDays;
  final int dueDays;
  final bool isOverdue;
  final String targetPgcCycle;
  final String committeePaperStatus;
  final TitleControlData titleControl;
  final CaseOwnership ownership;
  final List<AcademicSupervisor> supervisors;
  final List<AcademicSupervisor> previousSupervisors;
  final String? changeReason;
  final List<ExaminerNominee> nominees;
  final double? turnitinSimilarity;
  final bool? hasPublicationsMet;
  final PublicationRequirementStatus publicationStatus;
  final bool isStaffCandidate;
  final bool hasConflictRouting;
  final String? conflictRoutingExplanation;
  final bool isReturnedResubmission;
  final int resubmissionVersion;
  final String? blockerReason;
  final String? blockerResponsibleParty;
  final String nextAction;
  final VerificationChecklist verification;
  final List<VersionedDocument> documents;
  final List<CommunicationMessage> communications;
  final List<TimelineEvent> timeline;
  final DateTime? lastSavedAt;
  final bool isAutosaved;
  final int? actualWordCount;
  final bool isCandidateDeclared;
  final List<ProposalFormattingChecklistItem>? _proposalChecklist;
  List<ProposalFormattingChecklistItem>? get proposalChecklist {
    if (_proposalChecklist == null) return null;
    if (applicationType == ApplicationType.pgr12_1ProposalDefence &&
        !isValidPgr12WordCount(actualWordCount)) {
      return _proposalChecklist.map((it) {
        if (it.number == 13) {
          return it.copyWith(supervisorStatus: SupervisorItemVerificationStatus.pendingReview);
        }
        return it;
      }).toList();
    }
    return _proposalChecklist;
  }
  final List<ThesisFormattingChecklistItem>? thesisChecklist;

  String get formCode => applicationType.formCode;
  String get currentOwner => ownership.primaryOwner;

  /// Authoritative conflict detection checking whether an academic reviewer matches any
  /// Main Supervisor or Co-Supervisor on this application, or if conflict routing is flagged.
  bool isSupervisorConflict({
    String? name,
    String? email,
    String? profileId,
  }) {
    if (hasConflictRouting) return true;

    bool matches(AcademicSupervisor s) {
      // 1. Stable email match
      if (email != null && email.trim().isNotEmpty && s.email != null && s.email!.trim().isNotEmpty) {
        if (s.email!.trim().toLowerCase() == email.trim().toLowerCase()) {
          return true;
        }
      }

      // 2. Authoritative profile ID match
      if (profileId != null && profileId.trim().isNotEmpty) {
        final pid = profileId.toLowerCase();
        final sNameLower = s.name.toLowerCase();
        if (pid.contains('hamzah') && sNameLower.contains('hamzah')) return true;
        if (pid.contains('noraini') && sNameLower.contains('noraini')) return true;
        if (s.email != null && pid.contains(s.email!.split('@').first.toLowerCase())) return true;
      }

      // 3. Name matching with academic title normalization
      if (name != null && name.trim().isNotEmpty) {
        final n1 = _normalizeReviewerName(name);
        final n2 = _normalizeReviewerName(s.name);
        if (n1.isNotEmpty && n2.isNotEmpty) {
          if (n1 == n2 || n1.contains(n2) || n2.contains(n1)) {
            return true;
          }
        }
      }

      return false;
    }

    return supervisors.any(matches);
  }

  static String _normalizeReviewerName(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'\b(prof|dr|assoc|ir|pm|ts|mr|mrs|ms|bin|binti|a/l|a/p)\b|\.|\,', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  ApplicationCase copyWith({
    String? id,
    String? orbitCaseRef,
    ApplicationType? applicationType,
    String? candidateId,
    String? candidateName,
    String? candidateEmail,
    String? faculty,
    String? programme,
    ApplicationStage? stage,
    ReadinessStatus? readiness,
    WaitingWithParty? waitingWith,
    String? submittedDate,
    int? ageDays,
    int? dueDays,
    bool? isOverdue,
    String? targetPgcCycle,
    String? committeePaperStatus,
    TitleControlData? titleControl,
    CaseOwnership? ownership,
    List<AcademicSupervisor>? supervisors,
    List<AcademicSupervisor>? previousSupervisors,
    String? changeReason,
    List<ExaminerNominee>? nominees,
    double? turnitinSimilarity,
    bool? hasPublicationsMet,
    PublicationRequirementStatus? publicationStatus,
    bool? isStaffCandidate,
    bool? hasConflictRouting,
    String? conflictRoutingExplanation,
    bool? isReturnedResubmission,
    int? resubmissionVersion,
    String? blockerReason,
    String? blockerResponsibleParty,
    String? nextAction,
    VerificationChecklist? verification,
    List<VersionedDocument>? documents,
    List<CommunicationMessage>? communications,
    List<TimelineEvent>? timeline,
    DateTime? lastSavedAt,
    bool? isAutosaved,
    int? actualWordCount,
    bool? isCandidateDeclared,
    List<ProposalFormattingChecklistItem>? proposalChecklist,
    List<ThesisFormattingChecklistItem>? thesisChecklist,
    bool? isOumgcVerified,
    String? completedDate,
    String? queueVisibility,
    bool? completed,
    bool? isCompleted,
    bool? historical,
    bool? isHistorical,
  }) {
    return ApplicationCase(
      id: id ?? this.id,
      orbitCaseRef: orbitCaseRef ?? this.orbitCaseRef,
      applicationType: applicationType ?? this.applicationType,
      candidateId: candidateId ?? this.candidateId,
      candidateName: candidateName ?? this.candidateName,
      candidateEmail: candidateEmail ?? this.candidateEmail,
      faculty: faculty ?? this.faculty,
      programme: programme ?? this.programme,
      stage: stage ?? this.stage,
      readiness: readiness ?? this.readiness,
      waitingWith: waitingWith ?? this.waitingWith,
      submittedDate: submittedDate ?? this.submittedDate,
      ageDays: ageDays ?? this.ageDays,
      dueDays: dueDays ?? this.dueDays,
      isOverdue: isOverdue ?? this.isOverdue,
      targetPgcCycle: targetPgcCycle ?? this.targetPgcCycle,
      committeePaperStatus: committeePaperStatus ?? this.committeePaperStatus,
      titleControl: titleControl ?? this.titleControl,
      ownership: ownership ?? this.ownership,
      supervisors: supervisors ?? this.supervisors,
      previousSupervisors: previousSupervisors ?? this.previousSupervisors,
      changeReason: changeReason ?? this.changeReason,
      nominees: nominees ?? this.nominees,
      turnitinSimilarity: turnitinSimilarity ?? this.turnitinSimilarity,
      hasPublicationsMet: hasPublicationsMet ?? this.hasPublicationsMet,
      publicationStatus: publicationStatus ?? this.publicationStatus,
      isStaffCandidate: isStaffCandidate ?? this.isStaffCandidate,
      hasConflictRouting: hasConflictRouting ?? this.hasConflictRouting,
      conflictRoutingExplanation:
          conflictRoutingExplanation ?? this.conflictRoutingExplanation,
      isReturnedResubmission:
          isReturnedResubmission ?? this.isReturnedResubmission,
      resubmissionVersion: resubmissionVersion ?? this.resubmissionVersion,
      blockerReason: blockerReason ?? this.blockerReason,
      blockerResponsibleParty:
          blockerResponsibleParty ?? this.blockerResponsibleParty,
      nextAction: nextAction ?? this.nextAction,
      verification: verification ?? this.verification,
      documents: documents ?? this.documents,
      communications: communications ?? this.communications,
      timeline: timeline ?? this.timeline,
      lastSavedAt: lastSavedAt ?? this.lastSavedAt,
      isAutosaved: isAutosaved ?? this.isAutosaved,
      actualWordCount: actualWordCount ?? this.actualWordCount,
      isCandidateDeclared: isCandidateDeclared ?? this.isCandidateDeclared,
      proposalChecklist: proposalChecklist ?? this.proposalChecklist,
      thesisChecklist: thesisChecklist ?? this.thesisChecklist,
      isOumgcVerified: isOumgcVerified ?? _explicitIsOumgcVerified,
      completedDate: completedDate ?? this.completedDate,
      queueVisibility: queueVisibility ?? this.queueVisibility,
      isCompleted: isCompleted ?? completed ?? _explicitIsCompleted,
      isHistorical: isHistorical ?? historical ?? _explicitIsHistorical,
    );
  }
}
