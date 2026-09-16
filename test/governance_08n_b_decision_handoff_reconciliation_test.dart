import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/models/master_committee_paper.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/workload/models/workload_data.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CORRECTION 08N-B — Product Owner Implementation Reconciliation Suite', () {
    late GovernanceViewModel viewModel;
    late MockGovernanceRepository govRepo;

    setUp(() {
      SharedStorageService.clear();
      MockGovernanceRepository.resetPersistedData();
      govRepo = MockGovernanceRepository();
      viewModel = GovernanceViewModel(repository: govRepo);
    });

    // Helper to prepare a case into ready-for-MJPAU stage
    void prepareCase(String caseId, String appType) {
      final current = viewModel.cases.firstWhere((c) => c.id == caseId);
      viewModel.updateCase(current.copyWith(
        applicationType: appType,
        pgcDecisionSnapshot: const PgcDecisionSnapshot(
          cycleCode: 'PGC-01',
          decision: 'Approved',
          decisionNotes: 'PGC Approved.',
          decisionDate: '2026-03-01',
          recordedBy: 'Sec',
          verifiedBy: 'Dean',
          snapshotTimestamp: '2026-03-01T00:00:00Z',
          isLocked: true,
          decisionMethod: 'Meeting Mode',
        ),
      ));
      viewModel.addCasesToMjpauCycle([caseId], 'MJPAU-2026-01');
      viewModel.submitMjpauPaperToSecretariat(caseId);
    }

    // =========================================================================
    // 1. READING CLOCK & DUE DATE CALCULATION
    // =========================================================================
    group('1. Reading Clock & Calendar Month Due Date Calculation', () {
      test('PGR12-1 and PGR12-2 have 1-Month Reading Period and Clock tasks', () {
        prepareCase('GOV-PRE-001', 'PGR12-1');
        prepareCase('GOV-PRE-002', 'PGR12-2');

        final success = viewModel.recordMjpauPerCaseDecisions(
          header: const MjpauMinutesHeader(
            mjpauCycle: 'MJPAU-2026-01',
            meetingDate: '15 September 2026',
            minutesReference: 'MIN-MJPAU-2026/01-ITEM-6.1',
            dateReceived: '18 September 2026',
            sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/01_2026.pdf',
            recordedBy: 'Secretariat',
            verifiedBy: 'Chair',
          ),
          caseDecisions: {
            'GOV-PRE-001': const MjpauCaseDecisionInput(
              caseId: 'GOV-PRE-001',
              decisionOutcome: 'Diluluskan',
              remarksConditions: 'Approved by MJPAU.',
            ),
            'GOV-PRE-002': const MjpauCaseDecisionInput(
              caseId: 'GOV-PRE-002',
              decisionOutcome: 'Diluluskan',
              remarksConditions: 'Approved by MJPAU.',
            ),
          },
        );

        expect(success, isTrue);

        final updated1 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
        expect(updated1.operationalHandoff, isNotNull);
        expect(
          updated1.operationalHandoff!.tasks.any((t) => t.title == 'Dispatch Proposal & Start 1-Month Reading Period'),
          isTrue,
        );
        expect(
          updated1.operationalHandoff!.tasks.any((t) => t.title == 'Receive Assessor Evaluation Reports (1-Month Reading Clock)'),
          isTrue,
        );
        expect(
          updated1.operationalHandoff!.tasks.firstWhere((t) => t.title.contains('1-Month Reading Clock')).targetSla,
          equals('1 Month'),
        );

        final updated2 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-002');
        expect(updated2.operationalHandoff, isNotNull);
        expect(
          updated2.operationalHandoff!.tasks.any((t) => t.title == 'Dispatch Thesis & Start 1-Month Reading Period'),
          isTrue,
        );
        expect(
          updated2.operationalHandoff!.tasks.any((t) => t.title == 'Receive Examiner Evaluation Reports (1-Month Reading Clock)'),
          isTrue,
        );
        expect(
          updated2.operationalHandoff!.tasks.firstWhere((t) => t.title.contains('1-Month Reading Clock')).targetSla,
          equals('1 Month'),
        );
      });

      test('Reading Clock Calculation Method: actual dispatch date + 1 calendar month with month-end clamping', () {
        final sep15 = DateTime(2026, 9, 15);
        final oct15 = Pgr12ReadingPeriodRule.computeReadingDueDate(sep15, 'PGR12-1');
        expect(oct15, equals(DateTime(2026, 10, 15)));

        final aug31 = DateTime(2026, 8, 31);
        final sep30 = Pgr12ReadingPeriodRule.computeReadingDueDate(aug31, 'PGR12-2');
        expect(sep30, equals(DateTime(2026, 9, 30)));

        final jan31NonLeap = DateTime(2027, 1, 31);
        final feb28 = CalendarMonthHelper.addOneCalendarMonth(jan31NonLeap);
        expect(feb28, equals(DateTime(2027, 2, 28)));

        final jan31Leap = DateTime(2028, 1, 31);
        final feb29 = CalendarMonthHelper.addOneCalendarMonth(jan31Leap);
        expect(feb29, equals(DateTime(2028, 2, 29)));
      });
    });

    // =========================================================================
    // 2. PGR12-1 / PGR12-2 DEPENDENCY-AWARE DAG WORKFLOW
    // =========================================================================
    group('2. Dependency-Aware DAG Tasks (PGR12-1 and PGR12-2)', () {
      test('PGR12 DAG structure: Parallel Chairperson prerequisite and convergence at session confirmation', () {
        prepareCase('GOV-PRE-002', 'PGR12-2');

        viewModel.recordMjpauPerCaseDecisions(
          header: const MjpauMinutesHeader(
            mjpauCycle: 'MJPAU-2026-01',
            meetingDate: '15 September 2026',
            minutesReference: 'MIN-01/2026',
            dateReceived: '18 September 2026',
            sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/01_2026.pdf',
            recordedBy: 'Sec',
            verifiedBy: 'Chair',
          ),
          caseDecisions: {
            'GOV-PRE-002': const MjpauCaseDecisionInput(
              caseId: 'GOV-PRE-002',
              decisionOutcome: 'Diluluskan',
              remarksConditions: 'Approved',
            ),
          },
        );

        final updated = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-002');
        final tasks = updated.operationalHandoff!.tasks;

        expect(tasks.length, equals(6));
        final t01 = tasks.firstWhere((t) => t.title.contains('Verify Approved Examiner Nominees'));
        final t02 = tasks.firstWhere((t) => t.title.contains('Examiner Acceptance & COI Clearance'));
        final t03 = tasks.firstWhere((t) => t.title.contains('Dispatch Thesis & Start 1-Month Reading Period'));
        final t04 = tasks.firstWhere((t) => t.title.contains('Receive Examiner Evaluation Reports'));
        final t05 = tasks.firstWhere((t) => t.title.contains('Establish Tentative Date & Appoint Independent Chairperson'));
        final t06 = tasks.firstWhere((t) => t.title.contains('Candidate/Panel Availability Confirmation & Session Logistics'));

        // Verify DAG Dependency structure
        expect(t01.dependsOnTaskIds, isEmpty);
        expect(t02.dependsOnTaskIds, equals([t01.id]));
        expect(t03.dependsOnTaskIds, equals([t02.id]));
        expect(t04.dependsOnTaskIds, equals([t03.id]));
        expect(t05.dependsOnTaskIds, equals([t02.id])); // Parallel branch after acceptance
        expect(t06.dependsOnTaskIds, equals([t04.id, t05.id])); // Convergence

        // Initially: t01 is actionable; t02 is blocked
        expect(t01.isActionable(tasks), isTrue);
        expect(t02.isActionable(tasks), isFalse);
        expect(t02.isBlockedByDependencies(tasks), isTrue);

        // Complete t01 -> t02 unblocks
        viewModel.updateHandoffTaskStatus(
          caseId: 'GOV-PRE-002',
          taskId: t01.id,
          isCompleted: true,
          actor: 'Staff A',
        );

        final caseAfterT1 = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-002');
        final tasksAfterT1 = caseAfterT1.operationalHandoff!.tasks;
        final t01After = tasksAfterT1.firstWhere((t) => t.id == t01.id);
        final t02After = tasksAfterT1.firstWhere((t) => t.id == t02.id);

        expect(t01After.isCompleted, isTrue);
        expect(t02After.isActionable(tasksAfterT1), isTrue);
        expect(t02After.isBlockedByDependencies(tasksAfterT1), isFalse);
      });
    });

    // =========================================================================
    // 3. CONDITIONAL APPROVAL (Diluluskan dengan Syarat)
    // =========================================================================
    group('3. Conditional Approval & Downstream Unblocking', () {
      test('Diluluskan dengan Syarat sets Blocked Pending Condition, gates tasks, and unblocks on clearance', () {
        prepareCase('GOV-PRE-003', 'PGR01');

        final success = viewModel.recordMjpauPerCaseDecisions(
          header: const MjpauMinutesHeader(
            mjpauCycle: 'MJPAU-2026-01',
            meetingDate: '15 September 2026',
            minutesReference: 'MIN-01/2026',
            dateReceived: '18 September 2026',
            sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/01_2026.pdf',
            recordedBy: 'Sec',
            verifiedBy: 'Chair',
          ),
          caseDecisions: {
            'GOV-PRE-003': const MjpauCaseDecisionInput(
              caseId: 'GOV-PRE-003',
              decisionOutcome: 'Diluluskan dengan Syarat',
              remarksConditions: 'Submit updated academic CV & supervisor consent letter',
            ),
          },
        );

        expect(success, isTrue);

        final updated = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
        expect(updated.operationalHandoff, isNotNull);
        expect(updated.operationalHandoff!.executionStatus, equals('Blocked Pending Condition'));
        expect(updated.operationalHandoff!.isExecutable, isFalse);

        // TASK-COND must exist and downstream execution tasks must depend on it
        final tasks = updated.operationalHandoff!.tasks;
        final condTask = tasks.firstWhere((t) => t.id.contains('COND'));
        expect(condTask.isCompleted, isFalse);
        expect(condTask.dependsOnTaskIds, isEmpty);

        // Root entry task depends on TASK-COND
        final entryTask = tasks.firstWhere((t) => t.id == 'TASK-GOV-PRE-003-01');
        expect(entryTask.dependsOnTaskIds.contains(condTask.id), isTrue);

        // All downstream execution tasks are blocked while condition task is incomplete
        final execTasks = tasks.where((t) => !t.id.contains('COND')).toList();
        for (final et in execTasks) {
          expect(et.isBlockedByDependencies(tasks), isTrue);
          expect(et.isActionable(tasks), isFalse);
        }

        // Authorised condition clearance
        viewModel.clearHandoffCondition(
          caseId: 'GOV-PRE-003',
          actor: 'Dr. Secretariat Officer',
          notes: 'Received signed supervisor consent letter & verified updated CV.',
        );

        final caseAfterClear = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-003');
        expect(caseAfterClear.operationalHandoff!.executionStatus, equals('Awaiting Execution'));
        expect(caseAfterClear.operationalHandoff!.isExecutable, isTrue);
        expect(caseAfterClear.operationalHandoff!.conditionFulfilledDate, isNotNull);
        expect(caseAfterClear.operationalHandoff!.conditionFulfilledBy, equals('Dr. Secretariat Officer'));
        expect(caseAfterClear.operationalHandoff!.tasks.firstWhere((t) => t.id == condTask.id).isCompleted, isTrue);
      });
    });

    // =========================================================================
    // 4. DITANGGUHKAN & TIDAK DILULUSKAN / DITOLAK
    // =========================================================================
    group('4. Ditangguhkan and Tidak Diluluskan Handling', () {
      test('Ditangguhkan records manual returnPoint, logs remediation note, and produces NO operational handoff', () {
        prepareCase('GOV-PRE-004', 'PGR02');

        final success = viewModel.recordMjpauPerCaseDecisions(
          header: const MjpauMinutesHeader(
            mjpauCycle: 'MJPAU-2026-01',
            meetingDate: '15 September 2026',
            minutesReference: 'MIN-01/2026',
            dateReceived: '18 September 2026',
            sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/01_2026.pdf',
            recordedBy: 'Sec',
            verifiedBy: 'Chair',
          ),
          caseDecisions: {
            'GOV-PRE-004': const MjpauCaseDecisionInput(
              caseId: 'GOV-PRE-004',
              decisionOutcome: 'Ditangguhkan',
              remarksConditions: 'Deferred for additional workload justification from faculty.',
              returnPoint: 'Programme / Faculty',
            ),
          },
        );

        expect(success, isTrue);

        final updated = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-004');
        // No operational handoff
        expect(updated.operationalHandoff, isNull);
        // Stage returned to remediation
        expect(updated.stage, equals(GovernanceStage.mjpauDeferredRemediation));
        // Provenance snapshot recorded
        expect(updated.mjpauDecisionSnapshot, isNotNull);
        expect(updated.mjpauDecisionSnapshot!.decision, equals('Ditangguhkan'));
        expect(updated.mjpauDecisionSnapshot!.returnPoint, equals('Programme / Faculty'));
        expect(updated.mjpauDecisionSnapshot!.remarks, contains('additional workload justification'));
      });

      test('Tidak Diluluskan closes current governance path without operational handoff and preserves full audit provenance', () {
        prepareCase('GOV-PRE-001', 'PGR01');

        final success = viewModel.recordMjpauPerCaseDecisions(
          header: const MjpauMinutesHeader(
            mjpauCycle: 'MJPAU-2026-01',
            meetingDate: '15 September 2026',
            minutesReference: 'MIN-01/2026',
            dateReceived: '18 September 2026',
            sourceMinutesLink: 'https://orbit.oum.edu.my/minutes/01_2026.pdf',
            recordedBy: 'Sec',
            verifiedBy: 'Chair',
          ),
          caseDecisions: {
            'GOV-PRE-001': const MjpauCaseDecisionInput(
              caseId: 'GOV-PRE-001',
              decisionOutcome: 'Tidak Diluluskan / Ditolak',
              remarksConditions: 'Nomination does not meet institutional supervisory eligibility criteria.',
            ),
          },
        );

        expect(success, isTrue);

        final updated = viewModel.cases.firstWhere((c) => c.id == 'GOV-PRE-001');
        // No operational handoff
        expect(updated.operationalHandoff, isNull);
        // Provenance snapshot recorded
        expect(updated.mjpauDecisionSnapshot, isNotNull);
        expect(updated.mjpauDecisionSnapshot!.decision, equals('Tidak Diluluskan / Ditolak'));
        expect(updated.mjpauDecisionSnapshot!.remarks, contains('eligibility criteria'));
      });
    });

    // =========================================================================
    // 5. PAPERS & AGENDA MULTI-FACULTY ARCHITECTURE
    // =========================================================================
    group('5. Papers & Agenda Multi-Faculty Scoping & Dynamic Cycle Context', () {
      test('getMasterPaper provides faculty-scoped papers without mixed consolidated papers', () {
        final foePaper = viewModel.getMasterPaper(
          CommitteeType.pgc,
          cycleCode: '09/2026',
          faculty: 'Faculty of Education (FoE)',
        );

        final fbmPaper = viewModel.getMasterPaper(
          CommitteeType.pgc,
          cycleCode: '09/2026',
          faculty: 'Faculty of Business and Management (FBM)',
        );

        expect(foePaper, isNotNull);
        expect(fbmPaper, isNotNull);
        expect(foePaper.facultyName, contains('Faculty of Education'));
        expect(fbmPaper.facultyName, contains('Faculty of Business'));

        // Official identifiers preserved
        expect(MasterPaperCategory.keputusan.label, equals('UNTUK KEPUTUSAN'));
        expect(MasterPaperCategory.makluman.label, equals('UNTUK MAKLUMAN'));
        expect(MasterPaperCategory.perbincangan.label, equals('UNTUK PERBINCANGAN'));
      });

      test('Dynamic Meeting/Cycle Context derivation helper', () {
        expect(GovernanceMeetingHelper.formatMeetingNumber('09/2026'), equals('Bil. 09/2026'));
        expect(GovernanceMeetingHelper.formatMeetingNumber('Cycle 04/2026'), equals('Bil. 04/2026'));
        expect(GovernanceMeetingHelper.formatMeetingNumber('12/2026'), equals('Bil. 12/2026'));
      });
    });
  });
}
