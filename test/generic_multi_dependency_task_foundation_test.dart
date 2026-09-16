import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/workload/data/mock_workload_repository.dart';
import 'package:orbit_platform/features/workload/models/workload_data.dart';
import 'package:orbit_platform/features/workload/view_models/workload_view_model.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    MockGovernanceRepository.resetPersistedData();
    MockWorkloadRepository.resetForTesting();
  });

  group('Correction 08N-C — Phase 1: Generic Multi-Dependency Task Foundation', () {
    // 1. Zero-dependency task
    test('1. Zero-dependency task is immediately evaluable and actionable', () {
      const task = TeamTask(
        id: 'TASK-001',
        title: 'Initial Case Intake',
        category: 'Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-01',
        estimatedEffortHours: 2.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: [],
      );

      final allTasks = [task];

      expect(task.dependsOnTaskIds, isEmpty);
      expect(task.isBlockedByDependencies(allTasks), isFalse);
      expect(task.isActionable(allTasks), isTrue);
      expect(task.isCompleted, isFalse);

      final unmet = TaskDependencyEngine.getUnmetDependencies(task, allTasks);
      expect(unmet, isEmpty);
    });

    // 2. One-dependency task
    test('2. One-dependency task is blocked until predecessor is completed', () {
      final taskA = const TeamTask(
        id: 'TASK-A',
        title: 'Draft Appointment Notice',
        category: 'Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-01',
        estimatedEffortHours: 2.0,
        status: TaskStatus.assigned,
      );

      final taskB = const TeamTask(
        id: 'TASK-B',
        title: 'Send Appointment Notice',
        category: 'Governance',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-02',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['TASK-A'],
      );

      var tasks = [taskA, taskB];

      // While Task A is assigned (not completed), Task B must be blocked
      expect(taskB.isBlockedByDependencies(tasks), isTrue);
      expect(taskB.isActionable(tasks), isFalse);
      expect(TaskDependencyEngine.getUnmetDependencies(taskB, tasks), equals(['TASK-A']));

      // Complete Task A
      final completedA = taskA.copyWith(status: TaskStatus.completed, completedAt: '2026-10-01T10:00:00Z');
      tasks = [completedA, taskB];

      // Task B must now be unblocked and actionable
      expect(taskB.isBlockedByDependencies(tasks), isFalse);
      expect(taskB.isActionable(tasks), isTrue);
      expect(TaskDependencyEngine.getUnmetDependencies(taskB, tasks), isEmpty);
    });

    // 3. Multiple-dependency task
    test('3. Multiple-dependency task requires ALL prerequisites to be completed', () {
      final dep1 = const TeamTask(
        id: 'DEP-1',
        title: 'Internal Assessor Acceptance',
        category: 'Examination',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
      );

      final dep2 = const TeamTask(
        id: 'DEP-2',
        title: 'External Assessor Acceptance',
        category: 'Examination',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
      );

      final dep3 = const TeamTask(
        id: 'DEP-3',
        title: 'Candidate Availability Confirmed',
        category: 'Examination',
        primaryOwner: 'Staff B',
        backupOwner: 'Staff A',
        priority: TaskPriority.medium,
        dueDate: '2026-10-02',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
      );

      final downstream = const TeamTask(
        id: 'TASK-SCHEDULE-FINAL',
        title: 'Confirm Session Date & Reserve Room',
        category: 'Examination',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.critical,
        dueDate: '2026-10-05',
        estimatedEffortHours: 2.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['DEP-1', 'DEP-2', 'DEP-3'],
      );

      // 0 of 3 completed
      var tasks = [dep1, dep2, dep3, downstream];
      expect(downstream.isBlockedByDependencies(tasks), isTrue);
      expect(downstream.isActionable(tasks), isFalse);
      expect(TaskDependencyEngine.getUnmetDependencies(downstream, tasks), equals(['DEP-1', 'DEP-2', 'DEP-3']));

      // 1 of 3 completed
      final done1 = dep1.copyWith(status: TaskStatus.completed, completedAt: '2026-10-01T09:00:00Z');
      tasks = [done1, dep2, dep3, downstream];
      expect(downstream.isBlockedByDependencies(tasks), isTrue);
      expect(TaskDependencyEngine.getUnmetDependencies(downstream, tasks), equals(['DEP-2', 'DEP-3']));

      // 2 of 3 completed
      final done2 = dep2.copyWith(status: TaskStatus.completed, completedAt: '2026-10-01T11:00:00Z');
      tasks = [done1, done2, dep3, downstream];
      expect(downstream.isBlockedByDependencies(tasks), isTrue);
      expect(TaskDependencyEngine.getUnmetDependencies(downstream, tasks), equals(['DEP-3']));

      // 3 of 3 completed
      final done3 = dep3.copyWith(status: TaskStatus.completed, completedAt: '2026-10-02T08:00:00Z');
      tasks = [done1, done2, done3, downstream];
      expect(downstream.isBlockedByDependencies(tasks), isFalse);
      expect(downstream.isActionable(tasks), isTrue);
      expect(TaskDependencyEngine.getUnmetDependencies(downstream, tasks), isEmpty);
    });

    // 4. Parallel branches
    test('4. Parallel branches proceed independently without cross-blocking', () {
      // Branch 1: Letter issuance -> Letter dispatch
      final b1t1 = const TeamTask(
        id: 'B1-T1',
        title: 'Draft External Assessor Letter',
        category: 'Letters',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.completed,
      );
      final b1t2 = const TeamTask(
        id: 'B1-T2',
        title: 'Dispatch External Assessor Letter',
        category: 'Letters',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-02',
        estimatedEffortHours: 1.0,
        status: TaskStatus.inProgress,
        dependsOnTaskIds: ['B1-T1'],
      );

      // Branch 2: Proposal bundle upload -> Proposal bundle check
      final b2t1 = const TeamTask(
        id: 'B2-T1',
        title: 'Upload Proposal Manuscript',
        category: 'Dispatch',
        primaryOwner: 'Staff C',
        backupOwner: 'Staff D',
        priority: TaskPriority.medium,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
      );
      final b2t2 = const TeamTask(
        id: 'B2-T2',
        title: 'Verify Manuscript Plagiarism Report',
        category: 'Dispatch',
        primaryOwner: 'Staff C',
        backupOwner: 'Staff D',
        priority: TaskPriority.medium,
        dueDate: '2026-10-02',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['B2-T1'],
      );

      final tasks = [b1t1, b1t2, b2t1, b2t2];

      // Branch 1 task 2 is actionable because its prerequisite B1-T1 is completed
      expect(b1t2.isBlockedByDependencies(tasks), isFalse);
      expect(b1t2.isActionable(tasks), isTrue);

      // Branch 2 task 2 is blocked because B2-T1 is NOT yet completed
      expect(b2t2.isBlockedByDependencies(tasks), isTrue);
      expect(b2t2.isActionable(tasks), isFalse);
    });

    // 5. Convergence gate
    test('5. Convergence gate waits for all convergent branches before unlocking', () {
      final b1Done = const TeamTask(
        id: 'BRANCH-1-FINAL',
        title: 'Assessor Reports Received',
        category: 'Reports',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.completed,
      );

      final b2Pending = const TeamTask(
        id: 'BRANCH-2-FINAL',
        title: 'Chairperson Confirmation Received',
        category: 'Chair',
        primaryOwner: 'Staff B',
        backupOwner: 'Staff A',
        priority: TaskPriority.high,
        dueDate: '2026-10-02',
        estimatedEffortHours: 1.0,
        status: TaskStatus.inProgress,
      );

      final b3Pending = const TeamTask(
        id: 'BRANCH-3-FINAL',
        title: 'Session Logistics & Room Booking Confirmed',
        category: 'Logistics',
        primaryOwner: 'Staff C',
        backupOwner: 'Staff D',
        priority: TaskPriority.medium,
        dueDate: '2026-10-02',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
      );

      final convergenceGate = const TeamTask(
        id: 'CONVERGENCE-GATE',
        title: 'Issue Official Session Notice to Candidate and Panel',
        category: 'Notice',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.critical,
        dueDate: '2026-10-05',
        estimatedEffortHours: 2.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['BRANCH-1-FINAL', 'BRANCH-2-FINAL', 'BRANCH-3-FINAL'],
      );

      var tasks = [b1Done, b2Pending, b3Pending, convergenceGate];
      expect(convergenceGate.isBlockedByDependencies(tasks), isTrue);

      // Complete branch 2
      final b2Done = b2Pending.copyWith(status: TaskStatus.completed);
      tasks = [b1Done, b2Done, b3Pending, convergenceGate];
      expect(convergenceGate.isBlockedByDependencies(tasks), isTrue);

      // Complete branch 3 -> Gate unlocks
      final b3Done = b3Pending.copyWith(status: TaskStatus.completed);
      tasks = [b1Done, b2Done, b3Done, convergenceGate];
      expect(convergenceGate.isBlockedByDependencies(tasks), isFalse);
      expect(convergenceGate.isActionable(tasks), isTrue);
    });

    // 6. Dependency completion unblocking
    test('6. Dynamic completion of predecessor via WorkloadViewModel unblocks successor', () {
      final vm = WorkloadViewModel();

      final t1 = const TeamTask(
        id: 'FLOW-T1',
        title: 'Stage 1 Task',
        category: 'Workflow',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-01',
        estimatedEffortHours: 2.0,
        status: TaskStatus.assigned,
      );

      final t2 = const TeamTask(
        id: 'FLOW-T2',
        title: 'Stage 2 Task',
        category: 'Workflow',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-02',
        estimatedEffortHours: 2.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['FLOW-T1'],
      );

      vm.assignNewTask(t1);
      vm.assignNewTask(t2);

      var activeT2 = vm.tasks.firstWhere((t) => t.id == 'FLOW-T2');
      expect(vm.isTaskBlocked(activeT2), isTrue);

      // Complete T1 with evidence
      final success = vm.completeTaskWithEvidence(
        taskId: 'FLOW-T1',
        actor: 'Prototype Staff A',
        evidenceReference: 'EV-REG-00192',
        evidenceUrl: 'https://orbit.oum.edu.my/evidence/registry_update.pdf',
        actualHours: 2.5,
      );

      expect(success, isTrue);

      activeT2 = vm.tasks.firstWhere((t) => t.id == 'FLOW-T2');
      expect(vm.isTaskBlocked(activeT2), isFalse);
      expect(activeT2.isActionable(vm.tasks), isTrue);
    });

    // 7. awaitingExternal remains semantically independent
    test('7. awaitingExternal remains semantically distinct from internal dependency blocking', () {
      final externalWaitTask = const TeamTask(
        id: 'TASK-EXT-01',
        title: 'Waiting for External Assessor 1 Acceptance Letter',
        category: 'External Wait',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-10',
        estimatedEffortHours: 1.0,
        status: TaskStatus.awaitingExternal,
        dependsOnTaskIds: [], // Has NO internal predecessor blockers
      );

      final tasks = [externalWaitTask];

      // It is waiting for external party, but NOT blocked by internal task dependencies
      expect(externalWaitTask.status, equals(TaskStatus.awaitingExternal));
      expect(externalWaitTask.isBlockedByDependencies(tasks), isFalse);
      // It is not completed, and not blocked by DAG dependencies
      expect(externalWaitTask.isActionable(tasks), isTrue);

      // Conversely, a task that is assigned/inProgress can be blocked by DAG dependencies
      final blockedAssignedTask = const TeamTask(
        id: 'TASK-INT-02',
        title: 'Dispatch Proposal after External Accepts',
        category: 'Dispatch',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-12',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['TASK-EXT-01'],
      );

      final taskList = [externalWaitTask, blockedAssignedTask];
      expect(blockedAssignedTask.status, equals(TaskStatus.assigned));
      expect(blockedAssignedTask.isBlockedByDependencies(taskList), isTrue);
      expect(blockedAssignedTask.isActionable(taskList), isFalse);
    });

    // 8. Circular dependency detection
    test('8. TaskDependencyEngine detects circular dependencies (DAG protection)', () {
      // Direct 2-node cycle: A -> B -> A
      final taskA = const TeamTask(
        id: 'CYCLE-A',
        title: 'Task A',
        category: 'Test',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['CYCLE-B'],
      );

      final taskB = const TeamTask(
        id: 'CYCLE-B',
        title: 'Task B',
        category: 'Test',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['CYCLE-A'],
      );

      final result = TaskDependencyEngine.validateGraph([taskA, taskB]);
      expect(result.isValid, isFalse);
      expect(result.cycle, isNotNull);
      expect(result.errorMessage, contains('Circular dependency detected'));

      // 3-node cycle: A -> B -> C -> A
      final task3A = const TeamTask(
        id: '3CYCLE-A',
        title: 'Task 3A',
        category: 'Test',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['3CYCLE-C'],
      );

      final task3B = const TeamTask(
        id: '3CYCLE-B',
        title: 'Task 3B',
        category: 'Test',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['3CYCLE-A'],
      );

      final task3C = const TeamTask(
        id: '3CYCLE-C',
        title: 'Task 3C',
        category: 'Test',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['3CYCLE-B'],
      );

      final result3 = TaskDependencyEngine.validateGraph([task3A, task3B, task3C]);
      expect(result3.isValid, isFalse);
      expect(result3.cycle, isNotNull);
      expect(result3.errorMessage, contains('Circular dependency detected'));
    });

    // 9. Missing dependency reference handling
    test('9. Missing dependency reference is identified safely without crash', () {
      final taskWithBrokenDep = const TeamTask(
        id: 'TASK-ORPHAN',
        title: 'Task referencing non-existent predecessor',
        category: 'Test',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.medium,
        dueDate: '2026-10-01',
        estimatedEffortHours: 1.0,
        status: TaskStatus.assigned,
        dependsOnTaskIds: ['NON-EXISTENT-ID-999'],
      );

      final result = TaskDependencyEngine.validateGraph([taskWithBrokenDep]);
      expect(result.isValid, isFalse);
      expect(result.missingDependencies, contains('TASK-ORPHAN -> NON-EXISTENT-ID-999'));
      expect(result.errorMessage, contains('missing predecessor dependencies'));

      // isBlockedByDependencies must safely evaluate to true for missing dependency
      expect(taskWithBrokenDep.isBlockedByDependencies([taskWithBrokenDep]), isTrue);
      expect(taskWithBrokenDep.isActionable([taskWithBrokenDep]), isFalse);
    });

    // 10. Evidence preservation
    test('10. Task completion evidence is preserved and not clobbered by subsequent updates', () {
      final vm = WorkloadViewModel();

      final t = const TeamTask(
        id: 'TASK-EVID-TEST',
        title: 'Issue Formal Letter',
        category: 'Letters',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-01',
        estimatedEffortHours: 2.0,
        status: TaskStatus.assigned,
      );

      vm.assignNewTask(t);

      // Complete with evidence
      vm.updateTaskStatusAndEvidence(
        taskId: 'TASK-EVID-TEST',
        newStatus: TaskStatus.completed,
        actor: 'Encik Hafiz (Secretariat)',
        evidenceReference: 'REF-APPT-2026-0889',
        evidenceUrl: 'https://orbit.oum.edu.my/letters/appt_0889.pdf',
        actualHours: 1.75,
      );

      var updated = vm.tasks.firstWhere((item) => item.id == 'TASK-EVID-TEST');
      expect(updated.status, equals(TaskStatus.completed));
      expect(updated.isCompleted, isTrue);
      expect(updated.evidenceReference, equals('REF-APPT-2026-0889'));
      expect(updated.evidenceUrl, equals('https://orbit.oum.edu.my/letters/appt_0889.pdf'));
      expect(updated.evidenceCapturedBy, equals('Encik Hafiz (Secretariat)'));
      expect(updated.evidenceCapturedAt, isNotNull);
      expect(updated.completedAt, isNotNull);
      expect(updated.actualEffortHours, equals(1.75));

      // Subsequent update (e.g. updating hours or instructions) must NOT wipe evidence
      vm.updateTaskStatusAndEvidence(
        taskId: 'TASK-EVID-TEST',
        newStatus: TaskStatus.completed,
        actualHours: 2.0,
      );

      updated = vm.tasks.firstWhere((item) => item.id == 'TASK-EVID-TEST');
      expect(updated.evidenceReference, equals('REF-APPT-2026-0889'));
      expect(updated.evidenceUrl, equals('https://orbit.oum.edu.my/letters/appt_0889.pdf'));
      expect(updated.evidenceCapturedBy, equals('Encik Hafiz (Secretariat)'));
      expect(updated.actualEffortHours, equals(2.0));
    });

    // 11. Idempotent synchronization
    test('11. MockWorkloadRepository.addExecutionTasks is strictly idempotent', () {
      final task1 = const TeamTask(
        id: 'SYNC-TASK-1',
        title: 'Synchronized Execution Task',
        category: 'Execution',
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        priority: TaskPriority.high,
        dueDate: '2026-10-05',
        estimatedEffortHours: 3.0,
        status: TaskStatus.assigned,
        operationalHandoffId: 'HANDOFF-001',
        isExecutionTask: true,
      );

      final initialTasksCount = MockWorkloadRepository.getExecutionTasks().length;

      // Sync first time
      MockWorkloadRepository.addExecutionTasks([task1]);
      final countAfterFirstSync = MockWorkloadRepository.getExecutionTasks().length;
      expect(countAfterFirstSync, equals(initialTasksCount + 1));

      // Sync second time with exact same task
      MockWorkloadRepository.addExecutionTasks([task1]);
      final countAfterSecondSync = MockWorkloadRepository.getExecutionTasks().length;
      expect(countAfterSecondSync, equals(countAfterFirstSync)); // NO duplicate insertion

      // Sync third time with multiple tasks
      final task2 = const TeamTask(
        id: 'SYNC-TASK-2',
        title: 'Second Sync Task',
        category: 'Execution',
        primaryOwner: 'Prototype Staff B',
        backupOwner: 'Prototype Staff A',
        priority: TaskPriority.medium,
        dueDate: '2026-10-06',
        estimatedEffortHours: 1.5,
        status: TaskStatus.assigned,
        operationalHandoffId: 'HANDOFF-001',
        isExecutionTask: true,
      );

      MockWorkloadRepository.addExecutionTasks([task1, task2]);
      final countAfterThirdSync = MockWorkloadRepository.getExecutionTasks().length;
      expect(countAfterThirdSync, equals(initialTasksCount + 2));

      // Re-sync [task1, task2] repeatedly
      MockWorkloadRepository.addExecutionTasks([task1, task2]);
      expect(MockWorkloadRepository.getExecutionTasks().length, equals(initialTasksCount + 2));
    });

    // 12. Completed task not reset by synchronization
    test('12. Re-synchronization never resets already completed tasks to uncompleted', () {
      final task = const TeamTask(
        id: 'SYNC-DONE-TEST',
        title: 'Already Completed Execution Task',
        category: 'Execution',
        primaryOwner: 'Staff A',
        backupOwner: 'Staff B',
        priority: TaskPriority.critical,
        dueDate: '2026-10-01',
        estimatedEffortHours: 2.0,
        status: TaskStatus.assigned,
        operationalHandoffId: 'HANDOFF-002',
        isExecutionTask: true,
      );

      MockWorkloadRepository.addExecutionTasks([task]);

      // Complete the task with evidence
      MockWorkloadRepository.updateTaskStatusAndEvidence(
        taskId: 'SYNC-DONE-TEST',
        newStatus: TaskStatus.completed,
        actor: 'Dr. Sarah (Staff)',
        evidenceReference: 'DISPATCH-EV-991',
        actualHours: 2.2,
      );

      final completedTask = MockWorkloadRepository.findTaskById('SYNC-DONE-TEST');
      expect(completedTask, isNotNull);
      expect(completedTask!.isCompleted, isTrue);
      expect(completedTask.evidenceReference, equals('DISPATCH-EV-991'));

      // Re-trigger synchronization with the original (incomplete) template snapshot
      MockWorkloadRepository.addExecutionTasks([task]);

      // The task must REMAIN completed and evidence must NOT be erased
      final taskAfterSync = MockWorkloadRepository.findTaskById('SYNC-DONE-TEST');
      expect(taskAfterSync, isNotNull);
      expect(taskAfterSync!.isCompleted, isTrue);
      expect(taskAfterSync.status, equals(TaskStatus.completed));
      expect(taskAfterSync.evidenceReference, equals('DISPATCH-EV-991'));
      expect(taskAfterSync.evidenceCapturedBy, equals('Dr. Sarah (Staff)'));
      expect(taskAfterSync.actualEffortHours, equals(2.2));
    });

    // 13. Backward compatibility with existing tasks
    test('13. Backward compatibility: Existing tasks with dependsOnTaskIds = [] remain actionable', () {
      final workloadVm = WorkloadViewModel();
      final govVm = GovernanceViewModel();

      // All initial seed workload tasks must validate cleanly as a DAG
      final graphResult = workloadVm.validateTaskGraph();
      expect(graphResult.isValid, isTrue);
      expect(graphResult.cycle, isNull);
      expect(graphResult.missingDependencies, isEmpty);

      // Verify that all standard initial tasks are not inadvertently blocked
      for (final t in workloadVm.tasks) {
        expect(t.dependsOnTaskIds, isA<List<String>>());
        if (t.dependsOnTaskIds.isEmpty && t.status != TaskStatus.completed) {
          expect(t.isBlockedByDependencies(workloadVm.tasks), isFalse);
          expect(t.isActionable(workloadVm.tasks), isTrue);
        }
      }

      // Verify HandoffTasks on Governance cases evaluate cleanly
      for (final c in govVm.cases) {
        if (c.operationalHandoff != null) {
          final handoff = c.operationalHandoff!;
          for (final ht in handoff.tasks) {
            expect(ht.dependsOnTaskIds, isA<List<String>>());
            if (ht.dependsOnTaskIds.isEmpty && !ht.isCompleted) {
              expect(ht.isBlockedByDependencies(handoff.tasks), isFalse);
              expect(ht.isActionable(handoff.tasks), isTrue);
            }
          }
        }
      }
    });

    // 14. HandoffTask ↔ TeamTask bi-directional synchronization and timeline audit recording
    test('14. GovernanceViewModel.updateHandoffTaskStatus updates HandoffTask and logs timeline event', () {
      final govVm = GovernanceViewModel();
      final caseId = 'GOV-PRE-001';

      // 1. Setup case with PGC approval
      final pgcDecision = const PgcDecisionSnapshot(
        cycleCode: 'PGC-2026-03-FOE',
        decision: 'Approved',
        decisionNotes: 'Approved unanimously by PGC.',
        decisionDate: '2026-03-10',
        recordedBy: 'Secretary PGC',
        verifiedBy: 'Dean FoE',
        snapshotTimestamp: '2026-03-10T14:30:00Z',
        isLocked: true,
        decisionMethod: 'Meeting Mode',
      );

      govVm.updateCase(govVm.cases.firstWhere((c) => c.id == caseId).copyWith(
        pgcDecisionSnapshot: pgcDecision,
        stage: GovernanceStage.readyForPgc,
      ));

      // 2. Add to MJPAU and record decision + confirm minutes
      govVm.addCasesToMjpauCycle([caseId], 'MJPAU-2026-01');
      govVm.recordMjpauCaseDecision(
        caseId: caseId,
        outcome: 'Approved',
        notes: 'Endorsed by MJPAU session.',
        meetingCode: 'MJPAU-2026-01',
        meetingDate: '2026-03-15',
        recordedBy: 'MJPAU Secretary',
        isConditional: false,
      );
      govVm.confirmMjpauMinutes(
        caseId: caseId,
        cycleCode: 'MJPAU-2026-01',
        meetingDate: '2026-03-15',
        minutesReference: 'MIN/2026/03-12',
        dateReceived: '2026-03-18',
        officialDecision: 'Approved',
        confirmedBy: 'Prof. Dr. Ahmad (Senate Secretary)',
      );

      final readyCase = govVm.cases.firstWhere((c) => c.id == caseId);
      expect(readyCase.operationalHandoff, isNotNull);
      final tasks = readyCase.operationalHandoff!.tasks;
      expect(tasks, isNotEmpty);

      final firstTaskId = tasks.first.id;

      // Update task status with evidence
      govVm.updateHandoffTaskStatus(
        caseId: caseId,
        taskId: firstTaskId,
        isCompleted: true,
        actor: 'Encik Hafiz (Secretariat)',
        notes: 'Supervisory letter issued to candidate and supervisors.',
        evidenceReference: 'LTR-SUP-2026-0045',
        evidenceUrl: 'https://orbit.oum.edu.my/letters/ltr_0045.pdf',
      );

      final updatedCase = govVm.cases.firstWhere((c) => c.id == caseId);
      final updatedTask = updatedCase.operationalHandoff!.tasks.firstWhere((t) => t.id == firstTaskId);

      expect(updatedTask.isCompleted, isTrue);
      expect(updatedTask.evidenceReference, equals('LTR-SUP-2026-0045'));
      expect(updatedTask.evidenceUrl, equals('https://orbit.oum.edu.my/letters/ltr_0045.pdf'));
      expect(updatedTask.evidenceCapturedBy, equals('Encik Hafiz (Secretariat)'));

      // Check timeline audit in ViewModel
      final updateEvent = govVm.timelineEvents.firstWhere(
        (e) => e.eventType == 'handoff_task_update' && e.title.contains(firstTaskId),
        orElse: () => throw StateError('Timeline event for handoff task update not found'),
      );
      expect(updateEvent.actor, equals('Encik Hafiz (Secretariat)'));
      expect(updateEvent.description, contains('LTR-SUP-2026-0045'));
    });
  });
}
