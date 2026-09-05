import '../../../../shared/widgets/orbit_badge.dart';

enum TaskPriority {
  critical,
  high,
  medium,
  low,
}

enum TaskStatus {
  unassigned,
  assigned,
  inProgress,
  dueSoon,
  overdue,
  awaitingExternal,
  completed,
}

/// Fictional staff capacity model for OUMGC operations.
class StaffWorkload {
  const StaffWorkload({
    required this.id,
    required this.name,
    required this.role,
    required this.openTasks,
    required this.dueSoon,
    required this.overdue,
    required this.estimatedHours,
    required this.actualHours,
    required this.capacityPercentage,
  });

  final String id;
  final String name;
  final String role;
  final int openTasks;
  final int dueSoon;
  final int overdue;
  final double estimatedHours;
  final double actualHours;
  final int capacityPercentage;

  OrbitBadgeVariant get capacityVariant {
    if (capacityPercentage >= 90) return OrbitBadgeVariant.critical;
    if (capacityPercentage >= 80) return OrbitBadgeVariant.warning;
    if (capacityPercentage <= 50) return OrbitBadgeVariant.success;
    return OrbitBadgeVariant.secondary;
  }

  String get capacityStatusLabel {
    if (capacityPercentage >= 90) return 'High / Overloaded';
    if (capacityPercentage >= 80) return 'Moderate High';
    if (capacityPercentage <= 50) return 'Healthy Available';
    return 'Optimal Capacity';
  }
}

/// Operational task reflecting the approved 4-tier ownership model:
/// Team Ownership + Primary Owner + Backup Owner + Manager Oversight
class TeamTask {
  const TeamTask({
    required this.id,
    required this.title,
    required this.category,
    this.caseReference,
    required this.primaryOwner,
    required this.backupOwner,
    this.managerOversight = 'Prototype Manager (OUMGC)',
    required this.priority,
    required this.dueDate,
    required this.estimatedEffortHours,
    this.actualEffortHours = 0.0,
    required this.status,
    this.instructions,
    this.reassignReason,
    this.candidateId,
    this.governanceCaseId,
    this.mjpauDecisionId,
    this.operationalHandoffId,
    this.committeeCycle,
    this.applicationType,
    this.isExecutionTask = false,
    this.executionStatusLabel,
    this.conditionsText,
  });

  final String id;
  final String title;
  final String category;
  final String? caseReference;
  final String primaryOwner;
  final String backupOwner;
  final String managerOversight;
  final TaskPriority priority;
  final String dueDate;
  final double estimatedEffortHours;
  final double actualEffortHours;
  final TaskStatus status;
  final String? instructions;
  final String? reassignReason;
  final String? candidateId;
  final String? governanceCaseId;
  final String? mjpauDecisionId;
  final String? operationalHandoffId;
  final String? committeeCycle;
  final String? applicationType;
  final bool isExecutionTask;
  final String? executionStatusLabel;
  final String? conditionsText;

  TeamTask copyWith({
    String? title,
    String? category,
    String? caseReference,
    String? primaryOwner,
    String? backupOwner,
    String? managerOversight,
    TaskPriority? priority,
    String? dueDate,
    double? estimatedEffortHours,
    double? actualEffortHours,
    TaskStatus? status,
    String? instructions,
    String? reassignReason,
    String? candidateId,
    String? governanceCaseId,
    String? mjpauDecisionId,
    String? operationalHandoffId,
    String? committeeCycle,
    String? applicationType,
    bool? isExecutionTask,
    String? executionStatusLabel,
    String? conditionsText,
  }) {
    return TeamTask(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      caseReference: caseReference ?? this.caseReference,
      primaryOwner: primaryOwner ?? this.primaryOwner,
      backupOwner: backupOwner ?? this.backupOwner,
      managerOversight: managerOversight ?? this.managerOversight,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      estimatedEffortHours: estimatedEffortHours ?? this.estimatedEffortHours,
      actualEffortHours: actualEffortHours ?? this.actualEffortHours,
      status: status ?? this.status,
      instructions: instructions ?? this.instructions,
      reassignReason: reassignReason ?? this.reassignReason,
      candidateId: candidateId ?? this.candidateId,
      governanceCaseId: governanceCaseId ?? this.governanceCaseId,
      mjpauDecisionId: mjpauDecisionId ?? this.mjpauDecisionId,
      operationalHandoffId: operationalHandoffId ?? this.operationalHandoffId,
      committeeCycle: committeeCycle ?? this.committeeCycle,
      applicationType: applicationType ?? this.applicationType,
      isExecutionTask: isExecutionTask ?? this.isExecutionTask,
      executionStatusLabel: executionStatusLabel ?? this.executionStatusLabel,
      conditionsText: conditionsText ?? this.conditionsText,
    );
  }

  OrbitBadgeVariant get priorityVariant {
    switch (priority) {
      case TaskPriority.critical:
        return OrbitBadgeVariant.critical;
      case TaskPriority.high:
        return OrbitBadgeVariant.warning;
      case TaskPriority.medium:
        return OrbitBadgeVariant.primary;
      case TaskPriority.low:
        return OrbitBadgeVariant.neutral;
    }
  }

  String get priorityLabel {
    switch (priority) {
      case TaskPriority.critical:
        return 'Critical';
      case TaskPriority.high:
        return 'High';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.low:
        return 'Low';
    }
  }

  OrbitBadgeVariant get statusVariant {
    switch (status) {
      case TaskStatus.unassigned:
        return OrbitBadgeVariant.neutral;
      case TaskStatus.assigned:
        return OrbitBadgeVariant.primary;
      case TaskStatus.inProgress:
        return OrbitBadgeVariant.secondary;
      case TaskStatus.dueSoon:
        return OrbitBadgeVariant.warning;
      case TaskStatus.overdue:
        return OrbitBadgeVariant.critical;
      case TaskStatus.awaitingExternal:
        return OrbitBadgeVariant.info;
      case TaskStatus.completed:
        return OrbitBadgeVariant.success;
    }
  }

  String get statusLabel {
    if (executionStatusLabel != null && executionStatusLabel!.isNotEmpty) {
      return executionStatusLabel!;
    }
    switch (status) {
      case TaskStatus.unassigned:
        return 'Unassigned';
      case TaskStatus.assigned:
        return 'Assigned';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.dueSoon:
        return 'Due Soon';
      case TaskStatus.overdue:
        return 'Overdue';
      case TaskStatus.awaitingExternal:
        return 'Awaiting External Party';
      case TaskStatus.completed:
        return 'Completed';
    }
  }
}

/// Man-Hour effort vs elapsed duration model.
class ManHourCategoryBreakdown {
  const ManHourCategoryBreakdown({
    required this.activeProcessingHours,
    required this.meetingSessionHours,
    required this.reworkHours,
    required this.adminHandlingHours,
    required this.waitingTimeDaysElapsed,
    required this.automatedHoursEquivalent,
    required this.totalElapsedProcessDays,
  });

  final double activeProcessingHours;
  final double meetingSessionHours;
  final double reworkHours;
  final double adminHandlingHours;
  final double waitingTimeDaysElapsed;
  final double automatedHoursEquivalent;
  final double totalElapsedProcessDays;

  double get totalActualStaffHours =>
      activeProcessingHours +
      meetingSessionHours +
      reworkHours +
      adminHandlingHours;
}

/// Staff-level man-hour performance metrics.
class StaffManHourMetric {
  const StaffManHourMetric({
    required this.staffName,
    required this.actualWorkingHours,
    required this.estimatedHours,
    required this.completedTasks,
    required this.reworkHours,
    required this.meetingHours,
    required this.adminHours,
    required this.waitingRelatedElapsedDays,
    required this.automationSupportedHours,
  });

  final String staffName;
  final double actualWorkingHours;
  final double estimatedHours;
  final int completedTasks;
  final double reworkHours;
  final double meetingHours;
  final double adminHours;
  final double waitingRelatedElapsedDays;
  final double automationSupportedHours;
}

/// Labour Cost & Process Comparison model.
class ProcessComparisonItem {
  const ProcessComparisonItem({
    required this.workflowName,
    required this.beforeOrbitStaffHours,
    required this.afterOrbitStaffHours,
    required this.systemAssistedHours,
    required this.releasedHoursPerCase,
    required this.annualCaseVolume,
  });

  final String workflowName;
  final double beforeOrbitStaffHours;
  final double afterOrbitStaffHours;
  final double systemAssistedHours;
  final double releasedHoursPerCase;
  final int annualCaseVolume;
}

/// Summary metrics displayed on dashboard preview card.
class WorkloadSummaryMetrics {
  const WorkloadSummaryMetrics({
    required this.staffNearOverCapacity,
    required this.overdueTeamTasks,
    required this.unassignedTasks,
    required this.tasksDueThisWeek,
    required this.highestWorkloadStaff,
    required this.highestWorkloadPercentage,
    required this.availableCapacityStaff,
    required this.availableCapacityPercentage,
  });

  final int staffNearOverCapacity;
  final int overdueTeamTasks;
  final int unassignedTasks;
  final int tasksDueThisWeek;
  final String highestWorkloadStaff;
  final int highestWorkloadPercentage;
  final String availableCapacityStaff;
  final int availableCapacityPercentage;

  /// Compatibility alias
  int get staffAtHighCapacity => staffNearOverCapacity;
}
