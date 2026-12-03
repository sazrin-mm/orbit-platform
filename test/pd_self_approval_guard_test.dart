import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/programme_director/views/widgets/pd_review_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 3 Batch 1: Programme Director Self-Approval Prevention Regression Suite', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdProfile);
      viewModel = ApplicationsViewModel();
    });

    tearDown(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdProfile);
      viewModel.dispose();
    });

    // -------------------------------------------------------------------------
    // 1. Main Supervisor Conflict Detection & Direct Invocation Guard
    // -------------------------------------------------------------------------
    test('1. Main Supervisor conflict prevents self-endorsement and leaves state untouched', () {
      // APP-2026-0201 (Siti Hajar) has Prof. Dr. Hamzah Ibrahim as Main Supervisor
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      final originalStage = app.stage;
      final originalWaitingWith = app.waitingWith;
      final originalReadiness = app.readiness;
      final originalTimelineCount = app.timeline.length;

      // Direct invocation by Main Supervisor
      final success = viewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Prof. Dr. Hamzah Ibrahim',
        comments: 'Attempting self-endorsement as Main Supervisor.',
      );

      expect(success, isFalse, reason: 'Main supervisor self-endorsement must be strictly blocked.');

      final afterApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      expect(afterApp.stage, equals(originalStage));
      expect(afterApp.waitingWith, equals(originalWaitingWith));
      expect(afterApp.readiness, equals(originalReadiness));
      expect(afterApp.timeline.length, equals(originalTimelineCount));
    });

    // -------------------------------------------------------------------------
    // 2. Co-Supervisor Conflict Detection & Direct Invocation Guard
    // -------------------------------------------------------------------------
    test('2. Co-Supervisor conflict prevents self-endorsement and leaves state untouched', () {
      // Find or create an application with a co-supervisor
      final app = viewModel.applications.firstWhere(
        (a) => a.supervisors.any((s) => s.role == 'Co-Supervisor'),
        orElse: () => viewModel.applications.first,
      );

      final coSupervisor = app.supervisors.firstWhere(
        (s) => s.role == 'Co-Supervisor',
        orElse: () => app.supervisors.first,
      );

      final originalStage = app.stage;
      final originalWaitingWith = app.waitingWith;
      final originalReadiness = app.readiness;
      final originalTimelineCount = app.timeline.length;

      // Direct invocation by Co-Supervisor
      final success = viewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: coSupervisor.name,
        comments: 'Attempting self-endorsement as Co-Supervisor.',
      );

      expect(success, isFalse, reason: 'Co-supervisor self-endorsement must be strictly blocked.');

      final afterApp = viewModel.applications.firstWhere((a) => a.id == app.id);
      expect(afterApp.stage, equals(originalStage));
      expect(afterApp.waitingWith, equals(originalWaitingWith));
      expect(afterApp.readiness, equals(originalReadiness));
      expect(afterApp.timeline.length, equals(originalTimelineCount));
    });

    // -------------------------------------------------------------------------
    // 3. Attempted Bypass with hasConflict: false or Name Variation
    // -------------------------------------------------------------------------
    test('3. Caller cannot bypass conflict by passing hasConflict: false or title variations', () {
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      final originalStage = app.stage;

      // Attempt bypass with hasConflict: false explicitly
      final successExplicitFalse = viewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Prof. Dr. Hamzah Ibrahim',
        comments: 'Attempting bypass with hasConflict: false.',
        hasConflict: false,
      );
      expect(successExplicitFalse, isFalse);

      // Attempt bypass with academic title omission (normalized matching)
      final successNameVariation = viewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Hamzah Ibrahim',
        comments: 'Attempting bypass with stripped title.',
        hasConflict: false,
      );
      expect(successNameVariation, isFalse);

      final afterApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      expect(afterApp.stage, equals(originalStage));
    });

    // -------------------------------------------------------------------------
    // 4. Attempted Bypass via Active Profile Identity Match
    // -------------------------------------------------------------------------
    test('4. Disguised endorserName blocked when active profile matches supervisor relationship', () {
      // Set active profile to supervisor
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile); // Prof. Dr. Hamzah Ibrahim

      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      final originalStage = app.stage;

      // Caller provides a different display name but logged-in user is Hamzah
      final success = viewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. External Delegated Reviewer',
        comments: 'Attempting disguised endorsement while active profile is supervisor.',
        hasConflict: false,
      );

      expect(success, isFalse, reason: 'Active supervisor profile must not endorse even if caller supplies fake endorserName.');

      final afterApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      expect(afterApp.stage, equals(originalStage));
    });

    // -------------------------------------------------------------------------
    // 5. Voluntary Conflict Declaration Blocks Endorsement
    // -------------------------------------------------------------------------
    test('5. Voluntary conflict declaration by non-supervisor PD blocks endorsement', () {
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      final originalStage = app.stage;

      // An independent PD declares a voluntary conflict
      final success = viewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Assoc. Prof. Dr. Wan Ahmad',
        comments: 'Declaring personal conflict of interest.',
        hasConflict: true,
      );

      expect(success, isFalse, reason: 'Voluntary conflict declaration must block endorsement.');

      final afterApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      expect(afterApp.stage, equals(originalStage));
    });

    // -------------------------------------------------------------------------
    // 6. Authorized Non-Conflicted Endorsement Succeeds
    // -------------------------------------------------------------------------
    test('6. Authorized non-conflicted Programme Director successfully endorses application', () {
      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      expect(app.supervisors.any((s) => s.name.contains('Harvinder')), isFalse);

      final success = viewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Assoc. Prof. Dr. Harvinder Kaur',
        academicId: 'ACAD-HARVINDER-KAUR',
        comments: 'Application reviewed and fully endorsed for OUMGC verification.',
        hasConflict: false,
      );

      expect(success, isTrue);

      final updatedApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
      expect(updatedApp.stage, equals(ApplicationStage.oumgcVerification));
      expect(updatedApp.waitingWith, equals(WaitingWithParty.oumgc));
      expect(updatedApp.readiness, equals(ReadinessStatus.actionRequired));
      expect(updatedApp.timeline.last.actorRole, equals('Programme Director'));
      expect(updatedApp.timeline.last.description, contains('Assoc. Prof. Dr. Harvinder Kaur'));
    });

    // -------------------------------------------------------------------------
    // 7. UI Modal Self-Approval Guard & Neutral Copy Verification
    // -------------------------------------------------------------------------
    testWidgets('7. PdReviewModal renders locked conflict banner, neutral copy, and disabled button', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final app = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdReviewModal(
              viewModel: viewModel,
              applicationCase: app,
              programmeDirectorName: 'Prof. Dr. Hamzah Ibrahim', // Conflicted supervisor
              programmeDirectorProgramme: 'Doctor of Philosophy (Education)',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Conflict banner must be rendered with locked supervisor detection
      expect(find.text('SUPERVISOR CONFLICT OF INTEREST DETECTED'), findsOneWidget);
      expect(find.text('Locked'), findsOneWidget);
      expect(find.byType(Switch), findsNothing, reason: 'Supervisor conflict must not render an interactive switch.');

      // Neutral notice must be displayed
      expect(
        find.textContaining('Endorsement requires another authorized reviewer.'),
        findsAtLeastNWidgets(1),
      );

      // Endorsement button must be disabled with Endorsement Blocked label
      final buttonFinder = find.widgetWithText(ElevatedButton, 'Endorsement Blocked');
      expect(buttonFinder, findsOneWidget);

      final button = tester.widget<ElevatedButton>(buttonFinder);
      expect(button.onPressed, isNull, reason: 'Button must be strictly disabled when conflicted.');

      // Synthetic bypass copy must NOT appear
      expect(find.textContaining('Dean Delegation'), findsNothing);
      expect(find.textContaining('Dean / Deputy Dean (Conflict Delegate)'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 8. Preservation of Supervisor Capacity Readiness Workflows
    // -------------------------------------------------------------------------
    test('8. Academic retains full ability to prepare and submit readiness in supervisor capacity', () {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile); // Prof. Dr. Hamzah Ibrahim

      // 8a. Supervisor can prepare and save PGR12-1 readiness report draft
      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-0201',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'May 2023 Intake',
        currentSemester: 'Semester 4',
        researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        candidateActualWordCount: 82000,
        certification: Pgr12_1ReadinessCertification.satisfactoryReady,
      );
      viewModel.saveSupervisorPgr12_1Draft(report);

      final retrievedReport = viewModel.getPgr12_1Report('APP-2026-0201');
      expect(retrievedReport, isNotNull);
      expect(retrievedReport!.supervisorName, equals('Prof. Dr. Hamzah Ibrahim'));
      expect(retrievedReport.candidateActualWordCount, equals(82000));

      // 8b. Supervisor can endorse PGR12-2 readiness once candidate has submitted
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

      // Supervisor endorses candidate readiness
      viewModel.supervisorEndorsePgr12_2(
        applicationId: submittedApp.id,
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        remarks: 'Thesis is comprehensive and candidate is certified ready for Viva Voce examination.',
      );

      final endorsedApp = viewModel.applications.firstWhere((a) => a.id == submittedApp.id);
      expect(endorsedApp.stage, equals(ApplicationStage.facultyReview));
      expect(endorsedApp.timeline.last.actorRole, equals('Main Supervisor'));
      expect(endorsedApp.timeline.last.actor, equals('Prof. Dr. Hamzah Ibrahim'));
    });
  });
}

