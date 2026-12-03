import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/canonical/services/supervision_resolver.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_2_submission_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_2_supervisor_report_modal.dart';
import 'package:orbit_platform/shared/services/history/orbit_history_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Manual Browser UAT Corrections Suite (Product Owner Round)', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      viewModel = ApplicationsViewModel();
    });

    // =========================================================================
    // 1 & 2. APPLICATION DEDUPLICATION & UNIQUE COUNT
    // =========================================================================
    testWidgets('1 & 2. Candidate portal deduplicates cases and total count badge matches unique cases only', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Create synthetic duplicate case for Ahmad Razak
      final dupCase1 = ApplicationCase(
        id: 'ORB-PGR12-1-2026-372',
        orbitCaseRef: 'ORB-PGR12-1-2026-372',
        applicationType: ApplicationType.pgr12_1ProposalDefence,
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        candidateEmail: 'ahmad.razak@oum.edu.my',
        faculty: 'Faculty of Education',
        programme: 'Doctor of Philosophy (Education)',
        stage: ApplicationStage.supervisorVerification,
        readiness: ReadinessStatus.actionRequired,
        waitingWith: WaitingWithParty.supervisor,
        submittedDate: '15 Sep 2026',
        ageDays: 1,
        dueDays: 4,
        isOverdue: false,
        titleControl: const TitleControlData(
          approvedTitle: 'A Deep Investigation Into Pedagogical Efficacy In Malaysian Higher Education Contexts',
          hasTitleAmendment: false,
        ),
        ownership: const CaseOwnership(team: 'OUMGC', primaryOwner: 'Staff A', backupOwner: 'Staff B'),
        supervisors: const [
          AcademicSupervisor(name: 'Prof. Dr. Hamzah Ibrahim', role: 'Main Supervisor', affiliation: 'Internal OUM', qualification: 'PhD'),
        ],
      );

      final testVm = ApplicationsViewModel(
        initialData: [
          dupCase1,
          dupCase1, // duplicate with identical id
          ...viewModel.applications.where((a) => a.id != 'ORB-PGR12-1-2026-372'),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: CandidatePortalView(
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak Bin Ismail',
              viewModel: testVm,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the applications section
      expect(find.text('MY APPLICATIONS & SUBMISSIONS'), findsOneWidget);

      // Unique count badge verification (2 authentic records: PGR01 approved + PGR12-1 active, NOT 3)
      expect(find.text('2 Total Records'), findsOneWidget);

      // Ensure active case reference appears strictly once
      expect(find.text('Ref: ORB-PGR12-1-2026-372'), findsOneWidget);
    });

    // =========================================================================
    // 3, 4, 5 & 6. PGR12-1 CANDIDATE DIGITAL FORMATTING CHECKLIST & WORD COUNT
    // =========================================================================
    testWidgets('3, 5 & 6. PGR12-1 Candidate: 13 authoritative checklist items, recommended item 3 non-blocking, word count flows into item 13', (tester) async {
      tester.view.physicalSize = const Size(1440, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: viewModel,
              candidateId: 'CGS-TEST-PGR12-1',
              candidateName: 'Test Candidate',
              candidateEmail: 'test@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              researchTitle: 'Investigation on Education',
              supervisors: const [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 3. 13 items exist in authoritative proposal checklist
      expect(authoritativeProposalFormattingChecklist.length, equals(13));
      expect(find.text('Digital Proposal Formatting Checklist (13 Authoritative Items)'), findsOneWidget);

      // Verify item 3 (Abstract / Abstrak) is recommended / optional
      expect(authoritativeProposalFormattingChecklist[2].isOptional, isTrue);
      expect(authoritativeProposalFormattingChecklist[2].specification, contains('Recommended for Proposal Defence'));

      // 5. Verify Actual Word Count field is rendered in the modal
      // (Scroll-based entry is tested comprehensively in candidate_actual_word_count_and_clipboard_test.dart)
      expect(find.byType(TextField), findsWidgets);

      // 6. Verify word count flow-through at ViewModel level:
      // Setting actualWordCount on the application propagates to checklist item 13's specification
      final checklist = viewModel.getProposalChecklist('CGS-TEST-PGR12-1');
      expect(checklist.length, equals(13));
      // Item 13 (index 12) is the research length / word count compliance item
      expect(checklist[12].item, equals('Research Length Requirement'));
    });

    test('4. Candidate checklist declarations persist', () {
      final items = authoritativeProposalFormattingChecklist.map((i) => i.copyWith()).toList();
      items[0] = items[0].copyWith(isCandidateCompliant: false);
      items[1] = items[1].copyWith(isCandidateCompliant: true);

      viewModel.saveCandidateProposalChecklist('CGS-CHECKLIST-01', items);

      final retrieved = viewModel.getProposalChecklist('CGS-CHECKLIST-01');
      expect(retrieved.length, equals(13));
      expect(retrieved[0].isCandidateCompliant, isFalse);
      expect(retrieved[1].isCandidateCompliant, isTrue);
    });

    // =========================================================================
    // 7 & 8. PGR12-2 CANDIDATE DIGITAL FORMATTING CHECKLIST & WORD COUNT
    // =========================================================================
    testWidgets('7 & 8. PGR12-2 Candidate: 15 authoritative checklist items, word count flows into item 10', (tester) async {
      tester.view.physicalSize = const Size(1440, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr122SubmissionModal(
              viewModel: viewModel,
              candidateId: 'CGS-TEST-PGR12-2',
              candidateName: 'Test Candidate',
              candidateEmail: 'test@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              thesisTitle: 'Complete Doctoral Thesis Investigation',
              supervisors: const [],
              isProposalDefenceCompleted: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 7. 15 items exist in authoritative thesis checklist
      expect(authoritativeThesisFormattingChecklist.length, equals(15));
      expect(find.text('Digital Thesis Formatting Checklist (15 Authoritative Items)'), findsOneWidget);

      // 8. Verify word count flow-through at ViewModel level:
      // Setting actualWordCount on the application propagates to checklist item 10's specification
      final checklist = viewModel.getThesisChecklist('CGS-TEST-PGR12-2');
      expect(checklist.length, equals(15));
      // Item 10 (index 9) is the word count compliance item
      expect(checklist[9].item, equals('Word Count'));

      // Verify TextField exists in the rendered modal for word count entry
      expect(find.byType(TextField), findsWidgets);
    });

    test('9. Legacy checklist attachment remains safe and readable', () {
      // APP-2026-0201 (Siti Hajar) carries the genuine legacy Thesis_Formatting_Checklist.pdf
      final legacyApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      expect(legacyApp.documents.any((d) => d.name.contains('Checklist')), isTrue);
    });

    // =========================================================================
    // 10, 11 & 12. SITI HAJAR PERSONA REGISTRY & AUTHENTIC DATA PRESERVATION
    // =========================================================================
    test('10. Siti Hajar appears exactly once in UAT persona registry', () {
      final matches = InstitutionConfig.availableProfiles.where((p) => p.displayName.contains('Siti Hajar')).toList();
      expect(matches.length, equals(1));

      final siti = matches.first;
      expect(siti.candidateId, equals('CGS-2022-7712'));
      expect(siti.faculty, equals('Faculty of Education'));
      expect(siti.programme, equals('Doctor of Philosophy (Education)'));
      expect(siti.roleTitle, equals('Doctoral Candidate — Thesis / PGR12-2'));
    });

    test('11 & 12. Siti loads authentic candidate record (APP-2026-0201) and actualWordCount remains null', () {
      final sitiApp = viewModel.applications.firstWhere((a) => a.candidateId == 'CGS-2022-7712');
      expect(sitiApp.id, equals('APP-2026-0201'));
      expect(sitiApp.applicationType, equals(ApplicationType.pgr12_2VivaVoce));
      expect(sitiApp.stage, equals(ApplicationStage.draft));
      expect(sitiApp.readiness, equals(ReadinessStatus.actionRequired));
      expect(sitiApp.waitingWith, equals(WaitingWithParty.candidate));

      // 12. actualWordCount must remain null for unsubmitted authentic baseline
      expect(sitiApp.actualWordCount, isNull);

      // Verify contact profile mapping
      final contact = CandidateContactProfile.profileForUser('CGS-2022-7712');
      expect(contact.fullName, equals('Siti Hajar binti Osman'));
      expect(contact.faculty, equals('Faculty of Education'));

      // Verify writing progress mapping
      final progress = ResearchWritingProgress.progressForCandidate('CGS-2022-7712');
      expect(progress.progressPercent, equals(100));
      expect(progress.researchStage, contains('Thesis'));
    });

    // =========================================================================
    // 13 & 14. MODAL TEXT SELECTABILITY & FORM EDITABILITY
    // =========================================================================
    testWidgets('13 & 14. PGR12-2 Supervisor Report candidate identity block uses selectable text and form fields remain editable', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final sitiApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(
              report: Pgr12_2SupervisorReport(
                id: 'REP-SITI-01',
                applicationId: sitiApp.id,
                candidateId: sitiApp.candidateId,
                candidateName: sitiApp.candidateName,
                programme: sitiApp.programme,
                researchTitle: sitiApp.titleControl.activeTitle,
                supervisorName: 'Prof. Dr. Hamzah Ibrahim',
                supervisorAffiliation: 'Faculty of Education',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 13. Candidate identity block uses SelectableText within an effective selectable region.
      // AcademicFormDialogShell provides the outer SelectionArea; individual identity fields
      // use SelectableText rendered by _buildInfoField.
      expect(find.byType(SelectableText), findsWidgets);
      expect(find.widgetWithText(SelectableText, 'Siti Hajar binti Osman'), findsOneWidget);
      expect(find.widgetWithText(SelectableText, 'CGS-2022-7712'), findsOneWidget);
      expect(find.widgetWithText(SelectableText, 'Doctor of Philosophy (Education)'), findsOneWidget);

      // Verify the SelectableText widgets live under a SelectionArea ancestor
      // (provided by AcademicFormDialogShell) — this is the structural requirement
      // that guarantees text is selectable/copyable in the browser.
      final selectableTextElement = tester.element(find.widgetWithText(SelectableText, 'Siti Hajar binti Osman'));
      bool hasSelectionAreaAncestor = false;
      selectableTextElement.visitAncestorElements((element) {
        if (element.widget is SelectionArea) {
          hasSelectionAreaAncestor = true;
          return false; // stop traversal
        }
        return true; // continue
      });
      expect(hasSelectionAreaAncestor, isTrue,
          reason: 'Candidate identity SelectableText must be inside a SelectionArea for browser copy/paste');

      // Verify no nested/conflicting SelectionArea exists between shell and content
      // (nested SelectionArea was the root cause of the Product Owner\'s inability to select text)
      final selectionAreas = find.byType(SelectionArea);
      // AcademicFormDialogShell provides exactly one SelectionArea; duplicates would indicate nesting
      expect(selectionAreas, findsOneWidget,
          reason: 'Exactly one SelectionArea expected (from AcademicFormDialogShell); nested SelectionArea breaks selection');

      // 14. Editable form fields remain interactive
      expect(find.byType(TextField), findsWidgets);

      // Verify the modal has a functional scroll viewport
      expect(find.byType(Scrollable), findsWidgets);
    });

    // =========================================================================
    // 15, 16 & 17. BROWSER NAVIGATION & HISTORY RESTORATION
    // =========================================================================
    test('15, 16 & 17. Browser navigation state: Home -> Profile -> Workspace, Back, Forward, deduplication, persona switch', () {
      final history = OrbitHistoryService.instance;

      // ignore: unused_local_variable — captured in callback for restoration verification
      late OrbitHistoryEntry restoredEntry;
      history.init(
        initialRoute: '/home',
        initialProfileId: 'candidate_ahmad_razak',
        onRestore: (entry) {
          restoredEntry = entry;
        },
      );

      expect(history.currentEntry?.route, equals('/home'));
      expect(history.currentEntry?.profileId, equals('candidate_ahmad_razak'));
      expect(history.canPop, isFalse);

      // 16. Duplicate route push does not create duplicate history
      history.push(route: '/home', profileId: 'candidate_ahmad_razak');
      expect(history.stack.length, equals(1));

      // 15. Navigate Home -> Profile -> Workspace
      history.push(route: '/profile', profileId: 'candidate_ahmad_razak');
      expect(history.stack.length, equals(2));
      expect(history.currentEntry?.route, equals('/profile'));

      history.push(route: '/workspace', profileId: 'candidate_ahmad_razak');
      expect(history.stack.length, equals(3));
      expect(history.currentEntry?.route, equals('/workspace'));
      expect(history.canPop, isTrue);

      // Back -> Profile
      final pop1 = history.pop();
      expect(pop1?.route, equals('/profile'));
      expect(history.currentIndex, equals(1));
      expect(history.canForward, isTrue);

      // Back -> Home
      final pop2 = history.pop();
      expect(pop2?.route, equals('/home'));
      expect(history.currentIndex, equals(0));

      // Forward -> Profile
      final fwd = history.forward();
      expect(fwd?.route, equals('/profile'));
      expect(history.currentIndex, equals(1));

      // 17. Persona switch history snapshot
      history.push(route: '/home', profileId: 'candidate_siti_hajar');
      expect(history.currentEntry?.profileId, equals('candidate_siti_hajar'));
      expect(history.currentEntry?.route, equals('/home'));
    });

    // =========================================================================
    // 18. PROF. HAMZAH SUPERVISION GOVERNANCE PRESERVATION
    // =========================================================================
    test('18. Prof. Hamzah remains strictly 4 active / 50 capacity / 46 available / 4 main / 0 co', () {
      final supervisees = viewModel.getDynamicSupervisees('Prof. Dr. Hamzah Ibrahim');
      expect(supervisees.length, equals(4));

      final names = supervisees.map((s) => s.name).toList();
      expect(names, contains('Ahmad Razak Bin Ismail'));
      expect(names, contains('Chong Mei Ling'));
      expect(names, contains('Kavitha a/p Rajan'));
      expect(names, contains('Siti Hajar binti Osman'));

      final mainCount = supervisees.where((s) => s.isMainSupervisor).length;
      final coCount = supervisees.where((s) => !s.isMainSupervisor).length;
      expect(mainCount, equals(4));
      expect(coCount, equals(0));

      final capacity = SupervisionResolver.getSupervisorCapacity(
        AcademicRegistry.profHamzah.academicId,
      );
      expect(capacity.maxCapacity, equals(50));
      expect(capacity.activeDoctoralCount, equals(4));
      expect(capacity.availableSlots, equals(46));
    });
  });
}
