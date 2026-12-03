import 'package:flutter/foundation.dart';
import '../../../config/institution_config.dart';
import '../data/mock_workload_repository.dart';
import '../models/workload_data.dart';

/// ViewModel managing state for Team Workload & Assignment Centre.
class WorkloadViewModel extends ChangeNotifier {
  WorkloadViewModel({
    MockWorkloadRepository? repository,
    InstitutionConfig config = InstitutionConfig.current,
  })  : _repository = repository ?? const MockWorkloadRepository(),
        _monthlySalaryAndBenefits = config.defaultMonthlySalaryAndBenefits,
        _workingDaysPerMonth = config.defaultWorkingDaysPerMonth,
        _workingHoursPerDay = config.defaultWorkingHoursPerDay,
        _developmentCost = config.defaultDevelopmentCost,
        _annualMaintenanceCost = config.defaultAnnualMaintenanceCost {
    _loadData();
  }

  final MockWorkloadRepository _repository;

  late WorkloadSummaryMetrics _summaryMetrics;
  late List<StaffWorkload> _staffWorkloads;
  late List<TeamTask> _tasks;
  late ManHourCategoryBreakdown _manHourBreakdown;
  late List<StaffManHourMetric> _staffManHours;
  late List<ProcessComparisonItem> _processComparisons;

  String _taskStatusFilter = 'All';
  String? _staffFilter;
  String? _selectedStaffId;
  String _activeUser = '';

  // Configurable Labour Model Parameters
  double _monthlySalaryAndBenefits;
  int _workingDaysPerMonth;
  int _workingHoursPerDay;
  double _developmentCost;
  double _annualMaintenanceCost;

  // Getters
  WorkloadSummaryMetrics get summaryMetrics => _summaryMetrics;
  List<StaffWorkload> get staffWorkloads => _staffWorkloads.where((s) => !s.isTenureEnded).toList();
  List<StaffWorkload> get allStaffWorkloads => _staffWorkloads;
  List<StaffWorkload> get offboardedStaffWorkloads => _staffWorkloads.where((s) => s.isTenureEnded).toList();
  List<TeamTask> get tasks => _tasks;
  ManHourCategoryBreakdown get manHourBreakdown => _manHourBreakdown;
  List<StaffManHourMetric> get staffManHours => _staffManHours;
  List<ProcessComparisonItem> get processComparisons => _processComparisons;

  String get taskStatusFilter => _taskStatusFilter;
  String? get staffFilter => _staffFilter;
  String? get selectedStaffId => _selectedStaffId;
  String get activeUser =>
      _activeUser.isNotEmpty ? _activeUser : InstitutionConfig.activeProfile.name;

  /// Helper to normalize and match staff/officer names seamlessly across M01/M02/M03 modules
  static bool isMatchingStaff(String ownerName, String targetName) {
    if (ownerName == targetName) return true;
    if (ownerName.isEmpty || targetName.isEmpty) return false;
    final oClean = ownerName.replaceAll('Officer', 'Staff').trim().toLowerCase();
    final tClean = targetName.replaceAll('Officer', 'Staff').trim().toLowerCase();
    if (oClean == tClean) return true;
    if (oClean.contains(tClean) || tClean.contains(oClean)) return true;
    // Harmonize legacy Prototype Officer/Staff A-D strings to real OUMGC officers
    if ((oClean.contains('munira') && (tClean.contains('prototype staff a') || tClean.contains('prototype staff c') || tClean.contains('mahmud'))) ||
        (tClean.contains('munira') && (oClean.contains('prototype staff a') || oClean.contains('prototype staff c') || oClean.contains('mahmud')))) {
      return true;
    }
    if ((oClean.contains('azrul') && tClean.contains('prototype staff b')) ||
        (tClean.contains('azrul') && oClean.contains('prototype staff b'))) {
      return true;
    }
    if ((oClean.contains('siti aminah') && tClean.contains('prototype staff d')) ||
        (tClean.contains('siti aminah') && oClean.contains('prototype staff d'))) {
      return true;
    }
    return false;
  }

  /// Tasks assigned to the currently active user (My Tasks view).
  List<TeamTask> get myTasks {
    final active = activeUser;
    return _tasks
        .where((t) =>
            isMatchingStaff(t.primaryOwner, active) ||
            isMatchingStaff(t.backupOwner, active))
        .toList();
  }

  /// Tasks assigned to a specific staff/officer member.
  List<TeamTask> getTasksForStaff(String staffIdOrName) {
    return _tasks
        .where((t) =>
            isMatchingStaff(t.primaryOwner, staffIdOrName) ||
            isMatchingStaff(t.backupOwner, staffIdOrName) ||
            t.primaryOwner.toLowerCase().contains(staffIdOrName.toLowerCase()) ||
            t.backupOwner.toLowerCase().contains(staffIdOrName.toLowerCase()))
        .toList();
  }

  /// Manager Oversight Metrics
  int get newlyGeneratedExecutionTasksCount =>
      _tasks.where((t) => t.isExecutionTask || t.operationalHandoffId != null).length;

  int get awaitingAssignmentTasksCount =>
      _tasks.where((t) => t.status == TaskStatus.unassigned || t.primaryOwner == 'Unassigned').length;

  int get awaitingExecutionTasksCount =>
      _tasks.where((t) =>
          (t.isExecutionTask || t.operationalHandoffId != null) &&
          t.status != TaskStatus.awaitingExternal &&
          t.status != TaskStatus.completed).length;

  int get blockedPendingConditionsCount =>
      _tasks.where((t) =>
          (t.isExecutionTask || t.operationalHandoffId != null) &&
          (t.executionStatusLabel?.contains('Pending Condition') ?? false)).length;

  int get overdueTasksCount =>
      _tasks.where((t) => t.status == TaskStatus.overdue).length;

  double get monthlySalaryAndBenefits => _monthlySalaryAndBenefits;
  int get workingDaysPerMonth => _workingDaysPerMonth;
  int get workingHoursPerDay => _workingHoursPerDay;
  double get developmentCost => _developmentCost;
  double get annualMaintenanceCost => _annualMaintenanceCost;

  /// Derived Hourly Labour Cost:
  /// (Monthly Salary + Benefits) / (Working Days) / (Working Hours)
  double get calculatedHourlyLabourRate {
    if (_workingDaysPerMonth <= 0 || _workingHoursPerDay <= 0) return 0.0;
    return _monthlySalaryAndBenefits /
        _workingDaysPerMonth /
        _workingHoursPerDay;
  }

  /// Total Hours Released per year across standard academic workflows.
  double get totalHoursReleasedPerYear {
    return _processComparisons.fold(
      0.0,
      (sum, item) => sum + (item.releasedHoursPerCase * item.annualCaseVolume),
    );
  }

  /// Annual Capacity Value Released (monetary equivalent of released staff capacity for redeployment).
  double get annualCapacityValueReleased {
    return totalHoursReleasedPerYear * calculatedHourlyLabourRate;
  }

  /// Compatibility alias
  double get totalLabourValueReleased => annualCapacityValueReleased;

  /// Net Annual Operational Value After Operating Costs (Annual Capacity Value - Annual Operating Cost).
  double get netAnnualCapacityValue {
    return annualCapacityValueReleased - _annualMaintenanceCost;
  }

  /// Compatibility alias
  double get netAnnualSavings => netAnnualCapacityValue;

  /// Simple Payback Period in Months = (Development Cost / Net Annual Capacity Value) * 12.
  /// Returns null if net annual capacity value <= 0.
  double? get calculatedPaybackPeriodMonths {
    if (netAnnualCapacityValue <= 0) return null;
    return (_developmentCost / netAnnualCapacityValue) * 12.0;
  }

  /// 3-Year Total Cost of Ownership = Development Cost + (3 * Annual Operating Cost).
  double get threeYearTotalCost {
    return _developmentCost + (3.0 * _annualMaintenanceCost);
  }

  /// 3-Year Total Capacity Value = 3 * Annual Capacity Value Released.
  double get threeYearTotalCapacityValue {
    return 3.0 * annualCapacityValueReleased;
  }

  /// 3-Year Net Cumulative Value = 3-Year Total Capacity Value - 3-Year Total Cost.
  double get threeYearNetValue {
    return threeYearTotalCapacityValue - threeYearTotalCost;
  }

  /// 3-Year Benefit-Cost Ratio (BCR Multiplier) = 3-Year Total Capacity Value / 3-Year Total Cost.
  double get calculatedRoiMultiplier {
    if (threeYearTotalCost <= 0) return 1.0;
    return threeYearTotalCapacityValue / threeYearTotalCost;
  }

  /// 3-Year Return on Investment (ROI Percentage) = (3-Year Net Value / 3-Year Total Cost) * 100%.
  double get calculatedRoiPercentage {
    if (threeYearTotalCost <= 0) return 0.0;
    return (threeYearNetValue / threeYearTotalCost) * 100.0;
  }

  /// Filtered tasks on the Task Board.
  List<TeamTask> get filteredTasks {
    return _tasks.where((task) {
      if (_staffFilter != null &&
          _staffFilter != 'All' &&
          !isMatchingStaff(task.primaryOwner, _staffFilter!) &&
          !isMatchingStaff(task.backupOwner, _staffFilter!)) {
        return false;
      }

      switch (_taskStatusFilter) {
        case 'Unassigned':
          return task.status == TaskStatus.unassigned;
        case 'Assigned':
          return task.status == TaskStatus.assigned ||
              task.status == TaskStatus.inProgress;
        case 'Due Soon':
          return task.status == TaskStatus.dueSoon;
        case 'Overdue':
          return task.status == TaskStatus.overdue;
        case 'Awaiting External Party':
          return task.status == TaskStatus.awaitingExternal;
        case 'Completed':
          return task.status == TaskStatus.completed;
        case 'All':
        default:
          return true;
      }
    }).toList();
  }

  void _loadData() {
    _summaryMetrics = _repository.getSummaryMetrics();
    _staffWorkloads = List.of(_repository.getStaffWorkloads());
    _tasks = List.of(_repository.getInitialTasks());
    _manHourBreakdown = _repository.getManHourBreakdown();
    _staffManHours = List.of(_repository.getStaffManHours());
    _processComparisons = List.of(_repository.getProcessComparisons());
    _updateSummaryMetrics();
  }

  void setTaskStatusFilter(String filter) {
    _taskStatusFilter = filter;
    notifyListeners();
  }

  void setStaffFilter(String? staffName) {
    _staffFilter = staffName;
    notifyListeners();
  }

  void selectStaff(String? staffId) {
    _selectedStaffId = staffId;
    notifyListeners();
  }

  void setActiveUser(String userName) {
    _activeUser = userName;
    for (final profile in InstitutionConfig.availableProfiles) {
      if (isMatchingStaff(profile.name, userName) || profile.id == userName) {
        InstitutionConfig.setActiveProfile(profile);
        break;
      }
    }
    notifyListeners();
  }

  /// Reload tasks from repository (e.g. after newly generated governance handoffs).
  void reloadTasks() {
    _tasks = List.of(_repository.getInitialTasks());
    _updateSummaryMetrics();
    notifyListeners();
  }

  /// Add a temporary officer to the team workload roster
  void addTemporaryOfficer({
    required String name,
    required String role,
    double estimatedHours = 20.0,
    int capacityPercentage = 40,
    String? contractDuration,
    String? startingDate,
  }) {
    final cleanName = name.trim();
    final displayName = cleanName.toLowerCase().contains('(temp)')
        ? cleanName
        : '$cleanName (Temp)';
    final id = 'temp-${DateTime.now().millisecondsSinceEpoch}';
    final newOfficer = StaffWorkload(
      id: id,
      name: displayName,
      role: role.isNotEmpty ? role : 'Temporary Research Operations Officer',
      openTasks: 0,
      dueSoon: 0,
      overdue: 0,
      estimatedHours: estimatedHours,
      actualHours: 0.0,
      capacityPercentage: capacityPercentage,
      isTemporary: true,
      startingDate: startingDate ?? '10 Nov 2026',
    );
    _staffWorkloads = [..._staffWorkloads, newOfficer];
    notifyListeners();
  }

  /// Concludes tenure of an existing temporary officer, reallocating active open tasks while
  /// permanently archiving and preserving all task history and completed audit logs.
  void endTemporaryOfficerTenure({
    required String staffId,
    required String reason,
    String reassignOpenTasksTo = 'Nor Munira Binti Mahmood',
  }) {
    final idx = _staffWorkloads.indexWhere((s) => s.id == staffId);
    if (idx == -1) return;

    final targetStaff = _staffWorkloads[idx];

    // Reassign open/in-progress tasks to designated permanent staff member
    _tasks = _tasks.map((task) {
      final isAssigned = isMatchingStaff(task.primaryOwner, targetStaff.name) ||
          isMatchingStaff(task.backupOwner, targetStaff.name);
      final isOpen = task.status != TaskStatus.completed;
      if (isAssigned && isOpen) {
        return task.copyWith(
          primaryOwner: reassignOpenTasksTo,
          reassignReason: 'Tenure concluded: Transferred from ${targetStaff.name}. Reason: $reason',
        );
      }
      return task;
    }).toList();

    MockWorkloadRepository.persistTasks(_tasks);

    // Mark staff as offboarded / tenure ended (preserves record and task history)
    _staffWorkloads[idx] = targetStaff.copyWith(
      isTenureEnded: true,
      tenureEndDate: '10 Nov 2026',
      offboardRemarks: reason,
      openTasks: 0,
      dueSoon: 0,
      overdue: 0,
    );

    _updateSummaryMetrics();
    notifyListeners();
  }

  /// Add a new task to the team docket.
  void assignNewTask(TeamTask newTask) {
    _tasks = [newTask, ..._tasks];
    MockWorkloadRepository.persistTasks(_tasks);
    _updateSummaryMetrics();
    notifyListeners();
  }

  /// Reassigns a task to new primary and backup owners with an audit reason.
  void reassignTask({
    required String taskId,
    required String newPrimaryOwner,
    required String newBackupOwner,
    required String reason,
  }) {
    _tasks = _tasks.map((task) {
      if (task.id == taskId) {
        return task.copyWith(
          primaryOwner: newPrimaryOwner,
          backupOwner: newBackupOwner,
          reassignReason: reason,
        );
      }
      return task;
    }).toList();
    MockWorkloadRepository.persistTasks(_tasks);
    _updateSummaryMetrics();
    notifyListeners();
  }

  /// Update task status and completion evidence safely with audit preservation.
  bool updateTaskStatusAndEvidence({
    required String taskId,
    required TaskStatus newStatus,
    String? actor,
    String? evidenceReference,
    String? evidenceUrl,
    double? actualHours,
  }) {
    final success = MockWorkloadRepository.updateTaskStatusAndEvidence(
      taskId: taskId,
      newStatus: newStatus,
      actor: actor,
      evidenceReference: evidenceReference,
      evidenceUrl: evidenceUrl,
      actualHours: actualHours,
    );
    if (success) {
      reloadTasks();
    }
    return success;
  }

  /// Complete a task with mandatory or optional completion evidence.
  bool completeTaskWithEvidence({
    required String taskId,
    required String actor,
    String? evidenceReference,
    String? evidenceUrl,
    double? actualHours,
  }) {
    return updateTaskStatusAndEvidence(
      taskId: taskId,
      newStatus: TaskStatus.completed,
      actor: actor,
      evidenceReference: evidenceReference,
      evidenceUrl: evidenceUrl,
      actualHours: actualHours,
    );
  }

  /// Evaluates whether a specific task is blocked by incomplete predecessor tasks.
  bool isTaskBlocked(TeamTask task) {
    return task.isBlockedByDependencies(_tasks);
  }

  /// Returns list of unsatisfied dependency task IDs for a given task.
  List<String> getUnmetDependencies(TeamTask task) {
    return TaskDependencyEngine.getUnmetDependencies(task, _tasks);
  }

  /// Validates dependency graph integrity across all active tasks.
  DependencyValidationResult validateTaskGraph() {
    return TaskDependencyEngine.validateGraph(_tasks);
  }

  /// Update configurable labour model inputs.
  void updateCostingParameters({
    double? monthlySalaryAndBenefits,
    int? workingDaysPerMonth,
    int? workingHoursPerDay,
    double? developmentCost,
    double? annualMaintenanceCost,
  }) {
    if (monthlySalaryAndBenefits != null) {
      _monthlySalaryAndBenefits = monthlySalaryAndBenefits;
    }
    if (workingDaysPerMonth != null) {
      _workingDaysPerMonth = workingDaysPerMonth;
    }
    if (workingHoursPerDay != null) {
      _workingHoursPerDay = workingHoursPerDay;
    }
    if (developmentCost != null) {
      _developmentCost = developmentCost;
    }
    if (annualMaintenanceCost != null) {
      _annualMaintenanceCost = annualMaintenanceCost;
    }
    notifyListeners();
  }

  void _updateSummaryMetrics() {
    final unassigned =
        _tasks.where((t) => t.status == TaskStatus.unassigned).length;
    final overdue =
        _tasks.where((t) => t.status == TaskStatus.overdue).length;

    _summaryMetrics = WorkloadSummaryMetrics(
      staffNearOverCapacity: _summaryMetrics.staffNearOverCapacity,
      overdueTeamTasks: overdue,
      unassignedTasks: unassigned,
      tasksDueThisWeek: _summaryMetrics.tasksDueThisWeek,
      highestWorkloadStaff: _summaryMetrics.highestWorkloadStaff,
      highestWorkloadPercentage: _summaryMetrics.highestWorkloadPercentage,
      availableCapacityStaff: _summaryMetrics.availableCapacityStaff,
      availableCapacityPercentage: _summaryMetrics.availableCapacityPercentage,
    );
  }
}
