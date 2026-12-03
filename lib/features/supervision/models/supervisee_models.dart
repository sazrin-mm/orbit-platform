import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../applications/models/application_models.dart';
import 'academic_profile_models.dart';

/// Relationship status between Supervisor and Supervisee
enum SupervisionRelationshipStatus {
  active('Active Supervisee', OrbitBadgeVariant.success),
  pendingAction('Pending Supervisor Action', OrbitBadgeVariant.warning),
  inCorrection('In Correction Stage', OrbitBadgeVariant.primary),
  completed('Completed / Graduated', OrbitBadgeVariant.neutral),
  ended('Transferred / Ended', OrbitBadgeVariant.critical);

  const SupervisionRelationshipStatus(this.label, this.badgeVariant);
  final String label;
  final OrbitBadgeVariant badgeVariant;
}

/// Correction stage type (Proposal Defence vs Viva Voce)
enum CorrectionStageType {
  proposalDefenceMinor('Proposal Defence (Minor Correction — 3 Months)', 'PGR11-3', 3),
  proposalDefenceMajor('Proposal Defence (Major Correction — 6 Months)', 'PGR11-3', 6),
  vivaVoceMinor('Viva Voce (Minor Correction — 3 Months)', 'PGR09-2', 3),
  vivaVoceMajor('Viva Voce (Major Correction — 6 Months)', 'PGR09-2', 6);

  const CorrectionStageType(this.label, this.formCode, this.deadlineMonths);
  final String label;
  final String formCode;
  final int deadlineMonths;
}

/// Reviewer compliance status for correction items
enum ReviewerComplianceStatus {
  complied('Complied', OrbitBadgeVariant.success),
  notComplied('Not Complied', OrbitBadgeVariant.critical),
  pendingReview('Pending Review', OrbitBadgeVariant.warning);

  const ReviewerComplianceStatus(this.label, this.badgeVariant);
  final String label;
  final OrbitBadgeVariant badgeVariant;
}

/// Traceable individual correction item for PGR11-3 and PGR09-2
class CorrectionItem {
  CorrectionItem({
    required this.id,
    required this.itemNumber,
    required this.sourceFeedback,
    this.sourceAssessorOrExaminerName,
    this.sectionOrTopic,
    this.candidateAmendment = '',
    this.pageNumber = '',
    this.supervisorComment = '',
    this.isSupervisorVerified = false,
    this.reviewerCompliance = ReviewerComplianceStatus.pendingReview,
    this.reviewerRemarks = '',
  });

  final String id;
  final int itemNumber;
  final String sourceFeedback;
  final String? sourceAssessorOrExaminerName;
  final String? sectionOrTopic;
  String candidateAmendment;
  String pageNumber;
  String supervisorComment;
  bool isSupervisorVerified;
  ReviewerComplianceStatus reviewerCompliance;
  String reviewerRemarks;

  CorrectionItem copyWith({
    String? id,
    int? itemNumber,
    String? sourceFeedback,
    String? sourceAssessorOrExaminerName,
    String? sectionOrTopic,
    String? candidateAmendment,
    String? pageNumber,
    String? supervisorComment,
    bool? isSupervisorVerified,
    ReviewerComplianceStatus? reviewerCompliance,
    String? reviewerRemarks,
  }) {
    return CorrectionItem(
      id: id ?? this.id,
      itemNumber: itemNumber ?? this.itemNumber,
      sourceFeedback: sourceFeedback ?? this.sourceFeedback,
      sourceAssessorOrExaminerName: sourceAssessorOrExaminerName ?? this.sourceAssessorOrExaminerName,
      sectionOrTopic: sectionOrTopic ?? this.sectionOrTopic,
      candidateAmendment: candidateAmendment ?? this.candidateAmendment,
      pageNumber: pageNumber ?? this.pageNumber,
      supervisorComment: supervisorComment ?? this.supervisorComment,
      isSupervisorVerified: isSupervisorVerified ?? this.isSupervisorVerified,
      reviewerCompliance: reviewerCompliance ?? this.reviewerCompliance,
      reviewerRemarks: reviewerRemarks ?? this.reviewerRemarks,
    );
  }
}

/// Separate Correction Progress tracking for Proposal Defence (PGR11-3) and Viva Voce (PGR09-2)
class CorrectionProgressRecord {
  const CorrectionProgressRecord({
    required this.candidateId,
    required this.correctionType,
    required this.outcomeRecordedDate,
    required this.submissionDeadline,
    required this.correctionReportTitle,
    required this.completionPercentage,
    required this.isAmendedProposalUploaded,
    required this.isReviewerEndorsed,
    required this.isSupervisorVerified,
    this.panelRemarks,
    this.supervisorComments,
    this.items = const [],
    this.lastUpdated,
  });

  final String candidateId;
  final CorrectionStageType correctionType;
  final DateTime outcomeRecordedDate;
  final DateTime submissionDeadline;
  final String correctionReportTitle;
  final double completionPercentage; // 0.0 to 100.0
  final bool isAmendedProposalUploaded;
  final bool isReviewerEndorsed;
  final bool isSupervisorVerified;
  final String? panelRemarks;
  final String? supervisorComments;
  final List<CorrectionItem> items;
  final DateTime? lastUpdated;

  int get remainingDays => submissionDeadline.difference(DateTime.now()).inDays;
  bool get isOverdue => remainingDays < 0;

  CorrectionProgressRecord copyWith({
    String? candidateId,
    CorrectionStageType? correctionType,
    DateTime? outcomeRecordedDate,
    DateTime? submissionDeadline,
    String? correctionReportTitle,
    double? completionPercentage,
    bool? isAmendedProposalUploaded,
    bool? isReviewerEndorsed,
    bool? isSupervisorVerified,
    String? panelRemarks,
    String? supervisorComments,
    List<CorrectionItem>? items,
    DateTime? lastUpdated,
  }) {
    return CorrectionProgressRecord(
      candidateId: candidateId ?? this.candidateId,
      correctionType: correctionType ?? this.correctionType,
      outcomeRecordedDate: outcomeRecordedDate ?? this.outcomeRecordedDate,
      submissionDeadline: submissionDeadline ?? this.submissionDeadline,
      correctionReportTitle: correctionReportTitle ?? this.correctionReportTitle,
      completionPercentage: completionPercentage ?? this.completionPercentage,
      isAmendedProposalUploaded: isAmendedProposalUploaded ?? this.isAmendedProposalUploaded,
      isReviewerEndorsed: isReviewerEndorsed ?? this.isReviewerEndorsed,
      isSupervisorVerified: isSupervisorVerified ?? this.isSupervisorVerified,
      panelRemarks: panelRemarks ?? this.panelRemarks,
      supervisorComments: supervisorComments ?? this.supervisorComments,
      items: items ?? this.items,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// Progress verification status for 4-component PGR03 progress
enum ProgressVerificationStatus {
  candidateDraft('Candidate Draft', OrbitBadgeVariant.neutral),
  submittedForVerification('Submitted for Verification', OrbitBadgeVariant.warning),
  verified('Supervisor Verified & Certified', OrbitBadgeVariant.success),
  returnedForCorrection('Returned for Correction', OrbitBadgeVariant.critical);

  const ProgressVerificationStatus(this.label, this.badgeVariant);
  final String label;
  final OrbitBadgeVariant badgeVariant;
}

/// 4-component supervisor progress verification record
class ProgressVerificationRecord {
  const ProgressVerificationRecord({
    required this.candidateId,
    required this.semester,
    required this.chapter1CandidatePercent,
    required this.chapter2CandidatePercent,
    required this.chapter3CandidatePercent,
    required this.formattingCandidatePercent,
    required this.chapter1SupervisorPercent,
    required this.chapter2SupervisorPercent,
    required this.chapter3SupervisorPercent,
    required this.formattingSupervisorPercent,
    required this.candidateNote,
    required this.verificationStatus,
    this.supervisorComment,
    this.returnReason,
    this.verifiedBy,
    this.verifiedAt,
    this.submittedAt,
    this.version = 1,
  });

  final String candidateId;
  final String semester;
  final double chapter1CandidatePercent;
  final double chapter2CandidatePercent;
  final double chapter3CandidatePercent;
  final double formattingCandidatePercent;

  final double chapter1SupervisorPercent;
  final double chapter2SupervisorPercent;
  final double chapter3SupervisorPercent;
  final double formattingSupervisorPercent;

  final String candidateNote;
  final ProgressVerificationStatus verificationStatus;
  final String? supervisorComment;
  final String? returnReason;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final DateTime? submittedAt;
  final int version;

  /// Derived 30/30/30/10 overall percentage reported by candidate
  double get overallCandidatePercent =>
      (chapter1CandidatePercent * 0.30) +
      (chapter2CandidatePercent * 0.30) +
      (chapter3CandidatePercent * 0.30) +
      (formattingCandidatePercent * 0.10);

  /// Derived 30/30/30/10 overall percentage certified by supervisor
  double get overallSupervisorPercent =>
      (chapter1SupervisorPercent * 0.30) +
      (chapter2SupervisorPercent * 0.30) +
      (chapter3SupervisorPercent * 0.30) +
      (formattingSupervisorPercent * 0.10);
}

/// Supervision Meeting model (candidate-requested & supervisor-created)
class SupervisionMeeting {
  const SupervisionMeeting({
    required this.id,
    required this.candidateId,
    required this.candidateName,
    required this.supervisorName,
    required this.title,
    required this.agenda,
    required this.scheduledDate,
    required this.status, // 'Scheduled', 'Requested', 'Completed', 'Rescheduled', 'Cancelled'
    required this.isOnline,
    this.meetingUrl = 'https://meet.google.com/oum-orbit-sup-session',
    this.venue = 'CGS Faculty Consultation Room 3',
    this.minutes,
    this.actionItems = const [],
    this.nextMilestoneTarget,
    this.completedAt,
    this.requestedBy = 'Candidate',
  });

  final String id;
  final String candidateId;
  final String candidateName;
  final String supervisorName;
  final String title;
  final String agenda;
  final DateTime scheduledDate;
  final String status;
  final bool isOnline;
  final String meetingUrl;
  final String venue;
  final String? minutes;
  final List<String> actionItems;
  final String? nextMilestoneTarget;
  final DateTime? completedAt;
  final String requestedBy;

  DateTime get dateTime => scheduledDate;
  String get format => isOnline ? 'Online (MS Teams / GMeet)' : 'Face-to-Face ($venue)';
  String? get locationOrLink => isOnline ? meetingUrl : venue;

  OrbitBadgeVariant get badgeVariant {
    switch (status.toLowerCase()) {
      case 'completed':
        return OrbitBadgeVariant.success;
      case 'scheduled':
        return OrbitBadgeVariant.primary;
      case 'requested':
        return OrbitBadgeVariant.warning;
      case 'rescheduled':
        return OrbitBadgeVariant.info;
      case 'cancelled':
        return OrbitBadgeVariant.critical;
      default:
        return OrbitBadgeVariant.neutral;
    }
  }

  SupervisionMeeting copyWith({
    String? id,
    String? candidateId,
    String? candidateName,
    String? supervisorName,
    String? title,
    String? agenda,
    DateTime? scheduledDate,
    String? status,
    bool? isOnline,
    String? meetingUrl,
    String? venue,
    String? minutes,
    List<String>? actionItems,
    String? nextMilestoneTarget,
    DateTime? completedAt,
    String? requestedBy,
  }) {
    return SupervisionMeeting(
      id: id ?? this.id,
      candidateId: candidateId ?? this.candidateId,
      candidateName: candidateName ?? this.candidateName,
      supervisorName: supervisorName ?? this.supervisorName,
      title: title ?? this.title,
      agenda: agenda ?? this.agenda,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      status: status ?? this.status,
      isOnline: isOnline ?? this.isOnline,
      meetingUrl: meetingUrl ?? this.meetingUrl,
      venue: venue ?? this.venue,
      minutes: minutes ?? this.minutes,
      actionItems: actionItems ?? this.actionItems,
      nextMilestoneTarget: nextMilestoneTarget ?? this.nextMilestoneTarget,
      completedAt: completedAt ?? this.completedAt,
      requestedBy: requestedBy ?? this.requestedBy,
    );
  }
}

/// Dynamic Supervisee record in supervisor docket
class DynamicSuperviseeRecord {
  const DynamicSuperviseeRecord({
    required this.name,
    required this.candidateId,
    required this.programme,
    required this.faculty,
    required this.intake,
    required this.researchTitle,
    required this.currentStage,
    required this.relationshipStatus,
    required this.isMainSupervisor,
    required this.supervisors,
    this.activeApplicationId,
    this.activeApplicationType,
    this.pendingActionDescription,
    this.latestProgressPercent = 0.0,
    this.latestProgressStatus = 'Candidate Reported',
    this.upcomingMeeting,
    this.correctionProgress,
    this.outstandingGovernanceGate,
  });

  final String name;
  final String candidateId;
  final String programme;
  final String faculty;
  final String intake;
  final String researchTitle;
  final String currentStage;
  final SupervisionRelationshipStatus relationshipStatus;
  final bool isMainSupervisor;
  final List<AcademicSupervisor> supervisors;
  final String? activeApplicationId;
  final ApplicationType? activeApplicationType;
  final String? pendingActionDescription;
  final double latestProgressPercent;
  final String latestProgressStatus;
  final SupervisionMeeting? upcomingMeeting;
  final CorrectionProgressRecord? correctionProgress;
  final String? outstandingGovernanceGate;

  String get statusLabel => relationshipStatus.label;
  OrbitBadgeVariant get statusVariant => relationshipStatus.badgeVariant;
}

/// Academic milestone stages for honorarium claims
enum AcademicMilestoneStage {
  doctoralSupervision('Doctoral Supervision (Phase 1 Post-PD & Phase 2 Post-Viva)'),
  proposalDefenceSupervisor('Proposal Defence — Supervisor Endorsement / Correction Verification'),
  vivaVoceSupervisor('Viva Voce — Supervisor Thesis Endorsement / Correction Verification'),
  proposalDefenceAssessor('Proposal Defence — External / Internal Assessor'),
  vivaVoceExaminer('Viva Voce — External / Internal Examiner');

  const AcademicMilestoneStage(this.label);
  final String label;
}

/// Detailed milestone component status within a candidature-level supervisor payment record.
class SupervisorPaymentPhaseComponent {
  const SupervisorPaymentPhaseComponent({
    required this.phaseName, // 'Phase 1 (Post-PD)' or 'Phase 2 (Post-Viva)'
    required this.configuredAmount,
    required this.requiredMilestoneDescription,
    this.workflowStatus = SupervisorPaymentWorkflowStatus.notInitiated,
    this.academicCompletedDate,
    this.oumgcProcessedDate,
    this.facultyEndorsedDate,
    this.directorApprovedDate,
    this.financeSubmittedDate,
    this.paymentDate,
    this.financeReference,
    this.paymentVoucherNumber,
    this.statusHistory = const [],
  });

  final String phaseName;
  final double configuredAmount;
  final String requiredMilestoneDescription;
  final SupervisorPaymentWorkflowStatus workflowStatus;
  final DateTime? academicCompletedDate;
  final DateTime? oumgcProcessedDate;
  final DateTime? facultyEndorsedDate;
  final DateTime? directorApprovedDate;
  final DateTime? financeSubmittedDate;
  final DateTime? paymentDate;
  final String? financeReference;
  final String? paymentVoucherNumber;
  final List<PaymentStatusTransitionAudit> statusHistory;

  bool get isReady => workflowStatus != SupervisorPaymentWorkflowStatus.notInitiated;
  bool get isCompleted => academicCompletedDate != null;
  bool get isPaid => workflowStatus == SupervisorPaymentWorkflowStatus.paid;

  SupervisorPaymentPhaseComponent copyWith({
    String? phaseName,
    double? configuredAmount,
    String? requiredMilestoneDescription,
    SupervisorPaymentWorkflowStatus? workflowStatus,
    DateTime? academicCompletedDate,
    DateTime? oumgcProcessedDate,
    DateTime? facultyEndorsedDate,
    DateTime? directorApprovedDate,
    DateTime? financeSubmittedDate,
    DateTime? paymentDate,
    String? financeReference,
    String? paymentVoucherNumber,
    List<PaymentStatusTransitionAudit>? statusHistory,
  }) {
    return SupervisorPaymentPhaseComponent(
      phaseName: phaseName ?? this.phaseName,
      configuredAmount: configuredAmount ?? this.configuredAmount,
      requiredMilestoneDescription: requiredMilestoneDescription ?? this.requiredMilestoneDescription,
      workflowStatus: workflowStatus ?? this.workflowStatus,
      academicCompletedDate: academicCompletedDate ?? this.academicCompletedDate,
      oumgcProcessedDate: oumgcProcessedDate ?? this.oumgcProcessedDate,
      facultyEndorsedDate: facultyEndorsedDate ?? this.facultyEndorsedDate,
      directorApprovedDate: directorApprovedDate ?? this.directorApprovedDate,
      financeSubmittedDate: financeSubmittedDate ?? this.financeSubmittedDate,
      paymentDate: paymentDate ?? this.paymentDate,
      financeReference: financeReference ?? this.financeReference,
      paymentVoucherNumber: paymentVoucherNumber ?? this.paymentVoucherNumber,
      statusHistory: statusHistory ?? this.statusHistory,
    );
  }
}

/// Confirmed 9-Stage Institutional Payment Governance Workflow Status
enum SupervisorPaymentWorkflowStatus {
  notInitiated('Not Initiated', OrbitBadgeVariant.neutral),
  academicTaskCompleted('Academic Task Completed', OrbitBadgeVariant.info),
  readyForOumgcProcessing('Ready for OUMGC Payment Processing', OrbitBadgeVariant.warning),
  oumgcProcessing('OUMGC Processing', OrbitBadgeVariant.warning),
  facultyBudgetEndorsed('Faculty / Budget Coordinator Endorsement', OrbitBadgeVariant.primary),
  directorOumgcApproved('Director OUMGC Approval', OrbitBadgeVariant.primary),
  submittedToFinance('Submitted to Finance', OrbitBadgeVariant.primary),
  awaitingFinanceConfirmation('Awaiting Finance Confirmation', OrbitBadgeVariant.info),
  paid('Paid', OrbitBadgeVariant.success),
  returned('Returned for Action', OrbitBadgeVariant.critical),
  onHold('On Hold', OrbitBadgeVariant.warning),
  cancelled('Cancelled', OrbitBadgeVariant.neutral);

  const SupervisorPaymentWorkflowStatus(this.label, this.badgeVariant);
  final String label;
  final OrbitBadgeVariant badgeVariant;
}

/// Immutable audit record for honorarium status transitions
class PaymentStatusTransitionAudit {
  const PaymentStatusTransitionAudit({
    required this.id,
    required this.fromStatus,
    required this.toStatus,
    required this.timestamp,
    required this.actor,
    this.actorRole,
    this.reference,
    this.remarks,
  });

  final String id;
  final SupervisorPaymentWorkflowStatus fromStatus;
  final SupervisorPaymentWorkflowStatus toStatus;
  final DateTime timestamp;
  final String actor;
  final String? actorRole;
  final String? reference;
  final String? remarks;
}

/// Payment allocation categories for academic supervisor appointments (separate from role).
enum SupervisorPaymentAllocationCategory {
  fullAllocation('Full Allocation'),
  sharedAllocation('Shared Allocation'),
  customApprovedAllocation('Custom Approved Allocation');

  const SupervisorPaymentAllocationCategory(this.label);
  final String label;
}

/// Authoritative Institutional Honorarium & Payment Rate Policy (MJPAU endorsed).
class InstitutionalHonorariumPolicy {
  InstitutionalHonorariumPolicy._();

  /// Determines whether an academic is eligible for personal honorarium under OUM institutional policy.
  /// Salaried internal OUM academics perform duties as part of their employment contract and are remunerated
  /// through monthly staff payroll; they are ineligible for personal academic honorarium.
  /// Personal honorarium applies exclusively to external academics.
  static bool isAcademicEligibleForHonorarium(AcademicCategory category) {
    return category.isExternal;
  }

  /// External Proposal Defence Assessor Rate: RM300.00
  static const double externalPdAssessorRate = 300.00;

  /// External Viva Voce Examiner Rate: RM700.00 (Doctoral)
  static const double externalVivaExaminerRate = 700.00;

  /// External Reviewer Rate: RM150.00
  static const double externalReviewerRate = 150.00;

  /// Doctoral Supervisor Phase 1 (Post-PD / PGR11-3 + PGR11-04 verified) Full Allocation: RM2,000.00
  static const double supervisorPhase1FullAllocation = 2000.00;

  /// Doctoral Supervisor Phase 1 Shared Allocation (per supervisor in ordinary 2-SV setup): RM1,000.00
  static const double supervisorPhase1SharedAllocation = 1000.00;

  /// Doctoral Supervisor Phase 2 (Post-Viva / PGR09-2 + PGR09-4 verified) Full Allocation: RM5,500.00
  static const double supervisorPhase2FullAllocation = 5500.00;

  /// Doctoral Supervisor Phase 2 Shared Allocation (per supervisor in ordinary 2-SV setup): RM2,750.00
  static const double supervisorPhase2SharedAllocation = 2750.00;

  /// Total Full Doctoral Supervisor Remuneration: RM7,500.00 (RM2,000 + RM5,500)
  static const double totalSupervisorFullRemuneration = 7500.00;

  /// Resolves the authoritative supervisor honorarium amount based on milestone and allocation category.
  static double? resolveSupervisorAmount({
    required AcademicMilestoneStage milestoneStage,
    required SupervisorPaymentAllocationCategory allocationCategory,
    double? customAmount,
  }) {
    if (allocationCategory == SupervisorPaymentAllocationCategory.customApprovedAllocation) {
      return customAmount;
    }
    if (milestoneStage == AcademicMilestoneStage.proposalDefenceSupervisor) {
      switch (allocationCategory) {
        case SupervisorPaymentAllocationCategory.fullAllocation:
          return supervisorPhase1FullAllocation;
        case SupervisorPaymentAllocationCategory.sharedAllocation:
          return supervisorPhase1SharedAllocation;
        case SupervisorPaymentAllocationCategory.customApprovedAllocation:
          return customAmount;
      }
    } else if (milestoneStage == AcademicMilestoneStage.vivaVoceSupervisor ||
        milestoneStage == AcademicMilestoneStage.doctoralSupervision) {
      switch (allocationCategory) {
        case SupervisorPaymentAllocationCategory.fullAllocation:
          return supervisorPhase2FullAllocation;
        case SupervisorPaymentAllocationCategory.sharedAllocation:
          return supervisorPhase2SharedAllocation;
        case SupervisorPaymentAllocationCategory.customApprovedAllocation:
          return customAmount;
      }
    }
    return null;
  }
}

/// Authoritative System-Generated Honorarium & Payment Entitlement Record.
///
/// Established automatically upon approved appointment and acceptance.
/// Transitions along the 9-stage institutional payment lifecycle upon verified milestone completion.
class HonorariumClaimRecord {
  const HonorariumClaimRecord({
    required this.claimId,
    required this.payeeName,
    required this.payeeId,
    required this.payeeRole,
    required this.candidateId,
    required this.candidateName,
    required this.programme,
    required this.milestoneStage,
    this.allocationCategory,
    this.phase1,
    this.phase2,
    this.isPayableEntitlementConfigured = true,
    this.isAppointmentAccepted = true,
    required this.triggerEventDescription,
    this.workflowStatus = SupervisorPaymentWorkflowStatus.notInitiated,
    this.academicCompletedDate,
    this.oumgcProcessedDate,
    this.facultyEndorsedDate,
    this.directorApprovedDate,
    this.financeSubmittedDate,
    this.paymentDate,
    this.financeReference,
    this.paymentVoucherNumber,
    this.configuredAmount,
    this.configuredCurrency = 'MYR',
    this.statusHistory = const [],
  });

  final String claimId; // Unique immutable Record ID, e.g. CLM-2026-0012 / REC-2026-0012
  final String payeeName;
  final String payeeId;
  final String payeeRole; // 'Main Supervisor', 'Co-Supervisor', 'Lead Supervising Co-Supervisor', 'Assessor', 'Examiner'
  final String candidateId;
  final String candidateName;
  final String programme;
  final AcademicMilestoneStage milestoneStage;
  final SupervisorPaymentAllocationCategory? allocationCategory;
  final SupervisorPaymentPhaseComponent? phase1;
  final SupervisorPaymentPhaseComponent? phase2;
  final bool isPayableEntitlementConfigured;
  final bool isAppointmentAccepted;
  final String triggerEventDescription;
  final SupervisorPaymentWorkflowStatus workflowStatus;
  final DateTime? academicCompletedDate;
  final DateTime? oumgcProcessedDate;
  final DateTime? facultyEndorsedDate;
  final DateTime? directorApprovedDate;
  final DateTime? financeSubmittedDate;
  final DateTime? paymentDate;
  final String? financeReference;
  final String? paymentVoucherNumber;
  final double? configuredAmount;
  final String configuredCurrency;
  final List<PaymentStatusTransitionAudit> statusHistory;

  /// Display string for amount (only if configured from authoritative source)
  String get formattedAmount {
    if (!isPayableEntitlementConfigured) return 'Not Entitled';
    if (configuredAmount != null) {
      return '$configuredCurrency ${configuredAmount!.toStringAsFixed(2)}';
    }
    return 'Amount not configured';
  }

  /// Calculate finance submission ageing (e.g. "Submitted to Finance — 12 days ago")
  String? get financeAgeingDisplay {
    if (financeSubmittedDate == null) return null;
    final diffDays = DateTime.now().difference(financeSubmittedDate!).inDays;
    if (workflowStatus == SupervisorPaymentWorkflowStatus.paid) {
      return 'Paid (Processed in $diffDays days)';
    }
    if (diffDays == 0) return 'Submitted to Finance — Today';
    if (diffDays == 1) return 'Submitted to Finance — 1 day ago';
    return 'Submitted to Finance — $diffDays days ago';
  }

  HonorariumClaimRecord copyWith({
    String? claimId,
    String? payeeName,
    String? payeeId,
    String? payeeRole,
    String? candidateId,
    String? candidateName,
    String? programme,
    AcademicMilestoneStage? milestoneStage,
    SupervisorPaymentAllocationCategory? allocationCategory,
    SupervisorPaymentPhaseComponent? phase1,
    SupervisorPaymentPhaseComponent? phase2,
    bool? isPayableEntitlementConfigured,
    bool? isAppointmentAccepted,
    String? triggerEventDescription,
    SupervisorPaymentWorkflowStatus? workflowStatus,
    DateTime? academicCompletedDate,
    DateTime? oumgcProcessedDate,
    DateTime? facultyEndorsedDate,
    DateTime? directorApprovedDate,
    DateTime? financeSubmittedDate,
    DateTime? paymentDate,
    String? financeReference,
    String? paymentVoucherNumber,
    double? configuredAmount,
    String? configuredCurrency,
    List<PaymentStatusTransitionAudit>? statusHistory,
  }) {
    return HonorariumClaimRecord(
      claimId: claimId ?? this.claimId,
      payeeName: payeeName ?? this.payeeName,
      payeeId: payeeId ?? this.payeeId,
      payeeRole: payeeRole ?? this.payeeRole,
      candidateId: candidateId ?? this.candidateId,
      candidateName: candidateName ?? this.candidateName,
      programme: programme ?? this.programme,
      milestoneStage: milestoneStage ?? this.milestoneStage,
      allocationCategory: allocationCategory ?? this.allocationCategory,
      phase1: phase1 ?? this.phase1,
      phase2: phase2 ?? this.phase2,
      isPayableEntitlementConfigured: isPayableEntitlementConfigured ?? this.isPayableEntitlementConfigured,
      isAppointmentAccepted: isAppointmentAccepted ?? this.isAppointmentAccepted,
      triggerEventDescription: triggerEventDescription ?? this.triggerEventDescription,
      workflowStatus: workflowStatus ?? this.workflowStatus,
      academicCompletedDate: academicCompletedDate ?? this.academicCompletedDate,
      oumgcProcessedDate: oumgcProcessedDate ?? this.oumgcProcessedDate,
      facultyEndorsedDate: facultyEndorsedDate ?? this.facultyEndorsedDate,
      directorApprovedDate: directorApprovedDate ?? this.directorApprovedDate,
      financeSubmittedDate: financeSubmittedDate ?? this.financeSubmittedDate,
      paymentDate: paymentDate ?? this.paymentDate,
      financeReference: financeReference ?? this.financeReference,
      paymentVoucherNumber: paymentVoucherNumber ?? this.paymentVoucherNumber,
      configuredAmount: configuredAmount ?? this.configuredAmount,
      configuredCurrency: configuredCurrency ?? this.configuredCurrency,
      statusHistory: statusHistory ?? this.statusHistory,
    );
  }
}

/// Typedef alias aligning with authoritative domain terminology
typedef HonorariumPaymentRecord = HonorariumClaimRecord;

/// Outcomes for Finance payment reconciliation matching
enum ReconciliationOutcome {
  matched('Matched & Reconciled', OrbitBadgeVariant.success),
  unmatched('Unmatched (Claim ID Not Found)', OrbitBadgeVariant.critical),
  amountMismatch('Amount Mismatch', OrbitBadgeVariant.warning),
  duplicate('Duplicate Row in Batch', OrbitBadgeVariant.warning),
  alreadyPaid('Already Paid', OrbitBadgeVariant.neutral);

  const ReconciliationOutcome(this.label, this.badgeVariant);
  final String label;
  final OrbitBadgeVariant badgeVariant;
}

/// Single record in a Finance Reconciliation batch
class FinanceReconciliationRecord {
  const FinanceReconciliationRecord({
    required this.claimId,
    required this.payeeName,
    required this.amount,
    required this.paymentDate,
    required this.financeReference,
    required this.outcome,
    this.notes,
  });

  final String claimId;
  final String payeeName;
  final double amount;
  final DateTime paymentDate;
  final String financeReference;
  final ReconciliationOutcome outcome;
  final String? notes;
}

/// Result summary of a Finance Reconciliation batch execution
class FinanceReconciliationBatchResult {
  const FinanceReconciliationBatchResult({
    required this.batchId,
    required this.processedAt,
    required this.processedBy,
    required this.totalRows,
    required this.matchedCount,
    required this.unmatchedCount,
    required this.discrepancyCount,
    required this.records,
  });

  final String batchId;
  final DateTime processedAt;
  final String processedBy;
  final int totalRows;
  final int matchedCount;
  final int unmatchedCount;
  final int discrepancyCount;
  final List<FinanceReconciliationRecord> records;
}

/// Task-bound Deadline Extension Request
class DeadlineExtensionRequest {
  const DeadlineExtensionRequest({
    required this.id,
    required this.candidateId,
    required this.taskName,
    required this.originalDeadline,
    required this.requestedDurationDays,
    required this.proposedDeadline,
    required this.reason,
    this.supportingDocumentName,
    required this.requestedBy,
    required this.requestedAt,
    this.status = 'Under Faculty Review',
    this.approvedBy,
    this.approvedAt,
    this.remarks,
  });

  final String id;
  final String candidateId;
  final String taskName;
  final DateTime originalDeadline;
  final int requestedDurationDays;
  final DateTime proposedDeadline;
  final String reason;
  final String? supportingDocumentName;
  final String requestedBy;
  final DateTime requestedAt;
  final String status;
  final String? approvedBy;
  final DateTime? approvedAt;
  final String? remarks;
}

/// Supervisory Chat Message (supporting 3-party candidate discussion and 2-party private Main+Co team discussion)
class SupervisoryMessage {
  const SupervisoryMessage({
    required this.id,
    required this.candidateId,
    required this.channelType, // 'three_party_candidate' or 'two_party_supervisors_private'
    required this.senderName,
    required this.senderRole,
    required this.timestamp,
    required this.body,
    this.attachmentName,
    this.attachmentUrl,
    this.linkUrl,
    this.attachment,
  });

  final String id;
  final String candidateId;
  final String channelType;
  final String senderName;
  final String senderRole;
  final DateTime timestamp;
  final String body;
  final String? attachmentName;
  final String? attachmentUrl;
  final String? linkUrl;
  final OrbitPlatformFile? attachment;
}

/// Due Date Alert State for governance deadlines
enum DueDateAlertState {
  onTrack('On Track', OrbitBadgeVariant.success),
  approachingSoon('Approaching (<= 7 Days)', OrbitBadgeVariant.warning),
  overdue('Overdue', OrbitBadgeVariant.critical);

  const DueDateAlertState(this.label, this.badgeVariant);
  final String label;
  final OrbitBadgeVariant badgeVariant;
}

/// Computes the alert state based on candidate task/correction due date
DueDateAlertState calculateDueDateAlertState(DateTime? dueDate) {
  if (dueDate == null) return DueDateAlertState.onTrack;
  final now = DateTime.now();
  if (dueDate.isBefore(now)) {
    return DueDateAlertState.overdue;
  }
  final differenceInDays = dueDate.difference(now).inDays;
  if (differenceInDays <= 7) {
    return DueDateAlertState.approachingSoon;
  }
  return DueDateAlertState.onTrack;
}

/// Utility for consistent pluralization across ORBIT UI surfaces
class OrbitGrammarHelper {
  const OrbitGrammarHelper._();

  static String formatRecords(int count) {
    return '$count ${count == 1 ? 'Record' : 'Records'}';
  }

  static String formatAppointments(int count) {
    return '$count ${count == 1 ? 'Appointment' : 'Appointments'}';
  }

  static String formatCandidatures(int count) {
    return '$count ${count == 1 ? 'Candidature' : 'Candidatures'}';
  }
}

