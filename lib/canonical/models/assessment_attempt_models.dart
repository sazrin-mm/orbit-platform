/// Canonical Research Assessment Attempt Models for ORBIT.
///
/// Invariant: Candidate (1) -> Many ResearchAssessmentAttempt.
/// Attempt numbering is fully data-driven (1, 2, 3...).
enum AssessmentType {
  proposalDefence,
  vivaVoce,
}

class ResearchAssessmentAttempt {
  const ResearchAssessmentAttempt({
    required this.assessmentAttemptId,
    required this.candidateId,
    required this.applicationCaseId,
    required this.assessmentType,
    required this.attemptNo,
    this.submittedAt,
    this.sessionDate,
    this.outcomeCode,
    this.progressionGateCode,
    this.previousAttemptId,
    required this.createdAt,
  });

  /// Canonical Attempt ID (e.g. 'ATT-C001-PD-1')
  final String assessmentAttemptId;

  /// Foreign key to Candidate
  final String candidateId;

  /// Foreign key to Application Case (PGR12-1 / PGR12-2)
  final String applicationCaseId;

  /// Assessment Type (PROPOSAL_DEFENCE or VIVA_VOCE)
  final AssessmentType assessmentType;

  /// Data-driven sequence attempt number (1, 2, 3...)
  final int attemptNo;

  /// Date when candidate/supervisor submitted for assessment
  final DateTime? submittedAt;

  /// Date when the formal defence/viva session was conducted
  final DateTime? sessionDate;

  /// Evaluated outcome code (e.g., 'PD-PASS', 'PD-MINOR', 'PD-MAJOR', 'PD-RESUB', 'VV-ACCEPT', 'VV-RESUB')
  final String? outcomeCode;

  /// Progression gate cleared upon successful outcome & corrections
  final String? progressionGateCode;

  /// Foreign key referencing prior attempt if this is a repeat/resubmission cycle
  final String? previousAttemptId;

  /// Timestamp of attempt initialization
  final DateTime createdAt;

  bool get isInitialAttempt => attemptNo == 1;
  bool get isRepeatAttempt => attemptNo > 1;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResearchAssessmentAttempt &&
          runtimeType == other.runtimeType &&
          assessmentAttemptId == other.assessmentAttemptId;

  @override
  int get hashCode => assessmentAttemptId.hashCode;

  @override
  String toString() =>
      'Attempt: $candidateId - ${assessmentType.name} #$attemptNo (Outcome: ${outcomeCode ?? "PENDING"})';
}

/// Canonical Panel Roles in an assessment attempt
enum PanelRole {
  assessor,
  examiner,
  reviewer,
  chairperson;

  String get code {
    switch (this) {
      case PanelRole.assessor:
        return 'ASSESSOR';
      case PanelRole.examiner:
        return 'EXAMINER';
      case PanelRole.reviewer:
        return 'REVIEWER';
      case PanelRole.chairperson:
        return 'CHAIRPERSON';
    }
  }
}

/// Route for nominating panel members (PGR12-1)
enum NominationRoute {
  routeA, // From external academic directory
  routeB, // New external academic with uploaded CV
}

/// CV Status for external panel nominees
enum CvStatus {
  available,
  pending,
  uploaded,
}

/// Status of a panel appointment
enum PanelAppointmentStatus {
  proposed,
  endorsedByFaculty,
  approvedByMjpau,
  acceptedByAcademic,
  declinedByAcademic,
  completed,
  cancelled,
}

/// Canonical Panel Nomination Entity
class PanelNomination {
  const PanelNomination({
    required this.nominationId,
    required this.assessmentAttemptId,
    required this.nomineeName,
    required this.institution,
    required this.email,
    required this.qualification,
    required this.fieldOfExpertise,
    required this.nominationRoute,
    required this.cvStatus,
    this.academicId,
    this.cvFileUri,
    this.remarks,
    required this.nominatedAt,
  });

  final String nominationId;
  final String assessmentAttemptId;
  final String nomineeName;
  final String institution;
  final String email;
  final String qualification;
  final String fieldOfExpertise;
  final NominationRoute nominationRoute;
  final CvStatus cvStatus;
  final String? academicId;
  final String? cvFileUri;
  final String? remarks;
  final DateTime nominatedAt;

  bool get isCvReady =>
      cvStatus == CvStatus.available || cvStatus == CvStatus.uploaded;

  @override
  String toString() =>
      'Nomination: $nomineeName ($institution) - Route ${nominationRoute.name}';
}

/// Canonical Panel Appointment Entity (Formal MJPAU Approval)
class PanelAppointment {
  const PanelAppointment({
    required this.panelAppointmentId,
    required this.assessmentAttemptId,
    required this.academicId,
    required this.panelRole,
    this.nominationId,
    this.appointmentStatus = PanelAppointmentStatus.proposed,
    this.isExternal = true,
    this.appointedAt,
    this.acceptedAt,
  });

  final String panelAppointmentId;
  final String assessmentAttemptId;
  final String academicId;
  final PanelRole panelRole;
  final String? nominationId;
  final PanelAppointmentStatus appointmentStatus;
  final bool isExternal;
  final DateTime? appointedAt;
  final DateTime? acceptedAt;

  bool get isPayable =>
      isExternal &&
      appointmentStatus != PanelAppointmentStatus.declinedByAcademic &&
      appointmentStatus != PanelAppointmentStatus.cancelled;

  @override
  String toString() =>
      'PanelAppointment: $academicId as ${panelRole.name} ($appointmentStatus)';
}

