import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApplicationsViewModel viewModel;

  setUp(() {
    InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
    viewModel = ApplicationsViewModel();
  });

  Widget buildTestApp(Widget child) {
    return MaterialApp(
      home: Scaffold(
        body: child,
      ),
    );
  }

  group('Sazrin Candidate Lifecycle & Rendered Portal Verification Tests', () {
    testWidgets(
        '1-6, 8-9: Candidate Portal renders authoritative post-supervisor-appointment state for Sazrin',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));

      await tester.pumpWidget(
        buildTestApp(
          CandidatePortalView(
            viewModel: viewModel,
            candidateId: 'CGS-2026-PROP',
            candidateName: 'Sazrin bin Mohd',
            candidateEmail: 'sazrin.mohd@oum.edu.my',
            programme: 'Doctor of Business Administration (DBA)',
            faculty: 'Faculty of Business and Management',
            intake: 'January 2026 (Semester 2)',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Sazrin is not shown as Pre-Research
      expect(find.text('Pre-Research Candidate'), findsNothing);
      expect(find.text('Supervisor Nomination / Pre-Research Stage'), findsNothing);
      expect(find.text('PRE-RESEARCH STAGE — SUPERVISOR NOMINATION REQUIRED (PGR01)'), findsNothing);
      expect(find.text('Active Doctoral Candidate'), findsOneWidget);
      expect(find.text('Proposal Development Stage'), findsWidgets);

      // 2. PGR01 is not shown as the current required action
      expect(find.text('Submit Supervisor Nomination (PGR01)'), findsNothing);
      expect(find.text('Nominate Supervisor (PGR01)'), findsNothing);
      expect(find.text('PGR01 Required'), findsNothing);

      // 3. Main Supervisor is Prof. Dr. Ahmad Zaidi
      expect(find.text('Not Yet Appointed'), findsNothing);
      expect(find.text('No Supervisors Appointed Yet'), findsNothing);
      expect(find.text('Prof. Dr. Ahmad Zaidi'), findsWidgets);
      expect(find.text('Main Supervisor'), findsWidgets);

      // 4. Faculty is Faculty of Business and Management
      expect(find.textContaining('Faculty of Business and Management'), findsWidgets);

      // 5. Research title is correct
      expect(
        find.text('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'),
        findsWidgets,
      );

      // 6. PGR12-1 Proposal Defence action is visible as View Submitted PGR12-1
      expect(find.text('View Submitted PGR12-1'), findsWidgets);

      // 8. Hamzah does not appear as supervisor or assessor
      expect(find.textContaining('Hamzah'), findsNothing);
      expect(find.textContaining('Noraini'), findsNothing);

      // 9. Old research title and FTAS faculty are absent
      expect(find.textContaining('Self-Directed Learning'), findsNothing);
      expect(find.textContaining('Technology and Applied Sciences'), findsNothing);
      expect(find.textContaining('Faculty of Technology'), findsNothing);
    });

    testWidgets('7. PGR12-1 opens for Sazrin in read-only mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));

      await tester.pumpWidget(
        buildTestApp(
          CandidatePortalView(
            viewModel: viewModel,
            candidateId: 'CGS-2026-PROP',
            candidateName: 'Sazrin bin Mohd',
            candidateEmail: 'sazrin.mohd@oum.edu.my',
            programme: 'Doctor of Business Administration (DBA)',
            faculty: 'Faculty of Business and Management',
            intake: 'January 2026 (Semester 2)',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the action button to open PGR12-1 modal
      final applyButton = find.widgetWithText(ElevatedButton, 'View Submitted PGR12-1').first;
      await tester.tap(applyButton);
      await tester.pumpAndSettle();

      // Modal is rendered
      expect(find.byType(Pgr121SubmissionModal), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Pgr121SubmissionModal),
          matching: find.textContaining('PGR12-1 — Submitted Proposal Defence Application (Read-Only)'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Sazrin bin Mohd (CGS-2026-PROP)'), findsOneWidget);
      expect(find.text('PGR12-1 submitted — awaiting supervisor verification. Read-only.'), findsOneWidget);
    });

    testWidgets('10. Ahmad Zaidi’s Supervisor Workspace contains Sazrin', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1000));

      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorAhmadZaidiProfile);

      await tester.pumpWidget(
        buildTestApp(
          SupervisorWorkspaceView(
            viewModel: viewModel,
            supervisorName: 'Prof. Dr. Ahmad Zaidi',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sazrin appears in Ahmad Zaidi's workspace
      expect(find.text('Sazrin bin Mohd'), findsWidgets);
      expect(find.textContaining('CGS-2026-PROP'), findsWidgets);
      expect(find.textContaining('Faculty of Business and Management'), findsWidgets);
      expect(
        find.text('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'),
        findsWidgets,
      );

      // Verify dynamic supervisees via viewModel
      final supervisees = viewModel.getDynamicSupervisees('Prof. Dr. Ahmad Zaidi');
      expect(
        supervisees.any((s) =>
            s.candidateId == 'CGS-2026-PROP' &&
            s.faculty == 'Faculty of Business and Management' &&
            s.isMainSupervisor == true),
        isTrue,
      );

      // Hamzah does not appear
      expect(find.textContaining('Hamzah'), findsNothing);
    });

    testWidgets('11. PGR12-1 validation prevents submission with incomplete required data',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 1200));

      await tester.pumpWidget(
        buildTestApp(
          Pgr121SubmissionModal(
            viewModel: viewModel,
            candidateId: 'CGS-2026-PROP',
            candidateName: 'Sazrin bin Mohd',
            candidateEmail: 'sazrin.mohd@oum.edu.my',
            programme: 'Doctor of Business Administration (DBA)',
            faculty: 'Faculty of Business and Management',
            researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
            isReadOnly: false,
            supervisors: const [
              AcademicSupervisor(
                name: 'Prof. Dr. Ahmad Zaidi',
                role: 'Main Supervisor',
                affiliation: 'Internal OUM Academic',
                institutionName: 'Open University Malaysia',
                email: 'ahmad_zaidi@oum.edu.my',
                qualification: 'PhD in Human Resource Management',
                mainSupervisionCount: 5,
                coSupervisionCount: 2,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find submit button
      final submitButton = find.widgetWithText(ElevatedButton, 'Submit for Supervisor Endorsement');
      expect(submitButton, findsOneWidget);

      // Attempt to submit without declaration or word count
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Still shows error message and does not close modal
      expect(find.byType(Pgr121SubmissionModal), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });
  });
}
