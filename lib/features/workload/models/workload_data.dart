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
    this.isTemporary = false,
    this.isTenureEnded = false,
    this.startingDate,
    this.tenureEndDate,
    this.offboardRemarks,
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
  final bool isTemporary;
  final bool isTenureEnded;
  final String? startingDate;
  final String? tenureEndDate;
  final String? offboardRemarks;

  bool get isTemporaryStaff =>
      isTemporary ||
      id.startsWith('temp') ||
      name.toLowerCase().contains('(temp)') ||
      role.toLowerCase().contains('temporary');

  StaffWorkload copyWith({
    String? id,
    String? name,
    String? role,
    int? openTasks,
    int? dueSoon,
    int? overdue,
    double? estimatedHours,
    double? actualHours,
    int? capacityPercentage,
    bool? isTemporary,
    bool? isTenureEnded,
    String? startingDate,
    String? tenureEndDate,
    String? offboardRemarks,
  }) {
    return StaffWorkload(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      openTasks: openTasks ?? this.openTasks,
      dueSoon: dueSoon ?? this.dueSoon,
      overdue: overdue ?? this.overdue,
      estimatedHours: estimatedHours ?? this.estimatedHours,
      actualHours: actualHours ?? this.actualHours,
      capacityPercentage: capacityPercentage ?? this.capacityPercentage,
      isTemporary: isTemporary ?? this.isTemporary,
      isTenureEnded: isTenureEnded ?? this.isTenureEnded,
      startingDate: startingDate ?? this.startingDate,
      tenureEndDate: tenureEndDate ?? this.tenureEndDate,
      offboardRemarks: offboardRemarks ?? this.offboardRemarks,
    );
  }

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
    this.dependsOnTaskIds = const [],
    this.evidenceReference,
    this.evidenceUrl,
    this.evidenceCapturedAt,
    this.evidenceCapturedBy,
    this.completedAt,
    this.progressPercentage,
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
  final List<String> dependsOnTaskIds;
  final String? evidenceReference;
  final String? evidenceUrl;
  final String? evidenceCapturedAt;
  final String? evidenceCapturedBy;
  final String? completedAt;
  final int? progressPercentage;

  int get progress {
    if (progressPercentage != null) return progressPercentage!;
    switch (status) {
      case TaskStatus.completed:
        return 100;
      case TaskStatus.inProgress:
        return 65;
      case TaskStatus.dueSoon:
        return 75;
      case TaskStatus.overdue:
        return 40;
      case TaskStatus.assigned:
        return 20;
      case TaskStatus.awaitingExternal:
        return 50;
      case TaskStatus.unassigned:
        return 0;
    }
  }

  bool get isCompleted => status == TaskStatus.completed;

  /// Evaluates whether this task is blocked by one or more incomplete prerequisite tasks.
  bool isBlockedByDependencies(Iterable<TeamTask> allTasks) {
    if (dependsOnTaskIds.isEmpty) return false;
    final taskMap = {for (final t in allTasks) t.id: t};
    for (final depId in dependsOnTaskIds) {
      final depTask = taskMap[depId];
      if (depTask == null || !depTask.isCompleted) {
        return true;
      }
    }
    return false;
  }

  /// Evaluates whether all prerequisites are met and task can be executed.
  bool isActionable(Iterable<TeamTask> allTasks) {
    return !isCompleted && !isBlockedByDependencies(allTasks);
  }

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
    List<String>? dependsOnTaskIds,
    String? evidenceReference,
    String? evidenceUrl,
    String? evidenceCapturedAt,
    String? evidenceCapturedBy,
    String? completedAt,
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
      dependsOnTaskIds: dependsOnTaskIds ?? this.dependsOnTaskIds,
      evidenceReference: evidenceReference ?? this.evidenceReference,
      evidenceUrl: evidenceUrl ?? this.evidenceUrl,
      evidenceCapturedAt: evidenceCapturedAt ?? this.evidenceCapturedAt,
      evidenceCapturedBy: evidenceCapturedBy ?? this.evidenceCapturedBy,
      completedAt: completedAt ?? this.completedAt,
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

/// Exception thrown when a circular dependency is detected in the DAG.
class DependencyCycleException implements Exception {
  const DependencyCycleException(this.cyclePath, [this.message = 'Circular dependency detected in task graph']);
  final List<String> cyclePath;
  final String message;
  @override
  String toString() => '$message: ${cyclePath.join(" -> ")}';
}

/// Exception thrown when a task references a non-existent predecessor ID.
class MissingDependencyException implements Exception {
  const MissingDependencyException(this.taskId, this.missingDependencyId);
  final String taskId;
  final String missingDependencyId;
  @override
  String toString() => 'Task $taskId references non-existent predecessor dependency $missingDependencyId';
}

/// Validation result for dependency graph integrity check.
class DependencyValidationResult {
  const DependencyValidationResult({
    required this.isValid,
    this.cycle,
    this.missingDependencies = const [],
    this.errorMessage,
  });

  final bool isValid;
  final List<String>? cycle;
  final List<String> missingDependencies;
  final String? errorMessage;
}

/// Generic Directed Acyclic Graph (DAG) Dependency Evaluation Engine for ORBIT.
class TaskDependencyEngine {
  const TaskDependencyEngine();

  /// Validates dependency graph integrity across all tasks.
  /// Checks for:
  /// 1. Missing dependency IDs.
  /// 2. Cycles / Deadlocks using Depth-First Search (DFS) graph traversal.
  static DependencyValidationResult validateGraph(Iterable<TeamTask> tasks) {
    final taskMap = {for (final t in tasks) t.id: t};
    final missing = <String>[];

    // 1. Check for missing references
    for (final task in tasks) {
      for (final depId in task.dependsOnTaskIds) {
        if (!taskMap.containsKey(depId)) {
          missing.add('${task.id} -> $depId');
        }
      }
    }

    if (missing.isNotEmpty) {
      return DependencyValidationResult(
        isValid: false,
        missingDependencies: missing,
        errorMessage: 'Graph contains missing predecessor dependencies: ${missing.join(", ")}',
      );
    }

    // 2. Cycle detection via 3-color DFS (0 = unvisited, 1 = visiting, 2 = visited)
    final state = <String, int>{};
    List<String>? detectedCycle;

    bool hasCycle(String current, List<String> path) {
      state[current] = 1; // Visiting
      path.add(current);
      final task = taskMap[current];
      if (task != null) {
        for (final depId in task.dependsOnTaskIds) {
          if (state[depId] == 1) {
            // Cycle detected!
            final cycleStartIndex = path.indexOf(depId);
            if (cycleStartIndex != -1) {
              detectedCycle = List.of(path.sublist(cycleStartIndex))..add(depId);
            } else {
              detectedCycle = [depId, current, depId];
            }
            return true;
          }
          if (state[depId] == null || state[depId] == 0) {
            if (hasCycle(depId, path)) return true;
          }
        }
      }
      path.removeLast();
      state[current] = 2; // Visited
      return false;
    }

    for (final task in tasks) {
      if (state[task.id] == null || state[task.id] == 0) {
        if (hasCycle(task.id, [])) {
          return DependencyValidationResult(
            isValid: false,
            cycle: detectedCycle,
            errorMessage: 'Circular dependency detected: ${detectedCycle?.join(" -> ")}',
          );
        }
      }
    }

    return const DependencyValidationResult(isValid: true);
  }

  /// Determines if a specific task is blocked by incomplete predecessors.
  static bool isTaskBlocked(TeamTask task, Iterable<TeamTask> allTasks) {
    return task.isBlockedByDependencies(allTasks);
  }

  /// Returns list of unsatisfied dependency task IDs for a given task.
  static List<String> getUnmetDependencies(TeamTask task, Iterable<TeamTask> allTasks) {
    if (task.dependsOnTaskIds.isEmpty) return const [];
    final taskMap = {for (final t in allTasks) t.id: t};
    final unmet = <String>[];
    for (final depId in task.dependsOnTaskIds) {
      final dep = taskMap[depId];
      if (dep == null || !dep.isCompleted) {
        unmet.add(depId);
      }
    }
    return unmet;
  }
}

/// Helper for calculating exact calendar months according to postgraduate examination regulations.
class CalendarMonthHelper {
  const CalendarMonthHelper();

  /// Calculates the number of days in a given month of a given year (accounts for leap years).
  static int getDaysInMonth(int year, int month) {
    if (month == 2) {
      final isLeap = (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
      return isLeap ? 29 : 28;
    }
    const days = [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    return days[month];
  }

  /// Adds N calendar months to the base date, handling month-end clamping and leap years.
  /// Example:
  ///   31 Aug 2026 + 1 month -> 30 Sep 2026
  ///   31 Jan 2026 + 1 month -> 28 Feb 2026
  ///   15 Dec 2026 + 1 month -> 15 Jan 2027
  static DateTime addCalendarMonths(DateTime baseDate, int monthsToAdd) {
    int newYear = baseDate.year;
    int newMonth = baseDate.month + monthsToAdd;
    while (newMonth > 12) {
      newYear += 1;
      newMonth -= 12;
    }
    final daysInNewMonth = getDaysInMonth(newYear, newMonth);
    final newDay = baseDate.day > daysInNewMonth ? daysInNewMonth : baseDate.day;
    return DateTime(newYear, newMonth, newDay, baseDate.hour, baseDate.minute, baseDate.second, baseDate.millisecond);
  }

  /// Adds exactly 1 calendar month to the base date (used for PGR12-1 Proposal Defence and PGR12-2 Viva Voce).
  static DateTime addOneCalendarMonth(DateTime baseDate) => addCalendarMonths(baseDate, 1);

  /// Formats date to YYYY-MM-DD
  static String formatIsoDate(DateTime date) {
    return '${date.year.toString().padLeft(4, "0")}-${date.month.toString().padLeft(2, "0")}-${date.day.toString().padLeft(2, "0")}';
  }

  /// Parses YYYY-MM-DD or standard ISO string safely
  static DateTime? tryParseDate(String dateStr) {
    return DateTime.tryParse(dateStr);
  }
}

/// Authoritative Business Rules for PGR12 Reading Periods.
///
/// - PGR12-1 (Proposal Defence): Assessor reading period = 1 CALENDAR MONTH from the ACTUAL proposal dispatch date.
/// - PGR12-2 (Viva Voce): Examiner reading period = 1 CALENDAR MONTH from the ACTUAL thesis dispatch date.
///
/// Rescheduling a session MUST NOT reset either reading-period clock.
class Pgr12ReadingPeriodRule {
  const Pgr12ReadingPeriodRule();

  /// Assessor reading period for PGR12-1 Proposal Defence: 1 calendar month.
  static const int pgr12_1ReadingMonths = 1;

  /// Examiner reading period for PGR12-2 Viva Voce: 1 calendar month.
  static const int pgr12_2ReadingMonths = 1;

  /// Resolves the mandatory reading period in calendar months for the given application type.
  static int getReadingPeriodMonths(String? applicationType) {
    if (applicationType == null) return pgr12_1ReadingMonths;
    final upper = applicationType.toUpperCase();
    if (upper.contains('PGR12-2') || upper.contains('VIVA') || upper.contains('EXAMINER')) {
      return pgr12_2ReadingMonths;
    }
    return pgr12_1ReadingMonths;
  }

  /// Computes the authoritative report reading due date from the actual dispatch date.
  static DateTime computeReadingDueDate(DateTime actualDispatchDate, String? applicationType) {
    final months = getReadingPeriodMonths(applicationType);
    return CalendarMonthHelper.addCalendarMonths(actualDispatchDate, months);
  }

  /// Computes the authoritative report reading due date string (YYYY-MM-DD) from the actual dispatch date.
  static String computeReadingDueDateString(DateTime actualDispatchDate, String? applicationType) {
    final dueDate = computeReadingDueDate(actualDispatchDate, applicationType);
    return CalendarMonthHelper.formatIsoDate(dueDate);
  }
}

/// Result of evaluating timeline conflict between reading due date and scheduled session date.
class TimelineGuardResult {
  const TimelineGuardResult({
    required this.hasConflict,
    required this.dispatchDate,
    required this.readingDueDate,
    required this.scheduledSessionDate,
    required this.statusLabel,
    this.conflictMessage,
  });

  final bool hasConflict;
  final DateTime dispatchDate;
  final DateTime readingDueDate;
  final DateTime scheduledSessionDate;
  final String statusLabel;
  final String? conflictMessage;

  bool get isValid => !hasConflict;
}

/// Timeline Guard to protect the mandatory reading period (1 mo for PD, 1 mo for Viva).
class TimelineGuard {
  const TimelineGuard();

  /// Validates that the scheduled session date is on or after the mandatory reading due date.
  /// Rule:
  ///   - PGR12-1 (PD): Reading Due Date = Dispatch Date + 1 Calendar Month
  ///   - PGR12-2 (Viva): Reading Due Date = Dispatch Date + 1 Calendar Month
  static TimelineGuardResult validate({
    required DateTime actualDispatchDate,
    required DateTime scheduledSessionDate,
    int? readingPeriodMonths,
    String? applicationType,
  }) {
    final effectiveMonths = readingPeriodMonths ?? Pgr12ReadingPeriodRule.getReadingPeriodMonths(applicationType);
    final readingDueDate = CalendarMonthHelper.addCalendarMonths(actualDispatchDate, effectiveMonths);
    final hasConflict = readingDueDate.isAfter(scheduledSessionDate);

    if (hasConflict) {
      final dispatchFormatted = CalendarMonthHelper.formatIsoDate(actualDispatchDate);
      final dueFormatted = CalendarMonthHelper.formatIsoDate(readingDueDate);
      final sessionFormatted = CalendarMonthHelper.formatIsoDate(scheduledSessionDate);
      return TimelineGuardResult(
        hasConflict: true,
        dispatchDate: actualDispatchDate,
        readingDueDate: readingDueDate,
        scheduledSessionDate: scheduledSessionDate,
        statusLabel: 'TIMELINE CONFLICT / REVIEW REQUIRED',
        conflictMessage: 'Scheduled session date ($sessionFormatted) occurs before the mandatory $effectiveMonths-calendar-month reading due date ($dueFormatted) computed from actual dispatch date ($dispatchFormatted). Review required.',
      );
    }

    return TimelineGuardResult(
      hasConflict: false,
      dispatchDate: actualDispatchDate,
      readingDueDate: readingDueDate,
      scheduledSessionDate: scheduledSessionDate,
      statusLabel: 'TIMELINE VALID',
    );
  }
}

