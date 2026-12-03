import 'assessment_attempt_models.dart';

/// Canonical Research Stage, Outcome, and Gate Models for ORBIT.
///
/// Derived authoritatively from ORBIT_Research_Stage_Canonical_Reference_v1.md.
/// Strictly defines the 19 approved research stages.

class ResearchStageDefinition {
  const ResearchStageDefinition({
    required this.stageCode,
    required this.stageName,
    required this.phaseName,
    this.isRepeatLoop = false,
    required this.sequenceOrder,
    this.description,
  });

  /// Stage identifier (e.g., 'PRE-01', 'PRP-01', 'THS-01', 'VVA-01', 'CMP-01')
  final String stageCode;

  /// Human-readable title
  final String stageName;

  /// High-level lifecycle phase ('Pre-Research', 'Proposal Phase', 'Proposal Repeat Loop', 'Thesis Phase', 'Viva Phase', 'Viva Repeat Loop', 'Completion Phase')
  final String phaseName;

  /// True if stage belongs to a resubmission loop (PRP-R1..R3, VVA-R1..R3)
  final bool isRepeatLoop;

  /// Natural pipeline sequence order (1..19)
  final int sequenceOrder;

  final String? description;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResearchStageDefinition &&
          runtimeType == other.runtimeType &&
          stageCode == other.stageCode;

  @override
  int get hashCode => stageCode.hashCode;

  @override
  String toString() => '$stageCode: $stageName ($phaseName)';
}

class ResearchOutcomeDefinition {
  const ResearchOutcomeDefinition({
    required this.outcomeCode,
    required this.outcomeName,
    required this.assessmentType,
    required this.isResubmission,
    required this.maximumDurationMonths,
    this.description,
  });

  final String outcomeCode;
  final String outcomeName;
  final AssessmentType assessmentType;
  final bool isResubmission;
  final int maximumDurationMonths;
  final String? description;

  @override
  String toString() => '$outcomeCode ($outcomeName, resub: $isResubmission)';
}

class ProgressionGateDefinition {
  const ProgressionGateDefinition({
    required this.gateCode,
    required this.gateName,
    required this.clearingStageCode,
    required this.description,
  });

  final String gateCode;
  final String gateName;
  final String clearingStageCode;
  final String description;

  @override
  String toString() => '$gateCode: $gateName';
}

/// Immutable Candidate Stage Transition History Entity.
class CandidateStageHistory {
  const CandidateStageHistory({
    required this.stageHistoryId,
    required this.candidateId,
    required this.stageCode,
    required this.enteredAt,
    this.exitedAt,
    required this.enteredSemesterCode,
    this.exitedSemesterCode,
    required this.triggerEvent,
    this.attemptNo = 1,
    this.outcomeCode,
    this.progressionGateCode,
    required this.createdAt,
  });

  final String stageHistoryId;
  final String candidateId;
  final String stageCode;
  final DateTime enteredAt;
  final DateTime? exitedAt;
  final String enteredSemesterCode;
  final String? exitedSemesterCode;
  final String triggerEvent;
  final int attemptNo;
  final String? outcomeCode;
  final String? progressionGateCode;
  final DateTime createdAt;

  @override
  String toString() =>
      'History: $candidateId -> $stageCode ($enteredSemesterCode, attempt #$attemptNo)';
}
