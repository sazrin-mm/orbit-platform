import '../models/academic_models.dart';
import '../models/assessment_attempt_models.dart';
import '../models/payment_policy_models.dart';

/// Canonical Payment Policy Registry for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md and ORBIT_SYSTEM_ARCHITECTURE.md §8.4.
/// - Encapsulates honoraria rates, eligibility rules, and readiness triggers.
/// - Reviewer honorarium (RM150) requires BOTH:
///   1. Formal Reviewer appointment on the assessment attempt.
///   2. Appointee was one of the External Assessor(s) or External Examiner(s) on the same assessment.
/// - External academics not appointed as Assessor/Examiner -> NOT eligible.
/// - Regular internal OUM academics receive RM0 (SALARIED_INTERNAL).
class PaymentPolicyRegistry {
  const PaymentPolicyRegistry._();

  static const PaymentPolicyReference supervisorPhase1 =
      PaymentPolicyReference.supervisorPhase1;
  static const PaymentPolicyReference supervisorPhase2 =
      PaymentPolicyReference.supervisorPhase2;
  static const PaymentPolicyReference externalPdAssessor =
      PaymentPolicyReference.externalPdAssessor;
  static const PaymentPolicyReference externalVivaExaminer =
      PaymentPolicyReference.externalVivaExaminer;
  static const PaymentPolicyReference externalReviewer =
      PaymentPolicyReference.externalReviewer;

  static const List<PaymentPolicyReference> allPolicies =
      PaymentPolicyReference.allPolicies;

  /// Resolves the canonical PaymentTreatment for an AcademicCategory.
  /// - regularFaculty -> salariedInternal (RM0 ordinary employment duties)
  /// - adjunctProfessor -> directHonorarium (RM150 when eligible; direct honorarium exception)
  /// - externalMalaysian / externalInternational -> directHonorarium (RM150 when eligible)
  static PaymentTreatment resolvePaymentTreatmentForCategory(AcademicCategory category) {
    switch (category) {
      case AcademicCategory.regularFaculty:
        return PaymentTreatment.salariedInternal;
      case AcademicCategory.adjunctProfessor:
      case AcademicCategory.externalMalaysian:
      case AcademicCategory.externalInternational:
        return PaymentTreatment.directHonorarium;
    }
  }

  /// Checks whether an academic appointed as Reviewer is eligible for the RM150 honorarium.
  ///
  /// CANONICAL REVIEWER INVARIANT:
  /// Reviewer RM150 eligibility requires ALL:
  /// 1. Active formal Reviewer appointment on the relevant AssessmentAttempt.
  /// 2. Prior appointed Assessor or Examiner service on the SAME assessment attempt.
  /// 3. PaymentTreatment.directHonorarium.
  ///
  /// CANONICAL PAYMENT CLASSIFICATION:
  /// - Regular Internal OUM Academic -> salariedInternal -> RM0 (employment duty)
  /// - Adjunct Professor -> Internal OUM / Adjunct -> directHonorarium exception -> RM150 when eligible
  /// - External Academic -> External -> directHonorarium -> RM150 when eligible
  /// - Unqualified Reviewer -> RM0 (no payable entitlement)
  static bool isReviewerEligibleForHonorarium({
    required bool hasFormalReviewerAppointment,
    bool? wasAppointedAssessorOrExaminerOnSameAttempt,
    bool? wasExternalAssessorOrExaminer,
    required PaymentTreatment paymentTreatment,
  }) {
    final priorService = wasAppointedAssessorOrExaminerOnSameAttempt ??
        wasExternalAssessorOrExaminer ??
        false;
    if (!hasFormalReviewerAppointment) return false;
    if (paymentTreatment != PaymentTreatment.directHonorarium) return false;
    return priorService;
  }

  /// Evaluates Reviewer honorarium eligibility directly by AcademicCategory.
  static bool isReviewerEligibleByCategory({
    required bool hasFormalReviewerAppointment,
    bool? wasAppointedAssessorOrExaminerOnSameAttempt,
    bool? wasExternalAssessorOrExaminer,
    required AcademicCategory academicCategory,
  }) {
    final treatment = resolvePaymentTreatmentForCategory(academicCategory);
    return isReviewerEligibleForHonorarium(
      hasFormalReviewerAppointment: hasFormalReviewerAppointment,
      wasAppointedAssessorOrExaminerOnSameAttempt:
          wasAppointedAssessorOrExaminerOnSameAttempt,
      wasExternalAssessorOrExaminer: wasExternalAssessorOrExaminer,
      paymentTreatment: treatment,
    );
  }

  /// Verifies Reviewer eligibility from a list of panel appointments.
  /// Enforces that the appointed Assessor/Examiner service was on the SAME assessment attempt.
  /// Does NOT determine eligibility by institutionalRelationship == external,
  /// preserving Adjunct Professor (Internal OUM / Adjunct) direct-honorarium entitlement.
  static bool verifyReviewerEligibility({
    required String reviewerAcademicId,
    required String assessmentAttemptId,
    required List<PanelAppointment> appointmentsOnAttempt,
    required PaymentTreatment paymentTreatment,
  }) {
    if (paymentTreatment != PaymentTreatment.directHonorarium) {
      return false; // Salaried internal -> RM0 additional honorarium
    }

    final hasFormalReviewer = appointmentsOnAttempt.any((a) =>
        a.academicId == reviewerAcademicId &&
        a.assessmentAttemptId == assessmentAttemptId &&
        a.panelRole == PanelRole.reviewer &&
        a.appointmentStatus != PanelAppointmentStatus.declinedByAcademic &&
        a.appointmentStatus != PanelAppointmentStatus.cancelled);

    if (!hasFormalReviewer) return false;

    final wasAppointedAssessorOrExaminerOnSameAttempt = appointmentsOnAttempt.any((a) =>
        a.academicId == reviewerAcademicId &&
        a.assessmentAttemptId == assessmentAttemptId &&
        (a.panelRole == PanelRole.assessor || a.panelRole == PanelRole.examiner) &&
        a.appointmentStatus != PanelAppointmentStatus.declinedByAcademic &&
        a.appointmentStatus != PanelAppointmentStatus.cancelled);

    return wasAppointedAssessorOrExaminerOnSameAttempt;
  }

  /// Calculates the Reviewer payable amount with strict eligibility enforcement.
  static double calculateReviewerPayableAmount({
    required bool hasFormalReviewerAppointment,
    bool? wasAppointedAssessorOrExaminerOnSameAttempt,
    bool? wasExternalAssessorOrExaminer,
    required PaymentTreatment paymentTreatment,
  }) {
    if (!isReviewerEligibleForHonorarium(
      hasFormalReviewerAppointment: hasFormalReviewerAppointment,
      wasAppointedAssessorOrExaminerOnSameAttempt:
          wasAppointedAssessorOrExaminerOnSameAttempt,
      wasExternalAssessorOrExaminer: wasExternalAssessorOrExaminer,
      paymentTreatment: paymentTreatment,
    )) {
      return 0.0;
    }
    return 150.0;
  }

  /// Calculates the Reviewer payable amount evaluated directly by AcademicCategory.
  static double calculateReviewerPayableAmountByCategory({
    required bool hasFormalReviewerAppointment,
    bool? wasAppointedAssessorOrExaminerOnSameAttempt,
    bool? wasExternalAssessorOrExaminer,
    required AcademicCategory academicCategory,
  }) {
    final treatment = resolvePaymentTreatmentForCategory(academicCategory);
    return calculateReviewerPayableAmount(
      hasFormalReviewerAppointment: hasFormalReviewerAppointment,
      wasAppointedAssessorOrExaminerOnSameAttempt:
          wasAppointedAssessorOrExaminerOnSameAttempt,
      wasExternalAssessorOrExaminer: wasExternalAssessorOrExaminer,
      paymentTreatment: treatment,
    );
  }

  /// Computes the payable honorarium amount for an academic appointment.
  /// Returns 0.0 for SALARIED_INTERNAL academics.
  static double calculatePayableAmount({
    required String roleName,
    required PaymentTreatment paymentTreatment,
    bool isSharedAllocation = false,
    bool wasExternalAssessorOrExaminer = true,
    double? configuredAmount,
  }) {
    if (paymentTreatment == PaymentTreatment.salariedInternal) {
      return 0.0;
    }

    if (configuredAmount != null && configuredAmount > 0) {
      return configuredAmount;
    }

    final cleanRole = roleName.trim().toUpperCase();

    if (cleanRole.contains('SUPERVISOR') && cleanRole.contains('PHASE 1')) {
      return isSharedAllocation ? 1000.0 : 2000.0;
    }
    if (cleanRole.contains('SUPERVISOR') && cleanRole.contains('PHASE 2')) {
      return isSharedAllocation ? 2750.0 : 5500.0;
    }
    if (cleanRole.contains('ASSESSOR') || cleanRole.contains('PD')) {
      return 300.0;
    }
    if (cleanRole.contains('EXAMINER') || cleanRole.contains('VIVA')) {
      return 700.0;
    }
    if (cleanRole.contains('REVIEWER')) {
      return wasExternalAssessorOrExaminer ? 150.0 : 0.0;
    }

    return 0.0;
  }

  /// Verifies whether the payment readiness condition is fulfilled for a specific trigger.
  static bool isReadyForProcessing({
    required PaymentTrigger trigger,
    required bool appointmentAccepted,
    required bool milestoneCompleted,
  }) {
    // Invariant: Academic MUST have accepted the appointment first
    if (!appointmentAccepted) return false;
    return milestoneCompleted;
  }
}
