/// Canonical Financial Architecture and Payment Policy Models for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md.
/// - 3 Distinct Events: Record Registered -> Eligibility Initiated -> Completion Trigger Occurs.
/// - No academic claim workflow.
library;

enum PaymentTrigger {
  supervisorPdCorrectionApproved,
  supervisorVivaCorrectionApproved,
  assessorPdSessionConducted,
  examinerVivaSessionConducted,
  reviewerCorrectionApproved,
}

enum PaymentRecordStatus {
  appointmentRegistered,
  eligibilityInitiated,
  awaitingCompletionTrigger,
  readyForProcessing,
  oumgcProcessing,
  facultyEndorsed,
  directorApproved,
  submittedToFinance,
  awaitingFinanceConfirmation,
  paid,
  internalNonPayable,
}

class PaymentPolicyReference {
  const PaymentPolicyReference({
    required this.roleName,
    required this.fullHonorariumRate,
    this.sharedHonorariumRate,
    required this.eligibilityRule,
    required this.readinessTrigger,
    required this.description,
  });

  final String roleName;
  final double fullHonorariumRate;
  final double? sharedHonorariumRate;
  final String eligibilityRule;
  final PaymentTrigger readinessTrigger;
  final String description;

  static const PaymentPolicyReference supervisorPhase1 = PaymentPolicyReference(
    roleName: 'Supervisor (Phase 1 — Proposal Defence)',
    fullHonorariumRate: 2000.0,
    sharedHonorariumRate: 1000.0,
    eligibilityRule: 'Supervisor accepts approved supervision appointment.',
    readinessTrigger: PaymentTrigger.supervisorPdCorrectionApproved,
    description: 'Triggered only when Post-PD correction is approved by the appointed Reviewer.',
  );

  static const PaymentPolicyReference supervisorPhase2 = PaymentPolicyReference(
    roleName: 'Supervisor (Phase 2 — Viva Voce)',
    fullHonorariumRate: 5500.0,
    sharedHonorariumRate: 2750.0,
    eligibilityRule: 'Supervisor accepts approved supervision appointment.',
    readinessTrigger: PaymentTrigger.supervisorVivaCorrectionApproved,
    description: 'Triggered only when Post-Viva correction is approved by the appointed Reviewer.',
  );

  static const PaymentPolicyReference externalPdAssessor = PaymentPolicyReference(
    roleName: 'External PD Assessor',
    fullHonorariumRate: 300.0,
    eligibilityRule: 'Assessor accepts approved assessor appointment.',
    readinessTrigger: PaymentTrigger.assessorPdSessionConducted,
    description: 'Triggered when Proposal Defence session has been conducted.',
  );

  static const PaymentPolicyReference externalVivaExaminer = PaymentPolicyReference(
    roleName: 'External Viva Examiner',
    fullHonorariumRate: 700.0,
    eligibilityRule: 'Examiner accepts approved examiner appointment.',
    readinessTrigger: PaymentTrigger.examinerVivaSessionConducted,
    description: 'Triggered when Viva Voce session has been conducted.',
  );

  static const PaymentPolicyReference externalReviewer = PaymentPolicyReference(
    roleName: 'External Reviewer',
    fullHonorariumRate: 150.0,
    eligibilityRule: 'Formally appointed External Assessor/Examiner accepts Reviewer appointment.',
    readinessTrigger: PaymentTrigger.reviewerCorrectionApproved,
    description: 'Payable exclusively to external panel members appointed as Reviewer. [NOTE: Exact completion trigger requires Product Owner confirmation].',
  );

  static const List<PaymentPolicyReference> allPolicies = [
    supervisorPhase1,
    supervisorPhase2,
    externalPdAssessor,
    externalVivaExaminer,
    externalReviewer,
  ];

  @override
  String toString() => '$roleName: RM$fullHonorariumRate ($readinessTrigger)';
}

/// Canonical Payment Record Entity
///
/// Implements the full relational chain:
///   PaymentRecord -> Appointment -> Academic -> Candidate -> Programme -> Faculty -> BudgetAccount
///
/// Invariant: Budget Code is universally '611004'.
/// Cost Centre is determined by Candidate -> Programme -> Faculty.
class PaymentRecord {
  const PaymentRecord({
    required this.paymentRecordId,
    required this.academicId,
    required this.appointmentId,
    required this.candidateId,
    required this.programmeId,
    required this.facultyId,
    required this.budgetAccountId,
    required this.policyRoleName,
    required this.honorariumAmount,
    this.recordStatus = PaymentRecordStatus.appointmentRegistered,
    this.costCentreCode = '',
    this.budgetCode = '611004',
    required this.createdAt,
    this.processedAt,
    this.paidAt,
  });

  final String paymentRecordId;
  final String academicId;
  final String appointmentId;
  final String candidateId;
  final String programmeId;
  final String facultyId;
  final String budgetAccountId;
  final String policyRoleName;
  final double honorariumAmount;
  final PaymentRecordStatus recordStatus;
  final String costCentreCode;
  final String budgetCode;
  final DateTime createdAt;
  final DateTime? processedAt;
  final DateTime? paidAt;

  bool get isReadyForProcessing =>
      recordStatus == PaymentRecordStatus.readyForProcessing ||
      recordStatus == PaymentRecordStatus.oumgcProcessing ||
      recordStatus == PaymentRecordStatus.facultyEndorsed ||
      recordStatus == PaymentRecordStatus.directorApproved ||
      recordStatus == PaymentRecordStatus.submittedToFinance;

  bool get isCompleted =>
      recordStatus == PaymentRecordStatus.paid;

  PaymentRecord copyWith({
    String? paymentRecordId,
    String? academicId,
    String? appointmentId,
    String? candidateId,
    String? programmeId,
    String? facultyId,
    String? budgetAccountId,
    String? policyRoleName,
    double? honorariumAmount,
    PaymentRecordStatus? recordStatus,
    String? costCentreCode,
    String? budgetCode,
    DateTime? createdAt,
    DateTime? processedAt,
    DateTime? paidAt,
  }) {
    return PaymentRecord(
      paymentRecordId: paymentRecordId ?? this.paymentRecordId,
      academicId: academicId ?? this.academicId,
      appointmentId: appointmentId ?? this.appointmentId,
      candidateId: candidateId ?? this.candidateId,
      programmeId: programmeId ?? this.programmeId,
      facultyId: facultyId ?? this.facultyId,
      budgetAccountId: budgetAccountId ?? this.budgetAccountId,
      policyRoleName: policyRoleName ?? this.policyRoleName,
      honorariumAmount: honorariumAmount ?? this.honorariumAmount,
      recordStatus: recordStatus ?? this.recordStatus,
      costCentreCode: costCentreCode ?? this.costCentreCode,
      budgetCode: budgetCode ?? this.budgetCode,
      createdAt: createdAt ?? this.createdAt,
      processedAt: processedAt ?? this.processedAt,
      paidAt: paidAt ?? this.paidAt,
    );
  }

  @override
  String toString() =>
      'PaymentRecord($paymentRecordId): $academicId for $candidateId - RM$honorariumAmount ($recordStatus)';
}

