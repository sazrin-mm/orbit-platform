library;

import 'package:flutter/material.dart';
import '../registries/academic_registry.dart';

/// Authoritative canonical data models for Proposal Defence Assessor appointments,
/// annotations, reschedule requests, and suitability reviews.

/// Status of an Assessor Appointment
enum AssessorAppointmentStatus {
  offered,
  acceptedAndActive,
  declined,
  completed,
  cancelled,
  supersededExpertiseMismatch,
  nominatedPendingApproval;

  String get displayName {
    switch (this) {
      case AssessorAppointmentStatus.offered:
        return 'Offered (Pending Acceptance)';
      case AssessorAppointmentStatus.acceptedAndActive:
        return 'Appointment Accepted & Active';
      case AssessorAppointmentStatus.declined:
        return 'Declined';
      case AssessorAppointmentStatus.completed:
        return 'Completed';
      case AssessorAppointmentStatus.cancelled:
        return 'Cancelled';
      case AssessorAppointmentStatus.supersededExpertiseMismatch:
        return 'Superseded — expertise mismatch';
      case AssessorAppointmentStatus.nominatedPendingApproval:
        return 'External Assessor Nomination (Pending PGC/MJPAU Approval)';
    }
  }

  bool get isAcceptedAndActive => this == AssessorAppointmentStatus.acceptedAndActive;
  bool get isPendingResponse => this == AssessorAppointmentStatus.offered;
  bool get isSuperseded => this == AssessorAppointmentStatus.supersededExpertiseMismatch;
  bool get isNomination => this == AssessorAppointmentStatus.nominatedPendingApproval;
}

/// Canonical Assessor Appointment Record
class AssessorAppointment {
  AssessorAppointment({
    required this.appointmentId,
    required this.referenceNumber,
    required this.academicId,
    required this.assessorName,
    required this.assessorFacultyId,
    required this.assessorFacultyName,
    required this.candidateId,
    required this.candidateMatric,
    required this.candidateName,
    required this.programmeId,
    required this.programmeName,
    required this.candidateFacultyId,
    required this.candidateFacultyName,
    required this.role,
    required this.status,
    required this.researchTitle,
    required this.abstractText,
    required this.keywords,
    this.sessionDate,
    this.appointedDate,
    this.acceptedDate,
    this.acceptedAuditText,
    this.acceptanceDeadline,
    this.declinedDate,
    this.declinedReason,
    this.supersededDate,
    this.supersededReason,
    this.paymentEligibilityStatus = 'Pending Session & Report',
    this.isPgr11ReportSubmitted = false,
    this.pgr11Score,
    this.pgr11Verdict,
    this.pgr11SubmittedAt,
    this.hasUploadedProposal = false,
    this.uploadedProposalFileName,
    this.uploadedProposalDate,
    this.meetingUrl = 'https://meet.google.com/oum-prop-def',
    this.sessionTime = '10:00 AM - 12:00 PM',
    this.venue = 'Online via Google Meet',
    this.appointmentLetterPublishedAt,
    this.reportDueAt,
    this.letterVersion = 1,
    this.replacementWorkflowId,
    this.replacementWorkflowStatus = 'None',
    this.honorariumAmount = 300.0,
    this.sourceTemplateId = 'OUMGC-TPL-EXT-ASSESSOR-DOCX-2026',
    this.supervisorName = 'Prof. Dr. Ahmad Zaidi',
    bool? isCanonicallyVerified,
  }) : _isCanonicallyVerifiedExplicit = isCanonicallyVerified;

  final String appointmentId;
  final String referenceNumber;
  final String academicId;
  String get assessorId => academicId;
  final String assessorName;
  final String assessorFacultyId;
  final String assessorFacultyName;
  final String candidateId;
  final String candidateMatric;
  final String candidateName;
  final String programmeId;
  final String programmeName;
  final String candidateFacultyId;
  final String candidateFacultyName;
  final String role; // 'Internal Assessor' or 'External Assessor'
  AssessorAppointmentStatus status;
  final String researchTitle;
  final String abstractText;
  final List<String> keywords;
  DateTime? sessionDate;
  DateTime? appointedDate;
  DateTime? acceptedDate;
  String? acceptedAuditText;
  DateTime? acceptanceDeadline;
  DateTime? declinedDate;
  String? declinedReason;
  DateTime? supersededDate;
  String? supersededReason;
  String paymentEligibilityStatus;
  bool isPgr11ReportSubmitted;
  double? pgr11Score;
  String? pgr11Verdict;
  DateTime? pgr11SubmittedAt;
  bool hasUploadedProposal;
  String? uploadedProposalFileName;
  DateTime? uploadedProposalDate;
  String? meetingUrl;
  String sessionTime;
  String venue;
  DateTime? appointmentLetterPublishedAt;
  DateTime? reportDueAt;
  int letterVersion;
  String? replacementWorkflowId;
  String? replacementWorkflowStatus;
  double honorariumAmount;
  final String sourceTemplateId;
  final String supervisorName;
  final List<DateTime> previousSessionDates = [];
  bool? _isCanonicallyVerifiedExplicit;
  set isCanonicallyVerified(bool? val) => _isCanonicallyVerifiedExplicit = val;

  bool get isNomination => status == AssessorAppointmentStatus.nominatedPendingApproval;
  String get appointmentLetterVersion => 'v1.${letterVersion - 1}';
  bool get isCanonicallyVerified =>
      _isCanonicallyVerifiedExplicit ?? (AcademicRegistry.getById(academicId) != null);
  bool get pendingAdministrativeConfirmation => !isCanonicallyVerified;

  bool get isInternalAssessor => role.toLowerCase().contains('internal');
  bool get isExternalAssessor => role.toLowerCase().contains('external');
  bool get isExaminer => role.toLowerCase().contains('examiner');

  void acceptAppointment({required String actorName, required String actorId}) {
    status = AssessorAppointmentStatus.acceptedAndActive;
    acceptedDate = DateTime.now();
    acceptedAuditText =
        'Accepted via ORBIT Academic Portal by $actorName ($actorId) on ${acceptedDate!.toIso8601String().substring(0, 16)}';
    if (!isInternalAssessor && status == AssessorAppointmentStatus.acceptedAndActive) {
      if (pendingAdministrativeConfirmation) {
        paymentEligibilityStatus = 'Ineligible — Pending Administrative Confirmation';
      } else {
        paymentEligibilityStatus = 'Pending Session & Report';
      }
    }
  }

  void declineAppointment({String reason = 'Assessor schedule conflict'}) {
    status = AssessorAppointmentStatus.declined;
    declinedDate = DateTime.now();
    declinedReason = reason;
    paymentEligibilityStatus = 'Ineligible — Declined';
    replacementWorkflowStatus = 'Replacement Nominee Workflow Initiated';
    replacementWorkflowId = 'RPL-${DateTime.now().millisecondsSinceEpoch}';
  }

  void supersede({required String reason}) {
    status = AssessorAppointmentStatus.supersededExpertiseMismatch;
    supersededDate = DateTime.now();
    supersededReason = reason;
    paymentEligibilityStatus = 'Ineligible — Superseded';
  }
}

/// Canonical Proposal Structure for Candidate Proposal Manuscripts
enum ProposalSectionType {
  substantiveChapter,
  references,
  appendices,
}

class ProposalDocumentSection {
  const ProposalDocumentSection({
    this.chapterNumber,
    required this.title,
    required this.startPage,
    required this.endPage,
    required this.type,
  });

  final int? chapterNumber;
  final String title;
  final int startPage;
  final int endPage;
  final ProposalSectionType type;

  String get displayTitle {
    switch (type) {
      case ProposalSectionType.substantiveChapter:
        return 'Chapter ${chapterNumber ?? 1}: $title';
      case ProposalSectionType.references:
        return 'References ($title)';
      case ProposalSectionType.appendices:
        return 'Appendices ($title)';
    }
  }

  String get pageRange => 'Pages $startPage – $endPage';

  bool get isSubstantiveChapter => type == ProposalSectionType.substantiveChapter;
}

/// Assessor Annotation Layer (original PDF/Word remains immutable)
enum AnnotationType {
  highlight,
  underline,
  strikethrough,
  stickyComment,
  textComment,
  freehandMarker;

  static const AnnotationType comment = AnnotationType.textComment;

  String get label {
    switch (this) {
      case AnnotationType.highlight:
        return 'Highlight';
      case AnnotationType.underline:
        return 'Underline';
      case AnnotationType.strikethrough:
        return 'Strikethrough';
      case AnnotationType.stickyComment:
        return 'Sticky Comment';
      case AnnotationType.textComment:
        return 'Text Comment';
      case AnnotationType.freehandMarker:
        return 'Marker';
    }
  }

  IconData get icon {
    switch (this) {
      case AnnotationType.highlight:
        return Icons.highlight_rounded;
      case AnnotationType.underline:
        return Icons.format_underlined_rounded;
      case AnnotationType.strikethrough:
        return Icons.format_strikethrough_rounded;
      case AnnotationType.stickyComment:
        return Icons.comment_rounded;
      case AnnotationType.textComment:
        return Icons.notes_rounded;
      case AnnotationType.freehandMarker:
        return Icons.draw_rounded;
    }
  }
}

class AssessorAnnotation {
  AssessorAnnotation({
    required this.id,
    required this.documentId,
    required this.pageNumber,
    required this.type,
    required this.content,
    this.selectedText,
    required this.authorName,
    required this.authorId,
    required this.createdAt,
    this.xPercent = 0.5,
    this.yPercent = 0.5,
    this.isResolved = false,
    this.colorHex = '#FDE047', // Yellow default
  });

  final String id;
  final String documentId;
  final int pageNumber;
  final AnnotationType type;
  String content;
  String? selectedText;
  final String authorName;
  final String authorId;
  final DateTime createdAt;
  final double xPercent;
  final double yPercent;
  bool isResolved;
  String colorHex;

  Map<String, dynamic> toJson() => {
        'id': id,
        'documentId': documentId,
        'pageNumber': pageNumber,
        'type': type.name,
        'content': content,
        'selectedText': selectedText,
        'authorName': authorName,
        'authorId': authorId,
        'createdAt': createdAt.toIso8601String(),
        'xPercent': xPercent,
        'yPercent': yPercent,
        'isResolved': isResolved,
        'colorHex': colorHex,
      };

  factory AssessorAnnotation.fromJson(Map<String, dynamic> json) {
    AnnotationType type = AnnotationType.highlight;
    final typeStr = json['type'] as String?;
    for (final t in AnnotationType.values) {
      if (t.name == typeStr) {
        type = t;
        break;
      }
    }
    return AssessorAnnotation(
      id: json['id'] as String? ?? 'ANN-${DateTime.now().millisecondsSinceEpoch}',
      documentId: json['documentId'] as String? ?? '',
      pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 1,
      type: type,
      content: json['content'] as String? ?? '',
      selectedText: json['selectedText'] as String?,
      authorName: json['authorName'] as String? ?? '',
      authorId: json['authorId'] as String? ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      xPercent: (json['xPercent'] as num?)?.toDouble() ?? 0.5,
      yPercent: (json['yPercent'] as num?)?.toDouble() ?? 0.5,
      isResolved: json['isResolved'] as bool? ?? false,
      colorHex: json['colorHex'] as String? ?? '#FDE047',
    );
  }
}

/// Versioned Saved Review Package for Assessor Workspace
class AssessorReviewPackage {
  AssessorReviewPackage({
    required this.packageId,
    required this.versionTag,
    required this.originalFileRef,
    required this.annotations,
    required this.savedAt,
    required this.authorName,
  });

  final String packageId;
  final String versionTag;
  final String originalFileRef;
  final List<AssessorAnnotation> annotations;
  final DateTime savedAt;
  final String authorName;
}

/// Proposal Defence Rescheduling Request Model
enum RescheduleStatus {
  submitted,
  underReview,
  confirmed,
  rejected;

  String get displayName {
    switch (this) {
      case RescheduleStatus.submitted:
        return 'Reschedule Request Submitted';
      case RescheduleStatus.underReview:
        return 'Under OUMGC Review';
      case RescheduleStatus.confirmed:
        return 'Confirmed Official Schedule';
      case RescheduleStatus.rejected:
        return 'Request Clarification / Rejected';
    }
  }
}

class ProposedRescheduleOption {
  const ProposedRescheduleOption({
    required this.optionNumber,
    required this.proposedDate,
    required this.timeSlot,
  });

  final int optionNumber;
  final DateTime proposedDate;
  final String timeSlot;
}

class DefenceRescheduleRequest {
  DefenceRescheduleRequest({
    required this.requestId,
    required this.appointmentId,
    required this.candidateId,
    required this.requestedByAcademicId,
    required this.requestedByAcademicName,
    required this.reason,
    required this.proposedOptions,
    this.assessorNote,
    required this.submittedAt,
    this.status = RescheduleStatus.submitted,
    this.confirmedOptionIndex,
    this.confirmedScheduleDate,
    this.adminDecisionNote,
    this.decisionTimestamp,
  });

  final String requestId;
  final String appointmentId;
  final String candidateId;
  final String requestedByAcademicId;
  final String requestedByAcademicName;
  final String reason;
  final List<ProposedRescheduleOption> proposedOptions;
  final String? assessorNote;
  final DateTime submittedAt;
  RescheduleStatus status;
  int? confirmedOptionIndex;
  DateTime? confirmedScheduleDate;
  String? adminDecisionNote;
  DateTime? decisionTimestamp;

  void confirmSchedule({
    required int optionIndex,
    required DateTime confirmedDate,
    required String adminNote,
  }) {
    status = RescheduleStatus.confirmed;
    confirmedOptionIndex = optionIndex;
    confirmedScheduleDate = confirmedDate;
    adminDecisionNote = adminNote;
    decisionTimestamp = DateTime.now();
  }
}

/// Assessor Suitability & Expertise Alignment Models
enum AssessorSuitabilityOutcome {
  suitable('Suitable', 'Direct expertise match. May proceed for appointment.'),
  requiresAdministrativeReview(
    'Requires Administrative Review',
    'Possible multidisciplinary match or faculty divergence. Requires OUMGC confirmation.',
  ),
  notSuitable('Not Suitable', 'Expertise or governance requirement is not met.');

  const AssessorSuitabilityOutcome(this.title, this.description);
  final String title;
  final String description;
}

class AssessorSuitabilityReviewRecord {
  AssessorSuitabilityReviewRecord({
    required this.candidateName,
    required this.candidateMatric,
    required this.candidateProgramme,
    required this.candidateProgrammeFaculty,
    required this.researchTitle,
    required this.researchKeywords,
    required this.assessorName,
    required this.assessorAcademicId,
    required this.assessorFaculty,
    required this.assessorExpertiseAreas,
    required this.isDoctoralEligible,
    required this.isExternalAndIndependent,
    required this.hasConflictOfInterest,
    required this.outcome,
    required this.governanceNote,
    this.adminDecision,
    this.decisionReason,
    this.auditedAt,
  });

  final String candidateName;
  final String candidateMatric;
  final String candidateProgramme;
  final String candidateProgrammeFaculty;
  final String researchTitle;
  final List<String> researchKeywords;
  final String assessorName;
  final String assessorAcademicId;
  final String assessorFaculty;
  final List<String> assessorExpertiseAreas;
  final bool isDoctoralEligible;
  final bool isExternalAndIndependent;
  final bool hasConflictOfInterest;
  AssessorSuitabilityOutcome outcome;
  final String governanceNote;
  String? adminDecision;
  String? decisionReason;
  DateTime? auditedAt;
}

/// Proposal Defence Session Status
enum DefenceSessionStatus {
  blockedPendingGovernance('Schedule Blocked — Pending Governance Endorsement & Panel Readiness'),
  scheduled('Schedule Confirmed & Active'),
  conducted('Session Conducted & Completed'),
  cancelled('Session Cancelled');

  const DefenceSessionStatus(this.displayName);
  final String displayName;
}

/// Simulated Session Invitation
class SessionInvitation {
  SessionInvitation({
    required this.invitationId,
    required this.recipientName,
    required this.recipientRole,
    required this.email,
    required this.sentAt,
    this.status = 'Dispatched / Invited',
    this.attendanceConfirmed = false,
  });

  final String invitationId;
  final String recipientName;
  final String recipientRole;
  final String email;
  final DateTime sentAt;
  String status;
  bool attendanceConfirmed;
}

/// Canonical Proposal Defence Session Record
class ProposalDefenceSessionRecord {
  ProposalDefenceSessionRecord({
    required this.sessionId,
    required this.candidateId,
    required this.candidateName,
    required this.candidateMatric,
    required this.programmeName,
    required this.researchTitle,
    required this.sessionDate,
    this.sessionTime = '10:00 AM - 12:00 PM',
    this.venue = 'Online via Google Meet',
    required this.meetingUrl,
    required this.chairpersonAcademicId,
    required this.chairpersonName,
    required this.internalAssessorId,
    required this.internalAssessorName,
    required this.externalAssessorId,
    required this.externalAssessorName,
    required this.mainSupervisorName,
    this.coSupervisorName,
    required this.invitations,
    this.status = DefenceSessionStatus.scheduled,
    this.isPdVerified = true,
    this.isPgcEndorsed = true,
    this.isMjpauEndorsed = true,
    this.hasOumgcSchedulingAuthority = true,
    this.isPanelComplete = true,
    this.conductedAt,
    this.chairpersonReportPgr11_2,
    this.consolidatedOutcome,
  });

  final String sessionId;
  final String candidateId;
  final String candidateName;
  final String candidateMatric;
  final String programmeName;
  final String researchTitle;
  DateTime sessionDate;
  String sessionTime;
  String venue;
  final String meetingUrl;
  final String chairpersonAcademicId;
  final String chairpersonName;
  final String internalAssessorId;
  final String internalAssessorName;
  final String externalAssessorId;
  final String externalAssessorName;
  final String mainSupervisorName;
  final String? coSupervisorName;
  final List<SessionInvitation> invitations;
  DefenceSessionStatus status;
  bool isPdVerified;
  bool isPgcEndorsed;
  bool isMjpauEndorsed;
  bool hasOumgcSchedulingAuthority;
  bool isPanelComplete;
  DateTime? conductedAt;
  String? chairpersonReportPgr11_2;
  String? consolidatedOutcome;

  bool get isConducted => status == DefenceSessionStatus.conducted;
}

/// Statuses for External Academic Pool & Assessor Nomination Workflow
enum ExternalAcademicPoolStatus {
  nomineeIdentified('Nominee Identified'),
  contactInformationPending('Contact Information Pending'),
  preliminaryInvitationSent('Preliminary Invitation Sent'),
  profileIncomplete('Profile Incomplete'),
  willingToBeConsidered('Willing to be Considered'),
  suitabilityUnderReview('Suitability Under Review'),
  programmeDirectorVerified('Programme Director Verified'),
  pgcEndorsed('PGC Endorsed'),
  mjpauEndorsed('MJPAU Endorsed'),
  officialAppointmentOffered('Official Appointment Offered'),
  accepted('Accepted'),
  declined('Declined'),
  replaced('Replaced'),
  availableForFutureConsideration('Available for Future Consideration');

  const ExternalAcademicPoolStatus(this.displayName);
  final String displayName;
}

/// Nomination Record for PGR12-1 Proposal Defence Assessor
class ProposalDefenceAssessorNomination {
  ProposalDefenceAssessorNomination({
    required this.nominationId,
    required this.candidateId,
    required this.candidateName,
    required this.candidateMatric,
    required this.programmeName,
    required this.researchTitle,
    required this.supervisorId,
    required this.supervisorName,
    required this.proposedAssessorName,
    required this.assessorType,
    required this.nominationRationale,
    this.academicTitle,
    this.institution,
    this.qualification,
    this.email,
    this.expertise,
    this.researchArea,
    this.professionalProfileLink,
    this.cvFileName,
    this.phone,
    this.remarks,
    this.poolStatus = ExternalAcademicPoolStatus.nomineeIdentified,
    this.oumgcFollowUpTask,
    this.hasPreliminaryInvitationSent = false,
    this.preliminaryInvitationContent,
    this.preliminaryWillingness,
    this.isExistingOrbitAccount = false,
    this.secureRegistrationToken,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String nominationId;
  final String candidateId;
  final String candidateName;
  final String candidateMatric;
  final String programmeName;
  final String researchTitle;
  final String supervisorId;
  final String supervisorName;
  final String proposedAssessorName;
  final String assessorType; // 'Internal Assessor' or 'External Assessor'
  final String nominationRationale;
  String? academicTitle;
  String? institution;
  String? qualification;
  String? email;
  String? expertise;
  String? researchArea;
  String? professionalProfileLink;
  String? cvFileName;
  String? phone;
  String? remarks;
  ExternalAcademicPoolStatus poolStatus;
  String? oumgcFollowUpTask;
  bool hasPreliminaryInvitationSent;
  String? preliminaryInvitationContent;
  bool? preliminaryWillingness;
  bool isExistingOrbitAccount;
  String? secureRegistrationToken;
  final DateTime createdAt;

  bool get isEmailAvailable => email != null && email!.trim().isNotEmpty;
  bool get isCvAvailable => cvFileName != null && cvFileName!.trim().isNotEmpty;
  bool get isReadyForGovernanceReview =>
      isEmailAvailable && isCvAvailable && oumgcFollowUpTask == null;
}

/// External Academic Pool Entry for Authorised Future Consideration
class ExternalAcademicPoolEntry {
  ExternalAcademicPoolEntry({
    required this.poolId,
    required this.fullName,
    this.academicTitle,
    required this.institution,
    required this.expertise,
    this.researchArea,
    this.status = ExternalAcademicPoolStatus.availableForFutureConsideration,
    required this.consentGivenAt,
    this.profileVersion = '1.0',
    List<String>? auditHistory,
  }) : auditHistory = auditHistory ?? [];

  final String poolId;
  final String fullName;
  final String? academicTitle;
  final String institution;
  final String expertise;
  final String? researchArea;
  ExternalAcademicPoolStatus status;
  final DateTime consentGivenAt;
  final String profileVersion;
  final List<String> auditHistory;
}

