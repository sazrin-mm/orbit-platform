/// Authoritative structured academic report and governance form data models.
///
/// Built from documentary references:
/// - `PGR12-1 supervisor_proposal.docx.docx`
/// - `PGR12-2 supervisor_viva.docx.docx`
/// - `PGR11-1 assessor_report.docx.docx`
/// - `PGR11-2 CHAIRPERSON REPORT_PD...docx`
/// - `PGR09_examiner_report.docx.docx`
/// - `PGR09-1 CHAIRPERSON REPORT -VIVA...docx`
/// - `APPLICATION FORM FOR RESEARCH ETHICAL APPROVAL.docx`
library;

import 'research_length_policy.dart';
export 'research_length_policy.dart';

/// -------------------------------------------------------------
/// 1. PGR12-1 — SUPERVISOR REPORT (PROPOSAL)
/// -------------------------------------------------------------
enum Pgr12_1ReadinessCertification {
  satisfactoryReady(
    1,
    'The proposal is satisfactory and the candidate is ready for proposal defence.',
  ),
  notSatisfactoryShouldNotPresent(
    2,
    'The proposal is not satisfactory and should not be presented for proposal defence.',
  ),
  notSatisfactoryInsistsToPresent(
    3,
    'The proposal is not satisfactory but the candidate insists to present for proposal defence.',
  );

  const Pgr12_1ReadinessCertification(this.code, this.label);
  final int code;
  final String label;
}

/// Sourcing route for external assessor nomination
enum AssessorNominationSource {
  orbitDirectory('ORBIT External Academic Directory'),
  newExternalNomination('New External Assessor');

  const AssessorNominationSource(this.label);
  final String label;
}

/// Governance progression for external assessor nomination
enum AssessorNominationGovernanceStatus {
  proposedBySupervisor('Proposed by Supervisor'),
  verifiedForTabling('Verified for PGC Tabling'),
  endorsedByPgc('Endorsed by PGC'),
  approvedByMjpau('Approved by MJPAU'),
  appointed('Appointed');

  const AssessorNominationGovernanceStatus(this.label);
  final String label;
}

/// External Assessor Nominee proposed by Main Supervisor in PGR12-1
class ExternalAssessorNominee {
  ExternalAssessorNominee({
    required this.name,
    required this.institution,
    required this.qualification,
    required this.expertise,
    this.email = '',
    this.phone = '',
    this.country = 'Malaysia',
    this.source = AssessorNominationSource.newExternalNomination,
    this.governanceStatus = AssessorNominationGovernanceStatus.proposedBySupervisor,
    this.academicProfileId,
    this.cvFileName,
    this.cvDataUrl,
    this.remarks,
    this.isCvReused = false,
  }) {
    // All academics from the ORBIT Academic Directory are verified with mandatory CV on file
    if (source == AssessorNominationSource.orbitDirectory) {
      isCvReused = true;
      if (cvFileName == null || cvFileName!.trim().isEmpty) {
        final safeName = name.trim().replaceAll(RegExp(r'\s+'), '_');
        cvFileName = '${safeName}_CV_2026.pdf';
      }
    }
  }

  String name;
  String institution;
  String qualification;
  String expertise;
  String email;
  String phone;
  String country;
  AssessorNominationSource source;
  AssessorNominationGovernanceStatus governanceStatus;
  String? academicProfileId;
  String? cvFileName;
  String? cvDataUrl;
  String? remarks;
  bool isCvReused;

  bool get isOrbitDirectoryAcademic => source == AssessorNominationSource.orbitDirectory;
  bool get hasCvAttached => (cvFileName != null && cvFileName!.trim().isNotEmpty) || isOrbitDirectoryAcademic;

  String get cvStatusLabel {
    if (!hasCvAttached) return 'CV Required';
    if (isCvReused || isOrbitDirectoryAcademic) return 'CV Available';
    return 'CV Uploaded';
  }

  ExternalAssessorNominee copyWith({
    String? name,
    String? institution,
    String? qualification,
    String? expertise,
    String? email,
    String? phone,
    String? country,
    AssessorNominationSource? source,
    AssessorNominationGovernanceStatus? governanceStatus,
    String? academicProfileId,
    String? cvFileName,
    String? cvDataUrl,
    String? remarks,
    bool? isCvReused,
  }) {
    return ExternalAssessorNominee(
      name: name ?? this.name,
      institution: institution ?? this.institution,
      qualification: qualification ?? this.qualification,
      expertise: expertise ?? this.expertise,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      country: country ?? this.country,
      source: source ?? this.source,
      governanceStatus: governanceStatus ?? this.governanceStatus,
      academicProfileId: academicProfileId ?? this.academicProfileId,
      cvFileName: cvFileName ?? this.cvFileName,
      cvDataUrl: cvDataUrl ?? this.cvDataUrl,
      remarks: remarks ?? this.remarks,
      isCvReused: isCvReused ?? this.isCvReused,
    );
  }
}

/// Authoritative single item in the Proposal Formatting Checklist
class ProposalFormattingChecklistItem {
  ProposalFormattingChecklistItem({
    required this.number,
    required this.item,
    required this.specification,
    this.isCandidateCompliant = false,
    this.supervisorStatus = SupervisorItemVerificationStatus.pendingReview,
    this.supervisorRemarks,
    this.isOfficeVerified = false,
    this.officeRemarks,
    this.isOptional = false,
  });

  final int number;
  final String item;
  final String specification;
  bool isCandidateCompliant;
  SupervisorItemVerificationStatus supervisorStatus;
  String? supervisorRemarks;
  final bool isOfficeVerified;
  final String? officeRemarks;
  final bool isOptional;

  bool get isSupervisorVerified => supervisorStatus == SupervisorItemVerificationStatus.verified;
  bool get requiresCorrection => supervisorStatus == SupervisorItemVerificationStatus.requiresCorrection;
  bool get isVerified => isSupervisorVerified;
  set isVerified(bool val) {
    supervisorStatus = val
        ? SupervisorItemVerificationStatus.verified
        : SupervisorItemVerificationStatus.pendingReview;
  }

  ProposalFormattingChecklistItem copyWith({
    int? number,
    String? item,
    String? specification,
    bool? isCandidateCompliant,
    SupervisorItemVerificationStatus? supervisorStatus,
    String? supervisorRemarks,
    bool? isOfficeVerified,
    String? officeRemarks,
    bool? isOptional,
  }) {
    return ProposalFormattingChecklistItem(
      number: number ?? this.number,
      item: item ?? this.item,
      specification: specification ?? this.specification,
      isCandidateCompliant: isCandidateCompliant ?? this.isCandidateCompliant,
      supervisorStatus: supervisorStatus ?? this.supervisorStatus,
      supervisorRemarks: supervisorRemarks ?? this.supervisorRemarks,
      isOfficeVerified: isOfficeVerified ?? this.isOfficeVerified,
      officeRemarks: officeRemarks ?? this.officeRemarks,
      isOptional: isOptional ?? this.isOptional,
    );
  }
}

/// The 13 authoritative items for Proposal Formatting Checklist (For PhD & Doctorate)
/// Crucial distinctions from Thesis Checklist:
/// - Declaration Page is NOT required for Proposal Defence (omitted).
/// - Abstract / Abstrak is recommended, not an automatic blocker.
/// - Thesis-only wording replaced with proposal terminology.
final List<ProposalFormattingChecklistItem> authoritativeProposalFormattingChecklist = [
  ProposalFormattingChecklistItem(
    number: 1,
    item: 'Front Cover',
    specification: 'Title in Arial Narrow, 18 pt bold uppercase, not exceeding 16 words, inverted pyramid if >1 line. Degree and Year included.',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 2,
    item: 'Title Page',
    specification: 'Formatted identically to cover in Arial Narrow, 14 pt bold uppercase, including candidate name and matric number.',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 3,
    item: 'Abstract / Abstrak',
    specification: 'English and Bahasa Melayu versions. Recommended for Proposal Defence (maximum 250 words each, 5 keywords). Absence is not an automatic blocker unless mandated by programme policy.',
    isCandidateCompliant: false,
    isOptional: true,
  ),
  ProposalFormattingChecklistItem(
    number: 4,
    item: 'Table of Contents',
    specification: 'TNR 12 pt. Lists preliminary sections with Roman numerals, followed by Proposal Chapters (Chapters 1 to 3), References, and Appendices.',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 5,
    item: 'List of Tables & List of Figures',
    specification: 'TNR 12 pt. Titles listed exactly as they appear in the proposal text, accompanied by accurate corresponding page numbers.',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 6,
    item: 'Page Numbering',
    specification: 'Preliminary pages numbered in Roman numerals (i, ii, iii...); main proposal body numbered consecutively in Arabic numerals (1, 2, 3...).',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 7,
    item: 'Font & Line Spacing',
    specification: 'Main proposal text in Times New Roman 12 pt, double line spacing (2.0). Tables, figures, block quotes, and references single-spaced.',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 8,
    item: 'Margins',
    specification: 'First page of each chapter: Top 5.0 cm, Left 3.5 cm, Right 2.5 cm, Bottom 2.5 cm. Subsequent pages: Top 2.5 cm.',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 9,
    item: 'Internal Organisation / Heading Structure',
    specification: 'Standard proposal structure (Chapters 1 to 3: Introduction, Literature Review, Methodology). Headings numbered consistently (Level 1: 14 pt bold; Level 2: 12 pt bold; Level 3: 12 pt italic).',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 10,
    item: 'Table & Figure Labels',
    specification: 'Tables captioned above and left-aligned; Figures captioned below and centered. Sources cited immediately below.',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 11,
    item: 'References',
    specification: 'Strictly follows APA referencing style. Placed immediately after proposal chapters and precedes appendices. Hanging indent 1.27 cm.',
    isCandidateCompliant: false,
  ),
  ProposalFormattingChecklistItem(
    number: 12,
    item: 'Appendices',
    specification: 'Where applicable, labelled alphabetically/numerically (e.g. Appendix A: Research Instrument / Questionnaires / Consent Forms).',
    isCandidateCompliant: false,
    isOptional: true,
  ),
  ProposalFormattingChecklistItem(
    number: 13,
    item: 'Research Length Requirement',
    specification: 'Complies with the specified minimum word count or page count limit for doctoral proposal defence as stipulated in OUM Research Guide (30,000 words minimum; reference range: 30,000–35,000 words).',
    isCandidateCompliant: false,
  ),
];

/// Canonical predicate for PGR12-1 / PGR12-2 research length compliance.
bool isValidPgr12WordCount(
  int? candidateActualWordCount, {
  String? programme,
  AcademicStage stage = AcademicStage.proposal,
  String? intake,
}) {
  if (candidateActualWordCount == null || candidateActualWordCount <= 0) return false;
  if (programme != null && programme.isNotEmpty) {
    final req = ResearchLengthPolicy.getRequirement(
      programme: programme,
      stage: stage,
      intake: intake,
    );
    return req.assess(candidateActualWordCount).isCompliant;
  }
  return candidateActualWordCount >= 30000;
}

class Pgr12_1SupervisorReport {
  Pgr12_1SupervisorReport({
    required this.id,
    required this.applicationId,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    required this.learningCentre,
    required this.icPassportNumber,
    required this.intake,
    required this.currentSemester,
    required this.researchTitle,
    required this.supervisorName,
    required this.supervisorAffiliation,
    this.overallAssessment = '',
    this.problemStatementObjectives = '',
    this.literatureReview = '',
    this.methodology = '',
    this.overallPresentation = '',
    this.otherComments = '',
    this.certification = Pgr12_1ReadinessCertification.satisfactoryReady,
    List<ExternalAssessorNominee>? proposedAssessorNominees,
    this.isDraft = true,
    this.submittedAt,
    this.digitalSignature,
    this.resubmissionVersion = 1,
    // Proposal Formatting Checklist Properties
    this.candidateActualWordCount,
    this.candidateActualPageCount,
    this.proposalDocumentName = 'Proposal for PD_Sazrin Bin Mohd.pdf',
    this.formattingChecklistDocumentName = 'Proposal_Formatting_Checklist.pdf',
    this.isFormattingChecklistCompletedByCandidate = true,
    this.formattingChecklistCandidateSignedAt,
    this.isFormattingChecklistVerifiedBySupervisor = false,
    this.formattingChecklistVerifiedAt,
    this.formattingChecklistVerifiedBy,
    this.isFormattingChecklistOfficeVerified = false,
    this.formattingChecklistOfficeVerifiedAt,
    this.formattingChecklistOfficeVerifiedBy,
    this.formattingChecklistOfficeRemarks,
    List<ProposalFormattingChecklistItem>? formattingChecklistItems,
  })  : proposedAssessorNominees = proposedAssessorNominees ?? [],
        formattingChecklistItems = (formattingChecklistItems ??
                authoritativeProposalFormattingChecklist)
            .map((it) => it.copyWith(
                  isCandidateCompliant: isFormattingChecklistCompletedByCandidate
                      ? true
                      : it.isCandidateCompliant,
                  supervisorStatus: isFormattingChecklistVerifiedBySupervisor &&
                          formattingChecklistItems == null
                      ? SupervisorItemVerificationStatus.verified
                      : it.supervisorStatus,
                ))
            .toList() {
    normalizeChecklist();
  }

  void normalizeChecklist() {
    final validWordCount = isValidPgr12WordCount(candidateActualWordCount);
    if (!validWordCount) {
      isFormattingChecklistVerifiedBySupervisor = false;
      formattingChecklistVerifiedAt = null;
      formattingChecklistVerifiedBy = null;
      for (final item in formattingChecklistItems) {
        if (item.number == 13) {
          item.supervisorStatus = SupervisorItemVerificationStatus.pendingReview;
        }
      }
    }
  }

  final String id;
  final String applicationId;
  final int resubmissionVersion;
  final String candidateId;
  final String candidateName;
  final String programme;
  final String learningCentre;
  final String icPassportNumber;
  final String intake;
  final String currentSemester;
  String researchTitle;
  final String supervisorName;
  final String supervisorAffiliation;

  String overallAssessment;
  String problemStatementObjectives;
  String literatureReview;
  String methodology;
  String overallPresentation;
  String otherComments;
  Pgr12_1ReadinessCertification certification;
  List<ExternalAssessorNominee> proposedAssessorNominees;
  bool isDraft;
  DateTime? submittedAt;
  String? digitalSignature;

  // Proposal Formatting Checklist Evidence
  int? candidateActualWordCount;
  int? candidateActualPageCount;
  String proposalDocumentName;
  String formattingChecklistDocumentName;
  bool isFormattingChecklistCompletedByCandidate;
  DateTime? formattingChecklistCandidateSignedAt;
  bool isFormattingChecklistVerifiedBySupervisor;
  DateTime? formattingChecklistVerifiedAt;
  String? formattingChecklistVerifiedBy;
  bool isFormattingChecklistOfficeVerified;
  DateTime? formattingChecklistOfficeVerifiedAt;
  String? formattingChecklistOfficeVerifiedBy;
  String? formattingChecklistOfficeRemarks;
  List<ProposalFormattingChecklistItem> formattingChecklistItems;

  int get verifiedChecklistCount {
    normalizeChecklist();
    return formattingChecklistItems.where((i) => i.isSupervisorVerified).length;
  }

  bool get areAllChecklistItemsVerified {
    if (!isValidPgr12WordCount(candidateActualWordCount)) return false;
    normalizeChecklist();
    return formattingChecklistItems.every((i) =>
        i.isSupervisorVerified ||
        (i.isOptional &&
            i.supervisorStatus != SupervisorItemVerificationStatus.requiresCorrection));
  }

  Pgr12_1SupervisorReport copyWith({
    String? id,
    String? applicationId,
    String? candidateId,
    String? candidateName,
    String? programme,
    String? learningCentre,
    String? icPassportNumber,
    String? intake,
    String? currentSemester,
    String? researchTitle,
    String? supervisorName,
    String? supervisorAffiliation,
    String? overallAssessment,
    String? problemStatementObjectives,
    String? literatureReview,
    String? methodology,
    String? overallPresentation,
    String? otherComments,
    Pgr12_1ReadinessCertification? certification,
    List<ExternalAssessorNominee>? proposedAssessorNominees,
    bool? isDraft,
    DateTime? submittedAt,
    String? digitalSignature,
    int? resubmissionVersion,
    int? candidateActualWordCount,
    int? candidateActualPageCount,
    String? proposalDocumentName,
    String? formattingChecklistDocumentName,
    bool? isFormattingChecklistCompletedByCandidate,
    DateTime? formattingChecklistCandidateSignedAt,
    bool? isFormattingChecklistVerifiedBySupervisor,
    DateTime? formattingChecklistVerifiedAt,
    String? formattingChecklistVerifiedBy,
    bool? isFormattingChecklistOfficeVerified,
    DateTime? formattingChecklistOfficeVerifiedAt,
    String? formattingChecklistOfficeVerifiedBy,
    String? formattingChecklistOfficeRemarks,
    List<ProposalFormattingChecklistItem>? formattingChecklistItems,
  }) {
    final rep = Pgr12_1SupervisorReport(
      id: id ?? this.id,
      applicationId: applicationId ?? this.applicationId,
      candidateId: candidateId ?? this.candidateId,
      candidateName: candidateName ?? this.candidateName,
      programme: programme ?? this.programme,
      learningCentre: learningCentre ?? this.learningCentre,
      icPassportNumber: icPassportNumber ?? this.icPassportNumber,
      intake: intake ?? this.intake,
      currentSemester: currentSemester ?? this.currentSemester,
      researchTitle: researchTitle ?? this.researchTitle,
      supervisorName: supervisorName ?? this.supervisorName,
      supervisorAffiliation: supervisorAffiliation ?? this.supervisorAffiliation,
      overallAssessment: overallAssessment ?? this.overallAssessment,
      problemStatementObjectives: problemStatementObjectives ?? this.problemStatementObjectives,
      literatureReview: literatureReview ?? this.literatureReview,
      methodology: methodology ?? this.methodology,
      overallPresentation: overallPresentation ?? this.overallPresentation,
      otherComments: otherComments ?? this.otherComments,
      certification: certification ?? this.certification,
      proposedAssessorNominees: proposedAssessorNominees ?? this.proposedAssessorNominees,
      isDraft: isDraft ?? this.isDraft,
      submittedAt: submittedAt ?? this.submittedAt,
      digitalSignature: digitalSignature ?? this.digitalSignature,
      resubmissionVersion: resubmissionVersion ?? this.resubmissionVersion,
      candidateActualWordCount: candidateActualWordCount ?? this.candidateActualWordCount,
      candidateActualPageCount: candidateActualPageCount ?? this.candidateActualPageCount,
      proposalDocumentName: proposalDocumentName ?? this.proposalDocumentName,
      formattingChecklistDocumentName: formattingChecklistDocumentName ?? this.formattingChecklistDocumentName,
      isFormattingChecklistCompletedByCandidate: isFormattingChecklistCompletedByCandidate ?? this.isFormattingChecklistCompletedByCandidate,
      formattingChecklistCandidateSignedAt: formattingChecklistCandidateSignedAt ?? this.formattingChecklistCandidateSignedAt,
      isFormattingChecklistVerifiedBySupervisor: isFormattingChecklistVerifiedBySupervisor ?? this.isFormattingChecklistVerifiedBySupervisor,
      formattingChecklistVerifiedAt: formattingChecklistVerifiedAt ?? this.formattingChecklistVerifiedAt,
      formattingChecklistVerifiedBy: formattingChecklistVerifiedBy ?? this.formattingChecklistVerifiedBy,
      isFormattingChecklistOfficeVerified: isFormattingChecklistOfficeVerified ?? this.isFormattingChecklistOfficeVerified,
      formattingChecklistOfficeVerifiedAt: formattingChecklistOfficeVerifiedAt ?? this.formattingChecklistOfficeVerifiedAt,
      formattingChecklistOfficeVerifiedBy: formattingChecklistOfficeVerifiedBy ?? this.formattingChecklistOfficeVerifiedBy,
      formattingChecklistOfficeRemarks: formattingChecklistOfficeRemarks ?? this.formattingChecklistOfficeRemarks,
      formattingChecklistItems: formattingChecklistItems ?? this.formattingChecklistItems,
    );
    rep.normalizeChecklist();
    return rep;
  }

  String get formName => 'PGR12-1: Supervisor Report';
  String get formDescription => 'Proposal Defence Readiness & Assessor Nomination';
}

/// -------------------------------------------------------------
/// 2. PGR12-2 — SUPERVISOR REPORT (THESIS/DISSERTATION)
/// -------------------------------------------------------------
enum Pgr12_2ReadinessCertification {
  satisfactoryReady(
    1,
    'The thesis/dissertation is satisfactory and the candidate is ready for viva voce.',
  ),
  notSatisfactoryShouldNotPresent(
    2,
    'The thesis/dissertation is not satisfactory and should not be presented for viva voce.',
  ),
  notSatisfactoryInsistsToPresent(
    3,
    'The thesis/dissertation is not satisfactory but the candidate insists to present for viva voce.',
  );

  const Pgr12_2ReadinessCertification(this.code, this.label);
  final int code;
  final String label;
}

/// Status of individual checklist item verification by Academic Supervisor
enum SupervisorItemVerificationStatus {
  pendingReview('Pending Review'),
  verified('Verified'),
  requiresCorrection('Requires Correction');

  const SupervisorItemVerificationStatus(this.label);
  final String label;
}

/// Authoritative single item in the Thesis/Dissertation Format Checklist
/// Source: `local_reference/academic_forms/Dissertation Format Checklist.docx`
class ThesisFormattingChecklistItem {
  ThesisFormattingChecklistItem({
    required this.number,
    required this.item,
    required this.specification,
    this.isCandidateCompliant = true,
    this.supervisorStatus = SupervisorItemVerificationStatus.pendingReview,
    this.supervisorRemarks,
    this.isOfficeVerified = false,
    this.officeRemarks,
  });

  final int number;
  final String item;
  final String specification;
  bool isCandidateCompliant;
  SupervisorItemVerificationStatus supervisorStatus;
  String? supervisorRemarks;
  final bool isOfficeVerified;
  final String? officeRemarks;

  bool get isSupervisorVerified => supervisorStatus == SupervisorItemVerificationStatus.verified;
  bool get requiresCorrection => supervisorStatus == SupervisorItemVerificationStatus.requiresCorrection;

  ThesisFormattingChecklistItem copyWith({
    int? number,
    String? item,
    String? specification,
    bool? isCandidateCompliant,
    SupervisorItemVerificationStatus? supervisorStatus,
    String? supervisorRemarks,
    bool? isOfficeVerified,
    String? officeRemarks,
  }) {
    return ThesisFormattingChecklistItem(
      number: number ?? this.number,
      item: item ?? this.item,
      specification: specification ?? this.specification,
      isCandidateCompliant: isCandidateCompliant ?? this.isCandidateCompliant,
      supervisorStatus: supervisorStatus ?? this.supervisorStatus,
      supervisorRemarks: supervisorRemarks ?? this.supervisorRemarks,
      isOfficeVerified: isOfficeVerified ?? this.isOfficeVerified,
      officeRemarks: officeRemarks ?? this.officeRemarks,
    );
  }
}

/// The 15 authoritative items from OUM Dissertation Format Checklist (For PhD & Doctorate ONLY)
final List<ThesisFormattingChecklistItem> authoritativeThesisFormattingChecklist = [
  ThesisFormattingChecklistItem(
    number: 1,
    item: 'Front Cover',
    specification: 'Title in Arial Narrow, 18 pt bold uppercase, not exceeding 16 words, inverted pyramid if >1 line. Degree and Year included.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 2,
    item: 'Title Page',
    specification: 'Formatted identically to cover in Arial Narrow, 14 pt bold uppercase, including candidate name and matric number.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 3,
    item: 'Declaration Page',
    specification: 'Heading in TNR 14 pt uppercase bold, text in TNR 12 pt, signed and dated by candidate confirming original work.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 4,
    item: 'Abstract & Abstrak',
    specification: 'English and Bahasa Melayu versions. TNR 12 pt, single spacing, maximum 250 words each, maximum 5 keywords.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 5,
    item: 'Acknowledgements',
    specification: 'Heading in TNR 14 pt bold uppercase, body in TNR 12 pt, double-spaced, strictly limited to maximum 1 page.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 6,
    item: 'Table of Contents',
    specification: 'TNR 12 pt. Lists preliminary sections with Roman numerals, followed by Chapters 1–5, References, and Appendices.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 7,
    item: 'List of Tables & List of Figures',
    specification: 'TNR 12 pt. Titles listed exactly as they appear in the text, accompanied by accurate corresponding page numbers.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 8,
    item: 'List of Abbreviations / Nomenclature',
    specification: 'TNR 12 pt. Acronyms, abbreviations, and mathematical symbols listed in alphabetical order with definitions.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 9,
    item: 'Font & Line Spacing',
    specification: 'Main text in Times New Roman 12 pt, double line spacing (2.0). Tables, figures, block quotes, and references single-spaced.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 10,
    item: 'Word Count',
    specification: 'Complies with the specified maximum word limit for doctoral thesis as stipulated in Appendix G of OUM Thesis Guide.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 11,
    item: 'Margins',
    specification: 'First page of each chapter: Top 5.0 cm, Left 3.5 cm, Right 2.5 cm, Bottom 2.5 cm. Subsequent pages: Top 2.5 cm.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 12,
    item: 'Internal Organisation of Text',
    specification: 'Standard chapter structure (Chapters 1 to 5). Headings numbered consistently (Level 1: 14 pt bold; Level 2: 12 pt bold; Level 3: 12 pt italic).',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 13,
    item: 'Table & Figure Labels',
    specification: 'Tables captioned above and left-aligned; Figures captioned below and centered. Sources cited immediately below.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 14,
    item: 'References',
    specification: 'Strictly follows APA referencing style. Placed immediately after Chapter 5 and precedes appendices. Hanging indent 1.27 cm.',
    isCandidateCompliant: true,
  ),
  ThesisFormattingChecklistItem(
    number: 15,
    item: 'Appendices',
    specification: 'Labelled alphabetically/numerically (e.g. Appendix A). Label uppercase and right-aligned; Appendix title centered in title case.',
    isCandidateCompliant: true,
  ),
];

class Pgr12_2SupervisorReport {
  Pgr12_2SupervisorReport({
    required this.id,
    required this.applicationId,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    this.learningCentre,
    this.icPassportNumber,
    this.intake,
    this.currentSemester,
    required this.researchTitle,
    required this.supervisorName,
    required this.supervisorAffiliation,
    this.overallAssessment = '',
    this.problemStatementObjectives = '',
    this.literatureReview = '',
    this.methodology = '',
    this.findingsAndDiscussion = '',
    this.overallPresentation = '',
    this.otherComments = '',
    this.certification = Pgr12_2ReadinessCertification.satisfactoryReady,
    this.isDraft = true,
    this.submittedAt,
    this.digitalSignature,
    this.resubmissionVersion = 1,
    // Viva Submission Evidence Properties
    this.thesisDocumentName = 'Full_Thesis_Dissertation_Draft.pdf',
    this.isThesisSubmitted = true,
    this.turnitinReportName = 'Learning_Centre_Turnitin_Report.pdf',
    this.turnitinSimilarityScore = 18.0,
    this.turnitinGeneratingLearningCentre = 'Learning Centre',
    this.isSupervisorTurnitinConfirmed = false,
    this.formattingChecklistDocumentName = 'Thesis_Formatting_Checklist.pdf',
    this.candidateActualWordCount,
    this.candidateActualPageCount,
    this.isFormattingChecklistCompletedByCandidate = true,
    this.formattingChecklistCandidateSignedAt,
    this.isFormattingChecklistVerifiedBySupervisor = false,
    this.formattingChecklistVerifiedAt,
    this.formattingChecklistVerifiedBy,
    this.isFormattingChecklistOfficeVerified = false,
    this.formattingChecklistOfficeVerifiedAt,
    this.formattingChecklistOfficeVerifiedBy,
    this.formattingChecklistOfficeRemarks,
    List<ThesisFormattingChecklistItem>? formattingChecklistItems,
  }) : formattingChecklistItems = formattingChecklistItems ??
            authoritativeThesisFormattingChecklist.map((it) {
              if (isFormattingChecklistVerifiedBySupervisor) {
                return it.copyWith(supervisorStatus: SupervisorItemVerificationStatus.verified);
              }
              return it;
            }).toList();

  final String id;
  final String applicationId;
  final int resubmissionVersion;
  final String candidateId;
  final String candidateName;
  final String programme;
  final String? learningCentre;
  final String? icPassportNumber;
  final String? intake;
  final String? currentSemester;
  String researchTitle;
  final String supervisorName;
  final String supervisorAffiliation;

  String overallAssessment;
  String problemStatementObjectives;
  String literatureReview;
  String methodology;
  String findingsAndDiscussion;
  String overallPresentation;
  String otherComments;
  Pgr12_2ReadinessCertification certification;
  bool isDraft;
  DateTime? submittedAt;
  String? digitalSignature;

  // Viva Submission Evidence
  String thesisDocumentName;
  bool isThesisSubmitted;
  String turnitinReportName;
  double turnitinSimilarityScore;
  String turnitinGeneratingLearningCentre;
  bool isSupervisorTurnitinConfirmed;
  String formattingChecklistDocumentName;
  int? candidateActualWordCount;
  int? candidateActualPageCount;
  bool isFormattingChecklistCompletedByCandidate;
  DateTime? formattingChecklistCandidateSignedAt;
  bool isFormattingChecklistVerifiedBySupervisor;
  DateTime? formattingChecklistVerifiedAt;
  String? formattingChecklistVerifiedBy;
  bool isFormattingChecklistOfficeVerified;
  DateTime? formattingChecklistOfficeVerifiedAt;
  String? formattingChecklistOfficeVerifiedBy;
  String? formattingChecklistOfficeRemarks;
  List<ThesisFormattingChecklistItem> formattingChecklistItems;

  /// True only if all 15 format checklist items are individually verified by Supervisor
  bool get areAllChecklistItemsVerified =>
      formattingChecklistItems.isNotEmpty &&
      formattingChecklistItems.every((it) => it.isSupervisorVerified);

  /// True if any format checklist item is marked as requiring correction
  bool get hasChecklistItemsRequiringCorrection =>
      formattingChecklistItems.any((it) => it.requiresCorrection);

  /// Check if Turnitin similarity index complies with OUM <=30% threshold
  bool get isTurnitinCompliant => turnitinSimilarityScore <= 30.0;

  /// Returns list of reasons why Certify & Submit is disabled
  List<String> get incompletePrerequisites {
    final List<String> missing = [];
    if (!isThesisSubmitted || thesisDocumentName.trim().isEmpty) {
      missing.add('Full thesis / dissertation must be submitted.');
    }
    if (turnitinReportName.trim().isEmpty) {
      missing.add('Turnitin Similarity Report must be attached.');
    }
    if (!isTurnitinCompliant) {
      missing.add('Turnitin similarity index (${turnitinSimilarityScore.toStringAsFixed(1)}%) exceeds the University 30% threshold.');
    }
    if (!isSupervisorTurnitinConfirmed) {
      missing.add('Supervisor Turnitin similarity review confirmation required.');
    }
    if (!isFormattingChecklistCompletedByCandidate) {
      missing.add('Thesis Formatting Checklist must be completed by candidate.');
    }
    if (!isFormattingChecklistVerifiedBySupervisor || !areAllChecklistItemsVerified) {
      if (hasChecklistItemsRequiringCorrection) {
        missing.add('Thesis Formatting Checklist contains items requiring correction.');
      } else {
        missing.add('Thesis Formatting Checklist must be verified by Supervisor.');
      }
    }
    if (overallAssessment.trim().isEmpty ||
        problemStatementObjectives.trim().isEmpty ||
        literatureReview.trim().isEmpty ||
        methodology.trim().isEmpty ||
        findingsAndDiscussion.trim().isEmpty ||
        overallPresentation.trim().isEmpty ||
        otherComments.trim().isEmpty) {
      missing.add('All 7 qualitative assessment sections in Part B must be completed.');
    }
    return missing;
  }

  /// True only when all 8 Viva prerequisites are fulfilled
  bool get canCertifyAndSubmit => incompletePrerequisites.isEmpty;
}

/// -------------------------------------------------------------
/// 3. PGR11-1 — PROPOSAL ASSESSMENT REPORT (ASSESSOR)
/// -------------------------------------------------------------
enum Pgr11_1AssessmentResult {
  passedWithoutCorrections(
    'Passed without corrections',
    'No corrections required. Case progresses directly to Candidature Confirmation.',
    0,
  ),
  passedWithMinorCorrections(
    'Passed with Minor corrections (up to 3 months)',
    'Make necessary corrections as advised. Approved by supervisor(s) and submitted with PGR11-3 to OUMGC for internal assessor approval.',
    3,
  ),
  passedWithMajorCorrections(
    'Passed with Major corrections (up to 6 months)',
    'Make necessary corrections as advised. Approved by supervisor(s) and submitted with PGR11-3 to OUMGC for internal assessor approval.',
    6,
  ),
  resubmission(
    'Resubmission (within 12 months)',
    'Make necessary corrections within 12 months. Approved by supervisor(s), submitted with PGR11-3 to OUMGC, and candidate must defend resubmitted proposal.',
    12,
  );

  const Pgr11_1AssessmentResult(this.label, this.notes, this.timeframeMonths);
  final String label;
  final String notes;
  final int timeframeMonths;
}

class Pgr11_1AssessorReport {
  Pgr11_1AssessorReport({
    required this.id,
    required this.assessorId,
    required this.assessorName,
    required this.assessorAffiliation,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    required this.learningCentre,
    required this.intake,
    required this.researchTitle,
    this.titleFeedback = '',
    this.introductionBackgroundFeedback = '',
    this.problemStatementObjectivesFeedback = '',
    this.significanceFeedback = '',
    this.operationalDefinitionsFeedback = '',
    this.literatureReviewFeedback = '',
    this.methodologyFeedback = '',
    this.recommendationsForImprovement = '',
    this.result = Pgr11_1AssessmentResult.passedWithMinorCorrections,
    this.isDraft = true,
    this.submittedAt,
    this.isLocked = false,
  });

  final String id;
  final String assessorId;
  final String assessorName;
  final String assessorAffiliation;
  final String candidateId;
  final String candidateName;
  final String programme;
  final String learningCentre;
  final String intake;
  final String researchTitle;

  String titleFeedback;
  String introductionBackgroundFeedback;
  String problemStatementObjectivesFeedback;
  String significanceFeedback;
  String operationalDefinitionsFeedback;
  String literatureReviewFeedback;
  String methodologyFeedback;
  String recommendationsForImprovement;
  Pgr11_1AssessmentResult result;
  bool isDraft;
  DateTime? submittedAt;
  bool isLocked;
}

/// -------------------------------------------------------------
/// 4. PGR11-2 — PROPOSAL DEFENCE CHAIRPERSON REPORT
/// -------------------------------------------------------------
class Pgr11_2ChairpersonReport {
  Pgr11_2ChairpersonReport({
    required this.id,
    required this.chairpersonName,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    required this.originalTitle,
    this.suggestedTitle,
    required this.sessionDate,
    this.sessionVenue = 'GOOGLE MEET',
    this.titleFeedback = '',
    this.backgroundFeedback = '',
    this.problemStatementFeedback = '',
    this.significanceFeedback = '',
    this.literatureReviewFeedback = '',
    this.methodologyFeedback = '',
    this.recommendationsForImprovement = '',
    this.suggestionsForNextPresentation = '',
    this.agreedResult = Pgr11_1AssessmentResult.passedWithMinorCorrections,
    this.endorsingReviewerName,
    this.panelMembers = const [],
    this.isFinalised = true,
    this.submittedAt,
  });

  final String id;
  final String chairpersonName;
  final String candidateId;
  final String candidateName;
  final String programme;
  final String originalTitle;
  String? suggestedTitle;
  final DateTime sessionDate;
  final String sessionVenue;

  String titleFeedback;
  String backgroundFeedback;
  String problemStatementFeedback;
  String significanceFeedback;
  String literatureReviewFeedback;
  String methodologyFeedback;
  String recommendationsForImprovement;
  String suggestionsForNextPresentation;
  Pgr11_1AssessmentResult agreedResult;
  String? endorsingReviewerName;
  List<String> panelMembers;
  bool isFinalised;
  DateTime? submittedAt;
}

/// -------------------------------------------------------------
/// 5. PGR09 — EXAMINER'S REPORT (VIVA)
/// -------------------------------------------------------------
enum Pgr09Recommendation {
  acceptableWithoutCorrections(
    'Thesis is acceptable without any corrections',
    'Excellent',
    0,
  ),
  acceptableWithMinorCorrections(
    'Thesis is acceptable subject to: Minor correction (up to 3 months)',
    'Good',
    3,
  ),
  acceptableWithMajorCorrections(
    'Thesis is acceptable subject to: Major correction (up to 6 months)',
    'Satisfactory',
    6,
  ),
  resubmissionAndReViva(
    'Thesis requires resubmission and re-Viva (within 12 months)',
    'Unsatisfactory',
    12,
  );

  const Pgr09Recommendation(this.label, this.grade, this.timeframeMonths);
  final String label;
  final String grade;
  final int timeframeMonths;
}

class Pgr09ExaminerReport {
  Pgr09ExaminerReport({
    required this.id,
    required this.examinerId,
    required this.examinerName,
    required this.examinerAffiliation,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    required this.thesisTitle,
    this.overallAssessment = '',
    this.problemStatementObjectives = '',
    this.literatureReview = '',
    this.methodology = '',
    this.findingsAndDiscussion = '',
    this.overallPresentation = '',
    this.recommendation = Pgr09Recommendation.acceptableWithMinorCorrections,
    this.isDraft = true,
    this.submittedAt,
    this.isLocked = false,
  });

  final String id;
  final String examinerId;
  final String examinerName;
  final String examinerAffiliation;
  final String candidateId;
  final String candidateName;
  final String programme;
  final String thesisTitle;

  String overallAssessment;
  String problemStatementObjectives;
  String literatureReview;
  String methodology;
  String findingsAndDiscussion;
  String overallPresentation;
  Pgr09Recommendation recommendation;
  bool isDraft;
  DateTime? submittedAt;
  bool isLocked;
}

/// -------------------------------------------------------------
/// 6. PGR09-1 — VIVA VOCE CHAIRPERSON REPORT
/// -------------------------------------------------------------
class Pgr09_1ChairpersonReport {
  Pgr09_1ChairpersonReport({
    required this.id,
    required this.chairpersonName,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    required this.fieldOfStudy,
    required this.cluster,
    required this.originalTitle,
    this.suggestedTitle,
    required this.sessionDate,
    this.sessionVenue = 'GOOGLE MEET',
    this.overallComments = '',
    this.chapter1Feedback = '',
    this.chapter2Feedback = '',
    this.chapter3Feedback = '',
    this.chapter4Feedback = '',
    this.chapter5Feedback = '',
    this.recommendations = '',
    this.agreedRecommendation = Pgr09Recommendation.acceptableWithMinorCorrections,
    this.endorsingReviewerName,
    this.panelMembers = const [],
    this.isFinalised = true,
    this.submittedAt,
  });

  final String id;
  final String chairpersonName;
  final String candidateId;
  final String candidateName;
  final String programme;
  final String fieldOfStudy;
  final String cluster;
  final String originalTitle;
  String? suggestedTitle;
  final DateTime sessionDate;
  final String sessionVenue;

  String overallComments;
  String chapter1Feedback;
  String chapter2Feedback;
  String chapter3Feedback;
  String chapter4Feedback;
  String chapter5Feedback;
  String recommendations;
  Pgr09Recommendation agreedRecommendation;
  String? endorsingReviewerName;
  List<String> panelMembers;
  bool isFinalised;
  DateTime? submittedAt;
}

/// -------------------------------------------------------------
/// 7. RESEARCH ETHICS APPLICATION (Authoritative Reference Model)
/// -------------------------------------------------------------
enum EthicsRiskLevel { minimal, high }
enum EthicsDecision {
  approvedWithMinor('Approved with minor correction [Can proceed to data collection]'),
  notApprovedWithMajor('Not approved with major correction [Revise proposal & seek guidance]');

  const EthicsDecision(this.label);
  final String label;
}

class ResearchEthicsApplicationRecord {
  const ResearchEthicsApplicationRecord({
    required this.id,
    required this.candidateId,
    required this.candidateName,
    required this.projectTitle,
    required this.programme,
    required this.supervisorName,
    this.status = 'Reference Catalogued (Lifecycle Trigger TBC)',
    this.supervisorChecklistCompleted = true,
    this.subjectsProfileRisk = EthicsRiskLevel.minimal,
    this.privacyRisk = EthicsRiskLevel.minimal,
    this.harmRisk = EthicsRiskLevel.minimal,
    this.recDecision = EthicsDecision.approvedWithMinor,
  });

  final String id;
  final String candidateId;
  final String candidateName;
  final String projectTitle;
  final String programme;
  final String supervisorName;
  final String status;
  final bool supervisorChecklistCompleted;
  final EthicsRiskLevel subjectsProfileRisk;
  final EthicsRiskLevel privacyRisk;
  final EthicsRiskLevel harmRisk;
  final EthicsDecision recDecision;
}
