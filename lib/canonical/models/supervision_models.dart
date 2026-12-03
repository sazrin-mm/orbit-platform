/// Canonical Supervision Appointment Models for ORBIT.
///
/// Derived authoritatively from ORBIT_CANONICAL_REFERENCE.md.
enum SupervisionRole {
  mainSupervisor,
  coSupervisor,
  leadSupervisingCoSupervisor,
}

enum AppointmentStatus {
  proposed,
  pgcRecommended,
  mjpauApproved,
  accepted,
  declined,
  terminated,
  approvalUnrecorded,
}

enum PaymentAllocationCategory {
  fullAllocation,
  sharedAllocation,
  customAllocation,
}

class SupervisionAppointment {
  const SupervisionAppointment({
    required this.appointmentId,
    required this.candidateId,
    required this.academicId,
    required this.role,
    required this.appointmentStatus,
    required this.effectiveFrom,
    this.effectiveTo,
    this.approvedAt,
    this.acceptedAt,
    this.paymentAllocationCategory = PaymentAllocationCategory.sharedAllocation,
    this.configuredAmount,
    this.isCrossFaculty = false,
    this.crossFacultyJustification,
    this.expertiseMatchEvidence,
    this.approvalAuthority,
    this.approvedBy,
  });

  final String appointmentId;
  final String candidateId;
  final String academicId;
  final SupervisionRole role;
  final AppointmentStatus appointmentStatus;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final DateTime? approvedAt;
  final DateTime? acceptedAt;
  final PaymentAllocationCategory paymentAllocationCategory;
  final double? configuredAmount;

  /// Cross-Faculty Supervision Governance Metadata
  final bool isCrossFaculty;
  final String? crossFacultyJustification;
  final String? expertiseMatchEvidence;
  final String? approvalAuthority;
  final String? approvedBy;

  bool get isApproved =>
      appointmentStatus == AppointmentStatus.mjpauApproved ||
      appointmentStatus == AppointmentStatus.accepted;

  bool get isAccepted => appointmentStatus == AppointmentStatus.accepted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SupervisionAppointment &&
          runtimeType == other.runtimeType &&
          appointmentId == other.appointmentId;

  @override
  int get hashCode => appointmentId.hashCode;

  @override
  String toString() =>
      'Supervision: $academicId -> $candidateId (${role.name}, status: ${appointmentStatus.name})';
}
