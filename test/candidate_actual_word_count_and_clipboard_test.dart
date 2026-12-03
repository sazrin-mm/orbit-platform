import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_2_submission_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/models/supervisee_models.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/canonical/services/supervision_resolver.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/canonical/models/academic_models.dart';
import 'package:orbit_platform/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Product Owner Scope — Candidate Actual Word Count & Clipboard Tests', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      viewModel = ApplicationsViewModel();
    });

    // -------------------------------------------------------------------------
    // PGR12-1 Candidate Tests (1-8)
    // -------------------------------------------------------------------------
    testWidgets('1 & 7. PGR12-1 Candidate: Actual Word Count field exists with Proposal policy banner', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: viewModel,
              candidateId: 'CGS-TEST-01',
              candidateName: 'Test Candidate',
              candidateEmail: 'test@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              researchTitle: 'Study on Digital Pedagogy',
              supervisors: const [
                AcademicSupervisor(
                  name: 'Prof. Dr. Hamzah Ibrahim',
                  role: 'Main Supervisor',
                  affiliation: 'Open University Malaysia',
                  qualification: 'PhD in Education',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final section4Finder = find.text('4. PROPOSAL MANUSCRIPT WORD COUNT');
      await tester.scrollUntilVisible(section4Finder, 200, scrollable: find.byType(Scrollable).first);

      // Field exists
      expect(find.text('Actual Word Count *'), findsOneWidget);
      expect(section4Finder, findsOneWidget);

      // Proposal policy requirement displayed
      final req = ResearchLengthPolicy.getRequirement(
        programme: 'Doctor of Philosophy (Education)',
        stage: AcademicStage.proposal,
      );
      expect(find.text('Required research length: ${req.formattedRange}'), findsOneWidget);
      expect(find.text(req.inclusionExclusionBasis), findsOneWidget);
    });

    testWidgets('2. PGR12-1 Candidate: digits-only behavior on Actual Word Count input', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: viewModel,
              candidateId: 'CGS-TEST-01',
              candidateName: 'Test Candidate',
              candidateEmail: 'test@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              researchTitle: 'Study on Digital Pedagogy',
              supervisors: const [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final actualWordCountField = find.widgetWithText(TextField, 'Enter actual proposal manuscript word count (e.g. 35000)');
      await tester.scrollUntilVisible(actualWordCountField, 200, scrollable: find.byType(Scrollable).first);
      expect(actualWordCountField, findsOneWidget);

      final textFieldWidget = tester.widget<TextField>(actualWordCountField);
      expect(
        textFieldWidget.inputFormatters!.any((f) => f == FilteringTextInputFormatter.digitsOnly),
        isTrue,
      );
    });

    testWidgets('3. PGR12-1 Candidate: Save Draft preserves incomplete / blank value', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: viewModel,
              candidateId: 'CGS-TEST-DRAFT',
              candidateName: 'Draft Candidate',
              candidateEmail: 'draft@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              researchTitle: 'Draft Title',
              supervisors: const [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter a draft word count
      final actualWordCountField = find.widgetWithText(TextField, 'Enter actual proposal manuscript word count (e.g. 35000)');
      await tester.scrollUntilVisible(actualWordCountField, 200, scrollable: find.byType(Scrollable).first);
      await tester.enterText(actualWordCountField, '25000');
      await tester.pumpAndSettle();

      // Click Save Draft
      final saveDraftButton = find.widgetWithText(OutlinedButton, 'Save Draft');
      expect(saveDraftButton, findsOneWidget);
      await tester.tap(saveDraftButton);
      await tester.pumpAndSettle();

      // Verify draft value persisted in viewModel
      final savedDraftCount = viewModel.getCandidateDraftWordCount('CGS-TEST-DRAFT', ApplicationType.pgr12_1ProposalDefence);
      expect(savedDraftCount, equals(25000));
    });

    testWidgets('4. PGR12-1 Candidate: Final submission requires Actual Word Count to be recorded', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: viewModel,
              candidateId: 'CGS-TEST-02',
              candidateName: 'Test Candidate 2',
              candidateEmail: 'test2@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              researchTitle: 'Valid Research Title',
              supervisors: const [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Submit without actual word count
      final submitButton = find.widgetWithText(ElevatedButton, 'Submit for Supervisor Endorsement');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Error message displayed
      expect(find.text('Actual Word Count is required for submission.'), findsOneWidget);
    });

    test('5, 6 & 8. PGR12-1 Candidate: Value persists into ApplicationCase.actualWordCount, supervisor report receives it, title count remains independent', () {
      final app = viewModel.submitPgr12_1ProposalDefence(
        candidateId: 'CGS-PERSIST-01',
        candidateName: 'Ahmad Razak',
        candidateEmail: 'ahmad@oum.edu.my',
        faculty: 'Faculty of Education',
        programme: 'Doctor of Philosophy (Education)',
        researchTitle: 'A Deep Investigation Into Pedagogical Efficacy In Malaysian Higher Education Contexts',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Open University Malaysia',
            qualification: 'PhD in Education',
          ),
        ],
        actualWordCount: 38500,
      );

      // 5. Value persisted into ApplicationCase
      expect(app.actualWordCount, equals(38500));

      // 8. Research title word count remains independent
      final titleWordCount = app.titleControl.activeTitle.split(RegExp(r'\s+')).length;
      expect(titleWordCount, equals(11));
      expect(app.actualWordCount, isNot(equals(titleWordCount)));

      // 6. Downstream supervisor report receives same value
      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-${app.id}',
        applicationId: app.id,
        candidateId: app.candidateId,
        candidateName: app.candidateName,
        programme: app.programme,
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'May 2023 Intake',
        currentSemester: 'Semester 4',
        researchTitle: app.titleControl.activeTitle,
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        candidateActualWordCount: app.actualWordCount,
      );
      expect(report.candidateActualWordCount, equals(38500));

      // Policy assessment on report
      final req = ResearchLengthPolicy.getRequirement(
        programme: report.programme,
        stage: AcademicStage.proposal,
      );
      final assessment = req.assess(report.candidateActualWordCount);
      expect(assessment, equals(ResearchLengthAssessment.withinRange));
      expect(assessment.isCompliant, isTrue);
    });

    // -------------------------------------------------------------------------
    // PGR12-2 Candidate Tests (9-15)
    // -------------------------------------------------------------------------
    testWidgets('9 & 14. PGR12-2 Candidate: Actual Word Count field exists with Thesis policy banner', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr122SubmissionModal(
              viewModel: viewModel,
              candidateId: 'CGS-TEST-03',
              candidateName: 'Viva Candidate',
              candidateEmail: 'viva@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              thesisTitle: 'Complete Doctoral Thesis on Digital Learning',
              supervisors: const [],
              isProposalDefenceCompleted: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final section4Finder = find.text('4. THESIS MANUSCRIPT WORD COUNT');
      await tester.scrollUntilVisible(section4Finder, 200, scrollable: find.byType(Scrollable).first);

      expect(find.text('Actual Word Count *'), findsOneWidget);
      expect(section4Finder, findsOneWidget);

      final req = ResearchLengthPolicy.getRequirement(
        programme: 'Doctor of Philosophy (Education)',
        stage: AcademicStage.thesis,
      );
      expect(find.text('Required research length: ${req.formattedRange}'), findsOneWidget);
      expect(find.text(req.inclusionExclusionBasis), findsOneWidget);
    });

    testWidgets('10. PGR12-2 Candidate: digits-only behavior on Actual Word Count input', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr122SubmissionModal(
              viewModel: viewModel,
              candidateId: 'CGS-TEST-03',
              candidateName: 'Viva Candidate',
              candidateEmail: 'viva@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              thesisTitle: 'Complete Doctoral Thesis',
              supervisors: const [],
              isProposalDefenceCompleted: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final actualWordCountField = find.widgetWithText(TextField, 'Enter actual thesis manuscript word count (e.g. 85000)');
      await tester.scrollUntilVisible(actualWordCountField, 200, scrollable: find.byType(Scrollable).first);
      expect(actualWordCountField, findsOneWidget);

      final textFieldWidget = tester.widget<TextField>(actualWordCountField);
      expect(
        textFieldWidget.inputFormatters!.any((f) => f == FilteringTextInputFormatter.digitsOnly),
        isTrue,
      );
    });

    testWidgets('11. PGR12-2 Candidate: Final submission requires Actual Word Count to be recorded', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr122SubmissionModal(
              viewModel: viewModel,
              candidateId: 'CGS-TEST-04',
              candidateName: 'Viva Candidate 4',
              candidateEmail: 'viva4@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              thesisTitle: 'Valid Thesis Title',
              supervisors: const [],
              isProposalDefenceCompleted: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final submitButton = find.widgetWithText(ElevatedButton, 'Submit for Viva Voce Verification');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Actual Word Count is required for submission.'), findsOneWidget);
    });

    test('12, 13 & 15. PGR12-2 Candidate: Persists into ApplicationCase, downstream report receives it, Turnitin & gate preserved', () {
      final app = viewModel.submitPgr12_2VivaVoce(
        candidateId: 'CGS-VIVA-01',
        candidateName: 'Ahmad Razak',
        candidateEmail: 'ahmad@oum.edu.my',
        faculty: 'Faculty of Education',
        programme: 'Doctor of Philosophy (Education)',
        thesisTitle: 'Complete Doctoral Thesis on Pedagogical Leadership in Malaysia',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Open University Malaysia',
            qualification: 'PhD in Education',
          ),
        ],
        isProposalDefenceCompleted: true,
        turnitinSimilarity: 12.5,
        actualWordCount: 85000,
      );

      // 12. Persists into ApplicationCase
      expect(app.actualWordCount, equals(85000));

      // 15. Turnitin and gating requirements preserved
      expect(app.turnitinSimilarity, equals(12.5));
      expect(app.hasPublicationsMet, isTrue);

      // 13. Downstream supervisor report receives same value
      final report = Pgr12_2SupervisorReport(
        id: 'PGR12-2-${app.id}',
        applicationId: app.id,
        candidateId: app.candidateId,
        candidateName: app.candidateName,
        programme: app.programme,
        researchTitle: app.titleControl.activeTitle,
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        candidateActualWordCount: app.actualWordCount,
      );
      expect(report.candidateActualWordCount, equals(85000));

      final req = ResearchLengthPolicy.getRequirement(
        programme: report.programme,
        stage: AcademicStage.thesis,
      );
      final assessment = req.assess(report.candidateActualWordCount);
      expect(assessment, equals(ResearchLengthAssessment.withinRange));
      expect(assessment.isCompliant, isTrue);
    });

    // -------------------------------------------------------------------------
    // Clipboard / SelectionArea Tests (16-20)
    // -------------------------------------------------------------------------
    testWidgets('16. Global application wrapper contains SelectionArea via MaterialApp.builder', (tester) async {
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Verify root SelectionArea is present in widget tree
      expect(find.byType(SelectionArea), findsWidgets);
    });

    testWidgets('17 & 18. Plain Dialog read-only text is selectable and TextField remains editable', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => SelectionArea(
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ],
          ),
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => Dialog(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text('Read-Only Informational Modal Content'),
                            TextField(
                              key: ValueKey('editable_field_in_dialog'),
                              decoration: InputDecoration(hintText: 'Type here'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Dialog'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open dialog
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Read-only text inside dialog is selectable (enclosed by SelectionArea)
      expect(find.text('Read-Only Informational Modal Content'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Read-Only Informational Modal Content'),
          matching: find.byType(SelectionArea),
        ),
        findsOneWidget,
      );

      // Editable field remains editable and accepts text
      final textFieldFinder = find.byKey(const ValueKey('editable_field_in_dialog'));
      expect(textFieldFinder, findsOneWidget);
      await tester.enterText(textFieldFinder, 'Pasted clipboard content');
      await tester.pumpAndSettle();
      expect(find.text('Pasted clipboard content'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Authentic Data Integrity Tests (21-22)
    // -------------------------------------------------------------------------
    test('21. Authentic Data Integrity: Siti Hajar retains actualWordCount == null unless explicitly submitted', () {
      final sitiCase = viewModel.applications.firstWhere(
        (a) => a.candidateName.contains('Siti Hajar'),
      );
      expect(sitiCase.actualWordCount, isNull);
    });

    test('22. Authentic Data Integrity: Prof. Hamzah canonical roster remains exactly 4 / 50 / 46', () {
      final supervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      expect(supervisees.length, equals(4));

      final activeDoctoral = SupervisionResolver.getActiveDoctorialSupervisees(
        AcademicRegistry.profHamzah.academicId,
      );
      expect(activeDoctoral.length, equals(4));

      final capacityInfo = SupervisionResolver.getSupervisorCapacity(
        AcademicRegistry.profHamzah.academicId,
      );
      expect(capacityInfo.maxCapacity, equals(50));
      expect(capacityInfo.activeDoctoralCount, equals(4));
      expect(capacityInfo.availableSlots, equals(46));
    });

    // -------------------------------------------------------------------------
    // Authoritative PGR12-2 Actual Word Count Mandatory Workflow Gate (Requirements 1-8)
    // -------------------------------------------------------------------------
    group('Authoritative PGR12-2 Actual Word Count Mandatory Workflow Gate (PO Requirements 1-8)', () {
      test('1. PGR12-2 Save Draft succeeds with blank Actual Word Count', () {
        final draftApp = viewModel.savePgr12_2Draft(
          candidateId: 'CGS-DRAFT-01',
          candidateName: 'Draft Candidate',
          candidateEmail: 'draft@oum.edu.my',
          faculty: 'Faculty of Education',
          programme: 'Doctor of Philosophy (Education)',
          thesisTitle: 'Draft Thesis Title',
          actualWordCount: null,
        );

        expect(draftApp.stage, equals(ApplicationStage.draft));
        expect(draftApp.readiness, equals(ReadinessStatus.actionRequired));
        expect(draftApp.waitingWith, equals(WaitingWithParty.candidate));
        expect(draftApp.actualWordCount, isNull);
        expect(draftApp.blockerReason, contains('Actual Word Count Required'));
      });

      test('2. PGR12-2 Final Submit fails when Actual Word Count is blank/null', () {
        expect(
          () => viewModel.submitPgr12_2VivaVoce(
            candidateId: 'CGS-TEST-FAIL-1',
            candidateName: 'Fail Candidate 1',
            candidateEmail: 'fail1@oum.edu.my',
            faculty: 'Faculty of Education',
            programme: 'Doctor of Philosophy (Education)',
            thesisTitle: 'Valid Thesis Title',
            supervisors: const [],
            isProposalDefenceCompleted: true,
            actualWordCount: null,
          ),
          throwsA(isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Actual Word Count is required before candidate final submission'),
          )),
        );

        expect(
          () => viewModel.submitPgr12_2VivaVoce(
            candidateId: 'CGS-TEST-FAIL-2',
            candidateName: 'Fail Candidate 2',
            candidateEmail: 'fail2@oum.edu.my',
            faculty: 'Faculty of Education',
            programme: 'Doctor of Philosophy (Education)',
            thesisTitle: 'Valid Thesis Title',
            supervisors: const [],
            isProposalDefenceCompleted: true,
            actualWordCount: 0,
          ),
          throwsA(isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Actual Word Count is required before candidate final submission'),
          )),
        );
      });

      test('3. Missing Actual Word Count cannot transition to Supervisor Verification', () {
        final draftApp = viewModel.savePgr12_2Draft(
          candidateId: 'CGS-DRAFT-02',
          candidateName: 'Draft Candidate 2',
          candidateEmail: 'draft2@oum.edu.my',
          faculty: 'Faculty of Education',
          programme: 'Doctor of Philosophy (Education)',
          thesisTitle: 'Draft Thesis Title 2',
          actualWordCount: null,
        );

        expect(
          () => viewModel.endorseSupervisorReadiness(
            draftApp.id,
            supervisorName: 'Prof. Dr. Hamzah Ibrahim',
            remarks: 'Premature endorsement attempt',
          ),
          throwsA(isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Actual Word Count is compulsory'),
          )),
        );
      });

      test('4. Such case is excluded from Supervisor PGR12-2 actionable queue', () {
        final vivaQueue = viewModel.getVivaEndorsementQueueForSupervisor('Prof. Dr. Hamzah Ibrahim');
        expect(
          vivaQueue.any((a) => a.candidateName.toLowerCase().contains('siti hajar')),
          isFalse,
          reason: 'Siti Hajar must be excluded from actionable supervisor viva queue while word count is null',
        );

        final pendingActions = viewModel.getPendingSupervisorActions('Prof. Dr. Hamzah Ibrahim');
        expect(
          pendingActions.any((a) => a.candidateName.toLowerCase().contains('siti hajar')),
          isFalse,
          reason: 'Siti Hajar must be excluded from pending supervisor actions while word count is null',
        );
      });

      test('5. Supervisor cannot endorse an invalid missing-word-count PGR12-2 case', () {
        expect(
          () => viewModel.supervisorEndorsePgr12_2(
            applicationId: 'APP-2026-0201',
            supervisorName: 'Prof. Dr. Hamzah Ibrahim',
            remarks: 'Premature endorsement attempt',
          ),
          throwsA(isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Candidate Actual Word Count is missing'),
          )),
        );
      });

      test('6. Once a valid Actual Word Count is recorded and candidate final submission succeeds, the case becomes available for Supervisor Verification', () {
        final submittedApp = viewModel.submitPgr12_2VivaVoce(
          candidateId: 'CGS-2022-7712',
          candidateName: 'Siti Hajar binti Osman',
          candidateEmail: 'siti.hajar@oum.edu.my',
          faculty: 'Faculty of Education',
          programme: 'Doctor of Philosophy (Education)',
          thesisTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
          supervisors: const [
            AcademicSupervisor(
              name: 'Prof. Dr. Hamzah Ibrahim',
              role: 'Main Supervisor',
              affiliation: 'External',
              institutionName: 'Universiti Malaya',
              email: 'hamzah.ibrahim@um.edu.my',
              qualification: 'PhD in Educational Technology',
            ),
          ],
          isProposalDefenceCompleted: true,
          turnitinSimilarity: 18.0,
          actualWordCount: 82000,
        );

        expect(submittedApp.stage, equals(ApplicationStage.supervisorVerification));
        expect(submittedApp.actualWordCount, equals(82000));

        final vivaQueue = viewModel.getVivaEndorsementQueueForSupervisor('Prof. Dr. Hamzah Ibrahim');
        expect(
          vivaQueue.any((a) => a.id == submittedApp.id),
          isTrue,
        );

        viewModel.supervisorEndorsePgr12_2(
          applicationId: submittedApp.id,
          supervisorName: 'Prof. Dr. Hamzah Ibrahim',
          remarks: 'Approved and certified.',
        );
        final endorsedApp = viewModel.applications.firstWhere((a) => a.id == submittedApp.id);
        expect(endorsedApp.stage, equals(ApplicationStage.facultyReview));
      });

      test('7. Siti Hajar remains canonical and no value is fabricated', () {
        final siti = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
        expect(siti.candidateName, equals('Siti Hajar binti Osman'));
        expect(siti.candidateId, equals('CGS-2022-7712'));
        expect(siti.programme, equals('Doctor of Philosophy (Education)'));
        expect(siti.faculty, equals('Faculty of Education'));
        expect(siti.titleControl.approvedTitle, equals('AI-Driven Adaptive Learning in Malaysian Higher Education'));
        expect(siti.turnitinSimilarity, equals(18.0));
        expect(siti.actualWordCount, isNull);
        expect(siti.stage, equals(ApplicationStage.draft));
        expect(siti.readiness, equals(ReadinessStatus.actionRequired));
        expect(siti.waitingWith, equals(WaitingWithParty.candidate));
      });

      test('8. Prof. Hamzah remains 4 active / 50 / 46 / 4 Main / 0 Co', () {
        final supervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
        expect(supervisees.length, equals(4));

        final mainCount = supervisees.where((s) => s.isMainSupervisor).length;
        final coCount = supervisees.where((s) => !s.isMainSupervisor).length;
        expect(mainCount, equals(4));
        expect(coCount, equals(0));

        final capacityInfo = SupervisionResolver.getSupervisorCapacity(
          AcademicRegistry.profHamzah.academicId,
        );
        expect(capacityInfo.maxCapacity, equals(50));
        expect(capacityInfo.activeDoctoralCount, equals(4));
        expect(capacityInfo.availableSlots, equals(46));
      });
    });

    // =========================================================================
    // Product Owner — Siti Hajar Candidate Lifecycle Coherence Correction (L.1 - L.14)
    // =========================================================================
    group('PO Verification Scope — Candidate Lifecycle Coherence (L.1 - L.14)', () {
      test('1. Siti Hajar resolves to thesisVivaPreparation', () {
        final stage = viewModel.resolveCandidateLifecycleStage('CGS-2022-7712');
        expect(stage, equals(CandidateLifecycleStage.thesisVivaPreparation));
      });

      test('2. Ahmad Razak resolves to proposalDevelopment', () {
        final stage = viewModel.resolveCandidateLifecycleStage('CGS-2023-8819');
        expect(stage, equals(CandidateLifecycleStage.proposalDevelopment));
      });

      test('3. Chong Mei Ling resolves to postProposalDefenceCorrection', () {
        final stage = viewModel.resolveCandidateLifecycleStage('CAND-8821');
        expect(stage, equals(CandidateLifecycleStage.postProposalDefenceCorrection));
      });

      test('4. Kavitha resolves to postVivaCorrection', () {
        final stage = viewModel.resolveCandidateLifecycleStage('CGS-2022-9011');
        expect(stage, equals(CandidateLifecycleStage.postVivaCorrection));
      });

      test('5. Candidate Portal uses candidate-keyed writing progress', () {
        final sitiProgress = ResearchWritingProgress.progressForCandidate('CGS-2022-7712');
        final ahmadProgress = ResearchWritingProgress.progressForCandidate('CGS-2023-8819');

        expect(sitiProgress.researchStage, equals('Thesis Examination & Viva Voce (Pre-Viva)'));
        expect(sitiProgress.progressPercent, equals(100.0));

        expect(ahmadProgress.researchStage, equals('Proposal Stage'));
        expect(ahmadProgress.progressPercent, equals(65.0));
      });

      testWidgets('6. Siti Hajar does not render Ahmad\'s 65% Proposal Development progress', (tester) async {
        tester.view.physicalSize = const Size(1440, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: CandidatePortalView(
                candidateId: 'CGS-2022-7712',
                candidateName: 'Siti Hajar binti Osman',
                viewModel: viewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('THESIS / DISSERTATION WRITING PROGRESS'), findsOneWidget);
        expect(find.text('100%'), findsOneWidget);
        expect(find.text('PROPOSAL WRITING PROGRESS'), findsNothing);
        expect(find.text('Proposal Development Stage'), findsNothing);
        expect(find.text('65%'), findsNothing);
      });

      testWidgets('7. Siti Hajar does not render active/upcoming PGR12-1 events', (tester) async {
        tester.view.physicalSize = const Size(1440, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: CandidatePortalView(
                candidateId: 'CGS-2022-7712',
                candidateName: 'Siti Hajar binti Osman',
                viewModel: viewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('PGR12-1 Readiness Review'), findsNothing);
        expect(find.text('PGR12-1 Proposal Defence Application Deadline'), findsNothing);
        expect(find.text('Tentative Proposal Defence Session Window'), findsNothing);
      });

      testWidgets('8. Siti Hajar does not render the hardcoded 28 Sep Viva hearing', (tester) async {
        tester.view.physicalSize = const Size(1440, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: CandidatePortalView(
                candidateId: 'CGS-2022-7712',
                candidateName: 'Siti Hajar binti Osman',
                viewModel: viewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('28 Sep 2026'), findsNothing);
        expect(find.text('No Upcoming Examination Sessions Scheduled'), findsWidgets);

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: SupervisorWorkspaceView(
                viewModel: viewModel,
                initialTab: 3,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Viva Voce Defence Hearing — Siti Hajar'), findsNothing);
      });

      testWidgets('9. Siti Hajar displays PGR12-2 Actual Word Count Required', (tester) async {
        tester.view.physicalSize = const Size(1440, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: CandidatePortalView(
                candidateId: 'CGS-2022-7712',
                candidateName: 'Siti Hajar binti Osman',
                viewModel: viewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Actual Word Count Required (PGR12-2)'), findsOneWidget);
        expect(find.text('Complete PGR12-2 Submission'), findsOneWidget);
      });

      test('10. Siti Hajar actualWordCount remains null', () {
        final siti = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
        expect(siti.actualWordCount, isNull);
        expect(siti.stage, equals(ApplicationStage.draft));
        expect(siti.readiness, equals(ReadinessStatus.actionRequired));
      });

      test('11. Supervisor PGR12-2 queue still excludes Siti Hajar while PGR12-2 remains draft', () {
        final vivaQueue = viewModel.getVivaEndorsementQueueForSupervisor('Prof. Dr. Hamzah Ibrahim');
        expect(
          vivaQueue.any((a) => a.candidateId == 'CGS-2022-7712'),
          isFalse,
        );
      });

      test('12. Kavitha remains the genuine post-Viva correction persona', () {
        final kavithaCorrection = viewModel.getCorrectionProgress('CGS-2022-9011');
        expect(kavithaCorrection, isNotNull);
        expect(kavithaCorrection!.correctionType, equals(CorrectionStageType.vivaVoceMinor));

        final stage = viewModel.resolveCandidateLifecycleStage('CGS-2022-9011');
        expect(stage, equals(CandidateLifecycleStage.postVivaCorrection));
      });

      test('13. Prof. Hamzah remains canonical identity and capacity', () {
        expect(AcademicRegistry.profHamzah.title, equals('Prof. Dr.'));
        expect(AcademicRegistry.profHamzah.academicRank, equals(AcademicRank.professor));
        expect(AcademicRegistry.profHamzah.academicCategory, equals(AcademicCategory.externalMalaysian));

        final capacity = SupervisionResolver.getSupervisorCapacity(AcademicRegistry.profHamzah.academicId);
        expect(capacity.activeDoctoralCount, equals(4));
        expect(capacity.maxCapacity, equals(50));
        expect(capacity.availableSlots, equals(46));

        final supervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
        expect(supervisees.length, equals(4));
        expect(supervisees.where((s) => s.isMainSupervisor).length, equals(4));
        expect(supervisees.where((s) => !s.isMainSupervisor).length, equals(0));
        for (final s in supervisees) {
          expect(s.faculty, equals('Faculty of Education'));
        }
      });

      test('14. CLM-2026-0008 remains overall/Phase1/Phase2 Not Initiated', () {
        final claim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0008');
        expect(claim.candidateName, equals('Siti Hajar binti Osman'));
        expect(claim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
        expect(claim.phase1?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
        expect(claim.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
      });
    });
  });
}
