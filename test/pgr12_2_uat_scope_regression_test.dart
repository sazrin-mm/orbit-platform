import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_2_submission_modal.dart';
import 'package:orbit_platform/features/supervision/models/supervisee_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PGR12-2 UAT Scope & Lifecycle Regression Suite', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      viewModel = ApplicationsViewModel();
    });

    // =========================================================================
    // 1. CANDIDATE/APPLICATION-SPECIFIC DOCUMENT & SIMILARITY INITIALIZATION
    // =========================================================================
    group('1. Candidate/Application-Specific Document & Similarity Binding', () {
      testWidgets('Binds Siti Hajar existing application documents and Turnitin similarity without hardcoded fallback fixtures', (tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final sitiApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: Pgr122SubmissionModal(
                viewModel: viewModel,
                candidateId: sitiApp.candidateId,
                candidateName: sitiApp.candidateName,
                candidateEmail: sitiApp.candidateEmail ?? 'siti.hajar@oum.edu.my',
                programme: sitiApp.programme,
                faculty: sitiApp.faculty,
                thesisTitle: sitiApp.titleControl.activeTitle,
                supervisors: sitiApp.supervisors,
                isProposalDefenceCompleted: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Must display Siti Hajar's actual document records from APP-2026-0201
        expect(find.text('Full_Thesis_Dissertation_Draft.pdf'), findsOneWidget);
        expect(find.text('Learning_Centre_Turnitin_Report.pdf'), findsOneWidget);

        // Must NOT display Ahmad Razak's thesis file or generic reports
        expect(find.text('Doctoral_Thesis_Ahmad_Razak.pdf'), findsNothing);
        expect(find.text('Turnitin_Originality_Report.pdf'), findsNothing);

        // Turnitin similarity should be initialized from APP-2026-0201 (18.0%), not the old 11.8% fixture
        final similarityField = find.widgetWithText(TextField, '18.0');
        expect(similarityField, findsOneWidget);
        expect(find.widgetWithText(TextField, '11.8'), findsNothing);

        // Supervisor committee: shows Prof. Hamzah with External Malaysian Academic category
        expect(
          find.byWidgetPredicate((w) =>
              w is RichText &&
              w.text.toPlainText().contains('Prof. Dr. Hamzah Ibrahim') &&
              w.text.toPlainText().contains('External Malaysian Academic')),
          findsOneWidget,
        );
        // Employer institution remains unset / not fabricated
        expect(find.text('(Not Recorded)'), findsNothing);
      });

      testWidgets('Missing records remain missing when candidate has no existing application documents', (tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: Pgr122SubmissionModal(
                viewModel: viewModel,
                candidateId: 'CGS-NO-DOCUMENTS-001',
                candidateName: 'New Candidate Without Files',
                candidateEmail: 'new.candidate@oum.edu.my',
                programme: 'Doctor of Philosophy (Education)',
                faculty: 'Faculty of Education',
                thesisTitle: 'Novel Research Project',
                supervisors: const [],
                isProposalDefenceCompleted: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Must NOT fall back to Ahmad Razak or generic attachments
        expect(find.text('Doctoral_Thesis_Ahmad_Razak.pdf'), findsNothing);
        expect(find.text('Turnitin_Originality_Report.pdf'), findsNothing);

        // Unattached documents display "Not attached"
        expect(find.text('Not attached'), findsWidgets);

        // Turnitin similarity controller remains empty (not default 18.0% or 11.8%)
        expect(find.widgetWithText(TextField, '18.0'), findsNothing);
        expect(find.widgetWithText(TextField, '11.8'), findsNothing);
      });
    });

    // =========================================================================
    // 2. BLANK-COUNT FINAL SUBMISSION BLOCKED WITH VISIBLE INLINE FEEDBACK
    // =========================================================================
    group('2. Blank-Count Final Submission Blocked with Inline Feedback', () {
      testWidgets('Final submission without word count is blocked and renders inline field error', (tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final sitiApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: Pgr122SubmissionModal(
                viewModel: viewModel,
                candidateId: sitiApp.candidateId,
                candidateName: sitiApp.candidateName,
                candidateEmail: sitiApp.candidateEmail ?? 'siti.hajar@oum.edu.my',
                programme: sitiApp.programme,
                faculty: sitiApp.faculty,
                thesisTitle: sitiApp.titleControl.activeTitle,
                supervisors: sitiApp.supervisors,
                isProposalDefenceCompleted: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Checklist total clearly labeled as candidate declarations
        final checklistFinder = find.textContaining('Candidate Declaration:');
        await tester.scrollUntilVisible(checklistFinder, 200, scrollable: find.byType(Scrollable).first);
        expect(checklistFinder, findsOneWidget);

        // Scroll to Section 4: Word count
        final section4Finder = find.text('4. THESIS MANUSCRIPT WORD COUNT');
        await tester.scrollUntilVisible(section4Finder, 200, scrollable: find.byType(Scrollable).first);

        // Verify doctoral range-aligned example 85000 and ensure 65000 placeholder is absent
        expect(find.text('Enter actual thesis manuscript word count (e.g. 85000)'), findsOneWidget);
        expect(find.text('Enter actual thesis manuscript word count (e.g. 65000)'), findsNothing);

        // Check final declaration checkbox
        final declarationFinder = find.byType(Checkbox).last;
        await tester.scrollUntilVisible(declarationFinder, 200, scrollable: find.byType(Scrollable).first);
        await tester.tap(declarationFinder);
        await tester.pumpAndSettle();

        // Attempt final submission with empty word count
        final submitButton = find.widgetWithText(ElevatedButton, 'Submit for Viva Voce Verification');
        await tester.scrollUntilVisible(submitButton, 200, scrollable: find.byType(Scrollable).first);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        // Field error should be displayed inline
        expect(find.text('Actual Word Count is required for submission.'), findsWidgets);

        // Typing a valid count clears the error
        final wordCountField = find.widgetWithText(TextField, 'Enter actual thesis manuscript word count (e.g. 85000)');
        await tester.scrollUntilVisible(wordCountField, -200, scrollable: find.byType(Scrollable).first);
        await tester.enterText(wordCountField, '85000');
        await tester.pumpAndSettle();

        expect(find.text('Actual Word Count is required for submission.'), findsNothing);
      });
    });

    // =========================================================================
    // 3. DRAFT SAVING WITH A BLANK COUNT AFTER FAILED SUBMISSION ATTEMPT
    // =========================================================================
    group('3. Save Draft Workflow Preservation', () {
      testWidgets('Draft saving succeeds with blank count even after failed submission attempt', (tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final sitiApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');
        bool dialogDismissed = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => Pgr122SubmissionModal(
                        viewModel: viewModel,
                        candidateId: sitiApp.candidateId,
                        candidateName: sitiApp.candidateName,
                        candidateEmail: sitiApp.candidateEmail ?? 'siti.hajar@oum.edu.my',
                        programme: sitiApp.programme,
                        faculty: sitiApp.faculty,
                        thesisTitle: sitiApp.titleControl.activeTitle,
                        supervisors: sitiApp.supervisors,
                        isProposalDefenceCompleted: true,
                      ),
                    ).then((_) => dialogDismissed = true);
                  },
                  child: const Text('Open Modal'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open modal
        await tester.tap(find.text('Open Modal'));
        await tester.pumpAndSettle();

        // Attempt final submit with empty word count -> fails
        final submitButton = find.widgetWithText(ElevatedButton, 'Submit for Viva Voce Verification');
        await tester.scrollUntilVisible(submitButton, 200, scrollable: find.byType(Scrollable).first);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        expect(find.text('Actual Word Count is required for submission.'), findsWidgets);
        expect(dialogDismissed, isFalse);

        // Click Save Draft with blank count
        final saveDraftButton = find.widgetWithText(OutlinedButton, 'Save Draft');
        await tester.tap(saveDraftButton);
        await tester.pumpAndSettle();

        // Modal should close and draft word count should remain null
        expect(dialogDismissed, isTrue);
        expect(viewModel.getCandidateDraftWordCount(sitiApp.candidateId, ApplicationType.pgr12_2VivaVoce), isNull);
      });
    });

    // =========================================================================
    // 4. SUPERVISOR QUEUE EXCLUSION AND UNCHANGED PAYMENT STATUSES
    // =========================================================================
    group('4. Supervisor Queue Exclusion and Payment Claim Integrity', () {
      test('Siti Hajar remains in candidate draft and is excluded from supervisor endorsement queue', () {
        final sitiApp = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0201');

        expect(sitiApp.stage, equals(ApplicationStage.draft));
        expect(sitiApp.readiness, equals(ReadinessStatus.actionRequired));
        expect(sitiApp.waitingWith, equals(WaitingWithParty.candidate));
        expect(sitiApp.actualWordCount, isNull);

        // Supervisor PGR12-2 queue must only contain submitted applications waiting with supervisor
        final supervisorQueue = viewModel.applications.where(
          (a) => a.applicationType == ApplicationType.pgr12_2VivaVoce &&
              a.stage == ApplicationStage.submitted &&
              a.waitingWith == WaitingWithParty.supervisor,
        ).toList();

        expect(supervisorQueue.any((a) => a.candidateId == 'CGS-2022-7712'), isFalse);
      });

      test('CLM-2026-0008 maintains Not Initiated statuses and approved correction milestone copy', () {
        final claim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == 'CLM-2026-0008');

        // Statuses must remain strictly Not Initiated
        expect(claim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
        expect(claim.phase1?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
        expect(claim.phase2?.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));

        // Entitlements and amounts must remain unchanged
        expect(claim.isPayableEntitlementConfigured, isTrue);
        expect(claim.isAppointmentAccepted, isTrue);
        expect(claim.configuredAmount, equals(7500.0));
        expect(claim.phase1?.configuredAmount, equals(2000.0));
        expect(claim.phase2?.configuredAmount, equals(5500.0));

        // Milestone descriptions reflect approved correction policy
        expect(claim.phase1?.requiredMilestoneDescription, contains('PGR11-3 + PGR11-04'));
        expect(claim.phase2?.requiredMilestoneDescription, contains('PGR09-2 + PGR09-4'));

        // "No Correction" automatic trigger copy must NOT appear
        expect(claim.triggerEventDescription, isNot(contains('No Correction')));
        expect(claim.phase2?.requiredMilestoneDescription, isNot(contains('No Correction')));
      });

      test('CLM-2026-0003 (Kavitha) and all supervisor claims display approved milestone copy without No Correction trigger', () {
        final targetClaimIds = ['CLM-2026-0003', 'CLM-2026-0012', 'CLM-2026-0014', 'CLM-2026-0015'];
        for (final claimId in targetClaimIds) {
          final claim = viewModel.honorariumClaims.firstWhere((c) => c.claimId == claimId);

          expect(claim.workflowStatus, equals(SupervisorPaymentWorkflowStatus.notInitiated));
          expect(claim.phase1?.requiredMilestoneDescription, contains('PGR11-3 + PGR11-04'));
          expect(claim.phase2?.requiredMilestoneDescription, contains('PGR09-2 + PGR09-4'));

          expect(claim.triggerEventDescription, isNot(contains('No Correction')));
          expect(claim.phase2?.requiredMilestoneDescription, isNot(contains('No Correction')));
          expect(claim.triggerEventDescription, contains('Appointed reviewer approves'));
        }
      });

      test('Siti Hajar progress note aligns with manuscript completion and PGR12-2 preparation', () {
        final progress = ResearchWritingProgress.progressForCandidate('CGS-2022-7712');
        expect(progress.progressNote, equals('Doctoral thesis manuscript completed. Preparing Form PGR12-2 for Viva Voce examination.'));
        expect(progress.progressNote, isNot(contains('Submitted for Viva Voce examination')));
      });
    });
  });
}
