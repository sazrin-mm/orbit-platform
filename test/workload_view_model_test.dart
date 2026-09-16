import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/workload/data/mock_workload_repository.dart';
import 'package:orbit_platform/features/workload/models/workload_data.dart';
import 'package:orbit_platform/features/workload/view_models/workload_view_model.dart';

void main() {
  group('WorkloadViewModel Unit Tests', () {
    late WorkloadViewModel viewModel;

    setUp(() {
      viewModel = WorkloadViewModel(
        repository: const MockWorkloadRepository(),
      );
    });

    test('Initializes with fictional staff members including Prototype Staff and Officers', () {
      expect(viewModel.staffWorkloads.length, equals(8));
      expect(viewModel.staffWorkloads[0].name, equals('Prototype Staff A'));
      expect(viewModel.staffWorkloads[0].capacityPercentage, equals(84));
      expect(viewModel.staffWorkloads[1].name, equals('Prototype Staff B'));
      expect(viewModel.staffWorkloads[1].capacityPercentage, equals(63));
      expect(viewModel.staffWorkloads[2].name, equals('Prototype Staff C'));
      expect(viewModel.staffWorkloads[2].capacityPercentage, equals(96));
      expect(viewModel.staffWorkloads[3].name, equals('Prototype Staff D'));
      expect(viewModel.staffWorkloads[3].capacityPercentage, equals(48));
    });

    test('Initializes with summary metrics for dashboard preview', () {
      final summary = viewModel.summaryMetrics;
      expect(summary.staffNearOverCapacity, equals(2));
      expect(summary.staffAtHighCapacity, equals(2));
      expect(summary.overdueTeamTasks, equals(11));
      expect(summary.unassignedTasks, equals(4));
      expect(summary.tasksDueThisWeek, equals(28));
      expect(summary.highestWorkloadStaff, equals('Prototype Staff C'));
      expect(summary.highestWorkloadPercentage, equals(96));
      expect(summary.availableCapacityStaff, equals('Prototype Staff D'));
      expect(summary.availableCapacityPercentage, equals(48));
    });

    test('Calculates hourly labour rate using formula: Salary / 26 / 8', () {
      // Default: RM 4,500 / 26 / 8 = RM 21.6346...
      expect(
        viewModel.calculatedHourlyLabourRate,
        closeTo(21.634, 0.01),
      );

      // Updating parameters dynamically recalculates rate
      viewModel.updateCostingParameters(
        monthlySalaryAndBenefits: 5200,
        workingDaysPerMonth: 26,
        workingHoursPerDay: 8,
      );
      // 5200 / 26 / 8 = 25.0
      expect(viewModel.calculatedHourlyLabourRate, equals(25.0));
    });

    test('Assigns new task and updates task list', () {
      final initialCount = viewModel.tasks.length;

      final newTask = const TeamTask(
        id: 'tsk-test-01',
        title: 'New Examination Docket Audit',
        category: 'Viva Examination',
        caseReference: 'CGS-2024-9901 · Test Candidate',
        primaryOwner: 'Prototype Staff D',
        backupOwner: 'Prototype Staff A',
        priority: TaskPriority.high,
        dueDate: '08 Sep 2026',
        estimatedEffortHours: 3.0,
        status: TaskStatus.assigned,
      );

      viewModel.assignNewTask(newTask);
      expect(viewModel.tasks.length, equals(initialCount + 1));
      expect(viewModel.tasks.first.title, equals('New Examination Docket Audit'));
    });

    test('Reassigns task and records audit reason', () {
      final taskId = viewModel.tasks.first.id;

      viewModel.reassignTask(
        taskId: taskId,
        newPrimaryOwner: 'Prototype Staff D',
        newBackupOwner: 'Prototype Staff B',
        reason: 'Workload balancing test',
      );

      final updatedTask = viewModel.tasks.firstWhere((t) => t.id == taskId);
      expect(updatedTask.primaryOwner, equals('Prototype Staff D'));
      expect(updatedTask.backupOwner, equals('Prototype Staff B'));
      expect(updatedTask.reassignReason, equals('Workload balancing test'));
    });

    test('Calculates mathematically reconciled financial model', () {
      // Total hours released = 2,392.5 hrs
      expect(viewModel.totalHoursReleasedPerYear, closeTo(2392.5, 1.0));

      // Annual Capacity Value = 2392.5 * 21.6346 = RM 51,760.80
      expect(viewModel.annualCapacityValueReleased, closeTo(51760.80, 50.0));

      // Net Annual Capacity Value = 51760.80 - 12000 = RM 39,760.80
      expect(viewModel.netAnnualCapacityValue, closeTo(39760.80, 50.0));

      // Payback Months = (50000 / 39760.80) * 12 = 15.09 months (~1.3 years)
      expect(viewModel.calculatedPaybackPeriodMonths, isNotNull);
      expect(viewModel.calculatedPaybackPeriodMonths!, closeTo(15.1, 0.5));

      // 3-Year TCO = 50000 + 3(12000) = RM 86,000
      expect(viewModel.threeYearTotalCost, equals(86000.0));

      // 3-Year Total Capacity Value = 3 * 51760.80 = RM 155,282.40
      expect(viewModel.threeYearTotalCapacityValue, closeTo(155282.40, 100.0));

      // 3-Year Net Value = 155282.40 - 86000 = RM 69,282.40
      expect(viewModel.threeYearNetValue, closeTo(69282.40, 100.0));

      // 3-Year BCR Multiplier = 155282.40 / 86000 = 1.81x
      expect(viewModel.calculatedRoiMultiplier, closeTo(1.81, 0.05));

      // 3-Year ROI % = (69282.40 / 86000) * 100% = +80.6%
      expect(viewModel.calculatedRoiPercentage, closeTo(80.6, 1.0));
    });
  });
}
