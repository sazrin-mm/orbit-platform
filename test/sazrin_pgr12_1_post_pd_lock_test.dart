import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';

void main() {
  setUp(() {
    AssessorAppointmentService.clearOutboundEmails();
    OrbitNotificationService.instance.resetForTesting();
    InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorAhmadZaidiProfile);
  });

  group('PGR12-1 Post-Programme-Director Lock & Governance Tests', () {
    const candidateId = 'CGS-2026-PROP';
    const applicationId = 'APP-2026-SAZRIN-PGR12-1';

    // -------------------------------------------------------------------------
    // TEST 1: Candidate can edit PGR12-1 before supervisor submission
    // -------------------------------------------------------------------------
    testWidgets('1. Candidate can edit PGR12-1 before supervisor submission', (tester) async {
      final vm = ApplicationsViewModel();
      expect(vm.isPgr12_1PostEndorsement(vm.getApplicationById(applicationId)), isFalse);
      expect(vm.isPgr12_1CandidateReadOnly(candidateId, applicationId: applicationId), isFalse);

      // Verify draft mutations succeed without throwing
      final checklistItems = vm.getProposalChecklist(candidateId);
      vm.saveCandidateDraftWordCount(candidateId, ApplicationType.pgr12_1ProposalDefence, 32000, applicationId: applicationId);
      vm.saveCandidateProposalChecklist(candidateId, checklistItems, applicationId: applicationId);
      vm.saveCandidatePgr12_1Declaration(candidateId, true, applicationId: applicationId);

      // Verify UI modal is interactive
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: vm,
              candidateId: candidateId,
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin.mohd@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              supervisors: const [],
              isReadOnly: false,
              applicationId: applicationId,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure read-only banner is absent and action buttons are present
      expect(find.byKey(const ValueKey('pgr12_1_post_pd_readonly_banner')), findsNothing);
      expect(find.text('Save Draft'), findsOneWidget);
      expect(find.text('Submit for Supervisor Endorsement'), findsOneWidget);
      expect(find.byKey(const ValueKey('view_submitted_pgr12_1_button')), findsNothing);
    });

    // -------------------------------------------------------------------------
    // TEST 2: Candidate cannot edit PGR12-1 after Programme Director endorsement
    // -------------------------------------------------------------------------
    testWidgets('2. Candidate cannot edit PGR12-1 after Programme Director endorsement', (tester) async {
      final vm = ApplicationsViewModel();
      // Transition Sazrin's application to post-endorsement (oumgcVerification)
      final original = vm.getApplicationById(applicationId)!;
      final endorsedApp = original.copyWith(stage: ApplicationStage.oumgcVerification);
      vm.updateApplication(endorsedApp);

      expect(vm.isPgr12_1PostEndorsement(endorsedApp), isTrue);
      expect(vm.isPgr12_1CandidateReadOnly(candidateId, applicationId: applicationId), isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: vm,
              candidateId: candidateId,
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin.mohd@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
              researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
              supervisors: const [],
              isReadOnly: true,
              applicationId: applicationId,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Read-only banner is visible
      expect(find.byKey(const ValueKey('pgr12_1_post_pd_readonly_banner')), findsOneWidget);
      expect(find.text('PGR12-1 endorsed by Programme Director — read-only.'), findsOneWidget);

      // Mutating buttons are hidden, view button is present
      expect(find.text('Save Draft'), findsNothing);
      expect(find.text('Submit for Supervisor Endorsement'), findsNothing);
      expect(find.byKey(const ValueKey('view_submitted_pgr12_1_button')), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 3: Candidate cannot change word count after endorsement
    // -------------------------------------------------------------------------
    test('3. Candidate cannot change word count after endorsement', () {
      final vm = ApplicationsViewModel();
      final original = vm.getApplicationById(applicationId)!;
      vm.updateApplication(original.copyWith(stage: ApplicationStage.oumgcVerification));

      expect(
        () => vm.saveCandidateDraftWordCount(candidateId, ApplicationType.pgr12_1ProposalDefence, 45000, applicationId: applicationId),
        throwsA(isA<StateError>()),
      );
    });

    // -------------------------------------------------------------------------
    // TEST 4: Candidate cannot change checklist items after endorsement
    // -------------------------------------------------------------------------
    test('4. Candidate cannot change checklist items after endorsement', () {
      final vm = ApplicationsViewModel();
      final original = vm.getApplicationById(applicationId)!;
      vm.updateApplication(original.copyWith(stage: ApplicationStage.oumgcVerification));

      final checklistItems = vm.getProposalChecklist(candidateId);
      expect(
        () => vm.saveCandidateProposalChecklist(candidateId, checklistItems, applicationId: applicationId),
        throwsA(isA<StateError>()),
      );
      expect(
        () => vm.saveCandidatePgr12_1Declaration(candidateId, false, applicationId: applicationId),
        throwsA(isA<StateError>()),
      );
    });

    // -------------------------------------------------------------------------
    // TEST 5: Candidate cannot submit the original PGR12-1 again
    // -------------------------------------------------------------------------
    test('5. Candidate cannot submit the original PGR12-1 again', () {
      final vm = ApplicationsViewModel();
      final original = vm.getApplicationById(applicationId)!;
      vm.updateApplication(original.copyWith(stage: ApplicationStage.oumgcVerification));

      expect(
        () => vm.submitPgr12_1ProposalDefence(
          candidateId: candidateId,
          candidateName: 'Sazrin bin Mohd',
          candidateEmail: 'sazrin.mohd@oum.edu.my',
          faculty: 'Faculty of Business & Management',
          programme: 'Doctor of Business Administration (DBA)',
          researchTitle: 'Mutated Title',
          supervisors: const [],
          actualWordCount: 35000,
        ),
        throwsA(isA<StateError>()),
      );
    });

    // -------------------------------------------------------------------------
    // TEST 6: Original endorsed record remains unchanged after attempted mutation
    // -------------------------------------------------------------------------
    test('6. Original endorsed record remains unchanged after attempted mutation', () {
      final vm = ApplicationsViewModel();
      final original = vm.getApplicationById(applicationId)!;
      final originalTitle = original.titleControl.activeTitle;
      final originalStage = ApplicationStage.oumgcVerification;
      vm.updateApplication(original.copyWith(stage: originalStage));

      try {
        vm.submitPgr12_1ProposalDefence(
          candidateId: candidateId,
          candidateName: 'Sazrin bin Mohd',
          candidateEmail: 'sazrin.mohd@oum.edu.my',
          faculty: 'Faculty of Business & Management',
          programme: 'Doctor of Business Administration (DBA)',
          researchTitle: 'Attempted Overwrite Title',
          supervisors: const [],
          actualWordCount: 99999,
        );
      } catch (_) {}

      try {
        vm.saveCandidateDraftWordCount(candidateId, ApplicationType.pgr12_1ProposalDefence, 99999, applicationId: applicationId);
      } catch (_) {}

      final current = vm.getApplicationById(applicationId)!;
      expect(current.titleControl.activeTitle, equals(originalTitle));
      expect(current.stage, equals(originalStage));
      expect(current.actualWordCount, isNot(equals(99999)));
    });

    // -------------------------------------------------------------------------
    // TEST 7: "Apply for Re-PD" appears only for official Resubmission outcome
    // -------------------------------------------------------------------------
    testWidgets('7. "Apply for Re-PD" appears only for official Resubmission outcome', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      vm.recordOfficialProposalDefenceOutcome(candidateId, Pgr11_1AssessmentResult.resubmission);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: vm,
              candidateId: candidateId,
              candidateName: 'Sazrin bin Mohd',
              candidateEmail: 'sazrin.mohd@oum.edu.my',
              programme: 'Doctor of Business Administration (DBA)',
              faculty: 'Faculty of Business & Management',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('apply_for_re_pd_action_button')), findsOneWidget);
      expect(find.text('Apply for Re-PD'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 8: Re-PD creates a new revision and preserves the original
    // -------------------------------------------------------------------------
    test('8. Re-PD creates a new revision and preserves the original', () {
      final vm = ApplicationsViewModel();
      final original = vm.getApplicationById(applicationId)!;
      final endorsedApp = original.copyWith(stage: ApplicationStage.oumgcVerification);
      vm.updateApplication(endorsedApp);

      // Create Re-PD revision
      vm.recordOfficialProposalDefenceOutcome(candidateId, Pgr11_1AssessmentResult.resubmission);
      final rev2 = vm.createPgr12_1ResubmissionRevision(candidateId);
      expect(rev2.resubmissionVersion, equals(2));
      expect(rev2.stage, equals(ApplicationStage.draft));
      expect(rev2.isReturnedResubmission, isTrue);

      // Verify original remains untouched and preserved
      final preservedOriginal = vm.getApplicationById(applicationId)!;
      expect(preservedOriginal.stage, equals(ApplicationStage.oumgcVerification));
      expect(preservedOriginal.resubmissionVersion, anyOf(isNull, equals(1)));

      // Verify revision 2 can be submitted through Supervisor Verification
      final submittedRev2 = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin.mohd@oum.edu.my',
        faculty: 'Faculty of Business & Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'Revised Research Title',
        supervisors: const [],
        actualWordCount: 33000,
        resubmissionVersion: 2,
      );
      expect(submittedRev2.stage, equals(ApplicationStage.supervisorVerification));
    });

    // -------------------------------------------------------------------------
    // TEST 9: "Apply for Re-PD" is absent for all other outcomes
    // -------------------------------------------------------------------------
    testWidgets('9. "Apply for Re-PD" is absent for all other outcomes', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      final original = vm.getApplicationById(applicationId)!;
      vm.updateApplication(original.copyWith(stage: ApplicationStage.oumgcVerification));

      // Test outcomes that should NOT trigger Re-PD
      final nonResubmissionOutcomes = [
        Pgr11_1AssessmentResult.passedWithoutCorrections,
        Pgr11_1AssessmentResult.passedWithMinorCorrections,
        Pgr11_1AssessmentResult.passedWithMajorCorrections,
      ];

      for (final outcome in nonResubmissionOutcomes) {
        vm.recordOfficialProposalDefenceOutcome(candidateId, outcome);

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: CandidatePortalView(
                viewModel: vm,
                candidateId: candidateId,
                candidateName: 'Sazrin bin Mohd',
                candidateEmail: 'sazrin.mohd@oum.edu.my',
                programme: 'Doctor of Business Administration (DBA)',
                faculty: 'Faculty of Business & Management',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('apply_for_re_pd_action_button')), findsNothing);
        expect(find.byKey(const ValueKey('view_submitted_pgr12_1_action_button')), findsAtLeastNWidgets(1));
      }
    });

    // -------------------------------------------------------------------------
    // TEST 10: Supervisor and Programme Director can still view the submitted proposal
    // -------------------------------------------------------------------------
    test('10. Supervisor and Programme Director can still view the submitted proposal', () {
      final vm = ApplicationsViewModel();
      final original = vm.getApplicationById(applicationId)!;
      final endorsedApp = original.copyWith(stage: ApplicationStage.oumgcVerification);
      vm.updateApplication(endorsedApp);

      // Verify query by ID returns full data
      final queriedApp = vm.getApplicationById(applicationId);
      expect(queriedApp, isNotNull);
      expect(queriedApp!.id, equals(applicationId));
      expect(queriedApp.candidateName, equals('Sazrin bin Mohd'));

      // Verify query by candidate returns the application
      final candidateApps = vm.getApplicationsForCandidate(candidateId);
      expect(candidateApps.any((a) => a.id == applicationId), isTrue);

      // Verify supervisors roster is accessible
      expect(queriedApp.supervisors, isNotEmpty);
      expect(queriedApp.supervisors.first.name, equals('Prof. Dr. Ahmad Zaidi'));
    });
  });
}
