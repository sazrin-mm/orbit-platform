import 'dart:typed_data';
import '../../../../canonical/services/supervision_resolver.dart';
import '../../../shared/services/notifications/orbit_notification_service.dart';
import 'supervision_capacity_policy.dart';

/// Top-level institutional affiliation
enum InstitutionalRelationship {
  internalOum('Internal OUM Academic'),
  external('External Academic');

  const InstitutionalRelationship(this.label);
  final String label;
}

/// Payment treatment governing remuneration and honorarium processing
enum PaymentTreatment {
  salariedInternalDuty('Salaried OUM Employment Duty (No Additional Honorarium)'),
  directHonorarium('Direct Institutional Honorarium');

  const PaymentTreatment(this.label);
  final String label;
}

/// Explicit academic category governing remuneration, onboarding, and bank requirements
enum AcademicCategory {
  regularInternalOum(
    label: 'Regular Internal OUM Academic',
    description: 'Salaried OUM faculty member performing duties as part of employment',
    relationship: InstitutionalRelationship.internalOum,
    paymentTreatment: PaymentTreatment.salariedInternalDuty,
    requiresOrbitBankRegistration: false,
  ),
  adjunctProfessor(
    label: 'Adjunct Professor',
    description: 'Internal academic holding direct honorarium entitlement at approved rates',
    relationship: InstitutionalRelationship.internalOum,
    paymentTreatment: PaymentTreatment.directHonorarium,
    requiresOrbitBankRegistration: true,
  ),
  externalMalaysian(
    label: 'External Malaysian Academic',
    description: 'External Malaysian academic holding direct honorarium entitlement (MyKad)',
    relationship: InstitutionalRelationship.external,
    paymentTreatment: PaymentTreatment.directHonorarium,
    requiresOrbitBankRegistration: true,
  ),
  externalInternational(
    label: 'External International Academic',
    description: 'External international academic holding direct honorarium entitlement (Passport)',
    relationship: InstitutionalRelationship.external,
    paymentTreatment: PaymentTreatment.directHonorarium,
    requiresOrbitBankRegistration: true,
  );

  const AcademicCategory({
    required this.label,
    required this.description,
    required this.relationship,
    required this.paymentTreatment,
    required this.requiresOrbitBankRegistration,
  });

  final String label;
  final String description;
  final InstitutionalRelationship relationship;
  final PaymentTreatment paymentTreatment;
  final bool requiresOrbitBankRegistration;

  bool get isInternal => relationship == InstitutionalRelationship.internalOum;
  bool get isExternal => relationship == InstitutionalRelationship.external;
  bool get isMalaysian => this == AcademicCategory.externalMalaysian || this == AcademicCategory.regularInternalOum;
  bool get isInternational => this == AcademicCategory.externalInternational;
  bool get isDirectHonorarium => paymentTreatment == PaymentTreatment.directHonorarium;
}

/// Compatibility alias mapping legacy AcademicType references to AcademicCategory
typedef AcademicType = AcademicCategory;

/// Verification status for academic CV profile
enum ProfileVerificationStatus {
  draft('Draft', 'Profile is currently an editable draft'),
  submitted('Submitted for Verification', 'Submitted to Faculty / OUMGC for verification'),
  returned('Returned for Correction', 'Returned with reviewer comments for updates'),
  verified('Verified & Public', 'Officially verified and published');

  const ProfileVerificationStatus(this.label, this.description);
  final String label;
  final String description;
}

/// Verification status for bank / payment registration lifecycle
enum BankVerificationStatus {
  notRegistered('Not Registered', 'No bank account details registered'),
  draft('Draft', 'Bank details saved as draft'),
  submitted('Submitted', 'Bank details submitted and locked for verification'),
  lockedPendingVerification('Locked Pending Verification', 'Locked under Admin / Finance review'),
  underFinanceVerification('Under Admin / Finance Verification', 'Under active verification by Finance Department'),
  verified('Verified / Registered', 'Formally verified and registered for payment processing');

  const BankVerificationStatus(this.label, this.description);
  final String label;
  final String description;
}

/// Verification status for external academic identity document lifecycle
enum IdentityVerificationStatus {
  notSubmitted('Not Submitted', 'Identity document not yet submitted'),
  uploaded('Uploaded', 'Document uploaded and staged'),
  submitted('Submitted', 'Submitted and locked pending verification'),
  lockedPendingVerification('Locked Pending Verification', 'Locked under Admin review'),
  adminVerified('Admin Verified', 'Verified by OUMGC Admin'),
  financeVerified('Finance Verified', 'Verified and cleared for Finance processing'),
  verified('Verified', 'Formally verified and certified');

  const IdentityVerificationStatus(this.label, this.description);
  final String label;
  final String description;
}

/// Centrally configured Malaysian Bank Registry for payment processing
class MalaysianBankRegistry {
  static const String otherMalaysianBank = 'Other Malaysian Bank';
  static const String overseasBank = 'Overseas / International Bank';

  static const List<String> majorBanks = [
    'Malayan Banking Berhad (Maybank)',
    'Maybank Islamic Berhad',
    'CIMB Bank Berhad',
    'CIMB Islamic Bank Berhad',
    'Public Bank Berhad',
    'Public Islamic Bank Berhad',
    'RHB Bank Berhad',
    'RHB Islamic Bank Berhad',
    'Hong Leong Bank Berhad',
    'Hong Leong Islamic Bank Berhad',
    'AmBank (M) Berhad',
    'AmBank Islamic Berhad',
    'Bank Islam Malaysia Berhad',
    'Bank Muamalat Malaysia Berhad',
    'Alliance Bank Malaysia Berhad',
    'Affin Bank Berhad',
    'Bank Simpanan Nasional (BSN)',
    'Bank Kerjasama Rakyat Malaysia (Bank Rakyat)',
    'HSBC Bank Malaysia Berhad',
    'Standard Chartered Bank Malaysia',
    'United Overseas Bank (Malaysia) (UOB)',
    'OCBC Bank (Malaysia) Berhad',
    otherMalaysianBank,
    overseasBank,
  ];

  static bool isOverseas(String? bankName) {
    if (bankName == null) return false;
    return bankName.trim() == overseasBank;
  }
}

/// Governed Salutations and Honorific Titles
class AcademicSalutationRegistry {
  static const String customSalutationOption = 'Other / Request Different Title';

  static const List<String> standardSalutations = [
    'Prof. Dr.',
    'Assoc. Prof. Dr.',
    'Dr.',
    'Ts. Dr.',
    'Ir. Dr.',
    'Dato\' Prof. Dr.',
    'Mr.',
    'Mrs.',
    'Ms.',
    customSalutationOption,
  ];
}

/// Academic qualification entry (Master's, PhD, Postdoc, Professional)
class AcademicQualification {
  const AcademicQualification({
    required this.level,
    required this.degreeTitle,
    required this.fieldOfStudy,
    required this.awardingInstitution,
    required this.graduationYear,
    this.country = 'Malaysia',
    this.isVerified = true,
  });

  final String level; // 'PhD', 'Master', 'Bachelor', 'Professional'
  final String degreeTitle;
  final String fieldOfStudy;
  final String awardingInstitution;
  final int graduationYear;
  final String country;
  final bool isVerified;

  String get summary => '$degreeTitle in $fieldOfStudy, $awardingInstitution ($graduationYear)';

  AcademicQualification copyWith({
    String? level,
    String? degreeTitle,
    String? fieldOfStudy,
    String? awardingInstitution,
    int? graduationYear,
    String? country,
    bool? isVerified,
  }) {
    return AcademicQualification(
      level: level ?? this.level,
      degreeTitle: degreeTitle ?? this.degreeTitle,
      fieldOfStudy: fieldOfStudy ?? this.fieldOfStudy,
      awardingInstitution: awardingInstitution ?? this.awardingInstitution,
      graduationYear: graduationYear ?? this.graduationYear,
      country: country ?? this.country,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}

/// Structured External or Affiliate Institution Record
class AffiliateInstitution {
  const AffiliateInstitution({
    required this.institutionName,
    required this.relationshipOrRole,
    this.periodOrYear,
    this.isVerified = true,
  });

  final String institutionName;
  final String relationshipOrRole;
  final String? periodOrYear;
  final bool isVerified;

  String get summary {
    final yearPart = (periodOrYear != null && periodOrYear!.trim().isNotEmpty) ? ' ($periodOrYear)' : '';
    return '$institutionName — $relationshipOrRole$yearPart';
  }

  AffiliateInstitution copyWith({
    String? institutionName,
    String? relationshipOrRole,
    String? periodOrYear,
    bool? isVerified,
  }) {
    return AffiliateInstitution(
      institutionName: institutionName ?? this.institutionName,
      relationshipOrRole: relationshipOrRole ?? this.relationshipOrRole,
      periodOrYear: periodOrYear ?? this.periodOrYear,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}

/// Programme Level for External Supervision Experience
enum SupervisionProgrammeLevel {
  doctoral('Doctoral / PhD'),
  masters('Master\'s');

  const SupervisionProgrammeLevel(this.label);
  final String label;
}

/// Role for External Supervision Experience
enum ExternalSupervisionRole {
  mainSupervisor('Main Supervisor'),
  coSupervisor('Co-Supervisor'),
  other('Other Configured Role');

  const ExternalSupervisionRole(this.label);
  final String label;
}

/// Candidature status for External Supervision Experience
enum SupervisionCandidatureStatus {
  ongoing('Ongoing'),
  completed('Completed');

  const SupervisionCandidatureStatus(this.label);
  final String label;
}

/// Verification status for external supervision experience records
enum SupervisionVerificationStatus {
  declared('Declared', 'Self-declared by academic'),
  pendingVerification('Pending Verification', 'Under OUMGC / Faculty review'),
  verified('Verified', 'Formally verified and certified as institutional evidence'),
  rejected('Requires Clarification', 'Returned with reviewer comments');

  const SupervisionVerificationStatus(this.label, this.description);
  final String label;
  final String description;

  static const SupervisionVerificationStatus verifiedByOumgc = SupervisionVerificationStatus.verified;
}

typedef ExternalSupervisionVerificationStatus = SupervisionVerificationStatus;

/// Summary view for OUM supervision record (Live ongoing + historical completed)
class OumSupervisionRecordSummary {
  const OumSupervisionRecordSummary({
    required this.doctoralOngoing,
    required this.doctoralCompleted,
    required this.masterOngoing,
    required this.masterCompleted,
  });

  final int doctoralOngoing;
  final int doctoralCompleted;
  final int masterOngoing;
  final int masterCompleted;
}

/// Summary view for External / Previous institution supervision experience
class ExternalSupervisionExperienceSummary {
  const ExternalSupervisionExperienceSummary({
    required this.doctoralOngoing,
    required this.doctoralCompleted,
    required this.masterOngoing,
    required this.masterCompleted,
    required this.verificationStatus,
  });

  final int doctoralOngoing;
  final int doctoralCompleted;
  final int masterOngoing;
  final int masterCompleted;
  final SupervisionVerificationStatus verificationStatus;
}

/// Structured External / Previous Institution Supervision Experience Record
class ExternalSupervisionRecord {
  const ExternalSupervisionRecord({
    required this.id,
    required this.institutionName,
    required this.country,
    required this.programmeLevel,
    required this.role,
    this.customRoleDescription,
    required this.status,
    required this.candidateCount,
    required this.periodOrYear,
    this.supportingEvidenceUrl,
    this.remarks,
    this.verificationStatus = SupervisionVerificationStatus.declared,
    this.verifiedBy,
    this.verifiedAt,
  });

  final String id;
  final String institutionName;
  final String country;
  final SupervisionProgrammeLevel programmeLevel;
  final ExternalSupervisionRole role;
  final String? customRoleDescription;
  final SupervisionCandidatureStatus status;
  final int candidateCount;
  final String periodOrYear;
  final String? supportingEvidenceUrl;
  final String? remarks;
  final SupervisionVerificationStatus verificationStatus;
  final String? verifiedBy;
  final DateTime? verifiedAt;

  bool get isVerified => verificationStatus == SupervisionVerificationStatus.verified;
  bool get isDoctoral => programmeLevel == SupervisionProgrammeLevel.doctoral;
  bool get isMasters => programmeLevel == SupervisionProgrammeLevel.masters;
  bool get isCompleted => status == SupervisionCandidatureStatus.completed;
  bool get isOngoing => status == SupervisionCandidatureStatus.ongoing;

  String get effectiveRoleLabel => role == ExternalSupervisionRole.other && customRoleDescription != null && customRoleDescription!.isNotEmpty
      ? customRoleDescription!
      : role.label;

  ExternalSupervisionRecord copyWith({
    String? id,
    String? institutionName,
    String? country,
    SupervisionProgrammeLevel? programmeLevel,
    ExternalSupervisionRole? role,
    String? customRoleDescription,
    SupervisionCandidatureStatus? status,
    int? candidateCount,
    String? periodOrYear,
    String? supportingEvidenceUrl,
    String? remarks,
    SupervisionVerificationStatus? verificationStatus,
    String? verifiedBy,
    DateTime? verifiedAt,
  }) {
    return ExternalSupervisionRecord(
      id: id ?? this.id,
      institutionName: institutionName ?? this.institutionName,
      country: country ?? this.country,
      programmeLevel: programmeLevel ?? this.programmeLevel,
      role: role ?? this.role,
      customRoleDescription: customRoleDescription ?? this.customRoleDescription,
      status: status ?? this.status,
      candidateCount: candidateCount ?? this.candidateCount,
      periodOrYear: periodOrYear ?? this.periodOrYear,
      supportingEvidenceUrl: supportingEvidenceUrl ?? this.supportingEvidenceUrl,
      remarks: remarks ?? this.remarks,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }
}

/// Publication Type
enum PublicationType {
  journalArticle('Journal Article'),
  conferencePaper('Conference Proceedings'),
  book('Book / Monograph'),
  bookChapter('Book Chapter'),
  other('Other Scholarly Work');

  const PublicationType(this.label);
  final String label;
}

/// Publication Indexing Source (separated from Quartile)
enum PublicationIndexingSource {
  scopus('Scopus'),
  wos('Web of Science (WoS)'),
  mycite('MyCite (Malaysian Citation Index)'),
  other('Other Indexing Source'),
  notIndexed('Not Indexed');

  const PublicationIndexingSource(this.label);
  final String label;

  static const PublicationIndexingSource none = PublicationIndexingSource.notIndexed;
}

/// Publication Quartile (separated from Indexing Source)
enum PublicationQuartile {
  q1('Q1'),
  q2('Q2'),
  q3('Q3'),
  q4('Q4'),
  notApplicable('N/A');

  const PublicationQuartile(this.label);
  final String label;
}

/// Verification status for academic publication records
enum PublicationVerificationStatus {
  draft('Draft', 'Editable draft publication'),
  submitted('Submitted for Verification', 'Submitted to OUMGC for certification'),
  verified('Verified', 'Formally verified and certified'),
  rejected('Requires Clarification', 'Returned with reviewer remarks');

  const PublicationVerificationStatus(this.label, this.description);
  final String label;
  final String description;

  static const PublicationVerificationStatus verifiedByOumgc = PublicationVerificationStatus.verified;
}

/// Structured Academic Publication Record
class AcademicPublicationRecord {
  const AcademicPublicationRecord({
    required this.id,
    required this.title,
    required this.authors,
    this.publicationType = PublicationType.journalArticle,
    required this.venueName,
    required this.publicationYear,
    this.doiOrUrl,
    this.indexingSource = PublicationIndexingSource.notIndexed,
    this.quartile = PublicationQuartile.notApplicable,
    this.verificationStatus = PublicationVerificationStatus.verified,
    this.isFeatured = true,
    this.verifiedBy,
    this.verifiedAt,
  });

  final String id;
  final String title;
  final String authors;
  final PublicationType publicationType;
  final String venueName;
  final int publicationYear;
  final String? doiOrUrl;
  final PublicationIndexingSource indexingSource;
  final PublicationQuartile quartile;
  final PublicationVerificationStatus verificationStatus;
  final bool isFeatured;
  final String? verifiedBy;
  final DateTime? verifiedAt;

  bool get isVerified => verificationStatus == PublicationVerificationStatus.verified;
  String get journalOrConference => venueName;

  AcademicPublicationRecord copyWith({
    String? id,
    String? title,
    String? authors,
    PublicationType? publicationType,
    String? venueName,
    int? publicationYear,
    String? doiOrUrl,
    PublicationIndexingSource? indexingSource,
    PublicationQuartile? quartile,
    PublicationVerificationStatus? verificationStatus,
    bool? isFeatured,
    String? verifiedBy,
    DateTime? verifiedAt,
  }) {
    return AcademicPublicationRecord(
      id: id ?? this.id,
      title: title ?? this.title,
      authors: authors ?? this.authors,
      publicationType: publicationType ?? this.publicationType,
      venueName: venueName ?? this.venueName,
      publicationYear: publicationYear ?? this.publicationYear,
      doiOrUrl: doiOrUrl ?? this.doiOrUrl,
      indexingSource: indexingSource ?? this.indexingSource,
      quartile: quartile ?? this.quartile,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      isFeatured: isFeatured ?? this.isFeatured,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }
}

/// Compatibility alias
typedef AcademicPublication = AcademicPublicationRecord;

/// Payment / Bank Account details for honorarium processing
class PaymentAccountDetails {
  const PaymentAccountDetails({
    required this.bankName,
    required this.accountNumber,
    required this.accountHolderName,
    this.swiftCode,
    this.taxIdentificationNumber,
    this.isLocked = false,
    this.status = BankVerificationStatus.notRegistered,
    this.submittedAt,
    this.verifiedAt,
    this.verifiedBy,
    this.isOverseas = false,
    this.bankCountry,
    this.bankAddress,
  });

  final String bankName;
  final String accountNumber;
  final String accountHolderName;
  final String? swiftCode;
  final String? taxIdentificationNumber;
  final bool isLocked;
  final BankVerificationStatus status;
  final DateTime? submittedAt;
  final DateTime? verifiedAt;
  final String? verifiedBy;
  final bool isOverseas;
  final String? bankCountry;
  final String? bankAddress;

  /// Masked view for semi-confidential receipts and ordinary profile views: ************5588
  String get maskedAccountNumber {
    if (accountNumber.length <= 4) return '****';
    final last4 = accountNumber.substring(accountNumber.length - 4);
    return '************$last4';
  }

  PaymentAccountDetails copyWith({
    String? bankName,
    String? accountNumber,
    String? accountHolderName,
    String? swiftCode,
    String? taxIdentificationNumber,
    bool? isLocked,
    BankVerificationStatus? status,
    DateTime? submittedAt,
    DateTime? verifiedAt,
    String? verifiedBy,
    bool? isOverseas,
    String? bankCountry,
    String? bankAddress,
  }) {
    return PaymentAccountDetails(
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
      accountHolderName: accountHolderName ?? this.accountHolderName,
      swiftCode: swiftCode ?? this.swiftCode,
      taxIdentificationNumber: taxIdentificationNumber ?? this.taxIdentificationNumber,
      isLocked: isLocked ?? this.isLocked,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      isOverseas: isOverseas ?? this.isOverseas,
      bankCountry: bankCountry ?? this.bankCountry,
      bankAddress: bankAddress ?? this.bankAddress,
    );
  }
}

/// Bank Account Change Request model for governed replacement via "Ask Admin"
class BankAccountChangeRequest {
  const BankAccountChangeRequest({
    required this.requestId,
    required this.requestedAt,
    required this.reason,
    this.supportingRemarks,
    this.proposedBankDetails,
    this.status = 'Pending Admin Review',
    this.reviewedBy,
    this.reviewedAt,
    this.reviewRemarks,
  });

  final String requestId;
  final DateTime requestedAt;
  final String reason;
  final String? supportingRemarks;
  final PaymentAccountDetails? proposedBankDetails;
  final String status;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? reviewRemarks;

  bool get isApproved => status.contains('Approved') || status.contains('Unlocked');
  bool get isPending => status.contains('Pending');

  BankAccountChangeRequest copyWith({
    String? requestId,
    DateTime? requestedAt,
    String? reason,
    String? supportingRemarks,
    PaymentAccountDetails? proposedBankDetails,
    String? status,
    String? reviewedBy,
    DateTime? reviewedAt,
    String? reviewRemarks,
  }) {
    return BankAccountChangeRequest(
      requestId: requestId ?? this.requestId,
      requestedAt: requestedAt ?? this.requestedAt,
      reason: reason ?? this.reason,
      supportingRemarks: supportingRemarks ?? this.supportingRemarks,
      proposedBankDetails: proposedBankDetails ?? this.proposedBankDetails,
      status: status ?? this.status,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewRemarks: reviewRemarks ?? this.reviewRemarks,
    );
  }
}

/// Identity Document Record for External Academics
class ExternalIdentityDocument {
  const ExternalIdentityDocument({
    required this.documentType, // 'Malaysian Identity Card (MyKad)' or 'Passport'
    required this.documentNumber,
    required this.fileName,
    this.fileSizeBytes,
    this.fileDataUrl,
    this.fileBytes,
    this.status = IdentityVerificationStatus.notSubmitted,
    this.isLocked = false,
    this.submittedAt,
    this.verifiedAt,
    this.verifiedBy,
  });

  final String documentType;
  final String documentNumber;
  final String fileName;
  final int? fileSizeBytes;
  final String? fileDataUrl;
  final Uint8List? fileBytes;
  final IdentityVerificationStatus status;
  final bool isLocked;
  final DateTime? submittedAt;
  final DateTime? verifiedAt;
  final String? verifiedBy;

  ExternalIdentityDocument copyWith({
    String? documentType,
    String? documentNumber,
    String? fileName,
    int? fileSizeBytes,
    String? fileDataUrl,
    Uint8List? fileBytes,
    IdentityVerificationStatus? status,
    bool? isLocked,
    DateTime? submittedAt,
    DateTime? verifiedAt,
    String? verifiedBy,
  }) {
    return ExternalIdentityDocument(
      documentType: documentType ?? this.documentType,
      documentNumber: documentNumber ?? this.documentNumber,
      fileName: fileName ?? this.fileName,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      fileDataUrl: fileDataUrl ?? this.fileDataUrl,
      fileBytes: fileBytes ?? this.fileBytes,
      status: status ?? this.status,
      isLocked: isLocked ?? this.isLocked,
      submittedAt: submittedAt ?? this.submittedAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
    );
  }
}

/// Immutable Audit Event for Onboarding & Profile Governance
class AcademicProfileAuditEvent {
  const AcademicProfileAuditEvent({
    required this.id,
    required this.timestamp,
    required this.actor,
    required this.action,
    required this.referenceOrStatus,
    this.reason,
  });

  final String id;
  final DateTime timestamp;
  final String actor;
  final String action;
  final String referenceOrStatus;
  final String? reason;
}

/// Authoritative Governance Bodies at Open University Malaysia
enum GovernanceAuthority {
  pgc('Postgraduate Committee (PGC)', 'PGC', 'Postgraduate programme-level vetting and appointment endorsement'),
  mjpau('Majlis Jawatankuasa Pengajian Akademik Universiti (MJPAU)', 'MJPAU', 'University Academic Management Committee for formal academic appointments and session approvals'),
  senate('University Senate', 'Senate', 'Supreme academic governing body for degree conferment, graduation clearance, and institutional policy');

  const GovernanceAuthority(this.fullName, this.shortCode, this.description);
  final String fullName;
  final String shortCode;
  final String description;
}

/// Central authoritative institutional governance policy and configuration registry.
///
/// Resolves required External Assessor nominee counts and governance rules by programme ID.
class ProgrammeGovernancePolicy {
  ProgrammeGovernancePolicy._();

  /// Authoritative programme configuration registry for V1 Programmes
  /// (Strictly Doctoral Only; explicitly authorised programmes only)
  static final Map<String, int> _programmeExternalAssessorNomineeRequirements = {
    // Authorised V1 Doctoral Programmes
    'Doctor of Philosophy (Education)': 2,
    'Doctor of Philosophy (Information Technology)': 2,
    'Doctor of Philosophy (Business Administration)': 2,
    'Doctor of Philosophy (Arts)': 2,
    'Doctor of Philosophy (Science)': 2,
    'Doctor of Philosophy (Engineering)': 2,
    'Doctor of Philosophy in Early Childhood Education': 2,
    'PhD in Early Childhood Education': 2,
    'Doctor of Education (EdD)': 2,
    'Doctor of Business Administration (DBA)': 2,
    'Doctor of Nursing': 2,
    'Doctor of Nursing (DN)': 2,
    // Short codes & IDs
    'PHD-EDU': 2,
    'PHD-IT': 2,
    'PHD-BUS': 2,
    'PHD-BA': 2,
    'PHD-ARTS': 2,
    'PHD-SC': 2,
    'PHD-ENG': 2,
    'PHD-ECE': 2,
    'EDD': 2,
    'DBA': 2,
    'DN': 2,
    'PRG-DBA': 2,
    'PRG-EDD': 2,
    'PRG-DN': 2,
    'prg-dba': 2,
    'prg-edd': 2,
    'prg-dn': 2,
    'PRG-PHD-EDU': 2,
    'prg-phd-edu': 2,
    'phd_edu': 2,
    'phd_it': 2,
    'phd_ba': 2,
    'phd_bus': 2,
    'phd_arts': 2,
    'phd_sc': 2,
    'phd_eng': 2,
    'phd_ece': 2,
    'edd': 2,
    'dba': 2,
    'dn': 2,
  };

  /// Isolated test-only requirements fixture map
  static final Map<String, int> _testNomineeRequirements = {};

  /// Test fixture hook to set nominee requirements for isolated test runs
  static void setTestRequirement(String programmeId, int? count) {
    if (count == null) {
      _testNomineeRequirements.remove(programmeId);
    } else {
      _testNomineeRequirements[programmeId] = count;
    }
  }

  /// Reset test fixtures
  static void clearTestRequirements() {
    _testNomineeRequirements.clear();
  }

  /// Resolves the exact number of External Assessor nominees required for a candidature.
  ///
  /// Returns `null` if no configuration exists for the programme (CONFIGURATION REQUIRED state).
  static int? getRequiredExternalAssessorNomineeCount(
    String programmeNameOrId, {
    String? candidatureType,
    String? applicablePolicyVersion,
  }) {
    final clean = programmeNameOrId.trim();
    if (_testNomineeRequirements.containsKey(clean)) {
      return _testNomineeRequirements[clean];
    }
    if (_programmeExternalAssessorNomineeRequirements.containsKey(clean)) {
      return _programmeExternalAssessorNomineeRequirements[clean];
    }
    for (final entry in _programmeExternalAssessorNomineeRequirements.entries) {
      if (clean.toLowerCase() == entry.key.toLowerCase() ||
          clean.replaceAll('-', '').replaceAll(' ', '').toLowerCase() ==
              entry.key.replaceAll('-', '').replaceAll(' ', '').toLowerCase()) {
        return entry.value;
      }
    }
    // Controlled unconfigured state: DO NOT guess or default without authoritative config.
    return null;
  }

  /// Approved external assessor panel requirement:
  /// - ALL PhD programmes: 2 External Assessors
  /// - Professional Doctorates (EdD, DBA, DN): 1 External Assessor
  static int? getRequiredExternalAssessors(
    String programmeNameOrId, {
    String? candidatureType,
    String? applicablePolicyVersion,
  }) {
    final clean = programmeNameOrId.trim();
    if (!hasConfiguration(clean)) return null;
    final lower = clean.toLowerCase();
    if (_isProfessionalDoctorate(lower)) {
      return 1;
    }
    if (_isPhd(lower)) {
      return 2;
    }
    return 2;
  }

  /// Minimum complete external assessor nominations supervisor must propose for PGC consideration:
  /// - ALL PhD programmes: MINIMUM 3 complete nominations (so PGC can select 2)
  /// - Professional Doctorates (EdD, DBA, DN): MINIMUM 2 complete nominations (so PGC can select 1)
  static int? getMinimumExternalAssessorNominees(
    String programmeNameOrId, {
    String? candidatureType,
    String? applicablePolicyVersion,
  }) {
    final clean = programmeNameOrId.trim();
    if (_testNomineeRequirements.containsKey(clean)) {
      return _testNomineeRequirements[clean];
    }
    if (!hasConfiguration(clean)) return null;
    final lower = clean.toLowerCase();
    if (_isProfessionalDoctorate(lower)) {
      return 2;
    }
    if (_isPhd(lower)) {
      return 3;
    }
    return getRequiredExternalAssessorNomineeCount(clean);
  }

  static bool _isProfessionalDoctorate(String lower) {
    return lower.contains('edd') ||
        lower.contains('doctor of education') ||
        lower.contains('dba') ||
        lower.contains('business administration (dba)') ||
        lower.contains('nursing') ||
        lower == 'dn';
  }

  static bool _isPhd(String lower) {
    return lower.contains('phd') ||
        lower.contains('doctor of philosophy');
  }

  /// Helper to check if a programme has an active configuration
  static bool hasConfiguration(String programmeNameOrId) {
    return getRequiredExternalAssessorNomineeCount(programmeNameOrId) != null;
  }

  /// Compatibility alias for isProgrammeConfigured
  static bool isProgrammeConfigured(String programmeNameOrId) {
    return getRequiredExternalAssessorNomineeCount(programmeNameOrId) != null;
  }
}

/// Canonical Supervisor / Academic Profile for ORBIT V1
class SupervisorAcademicProfile {
  const SupervisorAcademicProfile({
    required this.id,
    required this.personalTitle,
    required this.fullName,
    required this.institutionalEmail,
    required this.currentPosition,
    required this.department,
    required this.faculty,
    required this.primaryProgramme,
    required this.academicRank,
    this.academicCategory = AcademicCategory.externalMalaysian,
    this.nationality = 'Malaysian',
    this.officeAddress = 'Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    this.emergencyContactName = 'Sarah binti Ahmad',
    this.emergencyContactRelationship = 'Spouse',
    this.emergencyContactPhone = '+6013-9876543',
    this.icPassportNumber = '',
    this.mobilePhone = '',
    this.alternateEmail = '',
    this.primaryHomeFaculty,
    this.additionalFacultyAffiliations = const [],
    this.facultyCoverage = const [],
    this.researchDomainExpertise = const [],
    this.eligibleProgrammes = const [],
    this.aboutMe,
    this.employerInstitution,
    this.affiliateInstitutions = const [],
    this.affiliateInstitutionRecords = const [],
    this.phdQualification,
    this.masterQualification,
    this.otherQualifications = const [],
    this.researchInterests = const [],
    this.expertiseKeywords = const [],
    this.masterSupervisionCompleted = 0,
    this.masterSupervisionOngoing = 0,
    this.doctoralSupervisionCompleted = 0,
    this.doctoralSupervisionOngoing = 0,
    this.isHistoricalCompletionsVerified = true,
    this.externalSupervisionRecords = const [],
    this.publications = const [],
    this.isAcceptingNominations = true,
    this.hasConflictDeclaration = true,
    this.conflictDeclarationText = 'No conflict of interest declared for assigned academic sessions.',
    this.supportingCvFileName,
    this.verificationStatus = ProfileVerificationStatus.verified,
    this.profileVersion = 'v1.0',
    this.submittedAt,
    this.verifiedAt,
    this.verifiedBy,
    this.returnReason,
    this.returnedAt,
    this.returnedBy,
    this.lastUpdated,
    this.paymentAccount,
    this.identityDocument,
    this.bankAccountHistory = const [],
    this.bankHistory = const [],
    this.bankChangeRequests = const [],
    this.auditTrail = const [],
    this.isMasked = false,
    this.avatarUrl,
    this.avatarBytes,
  });

  final String id;
  final String personalTitle; // 'Prof. Dr.', 'Assoc. Prof. Dr.', 'Dr.', 'Dato\' Prof. Dr.'
  final String fullName;
  final String? nationality;
  final String institutionalEmail;
  final String currentPosition;
  final String department;
  final String faculty;
  final String primaryProgramme;
  final String academicRank; // 'Professor', 'Associate Professor', 'Senior Lecturer', 'Lecturer'
  final AcademicCategory academicCategory;
  final String? avatarUrl;
  final Uint8List? avatarBytes;

  // Structured Contact Information
  final String officeAddress;
  final String emergencyContactName;
  final String emergencyContactRelationship;
  final String emergencyContactPhone;

  // Structured Institutional & Faculty Relationships
  final String? primaryHomeFaculty;
  final List<String> additionalFacultyAffiliations;
  final List<String> facultyCoverage;
  final List<String> researchDomainExpertise;
  final List<String> eligibleProgrammes;

  // Private / Admin-Restricted Fields
  final String icPassportNumber;
  final String mobilePhone;
  final String alternateEmail;
  final PaymentAccountDetails? paymentAccount;
  final ExternalIdentityDocument? identityDocument;
  final List<PaymentAccountDetails> bankAccountHistory;
  final List<PaymentAccountDetails> bankHistory;
  final List<BankAccountChangeRequest> bankChangeRequests;
  final List<AcademicProfileAuditEvent> auditTrail;

  // Academic CV Details
  final String? aboutMe;
  final String? employerInstitution;
  final List<String> affiliateInstitutions;
  final List<AffiliateInstitution> affiliateInstitutionRecords;
  final AcademicQualification? phdQualification;
  final AcademicQualification? masterQualification;
  final List<AcademicQualification> otherQualifications;
  final List<String> researchInterests;
  final List<String> expertiseKeywords;

  /// Validates whether an institution name is an alias for Open University Malaysia.
  static bool isOumAlias(String? text) {
    if (text == null) return false;
    final lower = text.toLowerCase().trim();
    if (lower == 'oum' ||
        lower == 'open university malaysia' ||
        lower == 'open university of malaysia') {
      return true;
    }
    final clean = lower.replaceAll(RegExp(r'[^a-z0-9]'), '');
    return clean == 'oum' ||
        clean == 'openuniversitymalaysia' ||
        clean == 'openuniversityofmalaysia';
  }

  List<AffiliateInstitution> get effectiveAffiliateInstitutions {
    if (affiliateInstitutionRecords.isNotEmpty) {
      return affiliateInstitutionRecords;
    }
    return affiliateInstitutions
        .where((name) => !isOumAlias(name) && name.trim().isNotEmpty)
        .map((name) => AffiliateInstitution(
              institutionName: name,
              relationshipOrRole: 'Affiliated Academic / Member',
              isVerified: true,
            ))
        .toList();
  }

  // Supervision Experience (Provenance-separated)
  final int masterSupervisionCompleted;
  final int masterSupervisionOngoing;
  final int doctoralSupervisionCompleted;
  final int doctoralSupervisionOngoing;
  final bool isHistoricalCompletionsVerified;
  final List<ExternalSupervisionRecord> externalSupervisionRecords;

  // Publications & Verification
  final List<AcademicPublicationRecord> publications;
  final bool isAcceptingNominations;
  final bool hasConflictDeclaration;
  final String conflictDeclarationText;
  final String? supportingCvFileName;
  final ProfileVerificationStatus verificationStatus;
  final String profileVersion;
  final DateTime? submittedAt;
  final DateTime? verifiedAt;
  final String? verifiedBy;
  final String? returnReason;
  final DateTime? returnedAt;
  final String? returnedBy;
  final DateTime? lastUpdated;
  final bool isMasked;

  // Compatibility getters
  AcademicCategory get academicType => academicCategory;
  InstitutionalRelationship get institutionalRelationship => academicCategory.relationship;
  PaymentTreatment get paymentTreatment => academicCategory.paymentTreatment;
  bool get isExternal => academicCategory.isExternal;
  bool get isInternal => academicCategory.isInternal;
  bool get isMalaysian => nationality?.toLowerCase() == 'malaysian' || academicCategory.isMalaysian;
  bool get isInternational => academicCategory.isInternational;

  // Institutional & Employer Provenance
  String get verifiedExternalInstitution {
    if (employerInstitution != null && !isOumAlias(employerInstitution)) {
      return employerInstitution!;
    }
    final cleanAffiliates = affiliateInstitutions.where((a) => !isOumAlias(a) && a.trim().isNotEmpty).toList();
    if (cleanAffiliates.isNotEmpty) {
      return cleanAffiliates.first;
    }
    final cleanRecords = affiliateInstitutionRecords
        .where((r) => !isOumAlias(r.institutionName) && r.institutionName.trim().isNotEmpty)
        .toList();
    if (cleanRecords.isNotEmpty) {
      return cleanRecords.first.institutionName;
    }
    final emailLower = institutionalEmail.toLowerCase();
    if (emailLower.contains('um.edu.my')) return 'Universiti Malaya';
    if (emailLower.contains('ukm.edu.my') || emailLower.contains('ukm.my')) return 'Universiti Kebangsaan Malaysia';
    if (emailLower.contains('usm.my') || emailLower.contains('usm.edu.my')) return 'Universiti Sains Malaysia';
    if (emailLower.contains('uitm.edu.my')) return 'Universiti Teknologi MARA';
    if (emailLower.contains('utm.my')) return 'Universiti Teknologi Malaysia';
    if (emailLower.contains('upm.edu.my')) return 'Universiti Putra Malaysia';

    final officeLower = officeAddress.toLowerCase();
    if (officeLower.contains('universiti malaya') || officeLower.contains('(um)')) return 'Universiti Malaya';
    if (officeLower.contains('universiti kebangsaan malaysia') || officeLower.contains('(ukm)')) return 'Universiti Kebangsaan Malaysia';
    if (officeLower.contains('universiti sains malaysia') || officeLower.contains('(usm)')) return 'Universiti Sains Malaysia';
    if (officeLower.contains('universiti teknologi mara') || officeLower.contains('(uitm)')) return 'Universiti Teknologi MARA';

    final phdInst = phdQualification?.awardingInstitution;
    if (phdInst != null && !isOumAlias(phdInst)) {
      return phdInst;
    }
    return isInternal ? 'Open University Malaysia' : 'External Academic Institution';
  }

  bool get hasInvalidOumAffiliateInstitution {
    if (!isExternal) return false;
    return affiliateInstitutions.any((a) => isOumAlias(a)) ||
        affiliateInstitutionRecords.any((r) => isOumAlias(r.institutionName)) ||
        isOumAlias(employerInstitution);
  }

  List<String> get displayAffiliateInstitutions {
    if (isExternal) {
      return affiliateInstitutions.where((a) => !isOumAlias(a)).toList();
    }
    if (affiliateInstitutions.isNotEmpty) {
      return affiliateInstitutions;
    }
    return const ['Open University Malaysia'];
  }

  String get displayEmployerInstitution =>
      isInternal ? 'Open University Malaysia' : (employerInstitution ?? verifiedExternalInstitution);

  // Provenance breakdown getters
  int get historicalDoctoralCompleted => doctoralSupervisionCompleted;
  int get historicalMasterCompleted => masterSupervisionCompleted;
  int get historicalMasterOngoing => masterSupervisionOngoing;

  int get verifiedExternalDoctoralCompleted => externalSupervisionRecords
      .where((r) => r.isDoctoral && r.isCompleted && r.isVerified)
      .fold(0, (sum, r) => sum + r.candidateCount);

  int get verifiedExternalDoctoralOngoing => externalSupervisionRecords
      .where((r) => r.isDoctoral && r.isOngoing && r.isVerified)
      .fold(0, (sum, r) => sum + r.candidateCount);

  int get verifiedExternalMasterCompleted => externalSupervisionRecords
      .where((r) => r.isMasters && r.isCompleted && r.isVerified)
      .fold(0, (sum, r) => sum + r.candidateCount);

  int get verifiedExternalMasterOngoing => externalSupervisionRecords
      .where((r) => r.isMasters && r.isOngoing && r.isVerified)
      .fold(0, (sum, r) => sum + r.candidateCount);


  OumSupervisionRecordSummary get oumSupervisionRecord => OumSupervisionRecordSummary(
        doctoralOngoing: doctoralSupervisionOngoing,
        doctoralCompleted: doctoralSupervisionCompleted,
        masterOngoing: masterSupervisionOngoing,
        masterCompleted: masterSupervisionCompleted,
      );

  ExternalSupervisionExperienceSummary get externalSupervisionExperience => ExternalSupervisionExperienceSummary(
        doctoralOngoing: verifiedExternalDoctoralOngoing,
        doctoralCompleted: verifiedExternalDoctoralCompleted,
        masterOngoing: verifiedExternalMasterOngoing,
        masterCompleted: verifiedExternalMasterCompleted,
        verificationStatus: externalSupervisionRecords.any((r) => r.isVerified)
            ? SupervisionVerificationStatus.verified
            : (externalSupervisionRecords.isEmpty
                ? SupervisionVerificationStatus.declared
                : externalSupervisionRecords.first.verificationStatus),
      );

  int get verifiedPublicationsCount => publications.where((p) => p.isVerified).length;

  String get displayNameWithTitle => '$personalTitle $fullName';

  String get academicId => (id == 'supervisor_hamzah' || id == 'ACAD-HAMZAH-IBRAHIM')
      ? 'ACAD-HAMZAH-IBRAHIM'
      : (id == 'pd_harvinder' || id == 'ACAD-HARVINDER-KAUR')
          ? 'ACAD-HARVINDER-KAUR'
          : id;

  String? get icOrPassportNumber => icPassportNumber.isEmpty || icPassportNumber.contains('RESTRICTED') ? null : icPassportNumber;
  String? get mobileNumber => mobilePhone.isEmpty || mobilePhone.contains('RESTRICTED') ? null : mobilePhone;
  PaymentAccountDetails? get paymentDetails => paymentAccount;
  bool get isVerifiedByAdmin => verificationStatus == ProfileVerificationStatus.verified;
  bool get isAvailableForNewSupervision => isAcceptingNominations && capacityStatus == CapacityStatus.available;
  bool get requiresOrbitBankAccount => academicCategory.requiresOrbitBankRegistration;
  String get authenticPrimaryFaculty => primaryHomeFaculty ?? faculty;
  String get primaryFaculty => authenticPrimaryFaculty;
  String get highestQualificationTitle => phdQualification?.degreeTitle ?? 'Doctor of Philosophy';
  String get qualificationAwardingInstitution => phdQualification?.awardingInstitution ?? 'Not Recorded';
  AcademicRank? get parsedAcademicRank =>
      AcademicRank.tryParse(academicRank) ??
      (academicRank.toLowerCase().contains('senior lecturer')
          ? AcademicRank.seniorLecturer
          : (academicRank.toLowerCase().contains('associate')
              ? AcademicRank.associateProfessor
              : (academicRank.toLowerCase().contains('lecturer')
                  ? AcademicRank.lecturer
                  : (academicRank.toLowerCase().contains('prof')
                      ? AcademicRank.professor
                      : null))));

  /// Official capacity limit derived from authoritative SupervisionCapacityPolicy
  int? get maxDoctoralCapacity => SupervisionCapacityPolicy.getMaximumCapacity(academicRank);

  /// Current active doctoral load derived from authoritative canonical appointments
  int get activeDoctoralLoad {
    if (SupervisionResolver.isCoveredByCanonicalSource(id) ||
        SupervisionResolver.isCoveredByCanonicalSource(fullName)) {
      return SupervisionResolver.getActiveDoctorialSupervisees(id).length;
    }
    return doctoralSupervisionOngoing;
  }
  int get currentSuperviseesCount => activeDoctoralLoad;
  int? get availableDoctoralCapacity =>
      maxDoctoralCapacity != null ? maxDoctoralCapacity! - activeDoctoralLoad : null;

  /// Capacity status
  CapacityStatus get capacityStatus => SupervisionCapacityPolicy.getCapacityStatus(
        academicRank: academicRank,
        currentSuperviseesCount: activeDoctoralLoad,
      );

  // ---------------------------------------------------------------------------
  // Field-Level Privacy Transformers (Section 3 & 16 Safeguards)
  // ---------------------------------------------------------------------------

  /// 1. Admin & Finance View: Full unmasked profile
  SupervisorAcademicProfile toAdminView() {
    return this;
  }

  /// 2. PGC Suitability View: Decision-relevant info with sensitive PII masked
  SupervisorAcademicProfile toPgcSuitabilityView() {
    final verifiedPhd = (phdQualification?.isVerified ?? false) ? phdQualification : null;
    final verifiedMaster = (masterQualification?.isVerified ?? false) ? masterQualification : null;
    final verifiedAffiliates = effectiveAffiliateInstitutions.where((a) => a.isVerified).toList();
    final verifiedAboutMe = isVerifiedByAdmin ? aboutMe : null;

    return copyWith(
      aboutMe: verifiedAboutMe,
      clearAboutMe: verifiedAboutMe == null,
      phdQualification: verifiedPhd,
      clearPhdQualification: verifiedPhd == null,
      masterQualification: verifiedMaster,
      clearMasterQualification: verifiedMaster == null,
      affiliateInstitutionRecords: verifiedAffiliates,
      icPassportNumber: 'RESTRICTED (ADMIN ONLY)',
      mobilePhone: 'RESTRICTED (ADMIN ONLY)',
      alternateEmail: 'RESTRICTED (ADMIN ONLY)',
      emergencyContactPhone: 'RESTRICTED (ADMIN ONLY)',
      clearPaymentAccount: true,
      identityDocument: null,
      bankAccountHistory: const [],
      bankHistory: const [],
      bankChangeRequests: const [],
      isMasked: true,
    );
  }

  /// 3. Candidate Discovery View: Public discovery information only
  SupervisorAcademicProfile toCandidateDiscoveryView() {
    final verifiedPhd = (phdQualification?.isVerified ?? false) ? phdQualification : null;
    final verifiedMaster = (masterQualification?.isVerified ?? false) ? masterQualification : null;
    final verifiedAffiliates = effectiveAffiliateInstitutions.where((a) => a.isVerified).toList();
    final verifiedAboutMe = isVerifiedByAdmin ? aboutMe : null;
    final verifiedAvatarBytes = isVerifiedByAdmin ? avatarBytes : null;
    final verifiedAvatarUrl = isVerifiedByAdmin ? avatarUrl : null;

    return copyWith(
      aboutMe: verifiedAboutMe,
      clearAboutMe: verifiedAboutMe == null,
      phdQualification: verifiedPhd,
      clearPhdQualification: verifiedPhd == null,
      masterQualification: verifiedMaster,
      clearMasterQualification: verifiedMaster == null,
      affiliateInstitutionRecords: verifiedAffiliates,
      affiliateInstitutions: [
        if (isInternal) 'Open University Malaysia',
        ...verifiedAffiliates.map((a) => a.institutionName),
      ],
      icPassportNumber: '',
      mobilePhone: '',
      alternateEmail: '',
      emergencyContactName: '',
      emergencyContactRelationship: '',
      emergencyContactPhone: '',
      officeAddress: '',
      conflictDeclarationText: '',
      clearPaymentAccount: true,
      identityDocument: null,
      bankAccountHistory: const [],
      bankHistory: const [],
      bankChangeRequests: const [],
      auditTrail: const [],
      publications: publications.where((p) => p.isFeatured && p.isVerified).toList(),
      isMasked: true,
      avatarBytes: verifiedAvatarBytes,
      clearAvatarBytes: verifiedAvatarBytes == null,
      avatarUrl: verifiedAvatarUrl,
      clearAvatarUrl: verifiedAvatarUrl == null,
    );
  }

  SupervisorAcademicProfile copyWith({
    String? id,
    String? personalTitle,
    String? fullName,
    String? nationality,
    String? institutionalEmail,
    String? currentPosition,
    String? department,
    String? faculty,
    String? primaryHomeFaculty,
    List<String>? additionalFacultyAffiliations,
    List<String>? facultyCoverage,
    List<String>? researchDomainExpertise,
    List<String>? eligibleProgrammes,
    String? primaryProgramme,
    String? academicRank,
    AcademicCategory? academicCategory,
    AcademicType? academicType,
    String? officeAddress,
    String? emergencyContactName,
    String? emergencyContactRelationship,
    String? emergencyContactPhone,
    String? icPassportNumber,
    String? mobilePhone,
    String? alternateEmail,
    String? aboutMe,
    String? employerInstitution,
    bool clearAboutMe = false,
    bool clearPhdQualification = false,
    bool clearMasterQualification = false,
    List<String>? affiliateInstitutions,
    List<AffiliateInstitution>? affiliateInstitutionRecords,
    AcademicQualification? phdQualification,
    AcademicQualification? masterQualification,
    List<AcademicQualification>? otherQualifications,
    List<String>? researchInterests,
    List<String>? expertiseKeywords,
    int? masterSupervisionCompleted,
    int? masterSupervisionOngoing,
    int? doctoralSupervisionCompleted,
    int? doctoralSupervisionOngoing,
    List<ExternalSupervisionRecord>? externalSupervisionRecords,
    List<AcademicPublicationRecord>? publications,
    bool? isAcceptingNominations,
    bool? hasConflictDeclaration,
    String? conflictDeclarationText,
    String? supportingCvFileName,
    ProfileVerificationStatus? verificationStatus,
    String? profileVersion,
    DateTime? submittedAt,
    DateTime? verifiedAt,
    String? verifiedBy,
    String? returnReason,
    DateTime? returnedAt,
    String? returnedBy,
    DateTime? lastUpdated,
    PaymentAccountDetails? paymentAccount,
    ExternalIdentityDocument? identityDocument,
    List<PaymentAccountDetails>? bankAccountHistory,
    List<PaymentAccountDetails>? bankHistory,
    List<BankAccountChangeRequest>? bankChangeRequests,
    List<AcademicProfileAuditEvent>? auditTrail,
    bool clearPaymentAccount = false,
    bool clearAvatarBytes = false,
    bool clearAvatarUrl = false,
    bool? isMasked,
    String? avatarUrl,
    Uint8List? avatarBytes,
  }) {
    final effectiveBankHistory = bankHistory ?? (bankAccountHistory ?? (this.bankHistory.isNotEmpty ? this.bankHistory : this.bankAccountHistory));
    return SupervisorAcademicProfile(
      id: id ?? this.id,
      personalTitle: personalTitle ?? this.personalTitle,
      fullName: fullName ?? this.fullName,
      nationality: nationality ?? this.nationality,
      institutionalEmail: institutionalEmail ?? this.institutionalEmail,
      currentPosition: currentPosition ?? this.currentPosition,
      department: department ?? this.department,
      faculty: faculty ?? this.faculty,
      primaryHomeFaculty: primaryHomeFaculty ?? this.primaryHomeFaculty,
      additionalFacultyAffiliations: additionalFacultyAffiliations ?? this.additionalFacultyAffiliations,
      facultyCoverage: facultyCoverage ?? this.facultyCoverage,
      researchDomainExpertise: researchDomainExpertise ?? this.researchDomainExpertise,
      eligibleProgrammes: eligibleProgrammes ?? this.eligibleProgrammes,
      primaryProgramme: primaryProgramme ?? this.primaryProgramme,
      academicRank: academicRank ?? this.academicRank,
      academicCategory: academicCategory ?? (academicType ?? this.academicCategory),
      officeAddress: officeAddress ?? this.officeAddress,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactRelationship: emergencyContactRelationship ?? this.emergencyContactRelationship,
      emergencyContactPhone: emergencyContactPhone ?? this.emergencyContactPhone,
      icPassportNumber: icPassportNumber ?? this.icPassportNumber,
      mobilePhone: mobilePhone ?? this.mobilePhone,
      alternateEmail: alternateEmail ?? this.alternateEmail,
      aboutMe: clearAboutMe ? null : (aboutMe ?? this.aboutMe),
      employerInstitution: employerInstitution ?? this.employerInstitution,
      affiliateInstitutions: affiliateInstitutions ?? this.affiliateInstitutions,
      affiliateInstitutionRecords: affiliateInstitutionRecords ?? this.affiliateInstitutionRecords,
      phdQualification: clearPhdQualification ? null : (phdQualification ?? this.phdQualification),
      masterQualification: clearMasterQualification ? null : (masterQualification ?? this.masterQualification),
      otherQualifications: otherQualifications ?? this.otherQualifications,
      researchInterests: researchInterests ?? this.researchInterests,
      expertiseKeywords: expertiseKeywords ?? this.expertiseKeywords,
      masterSupervisionCompleted: masterSupervisionCompleted ?? this.masterSupervisionCompleted,
      masterSupervisionOngoing: masterSupervisionOngoing ?? this.masterSupervisionOngoing,
      doctoralSupervisionCompleted: doctoralSupervisionCompleted ?? this.doctoralSupervisionCompleted,
      doctoralSupervisionOngoing: doctoralSupervisionOngoing ?? this.doctoralSupervisionOngoing,
      externalSupervisionRecords: externalSupervisionRecords ?? this.externalSupervisionRecords,
      publications: publications ?? this.publications,
      isAcceptingNominations: isAcceptingNominations ?? this.isAcceptingNominations,
      hasConflictDeclaration: hasConflictDeclaration ?? this.hasConflictDeclaration,
      conflictDeclarationText: conflictDeclarationText ?? this.conflictDeclarationText,
      supportingCvFileName: supportingCvFileName ?? this.supportingCvFileName,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      profileVersion: profileVersion ?? this.profileVersion,
      submittedAt: submittedAt ?? this.submittedAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      returnReason: returnReason ?? this.returnReason,
      returnedAt: returnedAt ?? this.returnedAt,
      returnedBy: returnedBy ?? this.returnedBy,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      paymentAccount: clearPaymentAccount ? null : (paymentAccount ?? this.paymentAccount),
      identityDocument: identityDocument ?? this.identityDocument,
      bankAccountHistory: effectiveBankHistory,
      bankHistory: effectiveBankHistory,
      bankChangeRequests: bankChangeRequests ?? this.bankChangeRequests,
      auditTrail: auditTrail ?? this.auditTrail,
      isMasked: isMasked ?? this.isMasked,
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      avatarBytes: clearAvatarBytes ? null : (avatarBytes ?? this.avatarBytes),
    );
  }
}

/// Built-in Academic Profiles Repository for OUM Faculty & External Panel Members
class AcademicProfileRepository {
  static SupervisorAcademicProfile? getProfileById(String id) => _profilesMap[id];
  static final Map<String, SupervisorAcademicProfile> _profilesMap = {
    'supervisor_hamzah': profHamzahProfile,
    'co_supervisor_noraini': drNorainiProfile,
    'prof_ahmad_zakaria': profAhmadZakariaProfile,
    'pd_siti_mariam': drSitiMariamProfile,
    'pd_david_wong': profDavidWongProfile,
    'adjunct_prof_khoo': adjunctProfKhooProfile,
    'external_prof_zulkifli': externalProfZulkifliProfile,
    'external_dr_faridah': externalDrFaridahProfile,
    'pd_faridah': drFaridahHassanProfile,
    'pd_nor_aziah': drNorAziahProfile,
    'pd_harvinder': drHarvinderProfile,
    'supervisor_ahmad_zaidi': profAhmadZaidiProfile,
    'external_prof_kenneth_tan': externalProfKennethTanProfile,
    'external_prof_rohana': externalProfRohanaProfile,
    'external_assoc_prof_zabeda': externalAssocProfZabedaProfile,
    'external_prof_lim': externalProfLimProfile,
    'pd_nusrah': drNusrahProfile,
    'assessor_mutalib': drAbdulMutalibProfile,
    'supervisor_siti_rahmah': assocProfSitiRahmahProfile,
    'supervisor_ismail_zakaria': profIsmailZakariaProfile,
  };

  /// Authoritative verified profile snapshot registry (read by candidate supervisor discovery)
  static final Map<String, SupervisorAcademicProfile> _verifiedProfilesMap = {
    'supervisor_hamzah': profHamzahProfile,
    'co_supervisor_noraini': drNorainiProfile,
    'prof_ahmad_zakaria': profAhmadZakariaProfile,
    'pd_siti_mariam': drSitiMariamProfile,
    'pd_david_wong': profDavidWongProfile,
    'adjunct_prof_khoo': adjunctProfKhooProfile,
    'external_prof_zulkifli': externalProfZulkifliProfile,
    'external_dr_faridah': externalDrFaridahProfile,
    'pd_faridah': drFaridahHassanProfile,
    'pd_nor_aziah': drNorAziahProfile,
    'pd_harvinder': drHarvinderProfile,
    'supervisor_ahmad_zaidi': profAhmadZaidiProfile,
    'external_prof_kenneth_tan': externalProfKennethTanProfile,
    'external_prof_rohana': externalProfRohanaProfile,
    'external_assoc_prof_zabeda': externalAssocProfZabedaProfile,
    'external_prof_lim': externalProfLimProfile,
    'pd_nusrah': drNusrahProfile,
    'assessor_mutalib': drAbdulMutalibProfile,
    'supervisor_siti_rahmah': assocProfSitiRahmahProfile,
    'supervisor_ismail_zakaria': profIsmailZakariaProfile,
  };

  static List<SupervisorAcademicProfile> getAllProfiles() {
    final seenIds = <String>{};
    final seenNames = <String>{};
    final result = <SupervisorAcademicProfile>[];
    for (final p in _profilesMap.values) {
      final nameClean = p.fullName.trim().toLowerCase();
      if (!seenIds.contains(p.id) && !seenNames.contains(nameClean)) {
        seenIds.add(p.id);
        seenNames.add(nameClean);
        result.add(p);
      }
    }
    return result;
  }

  /// Authoritative verified profiles for Candidate Supervisor Discovery & Public Directory
  static List<SupervisorAcademicProfile> getAllVerifiedProfilesForDiscovery() {
    final seenIds = <String>{};
    final seenNames = <String>{};
    final result = <SupervisorAcademicProfile>[];
    for (final p in _verifiedProfilesMap.values) {
      final nameClean = p.fullName.trim().toLowerCase();
      if (!seenIds.contains(p.id) && !seenNames.contains(nameClean)) {
        seenIds.add(p.id);
        seenNames.add(nameClean);
        result.add(p.toCandidateDiscoveryView());
      }
    }
    return result;
  }

  static String _canonicalId(String id) {
    final clean = id.trim().toLowerCase();
    if (clean == 'acad-hamzah-ibrahim' ||
        clean == 'supervisor_hamzah' ||
        clean == 'assessor_examiner_hamzah' ||
        clean == 'acad-01' ||
        clean.contains('hamzah')) {
      return 'supervisor_hamzah';
    }
    if (clean == 'co_supervisor_noraini' ||
        clean == 'acad-02' ||
        clean.contains('noraini')) {
      return 'co_supervisor_noraini';
    }
    if (clean == 'pd_david_wong' ||
        clean == 'acad-07' ||
        clean.contains('david wong') ||
        clean.contains('david_wong')) {
      return 'pd_david_wong';
    }
    if (clean == 'pd_nor_aziah' || clean.contains('nor_aziah') || clean.contains('nor aziah')) {
      return 'pd_nor_aziah';
    }
    if (clean == 'pd_faridah' || clean.contains('pd_faridah')) {
      return 'pd_faridah';
    }
    if (clean == 'acad-harvinder-singh' || clean.contains('harvinder singh')) {
      return 'ACAD-HARVINDER-SINGH'; // Explicit rejection: does not resolve to Harvinder Kaur
    }
    if (clean == 'pd_harvinder' || clean == 'acad-harvinder-kaur' || clean.contains('harvinder kaur') || (clean.contains('harvinder') && !clean.contains('singh'))) {
      return 'pd_harvinder';
    }
    if (clean == 'acad-ahmad-zaidi' ||
        clean == 'supervisor_ahmad_zaidi' ||
        clean.contains('ahmad zaidi') ||
        clean.contains('ahmad_zaidi')) {
      return 'supervisor_ahmad_zaidi';
    }
    if (clean.contains('kenneth tan') || clean.contains('kenneth_tan')) {
      return 'external_prof_kenneth_tan';
    }
    if (clean.contains('rohana othman') || clean.contains('rohana_othman')) {
      return 'external_prof_rohana';
    }
    if (clean == 'acad-ext-zabeda' ||
        clean == 'external_assoc_prof_zabeda' ||
        clean == 'assoc_prof_zabeda' ||
        clean == 'assessor_zabeda' ||
        clean.contains('zabeda')) {
      return 'external_assoc_prof_zabeda';
    }
    if (clean == 'pd_nusrah' ||
        clean == 'acad-nusrah-samat' ||
        clean.contains('nusrah')) {
      return 'pd_nusrah';
    }
    if (clean == 'assessor_mutalib' ||
        clean == 'acad-abdul-mutalib' ||
        (clean.contains('abdul') && clean.contains('mutalib'))) {
      return 'assessor_mutalib';
    }
    if (clean == 'supervisor_siti_rahmah' ||
        clean == 'acad-siti-rahmah' ||
        clean.contains('siti rahmah') ||
        clean.contains('siti_rahmah')) {
      return 'supervisor_siti_rahmah';
    }
    if (clean == 'supervisor_ismail_zakaria' ||
        clean == 'acad-ismail-zakaria' ||
        clean.contains('ismail bin zakaria') ||
        clean.contains('ismail zakaria') ||
        clean.contains('ismail_zakaria')) {
      return 'supervisor_ismail_zakaria';
    }
    return id.trim();
  }

  static SupervisorAcademicProfile getVerifiedProfile(String id) {
    final canonicalId = _canonicalId(id);
    final verified = _verifiedProfilesMap[canonicalId];
    if (verified != null) {
      return verified.toCandidateDiscoveryView();
    }
    return getProfile(canonicalId).toCandidateDiscoveryView();
  }

  static SupervisorAcademicProfile getProfile(String id) {
    final canonicalId = _canonicalId(id);
    if (canonicalId == 'supervisor_hamzah') {
      return _profilesMap['supervisor_hamzah'] ?? profHamzahProfile;
    }
    if (canonicalId == 'pd_nor_aziah') {
      return _profilesMap['pd_nor_aziah'] ?? drNorAziahProfile;
    }
    if (canonicalId == 'pd_faridah') {
      return _profilesMap['pd_faridah'] ?? drFaridahHassanProfile;
    }
    if (canonicalId == 'pd_harvinder') {
      return _profilesMap['pd_harvinder'] ?? drHarvinderProfile;
    }
    if (canonicalId == 'supervisor_ahmad_zaidi') {
      return _profilesMap['supervisor_ahmad_zaidi'] ?? profAhmadZaidiProfile;
    }
    if (canonicalId == 'pd_nusrah') {
      return _profilesMap['pd_nusrah'] ?? drNusrahProfile;
    }
    if (canonicalId == 'assessor_mutalib') {
      return _profilesMap['assessor_mutalib'] ?? drAbdulMutalibProfile;
    }
    if (canonicalId == 'supervisor_siti_rahmah') {
      return _profilesMap['supervisor_siti_rahmah'] ?? assocProfSitiRahmahProfile;
    }
    if (canonicalId == 'supervisor_ismail_zakaria') {
      return _profilesMap['supervisor_ismail_zakaria'] ?? profIsmailZakariaProfile;
    }
    return _profilesMap[canonicalId] ?? _buildUnavailableProfile(canonicalId);
  }

  static SupervisorAcademicProfile getProfileByName(String name) {
    final clean = name.toLowerCase().trim();
    if (clean.contains('harvinder singh')) {
      return _buildUnavailableProfile('ACAD-HARVINDER-SINGH');
    }
    if (clean.contains('harvinder kaur') || clean == 'pd_harvinder' || (clean.contains('harvinder') && !clean.contains('singh'))) {
      return _profilesMap['pd_harvinder'] ?? drHarvinderProfile;
    }
    if (clean.contains('faridah') && (clean.contains('hassan') || clean.contains('pd_faridah'))) {
      return _profilesMap['pd_faridah'] ?? drFaridahHassanProfile;
    }
    if (clean.contains('nor aziah') || clean.contains('pd_nor_aziah') || clean.contains('nor_aziah')) {
      return _profilesMap['pd_nor_aziah'] ?? drNorAziahProfile;
    }
    if (clean.contains('hamzah')) {
      return _profilesMap['supervisor_hamzah'] ?? profHamzahProfile;
    }
    if (clean.contains('ahmad zaidi') || clean.contains('ahmad_zaidi')) {
      return _profilesMap['supervisor_ahmad_zaidi'] ?? profAhmadZaidiProfile;
    }
    if (clean.contains('nusrah')) {
      return _profilesMap['pd_nusrah'] ?? drNusrahProfile;
    }
    if (clean.contains('abdul') && clean.contains('mutalib')) {
      return _profilesMap['assessor_mutalib'] ?? drAbdulMutalibProfile;
    }
    if (clean.contains('siti rahmah') || clean.contains('siti_rahmah')) {
      return _profilesMap['supervisor_siti_rahmah'] ?? assocProfSitiRahmahProfile;
    }
    if (clean.contains('ismail bin zakaria') || clean.contains('ismail zakaria') || clean.contains('ismail_zakaria')) {
      return _profilesMap['supervisor_ismail_zakaria'] ?? profIsmailZakariaProfile;
    }
    for (final p in _profilesMap.values) {
      if (p.fullName.toLowerCase() == clean ||
          p.displayNameWithTitle.toLowerCase() == clean) {
        return p;
      }
    }
    for (final p in _profilesMap.values) {
      if (p.fullName.toLowerCase().contains(clean) ||
          p.displayNameWithTitle.toLowerCase().contains(clean)) {
        return p;
      }
    }
    return _buildUnavailableProfile(name);
  }

  static void saveProfile(SupervisorAcademicProfile profile) {
    final canonicalId = _canonicalId(profile.id);
    final normalized = profile.copyWith(id: canonicalId);
    _profilesMap[canonicalId] = normalized;

    // Only update authoritative candidate discovery when profile is formally verified
    if (normalized.isVerifiedByAdmin) {
      _verifiedProfilesMap[canonicalId] = normalized;
    }
  }

  static List<SupervisorAcademicProfile> getPendingSubmissions() {
    return _profilesMap.values
        .where((p) => p.verificationStatus == ProfileVerificationStatus.submitted)
        .toList();
  }

  static int getPendingVerificationCount() {
    return getPendingSubmissions().length;
  }

  static SupervisorAcademicProfile? getPreviousVerifiedProfile(String id) {
    final canonicalId = _canonicalId(id);
    return _verifiedProfilesMap[canonicalId];
  }

  static void submitForVerification(String id) {
    final canonicalId = _canonicalId(id);
    final target = _profilesMap[canonicalId];
    if (target != null) {
      final currentVer = target.profileVersion;
      String nextVer = 'v1.1';
      if (currentVer.startsWith('v')) {
        final parts = currentVer.substring(1).split('.');
        if (parts.isNotEmpty) {
          final major = int.tryParse(parts[0]) ?? 1;
          final minor = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) + 1 : 1;
          nextVer = 'v$major.$minor';
        }
      }
      final now = DateTime.now();
      final updatedAudit = List<AcademicProfileAuditEvent>.from(target.auditTrail)
        ..add(
          AcademicProfileAuditEvent(
            id: 'AUD-${now.millisecondsSinceEpoch}',
            timestamp: now,
            actor: target.displayNameWithTitle,
            action: 'Submitted Profile for Verification',
            referenceOrStatus: 'Submitted ($nextVer)',
          ),
        );
      final submitted = target.copyWith(
        verificationStatus: ProfileVerificationStatus.submitted,
        profileVersion: nextVer,
        submittedAt: now,
        auditTrail: updatedAudit,
      );
      _profilesMap[canonicalId] = submitted;
    }
  }

  static void approveAndPublish({
    required String id,
    required String reviewerName,
    String? remarks,
  }) {
    final canonicalId = _canonicalId(id);
    final target = _profilesMap[canonicalId];
    if (target != null) {
      final now = DateTime.now();
      final verifiedPhd = target.phdQualification?.copyWith(isVerified: true);
      final verifiedMaster = target.masterQualification?.copyWith(isVerified: true);
      final verifiedAffiliates = target.affiliateInstitutionRecords
          .map((a) => a.copyWith(isVerified: true))
          .toList();

      final updatedAudit = List<AcademicProfileAuditEvent>.from(target.auditTrail)
        ..add(
          AcademicProfileAuditEvent(
            id: 'AUD-${now.millisecondsSinceEpoch}',
            timestamp: now,
            actor: reviewerName,
            action: 'Approved & Published Profile',
            referenceOrStatus: 'Verified & Public (${target.profileVersion})',
            reason: remarks ?? 'Academic profile dossier approved for public candidate supervisor discovery.',
          ),
        );

      final approved = target.copyWith(
        id: canonicalId,
        verificationStatus: ProfileVerificationStatus.verified,
        phdQualification: verifiedPhd,
        masterQualification: verifiedMaster,
        affiliateInstitutionRecords: verifiedAffiliates,
        verifiedAt: now,
        verifiedBy: reviewerName,
        auditTrail: updatedAudit,
      );

      _profilesMap[canonicalId] = approved;
      _verifiedProfilesMap[canonicalId] = approved;

      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-APPR-${now.millisecondsSinceEpoch}',
          personaId: canonicalId,
          title: 'Academic Profile Approved & Published',
          message: 'Your academic profile (${target.profileVersion}) has been approved by $reviewerName and published to Candidate Supervisor Discovery.',
          timestamp: now,
          isRead: false,
          destinationRoute: 'academic_profile',
          requiredRole: 'academic',
        ),
      );
    }
  }

  static void returnForCorrection({
    required String id,
    required String reviewerName,
    required String reason,
  }) {
    final canonicalId = _canonicalId(id);
    final target = _profilesMap[canonicalId];
    if (target != null) {
      final now = DateTime.now();
      final updatedAudit = List<AcademicProfileAuditEvent>.from(target.auditTrail)
        ..add(
          AcademicProfileAuditEvent(
            id: 'AUD-${now.millisecondsSinceEpoch}',
            timestamp: now,
            actor: reviewerName,
            action: 'Returned Profile for Correction',
            referenceOrStatus: 'Returned for Correction (${target.profileVersion})',
            reason: reason,
          ),
        );

      final returned = target.copyWith(
        id: canonicalId,
        verificationStatus: ProfileVerificationStatus.returned,
        returnedAt: now,
        returnedBy: reviewerName,
        returnReason: reason,
        auditTrail: updatedAudit,
      );

      _profilesMap[canonicalId] = returned;

      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-RET-${now.millisecondsSinceEpoch}',
          personaId: canonicalId,
          title: 'Academic Profile Returned for Correction',
          message: 'Your profile submission (${target.profileVersion}) was returned by $reviewerName. Reason: $reason',
          timestamp: now,
          isRead: false,
          destinationRoute: 'academic_profile',
          requiredRole: 'academic',
        ),
      );
    }
  }

  static void verifyProfile(String id, {SupervisorAcademicProfile? verifiedProfile}) {
    final canonicalId = _canonicalId(id);
    final target = verifiedProfile ?? _profilesMap[canonicalId];
    if (target != null) {
      final verified = target.copyWith(
        id: canonicalId,
        verificationStatus: ProfileVerificationStatus.verified,
      );
      _profilesMap[canonicalId] = verified;
      _verifiedProfilesMap[canonicalId] = verified;
    }
  }

  static void resetForTesting() {
    _profilesMap.clear();
    _profilesMap.addAll({
      'supervisor_hamzah': profHamzahProfile,
      'co_supervisor_noraini': drNorainiProfile,
      'prof_ahmad_zakaria': profAhmadZakariaProfile,
      'pd_siti_mariam': drSitiMariamProfile,
      'pd_david_wong': profDavidWongProfile,
      'adjunct_prof_khoo': adjunctProfKhooProfile,
      'external_prof_zulkifli': externalProfZulkifliProfile,
      'external_dr_faridah': externalDrFaridahProfile,
      'pd_faridah': drFaridahHassanProfile,
      'pd_nor_aziah': drNorAziahProfile,
      'pd_harvinder': drHarvinderProfile,
      'supervisor_ahmad_zaidi': profAhmadZaidiProfile,
      'external_prof_kenneth_tan': externalProfKennethTanProfile,
      'external_prof_rohana': externalProfRohanaProfile,
      'external_assoc_prof_zabeda': externalAssocProfZabedaProfile,
      'external_prof_lim': externalProfLimProfile,
    });
    _verifiedProfilesMap.clear();
    _verifiedProfilesMap.addAll(_profilesMap);
  }

  // ---------------------------------------------------------------------------
  // Pre-seeded Authoritative Profiles
  // ---------------------------------------------------------------------------

  /// Prof. Hamzah Ibrahim — External Academic (External Malaysian Academic) Persona
  static final SupervisorAcademicProfile profHamzahProfile = SupervisorAcademicProfile(
    id: 'supervisor_hamzah',
    personalTitle: 'Prof. Dr.',
    fullName: 'Hamzah Ibrahim',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.externalMalaysian,
    officeAddress: 'Faculty of Education, Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    emergencyContactName: 'Sarah binti Ahmad',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6013-9876543',
    icPassportNumber: '710412-10-5431',
    mobilePhone: '+60 12-345 6789',
    institutionalEmail: 'hamzah.ibrahim@oum.edu.my',
    alternateEmail: 'hamzah.ibrahim.personal@gmail.com',
    currentPosition: 'Professor & Senior Research Fellow',
    department: 'Department of Educational Leadership & Policy',
    faculty: 'Faculty of Education',
    primaryHomeFaculty: 'Faculty of Education',
    additionalFacultyAffiliations: const [],
    facultyCoverage: const [
      'Faculty of Education',
      'Faculty of Technology & Applied Sciences',
    ],
    researchDomainExpertise: const [
      'Educational Leadership & Digital Transformation',
      'Open & Distance Learning (ODL) Pedagogy',
      'Teacher Competency Frameworks',
      'Quantitative & Mixed Methods',
    ],
    eligibleProgrammes: const [
      'Doctor of Philosophy (Education)',
      'Doctor of Philosophy (Information Technology)',
      'Master of Education',
      'Master of Information Technology',
    ],
    primaryProgramme: 'Doctor of Philosophy (Education)',
    academicRank: 'Professor',
    aboutMe: 'Professor of Education specializing in Educational Leadership, Open and Distance Learning (ODL) pedagogy, and quantitative research methodology. Dedicated to supporting postgraduate candidates through rigorous scholarship and timely milestone progression.',
    affiliateInstitutions: const [
      'Open University Malaysia',
      'Malaysian Educational Research Association (MERA)',
      'Commonwealth of Learning (COL)',
    ],
    affiliateInstitutionRecords: const [
      AffiliateInstitution(
        institutionName: 'Malaysian Educational Research Association (MERA)',
        relationshipOrRole: 'Executive Council Member',
        periodOrYear: '2018–Present',
        isVerified: true,
      ),
      AffiliateInstitution(
        institutionName: 'Commonwealth of Learning (COL)',
        relationshipOrRole: 'Honorary Research Fellow',
        periodOrYear: '2020–Present',
        isVerified: true,
      ),
    ],
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy',
      fieldOfStudy: 'Educational Leadership & Organizational Development',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2004,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'Master of Education',
      fieldOfStudy: 'Curriculum & Pedagogy',
      awardingInstitution: 'Universiti Kebangsaan Malaysia (UKM)',
      graduationYear: 1998,
    ),
    otherQualifications: const [
      AcademicQualification(
        level: 'Professional',
        degreeTitle: 'Certified Higher Education Assessor (CHEA)',
        fieldOfStudy: 'Academic Governance & Quality Assurance',
        awardingInstitution: 'Malaysian Qualifications Agency (MQA)',
        graduationYear: 2015,
      ),
    ],
    researchInterests: const [
      'Transformational Leadership in Higher Education',
      'Open & Distance Learning (ODL) Pedagogy',
      'Teacher Competency Frameworks',
      'Organizational Change & Digital Transformation',
    ],
    expertiseKeywords: const [
      'Educational Leadership',
      'ODL Frameworks',
      'Teacher Competency',
      'Digital Pedagogy',
      'Quantitative & Mixed Methods',
    ],
    masterSupervisionCompleted: 14,
    masterSupervisionOngoing: 2,
    doctoralSupervisionCompleted: 8,
    doctoralSupervisionOngoing: 4,
    externalSupervisionRecords: const [],
    publications: const [
      AcademicPublicationRecord(
        id: 'PUB-2025-01',
        title: 'Transformational Leadership Dynamics in Malaysian Digital Classrooms: A Structural Equation Modelling Approach',
        venueName: 'Asian Journal of Distance Education',
        publicationType: PublicationType.journalArticle,
        indexingSource: PublicationIndexingSource.scopus,
        quartile: PublicationQuartile.q1,
        publicationYear: 2025,
        authors: 'Hamzah Ibrahim, Noraini Ahmad, Ahmad Razak Bin Ismail',
        doiOrUrl: 'https://doi.org/10.1016/j.ajde.2025.04.012',
        verificationStatus: PublicationVerificationStatus.verified,
      ),
      AcademicPublicationRecord(
        id: 'PUB-2024-02',
        title: 'Policy Interventions for Lifelong Learning Retention in ASEAN Higher Education',
        venueName: 'International Review of Education',
        publicationType: PublicationType.journalArticle,
        indexingSource: PublicationIndexingSource.scopus,
        quartile: PublicationQuartile.q2,
        publicationYear: 2024,
        authors: 'Hamzah Ibrahim, David Wong',
        doiOrUrl: 'https://doi.org/10.1007/s11159-024-09876-x',
        verificationStatus: PublicationVerificationStatus.verified,
      ),
      AcademicPublicationRecord(
        id: 'PUB-2023-03',
        title: 'Open University Pedagogical Resilience during Crisis-Induced Disruptions',
        venueName: 'Commonwealth of Learning Research Monograph Series',
        publicationType: PublicationType.book,
        indexingSource: PublicationIndexingSource.other,
        quartile: PublicationQuartile.notApplicable,
        publicationYear: 2023,
        authors: 'Hamzah Ibrahim',
        doiOrUrl: 'https://doi.org/10.56059/col.monograph.2023.01',
        verificationStatus: PublicationVerificationStatus.verified,
      ),
    ],
    isAcceptingNominations: true,
    hasConflictDeclaration: true,
    conflictDeclarationText: 'No personal, financial, or familial conflict of interest declared for assigned candidates and examination panels.',
    supportingCvFileName: 'Prof_Dr_Hamzah_Ibrahim_Official_OUM_CV_2026.pdf',
    verificationStatus: ProfileVerificationStatus.verified,
    lastUpdated: null,
    paymentAccount: const PaymentAccountDetails(
      bankName: 'Maybank Islamic Berhad',
      accountNumber: '514012345678',
      accountHolderName: 'Hamzah Bin Ibrahim',
      taxIdentificationNumber: 'SG-123456789',
      status: BankVerificationStatus.verified,
      isLocked: true,
      verifiedBy: 'OUMGC Finance Desk',
    ),
    auditTrail: [
      AcademicProfileAuditEvent(
        id: 'AUD-001',
        timestamp: DateTime(2026, 1, 15, 10, 30),
        actor: 'Prof. Dr. Hamzah Ibrahim',
        action: 'Bank Details Initial Registration Submitted',
        referenceOrStatus: 'Maybank Islamic Berhad (****5678)',
      ),
      AcademicProfileAuditEvent(
        id: 'AUD-002',
        timestamp: DateTime(2026, 1, 18, 14, 00),
        actor: 'OUMGC Finance Officer (Zalina)',
        action: 'Bank Verification & Registration Certified',
        referenceOrStatus: 'Status: Verified / Registered',
      ),
    ],
  );

  /// Assoc. Prof. Dr. Latifah Mohd — Regular Internal OUM Academic Persona
  static final SupervisorAcademicProfile drLatifahProfile = SupervisorAcademicProfile(
    id: 'dr_latifah_mohd',
    personalTitle: 'Assoc. Prof. Dr.',
    fullName: 'Latifah Mohd',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    emergencyContactName: 'Mohd Salleh',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6012-3344556',
    icPassportNumber: '750512-14-5566',
    mobilePhone: '+60 12-334 4556',
    institutionalEmail: 'latifah.mohd@oum.edu.my',
    currentPosition: 'Associate Professor',
    department: 'Department of Education',
    faculty: 'Faculty of Education',
    primaryProgramme: 'Doctor of Philosophy (Education)',
    academicRank: 'Associate Professor',
    doctoralSupervisionCompleted: 6,
    doctoralSupervisionOngoing: 3,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Assoc. Prof. Dr. Noraini Ahmad — Regular Internal OUM Academic Persona
  static final SupervisorAcademicProfile drNorainiProfile = SupervisorAcademicProfile(
    id: 'co_supervisor_noraini',
    personalTitle: 'Assoc. Prof. Dr.',
    fullName: 'Noraini Ahmad',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    emergencyContactName: 'Ahmad bin Razali',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6012-8877665',
    icPassportNumber: '760822-08-6542',
    mobilePhone: '+60 19-876 5432',
    institutionalEmail: 'noraini.ahmad@oum.edu.my',
    alternateEmail: 'noraini.ahmad.edu@gmail.com',
    currentPosition: 'Associate Professor & Deputy Dean (Postgraduate)',
    department: 'Department of Curriculum & Instructional Technology',
    faculty: 'Faculty of Education',
    primaryProgramme: 'Doctor of Philosophy (Education)',
    academicRank: 'Associate Professor',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy',
      fieldOfStudy: 'Curriculum & Instructional Technology',
      awardingInstitution: 'Universiti Sains Malaysia (USM)',
      graduationYear: 2010,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'Master of Education',
      fieldOfStudy: 'Educational Technology',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2002,
    ),
    researchInterests: const [
      'Curriculum Design for Distance Education',
      'Artificial Intelligence in Teacher Professional Learning',
      'Instructional Design & Learning Analytics',
    ],
    expertiseKeywords: const [
      'Curriculum Design',
      'Learning Analytics',
      'Instructional Tech',
      'Qualitative Case Studies',
    ],
    masterSupervisionCompleted: 11,
    masterSupervisionOngoing: 3,
    doctoralSupervisionCompleted: 4,
    doctoralSupervisionOngoing: 3,
    publications: const [
      AcademicPublicationRecord(
        id: 'PUB-2025-11',
        title: 'Adaptive Learning Analytics Frameworks for ODL Teacher Education',
        venueName: 'Journal of Educational Computing Research',
        publicationType: PublicationType.journalArticle,
        indexingSource: PublicationIndexingSource.scopus,
        quartile: PublicationQuartile.q1,
        publicationYear: 2025,
        authors: 'Noraini Ahmad, Hamzah Ibrahim',
        doiOrUrl: 'https://doi.org/10.1177/0735633125123456',
        verificationStatus: PublicationVerificationStatus.verified,
      ),
    ],
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
    lastUpdated: null,
  );

  /// Prof. Dr. Ahmad Zakaria — Regular Internal OUM Academic Persona
  static final SupervisorAcademicProfile profAhmadZakariaProfile = SupervisorAcademicProfile(
    id: 'prof_ahmad_zakaria',
    personalTitle: 'Prof. Dr.',
    fullName: 'Ahmad Zakaria',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    emergencyContactName: 'Fatimah binti Sulaiman',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6017-9988771',
    icPassportNumber: '680519-01-5543',
    mobilePhone: '+60 17-223 3445',
    institutionalEmail: 'ahmad.zakaria@oum.edu.my',
    currentPosition: 'Professor of STEM Education',
    department: 'Department of Science & Mathematics Education',
    faculty: 'Faculty of Education',
    primaryProgramme: 'Doctor of Education (EdD)',
    academicRank: 'Professor',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy',
      fieldOfStudy: 'STEM Education & Inquiry Pedagogy',
      awardingInstitution: 'University of Cambridge, UK',
      graduationYear: 2001,
    ),
    researchInterests: const [
      'Inquiry-Based Learning in STEM',
      'Mobile Learning Frameworks',
      'Teacher Professional Development',
    ],
    expertiseKeywords: const [
      'STEM Pedagogy',
      'Inquiry Learning',
      'Mobile Learning',
    ],
    doctoralSupervisionCompleted: 12,
    doctoralSupervisionOngoing: 3,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Assoc. Prof. Dr. Siti Mariam — Regular Internal OUM Academic / Programme Director Persona
  static final SupervisorAcademicProfile drSitiMariamProfile = SupervisorAcademicProfile(
    id: 'pd_siti_mariam',
    personalTitle: 'Assoc. Prof. Dr.',
    fullName: 'Siti Mariam',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    emergencyContactName: 'Zulkifli bin Ismail',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6013-4455667',
    icPassportNumber: '741103-10-6124',
    mobilePhone: '+60 13-334 5566',
    institutionalEmail: 'siti.mariam@oum.edu.my',
    currentPosition: 'Associate Professor & Programme Director (Business)',
    department: 'Department of Management & Corporate Governance',
    faculty: 'Faculty of Business and Management',
    primaryProgramme: 'Doctor of Philosophy (Business Administration)',
    academicRank: 'Associate Professor',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy',
      fieldOfStudy: 'Strategic Management & ESG Governance',
      awardingInstitution: 'Universiti Kebangsaan Malaysia (UKM)',
      graduationYear: 2011,
    ),
    researchInterests: const [
      'ESG Strategy and Sustainable Supply Chains',
      'Digital Transformation in ASEAN Enterprises',
      'Corporate Governance and Board Dynamics',
    ],
    expertiseKeywords: const [
      'Strategic Management',
      'ESG Governance',
      'Digital Transformation',
      'Corporate Strategy',
    ],
    doctoralSupervisionCompleted: 5,
    doctoralSupervisionOngoing: 3,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Prof. Dr. David Wong — Regular Internal OUM Academic / Programme Director Persona
  static final SupervisorAcademicProfile profDavidWongProfile = SupervisorAcademicProfile(
    id: 'pd_david_wong',
    personalTitle: 'Prof. Dr.',
    fullName: 'David Wong',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    emergencyContactName: 'Linda Tan',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6012-1122334',
    icPassportNumber: '670315-14-5123',
    mobilePhone: '+60 12-998 7766',
    institutionalEmail: 'david.wong@oum.edu.my',
    currentPosition: 'Professor & Programme Director (Technology & Applied Sciences)',
    department: 'Department of Computer Science & Information Systems',
    faculty: 'Faculty of Technology & Applied Sciences',
    primaryProgramme: 'Doctor of Philosophy (Information Technology)',
    academicRank: 'Professor',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy',
      fieldOfStudy: 'Artificial Intelligence & Data Analytics',
      awardingInstitution: 'Nanyang Technological University (NTU), Singapore',
      graduationYear: 2003,
    ),
    researchInterests: const [
      'Applied Machine Learning and Generative AI',
      'Educational Data Mining & Predictive Modeling',
      'Cybersecurity and Cloud Governance',
    ],
    expertiseKeywords: const [
      'Artificial Intelligence',
      'Data Analytics',
      'Cloud Architecture',
      'Predictive Modeling',
    ],
    doctoralSupervisionCompleted: 9,
    doctoralSupervisionOngoing: 0,
    isHistoricalCompletionsVerified: false,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Adjunct Prof. Dr. Khoo Swee Seng — Adjunct Professor Persona
  static final SupervisorAcademicProfile adjunctProfKhooProfile = SupervisorAcademicProfile(
    id: 'adjunct_prof_khoo',
    personalTitle: 'Prof. Dr.',
    fullName: 'Khoo Swee Seng',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.adjunctProfessor,
    officeAddress: 'Faculty of Business and Management, Open University Malaysia',
    emergencyContactName: 'Khoo Lee Ting',
    emergencyContactRelationship: 'Daughter',
    emergencyContactPhone: '+6012-7788991',
    icPassportNumber: '600214-07-5511',
    mobilePhone: '+60 16-223 3445',
    institutionalEmail: 'sweeseng.khoo@oum.edu.my',
    currentPosition: 'Adjunct Professor of Industry Economics',
    department: 'Department of Economics & Finance',
    faculty: 'Faculty of Business and Management',
    primaryProgramme: 'Doctor of Business Administration (DBA)',
    academicRank: 'Professor',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy',
      fieldOfStudy: 'Industrial Economics & Macroeconomic Policy',
      awardingInstitution: 'London School of Economics (LSE), UK',
      graduationYear: 1994,
    ),
    researchInterests: const [
      'Macroeconomic Competitiveness in Emerging Markets',
      'Corporate Financial Restructuring',
      'Digital Economy Policy',
    ],
    expertiseKeywords: const [
      'Economics',
      'Corporate Finance',
      'Macro Policy',
    ],
    doctoralSupervisionCompleted: 6,
    doctoralSupervisionOngoing: 2,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
    paymentAccount: const PaymentAccountDetails(
      bankName: 'Public Bank Berhad',
      accountNumber: '312988776655',
      accountHolderName: 'Khoo Swee Seng',
      status: BankVerificationStatus.verified,
      isLocked: true,
      verifiedBy: 'OUMGC Finance Desk',
    ),
  );

  /// External Prof. Dr. Zulkifli Rahman — External Panel & Assessor Persona
  static final SupervisorAcademicProfile externalProfZulkifliProfile = SupervisorAcademicProfile(
    id: 'external_prof_zulkifli',
    personalTitle: 'Prof. Dr.',
    fullName: 'Zulkifli Rahman',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.externalMalaysian,
    officeAddress: 'Faculty of Education, Universiti Kebangsaan Malaysia (UKM), Bangi',
    emergencyContactName: 'Aminah binti Salleh',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6013-2211445',
    icPassportNumber: '650811-10-5599',
    mobilePhone: '+60 13-998 8776',
    institutionalEmail: 'zulkifli.rahman@ukm.edu.my',
    currentPosition: 'Professor of Educational Technology',
    department: 'Department of Educational Innovation',
    faculty: 'Faculty of Education',
    primaryProgramme: 'Doctor of Philosophy (Education)',
    academicRank: 'Professor',
    employerInstitution: 'Universiti Kebangsaan Malaysia',
    affiliateInstitutions: const ['Universiti Kebangsaan Malaysia'],
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'PhD (Edu) - Instructional Technology',
      fieldOfStudy: 'Educational Technology & Digital Assessment',
      awardingInstitution: 'Universiti Sains Malaysia (USM)',
      graduationYear: 1999,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'MEd (Instructional Technology)',
      fieldOfStudy: 'Curriculum & Educational Media',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 1994,
    ),
    researchInterests: const [
      'Digital Assessment & Gamified Learning',
      'Teacher Technology Integration',
      'ODL Evaluation Frameworks',
    ],
    expertiseKeywords: const [
      'Digital Assessment',
      'Educational Tech',
      'ODL Frameworks',
    ],
    doctoralSupervisionCompleted: 15,
    doctoralSupervisionOngoing: 3,
    isAcceptingNominations: true,
    supportingCvFileName: 'Prof_Dr_Zulkifli_Rahman_CV_2026.pdf',
    verificationStatus: ProfileVerificationStatus.verified,
    paymentAccount: const PaymentAccountDetails(
      bankName: 'CIMB Bank Berhad',
      accountNumber: '701234567890',
      accountHolderName: 'Zulkifli Bin Rahman',
      status: BankVerificationStatus.verified,
      isLocked: true,
      verifiedBy: 'OUMGC Finance Desk',
    ),
  );

  /// Dr. Faridah Kassim — External Academic (External Malaysian Persona with verified CV)
  static final SupervisorAcademicProfile externalDrFaridahProfile = SupervisorAcademicProfile(
    id: 'external_dr_faridah',
    personalTitle: 'Dr.',
    fullName: 'Faridah Kassim',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.externalMalaysian,
    officeAddress: 'Faculty of Education, Universiti Sains Malaysia (USM), Penang',
    emergencyContactName: 'Ismail bin Abdullah',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6019-3322110',
    icPassportNumber: '750312-02-5544',
    mobilePhone: '+60 19-332 2110',
    institutionalEmail: 'faridah.kassim@usm.my',
    currentPosition: 'Senior Lecturer in STEM Education',
    department: 'Department of Educational Studies',
    faculty: 'Faculty of Education',
    primaryProgramme: 'Doctor of Philosophy (Education)',
    academicRank: 'Senior Lecturer',
    employerInstitution: 'Universiti Sains Malaysia',
    affiliateInstitutions: const ['Universiti Sains Malaysia'],
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'PhD (Science) - STEM Education',
      fieldOfStudy: 'STEM Pedagogy & Nanotechnology Education',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2012,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'MSc (Nanotechnology)',
      fieldOfStudy: 'Nanomaterials & Chemical Physics',
      awardingInstitution: 'Universiti Sains Malaysia (USM)',
      graduationYear: 2006,
    ),
    researchInterests: const [
      'STEM Pedagogy',
      'Curriculum Development',
      'Teacher Training in Sciences',
    ],
    expertiseKeywords: const [
      'STEM Pedagogy',
      'Curriculum Development',
    ],
    doctoralSupervisionCompleted: 5,
    doctoralSupervisionOngoing: 2,
    isAcceptingNominations: true,
    supportingCvFileName: 'Dr_Faridah_Kassim_CV_2026.pdf',
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Dr. Faridah Binti Hassan — Regular Internal OUM Academic / Senior Lecturer Persona
  static final SupervisorAcademicProfile drFaridahHassanProfile = SupervisorAcademicProfile(
    id: 'pd_faridah',
    personalTitle: 'Dr.',
    fullName: 'Faridah Binti Hassan',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    emergencyContactName: 'Hassan bin Abdullah',
    emergencyContactRelationship: 'Father',
    emergencyContactPhone: '+6013-7788990',
    icPassportNumber: '790518-10-5544',
    mobilePhone: '+60 19-334 2211',
    institutionalEmail: 'faridah.hassan@oum.edu.my',
    currentPosition: 'Senior Lecturer',
    department: 'Department affiliation pending authoritative confirmation',
    faculty: 'Faculty of Computing and Analytics',
    primaryProgramme: 'Doctor of Philosophy (Information Technology)',
    academicRank: 'Senior Lecturer',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy',
      fieldOfStudy: 'Visual Communication & Digital Media',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2015,
    ),
    researchInterests: const [
      'Visual Communication and Contemporary Media',
      'Digital Narrative Structures in Distance Learning',
    ],
    expertiseKeywords: const [
      'Visual Communication',
      'Media Studies',
      'Digital Arts',
    ],
    doctoralSupervisionCompleted: 0,
    doctoralSupervisionOngoing: 0,
    isHistoricalCompletionsVerified: true,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Assoc. Prof. Dr. Harvinder Kaur — Authoritative Programme Director for PhD (Education)
  static final SupervisorAcademicProfile drHarvinderProfile = SupervisorAcademicProfile(
    id: 'pd_harvinder',
    personalTitle: 'Assoc. Prof. Dr.',
    fullName: 'Harvinder Kaur a/p Dharam Singh',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Faculty of Education, Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    emergencyContactName: 'Dharam Singh',
    emergencyContactRelationship: 'Next of Kin',
    emergencyContactPhone: '+6013-3911615',
    icPassportNumber: '720815-10-5522',
    mobilePhone: '+60 13-391 1615',
    institutionalEmail: 'harvinder_kaur@oum.edu.my',
    currentPosition: 'Associate Professor & Programme Director',
    department: 'Department of Educational Foundations',
    faculty: 'Faculty of Education',
    primaryProgramme: 'Doctor of Philosophy (Education)',
    academicRank: 'Associate Professor',
    aboutMe: 'Associate Professor & Programme Director for PhD (Education) at the Faculty of Education. Research interests center on Instructional Design & Technology, AI in Education, and Mobile Learning frameworks.',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy (Education)',
      fieldOfStudy: 'Instructional Design and Technology, AI, Mobile Learning',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2012,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'Master of Education (Instructional Technology)',
      fieldOfStudy: 'Educational Technology & Curriculum',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2007,
    ),
    affiliateInstitutionRecords: const [],
    researchInterests: const [
      'Instructional Design and Technology',
      'Artificial Intelligence in Education',
      'Mobile Learning',
    ],
    expertiseKeywords: const [
      'Instructional Design',
      'AI in Education',
      'Mobile Learning',
    ],
    doctoralSupervisionCompleted: 6,
    doctoralSupervisionOngoing: 0,
    isHistoricalCompletionsVerified: true,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Dr. Nor Aziah — Neutral unavailable academic profile (identity preserved, no invented faculty or rank)
  static final SupervisorAcademicProfile drNorAziahProfile = SupervisorAcademicProfile(
    id: 'pd_nor_aziah',
    personalTitle: 'Dr.',
    fullName: 'Nor Aziah',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    institutionalEmail: 'nor.aziah@oum.edu.my',
    currentPosition: 'Academic affiliation pending authoritative confirmation',
    department: 'Department affiliation pending authoritative confirmation',
    faculty: 'Faculty affiliation pending authoritative confirmation',
    primaryProgramme: 'Doctoral Programme Pending Confirmation',
    academicRank: 'Academic rank pending authoritative confirmation',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy',
      fieldOfStudy: 'Educational Technology & Curriculum',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2012,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'Master of Education',
      fieldOfStudy: 'Instructional Technology',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2007,
    ),
    doctoralSupervisionCompleted: 0,
    doctoralSupervisionOngoing: 0,
    isHistoricalCompletionsVerified: true,
    isAcceptingNominations: false,
    verificationStatus: ProfileVerificationStatus.draft,
  );

  /// Prof. Dr. Ahmad Zaidi — Internal OUM Academic / Main Supervisor Persona (FBM)
  static final SupervisorAcademicProfile profAhmadZaidiProfile = SupervisorAcademicProfile(
    id: 'supervisor_ahmad_zaidi',
    personalTitle: 'Prof. Dr.',
    fullName: 'Ahmad Zaidi',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Faculty of Business and Management, Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    emergencyContactName: 'Fatimah binti Hassan',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6012-3344556',
    icPassportNumber: '670315-10-5511',
    mobilePhone: '+60 12-445 6789',
    institutionalEmail: 'ahmad_zaidi@oum.edu.my',
    alternateEmail: 'ahmad.zaidi.oum@gmail.com',
    currentPosition: 'Professor & Senior Academic Fellow (FBM)',
    department: 'Department of Human Resource & Organisational Management',
    faculty: 'Faculty of Business and Management',
    primaryHomeFaculty: 'Faculty of Business and Management',
    additionalFacultyAffiliations: const [],
    facultyCoverage: const [
      'Faculty of Business and Management',
    ],
    researchDomainExpertise: const [
      'Human Resource Management',
      'Job Performance & Employee Productivity',
      'Public Sector Management',
      'Organisational Behaviour',
      'Transformational Leadership',
    ],
    eligibleProgrammes: const [
      'Doctor of Business Administration (DBA)',
      'Doctor of Philosophy (Business Administration)',
      'Master of Business Administration (MBA)',
      'Master of Human Resource Management',
    ],
    primaryProgramme: 'Doctor of Business Administration (DBA)',
    academicRank: 'Professor',
    aboutMe: 'Professor of Management specializing in Human Resource Management, Job Performance, and Organisational Behaviour within Malaysian public and corporate sectors. Main Supervisor for doctoral scholars advancing empirical civil service management.',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'Doctor of Philosophy',
      fieldOfStudy: 'Human Resource Management & Organisational Behaviour',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2003,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'Master of Business Administration',
      fieldOfStudy: 'Business Administration & Strategic HR',
      awardingInstitution: 'Universiti Kebangsaan Malaysia (UKM)',
      graduationYear: 1998,
    ),
    researchInterests: const [
      'Public Sector Workforce Productivity',
      'Job Performance and Public Service Motivation',
      'Performance Appraisal Fairness and Organisational Justice',
      'Transformational Leadership in Public Agencies',
    ],
    expertiseKeywords: const [
      'Human Resource Management',
      'Job Performance',
      'Public Sector',
      'Organisational Behaviour',
      'Employee Motivation',
    ],
    doctoralSupervisionCompleted: 12,
    doctoralSupervisionOngoing: 1,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// External Prof. Dr. Kenneth Tan — External Malaysian Academic (UM) / Business & HR Assessor
  static final SupervisorAcademicProfile externalProfKennethTanProfile = SupervisorAcademicProfile(
    id: 'external_prof_kenneth_tan',
    personalTitle: 'Prof. Dr.',
    fullName: 'Kenneth Tan',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.externalMalaysian,
    officeAddress: 'Faculty of Business and Economics, Universiti Malaya (UM), 50603 Kuala Lumpur',
    emergencyContactName: 'Grace Tan',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6012-3344112',
    icPassportNumber: '681123-14-5511',
    mobilePhone: '+60 12-334 4112',
    institutionalEmail: 'kenneth.tan@um.edu.my',
    currentPosition: 'Professor of Strategic Human Resource Management',
    department: 'Department of Management',
    faculty: 'Faculty of Business & Management',
    primaryHomeFaculty: 'Faculty of Business & Management',
    primaryProgramme: 'Doctor of Business Administration (DBA)',
    academicRank: 'Professor',
    employerInstitution: 'Universiti Malaya',
    affiliateInstitutions: const ['Universiti Malaya'],
    aboutMe: 'Senior Professor of Human Resource Management and Public Sector Governance. Specialist in public workforce productivity, job performance appraisal, and organisational transformation.',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'PhD (Arts) - Psychology',
      fieldOfStudy: 'Industrial & Organisational Psychology',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 2005,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'MSc (Applied Psychology)',
      fieldOfStudy: 'Organisational Behaviour & Workforce Motivation',
      awardingInstitution: 'Universiti Kebangsaan Malaysia (UKM)',
      graduationYear: 2000,
    ),
    affiliateInstitutionRecords: const [],
    researchInterests: const [
      'Public Sector Workforce Productivity',
      'Job Performance Appraisal Systems',
      'Strategic Human Resource Management',
      'Organisational Behaviour & Civil Service Leadership',
    ],
    expertiseKeywords: const [
      'Job Performance',
      'Human Resource Management',
      'Public Sector',
      'Organisational Behaviour',
    ],
    doctoralSupervisionCompleted: 14,
    doctoralSupervisionOngoing: 2,
    isAcceptingNominations: true,
    supportingCvFileName: 'Prof_Dr_Kenneth_Tan_CV_2026.pdf',
    verificationStatus: ProfileVerificationStatus.verified,
    paymentAccount: const PaymentAccountDetails(
      bankName: 'Maybank Berhad',
      accountNumber: '114012998877',
      accountHolderName: 'Kenneth Tan',
      status: BankVerificationStatus.verified,
      isLocked: true,
      verifiedBy: 'OUMGC Finance Desk',
    ),
  );

  /// External Prof. Dr. Rohana Othman — External Malaysian Academic (UiTM) / Public Sector Management Assessor
  static final SupervisorAcademicProfile externalProfRohanaProfile = SupervisorAcademicProfile(
    id: 'external_prof_rohana',
    personalTitle: 'Prof. Dr.',
    fullName: 'Rohana Othman',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.externalMalaysian,
    officeAddress: 'Faculty of Business and Management, Universiti Teknologi MARA (UiTM), 40450 Shah Alam',
    emergencyContactName: 'Azman bin Hashim',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6013-8877112',
    icPassportNumber: '700418-10-5232',
    mobilePhone: '+60 13-887 7112',
    institutionalEmail: 'rohana.othman@uitm.edu.my',
    currentPosition: 'Professor of Public Sector Management & Corporate Governance',
    department: 'Department of Business Administration',
    faculty: 'Faculty of Business & Management',
    primaryHomeFaculty: 'Faculty of Business & Management',
    primaryProgramme: 'Doctor of Business Administration (DBA)',
    academicRank: 'Professor',
    employerInstitution: 'Universiti Teknologi MARA',
    affiliateInstitutions: const ['Universiti Teknologi MARA', 'Universiti Kebangsaan Malaysia'],
    aboutMe: 'Professor of Organisational Management specializing in public sector human performance, institutional leadership, and civil service workforce optimization.',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'PhD (Management) - Public Sector Governance',
      fieldOfStudy: 'Public Sector Management & Human Performance',
      awardingInstitution: 'Universiti Kebangsaan Malaysia (UKM)',
      graduationYear: 2007,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'Master of Public Administration (MPA)',
      fieldOfStudy: 'Civil Service Governance & Productivity',
      awardingInstitution: 'Universiti Sains Malaysia (USM)',
      graduationYear: 2002,
    ),
    affiliateInstitutionRecords: const [],
    researchInterests: const [
      'Maximizing Public Sector Employee Performance',
      'Human Governance and Organisational Culture',
      'Public Sector Leadership',
    ],
    expertiseKeywords: const [
      'Job Performance',
      'Public Sector Management',
      'Employee Motivation',
      'Governance',
    ],
    doctoralSupervisionCompleted: 11,
    doctoralSupervisionOngoing: 3,
    isAcceptingNominations: true,
    supportingCvFileName: 'Prof_Dr_Rohana_Othman_CV_2026.pdf',
    verificationStatus: ProfileVerificationStatus.verified,
    paymentAccount: const PaymentAccountDetails(
      bankName: 'Bank Islam Malaysia Berhad',
      accountNumber: '12015020112233',
      accountHolderName: 'Rohana Binti Othman',
      status: BankVerificationStatus.verified,
      isLocked: true,
      verifiedBy: 'OUMGC Finance Desk',
    ),
  );

  /// Assoc. Prof. Dr. Zabeda Abdul Hamid — External Academic (IIUM) / Business Administration Assessor
  static final SupervisorAcademicProfile externalAssocProfZabedaProfile = SupervisorAcademicProfile(
    id: 'external_assoc_prof_zabeda',
    personalTitle: 'Assoc. Prof. Dr.',
    fullName: 'Zabeda Abdul Hamid',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.externalMalaysian,
    officeAddress: 'Kulliyyah of Economics and Management Sciences, International Islamic University Malaysia (IIUM), Jalan Gombak, 53100 Kuala Lumpur',
    emergencyContactName: 'Abdul Hamid bin Ahmad',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+60 3-6421 6421',
    icPassportNumber: '730815-14-5522',
    mobilePhone: '+60 3-6421 6421',
    institutionalEmail: 'zabeda@iium.edu.my',
    currentPosition: 'Associate Professor of Management',
    department: 'Department of Business Administration',
    faculty: 'Faculty of Business & Management',
    primaryHomeFaculty: 'Faculty of Business & Management',
    primaryProgramme: 'Doctor of Business Administration (DBA)',
    academicRank: 'Associate Professor',
    employerInstitution: 'International Islamic University Malaysia',
    affiliateInstitutions: const ['International Islamic University Malaysia'],
    aboutMe: 'Associate Professor of Management and Business Administration at IIUM. Expert external assessor for doctoral research in public and private sector management.',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'PhD (Business Administration)',
      fieldOfStudy: 'Business Administration & Management',
      awardingInstitution: 'International Islamic University Malaysia (IIUM)',
      graduationYear: 2008,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'MBA (Strategic Management)',
      fieldOfStudy: 'Corporate Strategy & Governance',
      awardingInstitution: 'Universiti Kebangsaan Malaysia (UKM)',
      graduationYear: 2003,
    ),
    affiliateInstitutionRecords: const [],
    researchInterests: const [
      'Public Sector Management',
      'Job Performance',
      'Organisational Behaviour',
      'Human Resource Management',
    ],
    expertiseKeywords: const [
      'Public Sector',
      'Job Performance',
      'Management',
      'Governance',
    ],
    doctoralSupervisionCompleted: 8,
    doctoralSupervisionOngoing: 1,
    isAcceptingNominations: true,
    supportingCvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
    verificationStatus: ProfileVerificationStatus.verified,
    paymentAccount: const PaymentAccountDetails(
      bankName: 'Bank Islam Malaysia Berhad',
      accountNumber: '14011020334455',
      accountHolderName: 'Zabeda Abdul Hamid',
      status: BankVerificationStatus.verified,
      isLocked: true,
      verifiedBy: 'OUMGC Finance Desk',
    ),
  );

  /// External Prof. Dr. Lim Chee Keong — External Malaysian Academic (UTM) / Information Technology Assessor
  static final SupervisorAcademicProfile externalProfLimProfile = SupervisorAcademicProfile(
    id: 'external_prof_lim',
    personalTitle: 'Prof. Dr.',
    fullName: 'Lim Chee Keong',
    nationality: 'Malaysian',
    academicCategory: AcademicCategory.externalMalaysian,
    officeAddress: 'Faculty of Computing, Universiti Teknologi Malaysia (UTM), 81310 Skudai, Johor',
    emergencyContactName: 'Lim Mei Ling',
    emergencyContactRelationship: 'Spouse',
    emergencyContactPhone: '+6012-7894433',
    icPassportNumber: '690714-01-5231',
    mobilePhone: '+60 12-789 4433',
    institutionalEmail: 'limck@utm.my',
    currentPosition: 'Professor of Information Technology & Learning Analytics',
    department: 'School of Computing',
    faculty: 'Faculty of Computing and Analytics',
    primaryHomeFaculty: 'Faculty of Computing and Analytics',
    primaryProgramme: 'Doctor of Philosophy (Information Technology)',
    academicRank: 'Professor',
    employerInstitution: 'Universiti Teknologi Malaysia',
    affiliateInstitutions: const ['Universiti Teknologi Malaysia'],
    aboutMe: 'Professor of Information Technology and Educational Data Analytics at UTM. Specialist in AI in education, instructional systems, and distance learning platforms.',
    phdQualification: const AcademicQualification(
      level: 'PhD',
      degreeTitle: 'PhD (IT)',
      fieldOfStudy: 'Information Technology & Learning Analytics',
      awardingInstitution: 'Universiti Teknologi Malaysia (UTM)',
      graduationYear: 2004,
    ),
    masterQualification: const AcademicQualification(
      level: 'Master',
      degreeTitle: 'MSc (Information Technology)',
      fieldOfStudy: 'Distributed Systems & Educational Data Engineering',
      awardingInstitution: 'Universiti Malaya (UM)',
      graduationYear: 1998,
    ),
    affiliateInstitutionRecords: const [],
    researchInterests: const [
      'Artificial Intelligence in Education',
      'Learning Analytics & Adaptive Systems',
      'Educational Technology Infrastructure',
    ],
    expertiseKeywords: const [
      'PhD (IT)',
      'Learning Analytics',
      'AI in Education',
      'Educational Tech',
    ],
    doctoralSupervisionCompleted: 15,
    doctoralSupervisionOngoing: 2,
    isAcceptingNominations: true,
    supportingCvFileName: 'Prof_Dr_Lim_Chee_Keong_CV_2026.pdf',
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Dr. Nusrah binti Samat — Authoritative Programme Director for DBA
  static final SupervisorAcademicProfile drNusrahProfile = SupervisorAcademicProfile(
    id: 'pd_nusrah',
    personalTitle: 'Dr.',
    fullName: 'Nusrah binti Samat',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Faculty of Business and Management, Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    institutionalEmail: 'nusrah_samat@oum.edu.my',
    currentPosition: 'Senior Lecturer & Programme Director (DBA)',
    department: 'Department of Business Administration',
    faculty: 'Faculty of Business and Management',
    primaryProgramme: 'Doctor of Business Administration (DBA)',
    academicRank: 'Senior Lecturer',
    aboutMe: 'Senior Lecturer & Programme Director for Doctor of Business Administration (DBA) at the Faculty of Business and Management. Research interests encompass Corporate Governance, Strategic Management, and Organisational Leadership.',
    researchInterests: const [
      'Corporate Governance',
      'Strategic Management',
      'Organisational Leadership',
    ],
    expertiseKeywords: const [
      'Governance',
      'Business Strategy',
      'Leadership',
    ],
    doctoralSupervisionCompleted: 5,
    doctoralSupervisionOngoing: 4,
    isHistoricalCompletionsVerified: true,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Dr. Abdul Mutalib bin Mohamed Azim — Internal Assessor & Programme Director (PhD BA)
  static final SupervisorAcademicProfile drAbdulMutalibProfile = SupervisorAcademicProfile(
    id: 'assessor_mutalib',
    personalTitle: 'Dr.',
    fullName: 'Abdul Mutalib bin Mohamed Azim',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Faculty of Business & Management, Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    institutionalEmail: 'abdul_mutalib@oum.edu.my',
    currentPosition: 'Senior Lecturer & Internal Assessor',
    department: 'Department of Business Administration',
    faculty: 'Faculty of Business and Management',
    primaryProgramme: 'Doctor of Philosophy (Business Administration)',
    academicRank: 'Senior Lecturer',
    aboutMe: 'Senior Lecturer and Internal Doctoral Assessor at the Faculty of Business and Management. Expertise in Public Sector Management, Workplace Performance, and Human Capital Analytics.',
    researchInterests: const [
      'Public Sector Management',
      'Human Capital Analytics',
      'Workplace Performance',
    ],
    expertiseKeywords: const [
      'Public Sector',
      'Performance Management',
      'HR Analytics',
    ],
    doctoralSupervisionCompleted: 6,
    doctoralSupervisionOngoing: 3,
    isHistoricalCompletionsVerified: true,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Assoc. Prof. Dr. Siti Rahmah — Internal Doctoral Supervisor (FBM)
  static final SupervisorAcademicProfile assocProfSitiRahmahProfile = SupervisorAcademicProfile(
    id: 'supervisor_siti_rahmah',
    personalTitle: 'Assoc. Prof. Dr.',
    fullName: 'Siti Rahmah',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Faculty of Business and Management, Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    institutionalEmail: 'siti.rahmah@oum.edu.my',
    currentPosition: 'Associate Professor & Doctoral Supervisor',
    department: 'Department of Business Administration',
    faculty: 'Faculty of Business and Management',
    primaryHomeFaculty: 'Faculty of Business and Management',
    primaryProgramme: 'Doctor of Philosophy (Business Administration)',
    academicRank: 'Associate Professor',
    aboutMe: 'Associate Professor at the Faculty of Business and Management specializing in Fintech Adoption, Micro-Enterprise Strategy, Digital Financial Inclusion, and ASEAN SME Governance.',
    researchInterests: const [
      'Fintech Adoption in ASEAN Micro-Enterprises',
      'Digital Financial Inclusion',
      'Strategic Management & SME Transformation',
    ],
    expertiseKeywords: const [
      'Fintech',
      'Microfinance',
      'Strategic Management',
      'Business Administration',
    ],
    doctoralSupervisionCompleted: 8,
    doctoralSupervisionOngoing: 2,
    isHistoricalCompletionsVerified: true,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Prof. Dr. Ismail bin Zakaria — Internal Doctoral Supervisor (FBM)
  static final SupervisorAcademicProfile profIsmailZakariaProfile = SupervisorAcademicProfile(
    id: 'supervisor_ismail_zakaria',
    personalTitle: 'Prof. Dr.',
    fullName: 'Ismail bin Zakaria',
    academicCategory: AcademicCategory.regularInternalOum,
    officeAddress: 'Faculty of Business and Management, Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
    institutionalEmail: 'ismail.zakaria@oum.edu.my',
    currentPosition: 'Professor & Senior Doctoral Supervisor',
    department: 'Department of Business Administration',
    faculty: 'Faculty of Business and Management',
    primaryHomeFaculty: 'Faculty of Business and Management',
    primaryProgramme: 'Doctor of Philosophy (Business Administration)',
    academicRank: 'Professor',
    aboutMe: 'Professor at the Faculty of Business and Management specializing in Corporate Strategy, Entrepreneurial Finance, and Organisational Governance.',
    researchInterests: const [
      'Corporate Strategy & Governance',
      'Entrepreneurial Finance',
      'ASEAN Business Policy',
    ],
    expertiseKeywords: const [
      'Strategic Management',
      'Corporate Governance',
      'Business Administration',
    ],
    doctoralSupervisionCompleted: 15,
    doctoralSupervisionOngoing: 3,
    isHistoricalCompletionsVerified: true,
    isAcceptingNominations: true,
    verificationStatus: ProfileVerificationStatus.verified,
  );

  /// Evaluates whether an academic profile is a suitable recommendation for a candidate.
  /// Enforces:
  /// 1. Sazrin programme: DBA, Faculty: FBM, Title: "MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA"
  /// 2. Education-specialist academics must not be presented as suitable recommendations
  ///    unless the profile has relevant business, management, human-resource, organisational, or job-performance expertise.
  /// 3. Conflict-of-interest and independence checks (candidate's supervisors excluded).
  static bool isSuitableRecommendationForCandidate({
    required SupervisorAcademicProfile profile,
    required String candidateProgramme,
    required String candidateFaculty,
    required String researchTitle,
    required String supervisorName,
    String? supervisorId,
  }) {
    // 1. Conflict of interest / independence checks:
    final supClean = supervisorName.toLowerCase().trim();
    final pFull = profile.fullName.toLowerCase().trim();
    final pDisplay = profile.displayNameWithTitle.toLowerCase().trim();
    if (supClean.isNotEmpty &&
        (pFull.contains(supClean) ||
         supClean.contains(pFull) ||
         pDisplay.contains(supClean) ||
         supClean.contains(pDisplay) ||
         (supClean.contains('zaidi') && pFull.contains('zaidi')) ||
         (supClean.contains('hamzah') && pFull.contains('hamzah')))) {
      return false;
    }
    if (supervisorId != null &&
        (profile.id.toLowerCase() == supervisorId.toLowerCase() ||
         profile.academicId.toLowerCase() == supervisorId.toLowerCase())) {
      return false;
    }

    final progLower = candidateProgramme.toLowerCase();
    final facLower = candidateFaculty.toLowerCase();

    final isCandidateBusiness = progLower.contains('business') || progLower.contains('dba') || facLower.contains('business');
    final isCandidateEducation = progLower.contains('education') || facLower.contains('education');
    final isCandidateIT = progLower.contains('information') || progLower.contains('computing') || progLower.contains('technology') || facLower.contains('computing');

    if (isCandidateBusiness) {
      final isEducationSpecialist = profile.faculty.toLowerCase().contains('education') ||
          profile.primaryProgramme.toLowerCase().contains('education');

      const businessKeywords = [
        'business',
        'management',
        'human resource',
        'organisational performance',
        'organizational performance',
        'organisational behaviour',
        'organizational behaviour',
        'job performance',
        'public sector',
        'employee productivity',
        'employee motivation',
        'governance',
        'workforce',
        'hrm',
      ];

      bool hasRelevantBusinessExpertise(SupervisorAcademicProfile p) {
        final text = [
          ...p.expertiseKeywords.map((k) => k.toLowerCase()),
          ...p.researchInterests.map((r) => r.toLowerCase()),
          p.department.toLowerCase(),
          p.currentPosition.toLowerCase(),
          (p.aboutMe ?? '').toLowerCase(),
        ].join(' ');

        return businessKeywords.any((kw) => text.contains(kw));
      }

      if (isEducationSpecialist && !hasRelevantBusinessExpertise(profile)) {
        return false;
      }
      return hasRelevantBusinessExpertise(profile);
    }

    if (isCandidateEducation) {
      final isEducationSpecialist = profile.faculty.toLowerCase().contains('education') ||
          profile.primaryProgramme.toLowerCase().contains('education') ||
          (profile.phdQualification?.degreeTitle.toLowerCase().contains('edu') ?? false) ||
          (profile.phdQualification?.fieldOfStudy.toLowerCase().contains('education') ?? false);

      const educationKeywords = [
        'education',
        'pedagogy',
        'learning',
        'instructional',
        'teacher',
        'school',
        'stem',
        'curriculum',
        'assessment',
        'educational',
      ];

      bool hasRelevantEducationExpertise(SupervisorAcademicProfile p) {
        final text = [
          ...p.expertiseKeywords.map((k) => k.toLowerCase()),
          ...p.researchInterests.map((r) => r.toLowerCase()),
          p.department.toLowerCase(),
          p.currentPosition.toLowerCase(),
          p.faculty.toLowerCase(),
          (p.aboutMe ?? '').toLowerCase(),
        ].join(' ');

        return educationKeywords.any((kw) => text.contains(kw));
      }

      return isEducationSpecialist || hasRelevantEducationExpertise(profile);
    }

    if (isCandidateIT) {
      final isITSpecialist = profile.faculty.toLowerCase().contains('computing') ||
          profile.faculty.toLowerCase().contains('information') ||
          profile.faculty.toLowerCase().contains('technology') ||
          profile.primaryProgramme.toLowerCase().contains('information') ||
          (profile.phdQualification?.degreeTitle.toLowerCase().contains('it') ?? false) ||
          (profile.phdQualification?.degreeTitle.toLowerCase().contains('computing') ?? false);
      return isITSpecialist;
    }

    return profile.faculty.toLowerCase() == facLower;
  }

  /// Neutral profile for unknown / unavailable academic identities
  static SupervisorAcademicProfile _buildUnavailableProfile(String identifier) {
    final cleanId = identifier.trim();
    return SupervisorAcademicProfile(
      id: cleanId.isNotEmpty ? cleanId : 'unavailable_profile',
      personalTitle: '',
      fullName: cleanId.isNotEmpty ? cleanId : 'Academic Profile Unavailable',
      academicCategory: AcademicCategory.regularInternalOum,
      officeAddress: 'Open University Malaysia, Menara OUM, Kelana Jaya, 47301 Selangor',
      institutionalEmail: 'unavailable@oum.edu.my',
      currentPosition: 'Academic affiliation pending authoritative confirmation',
      department: 'Department affiliation pending authoritative confirmation',
      faculty: 'Faculty affiliation pending authoritative confirmation',
      primaryProgramme: 'Doctoral Programme Pending Confirmation',
      academicRank: 'Academic rank pending authoritative confirmation',
      researchInterests: const [],
      expertiseKeywords: const [],
      doctoralSupervisionCompleted: 0,
      doctoralSupervisionOngoing: 0,
      isHistoricalCompletionsVerified: true,
      isAcceptingNominations: false,
      verificationStatus: ProfileVerificationStatus.draft,
    );
  }
}
