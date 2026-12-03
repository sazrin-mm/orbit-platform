import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/canonical/services/proposal_defence_report_repository.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/models/supervisee_models.dart';
import 'package:orbit_platform/features/supervision/views/widgets/supervisee_detail_drawer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    ProposalDefenceReportRepository.instance.resetToInitialState();
    AssessorAppointmentService.resetSimulationState();
  });

  group('SAZRIN PGR11-1 / PGR11-2 DATA AND LIFECYCLE RECONCILIATION', () {
    test('1. Sazrin has no PGR11-1 report before assessor appointment', () {
      final repo = ProposalDefenceReportRepository.instance;
      expect(repo.getPgr11_1Reports('CGS-2026-PROP'), isEmpty);
      expect(repo.hasPgr11_1('CGS-2026-PROP'), isFalse);

      final vm = ApplicationsViewModel();
      expect(vm.getPgr11_1ReportsForCandidate('CGS-2026-PROP'), isEmpty);
      expect(vm.hasPgr11_1ForCandidate('CGS-2026-PROP'), isFalse);
    });

    test('2. Sazrin has no PGR11-2 report before Proposal Defence', () {
      final repo = ProposalDefenceReportRepository.instance;
      expect(repo.getPgr11_2Report('CGS-2026-PROP'), isNull);
      expect(repo.hasPgr11_2('CGS-2026-PROP'), isFalse);

      final vm = ApplicationsViewModel();
      expect(vm.getPgr11_2ReportForCandidate('CGS-2026-PROP'), isNull);
      expect(vm.hasPgr11_2ForCandidate('CGS-2026-PROP'), isFalse);
    });

    testWidgets('3. Sazrin’s 360 drawer displays the correct pending-state messages', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SuperviseeDetailDrawer(
              viewModel: vm,
              candidateName: 'Sazrin bin Mohd',
              candidateId: 'CGS-2026-PROP',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              intake: 'January 2026 (Sem 2)',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              currentStage: 'Proposal Defence Stage',
              supervisors: const [
                AcademicSupervisor(
                  name: 'Prof. Dr. Ahmad Zaidi',
                  role: 'Main Supervisor',
                  affiliation: 'Internal OUM Academic',
                  institutionName: 'Open University Malaysia',
                  email: 'ahmad_zaidi@oum.edu.my',
                  qualification: 'PhD in Human Resource Management',
                  mainSupervisionCount: 1,
                  coSupervisionCount: 0,
                ),
              ],
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify exact required pending messages
      expect(
        find.text('No PGR11-1 assessor report available. Assessor appointment and proposal assessment are pending.'),
        findsOneWidget,
      );
      expect(
        find.text('No PGR11-2 chairperson report available. The Proposal Defence session has not yet been conducted.'),
        findsOneWidget,
      );
    });

    testWidgets('4. The old seeded PGR11-1/PGR11-2 records and action buttons are absent for Sazrin', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SuperviseeDetailDrawer(
              viewModel: vm,
              candidateName: 'Sazrin bin Mohd',
              candidateId: 'CGS-2026-PROP',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              intake: 'January 2026 (Sem 2)',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              currentStage: 'Proposal Defence Stage',
              supervisors: const [],
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // View buttons must be hidden when reports do not exist
      expect(find.text('View PGR11-1'), findsNothing);
      expect(find.text('View PGR11-2'), findsNothing);
    });

    testWidgets('5. No education/pedagogy fixture content appears for Sazrin', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SuperviseeDetailDrawer(
              viewModel: vm,
              candidateName: 'Sazrin bin Mohd',
              candidateId: 'CGS-2026-PROP',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              intake: 'January 2026 (Sem 2)',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              currentStage: 'Proposal Defence Stage',
              supervisors: const [],
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Zero unrelated fixture names or pedagogy terms
      expect(find.textContaining('Assoc. Prof. Dr. Lee'), findsNothing);
      expect(find.textContaining('Prof. Dr. Siti'), findsNothing);
      expect(find.textContaining('Minor Corrections'), findsNothing);
      expect(find.textContaining('Secondary education'), findsNothing);
      expect(find.textContaining('secondary education'), findsNothing);
      expect(find.textContaining('Adaptive digital pedagogy'), findsNothing);
      expect(find.textContaining('Gamified Assessment'), findsNothing);
    });

    test('6. PGR11-1 appears only after assessor acceptance and assessment submission', () {
      final repo = ProposalDefenceReportRepository.instance;

      // Gate check before prerequisites: should be blocked
      expect(repo.canCreatePgr11_1(candidateId: 'CGS-2026-PROP'), isFalse);
      expect(
        () => repo.addPgr11_1Report(
          candidateId: 'CGS-2026-PROP',
          report: Pgr11_1AssessorReport(
            id: 'TEST',
            assessorId: 'A1',
            assessorName: 'Assessor 1',
            assessorAffiliation: 'FBM',
            candidateId: 'CGS-2026-PROP',
            candidateName: 'Sazrin bin Mohd',
            programme: 'DBA',
            learningCentre: 'KL',
            intake: 'Jan 2026',
            researchTitle: 'Research Title',
          ),
        ),
        throwsStateError,
      );

      // Advance simulation through lifecycle to pgr11_1Submitted
      repo.advanceSazrinSimulation(SazrinSimulationStage.pgr11_1Submitted);

      expect(repo.hasPgr11_1('CGS-2026-PROP'), isTrue);
      final reports = repo.getPgr11_1Reports('CGS-2026-PROP');
      expect(reports.length, equals(1));

      // Uses Sazrin's authentic data
      final rep = reports.first;
      expect(rep.candidateName, equals('Sazrin bin Mohd'));
      expect(rep.programme, contains('DBA'));
      expect(rep.assessorName, equals('Dr. Abdul Mutalib bin Mohamed Azim'));
      expect(rep.assessorAffiliation, equals('Faculty of Business & Management'));
      expect(rep.researchTitle, contains('PUBLIC SECTOR EMPLOYEES'));

      // PGR11-2 must still be pending
      expect(repo.hasPgr11_2('CGS-2026-PROP'), isFalse);
    });

    test('7. PGR11-2 appears only after the Proposal Defence session is conducted', () {
      final repo = ProposalDefenceReportRepository.instance;

      // Before session: Gate is blocked
      expect(repo.canCreatePgr11_2(candidateId: 'CGS-2026-PROP'), isFalse);

      // Advance simulation to pgr11_2Submitted (PD session conducted + chairperson report)
      repo.advanceSazrinSimulation(SazrinSimulationStage.pgr11_2Submitted);

      expect(repo.hasPgr11_2('CGS-2026-PROP'), isTrue);
      final chairReport = repo.getPgr11_2Report('CGS-2026-PROP');
      expect(chairReport, isNotNull);
      expect(chairReport!.chairpersonName, equals('Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal'));
      expect(chairReport.candidateName, equals('Sazrin bin Mohd'));
      expect(chairReport.sessionDate, equals(DateTime(2026, 11, 4, 10, 0)));
      expect(chairReport.panelMembers, contains('Dr. Abdul Mutalib bin Mohamed Azim (Internal Assessor)'));
      expect(chairReport.panelMembers, contains('Assoc. Prof. Dr. Zabeda Abdul Hamid (External Assessor)'));
    });

    test('8. PGR11-3 appears only after a correction outcome', () {
      final repo = ProposalDefenceReportRepository.instance;

      // When PGR11-2 has not recorded a correction outcome: blocked
      repo.advanceSazrinSimulation(SazrinSimulationStage.initialPendingPgr12);
      expect(repo.canCreatePgr11_3(candidateId: 'CGS-2026-PROP'), isFalse);

      // Advance to pgr11_3Created
      repo.advanceSazrinSimulation(SazrinSimulationStage.pgr11_3Created);
      expect(repo.hasPgr11_3('CGS-2026-PROP'), isTrue);
      final pgr11_3 = repo.getPgr11_3Report('CGS-2026-PROP');
      expect(pgr11_3, isNotNull);
      expect(pgr11_3!.candidateId, equals('CGS-2026-PROP'));
      expect(pgr11_3.correctionType, equals(CorrectionStageType.proposalDefenceMinor));
    });

    test('9. Other candidates’ valid PGR11 reports remain unaffected', () {
      final repo = ProposalDefenceReportRepository.instance;

      // Chong Mei Ling (CAND-8821) in Faculty of Education retains her valid historical reports
      expect(repo.hasPgr11_1('CAND-8821'), isTrue);
      final chongPgr11_1 = repo.getPgr11_1Reports('CAND-8821');
      expect(chongPgr11_1.first.assessorName, equals('Assoc. Prof. Dr. Lee'));
      expect(chongPgr11_1.first.programme, contains('Education'));

      expect(repo.hasPgr11_2('CAND-8821'), isTrue);
      final chongPgr11_2 = repo.getPgr11_2Report('CAND-8821');
      expect(chongPgr11_2!.chairpersonName, equals('Prof. Dr. Siti'));

      expect(repo.hasPgr11_3('CAND-8821'), isTrue);

      // Ahmad Razak (CGS-2023-8819) has NO PD reports
      expect(repo.hasPgr11_1('CGS-2023-8819'), isFalse);
      expect(repo.hasPgr11_2('CGS-2023-8819'), isFalse);
    });

    test('10. Candidate/application isolation survives state reset and simulated route changes', () {
      final repo = ProposalDefenceReportRepository.instance;

      // Advance Sazrin to submitted state
      repo.advanceSazrinSimulation(SazrinSimulationStage.pgr11_2Submitted);
      expect(repo.hasPgr11_1('CGS-2026-PROP'), isTrue);
      expect(repo.hasPgr11_2('CGS-2026-PROP'), isTrue);

      // Verify Chong Mei Ling reports did not get corrupted by Sazrin's DBA reports
      final chongPgr11_2 = repo.getPgr11_2Report('CAND-8821');
      expect(chongPgr11_2!.chairpersonName, equals('Prof. Dr. Siti'));
      expect(chongPgr11_2.candidateName, equals('Chong Mei Ling'));

      // Sazrin report is strictly Sazrin's DBA data
      final sazrinPgr11_2 = repo.getPgr11_2Report('CGS-2026-PROP');
      expect(sazrinPgr11_2!.chairpersonName, equals('Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal'));
      expect(sazrinPgr11_2.candidateName, equals('Sazrin bin Mohd'));

      // Querying with alias or application ID returns Sazrin's reports
      expect(repo.getPgr11_2Report('APP-2026-SAZRIN-PGR12-1')!.candidateName, equals('Sazrin bin Mohd'));
      expect(repo.getPgr11_2Report('CAND-SAZRIN-MOHD')!.candidateName, equals('Sazrin bin Mohd'));

      // Reset to initial state: Sazrin reports are cleared, Chong Mei Ling is untouched
      repo.resetToInitialState();
      expect(repo.hasPgr11_1('CGS-2026-PROP'), isFalse);
      expect(repo.hasPgr11_2('CGS-2026-PROP'), isFalse);
      expect(repo.hasPgr11_1('CAND-8821'), isTrue);
      expect(repo.hasPgr11_2('CAND-8821'), isTrue);
    });

    testWidgets('11. When Sazrin advances simulation, drawer renders Sazrin’s authentic reports and View buttons', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Advance Sazrin to pgr11_2Submitted
      ProposalDefenceReportRepository.instance.advanceSazrinSimulation(SazrinSimulationStage.pgr11_2Submitted);

      final vm = ApplicationsViewModel();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SuperviseeDetailDrawer(
              viewModel: vm,
              candidateName: 'Sazrin bin Mohd',
              candidateId: 'CGS-2026-PROP',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              intake: 'January 2026 (Sem 2)',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              currentStage: 'Proposal Defence Stage',
              supervisors: const [],
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // View buttons now present
      expect(find.text('View PGR11-1'), findsOneWidget);
      expect(find.text('View PGR11-2'), findsOneWidget);

      // Authentic DBA report metadata shown
      expect(find.textContaining('Dr. Abdul Mutalib bin Mohamed Azim'), findsOneWidget);
      expect(find.textContaining('Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal'), findsOneWidget);
    });
  });
}
