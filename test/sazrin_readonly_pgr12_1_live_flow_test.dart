import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
  });

  tearDown(() {
    InstitutionConfig.setActiveProfile(InstitutionConfig.candidateProfile);
  });

  group('Sazrin bin Mohd PGR12-1 Read-Only Live Candidate Portal Integration Tests', () {
    testWidgets('Live OrbitApp candidate portal route resolves APP-2026-SAZRIN-PGR12-1 in read-only state', (tester) async {
      tester.view.physicalSize = const Size(1440, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. Select candidate_sazrin profile
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);
      expect(InstitutionConfig.activeProfile.id, equals('candidate_sazrin'));
      expect(InstitutionConfig.activeProfile.candidateId, equals('CGS-2026-PROP'));

      // 2. Open the real candidate portal route via OrbitApp
      await tester.pumpWidget(const OrbitApp(initialRoute: 'candidate_portal'));
      await tester.pumpAndSettle();

      // Verify CandidatePortalView is rendered
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.text('Sazrin bin Mohd'), findsWidgets);
      expect(find.textContaining('CGS-2026-PROP'), findsWidgets);
      expect(find.textContaining('Faculty of Business and Management'), findsWidgets);
      expect(find.text('Prof. Dr. Ahmad Zaidi'), findsWidgets);

      // Verify old draft/preparation strings are absent
      expect(find.textContaining('In Preparation — Submit Chapters 1–3'), findsNothing);
      expect(find.textContaining('In Preparation · Submit Chapters 1–3'), findsNothing);
      expect(find.text('Apply for Proposal Defence (PGR12-1)'), findsNothing);

      // Verify Next Action and Section 8 display "View Submitted PGR12-1"
      expect(find.text('View Submitted PGR12-1'), findsWidgets);
      expect(
        find.text('PGR12-1 submitted — awaiting supervisor verification.'),
        findsWidgets,
      );

      // Count Sazrin applications before opening modal
      final portalState = tester.state<State<CandidatePortalView>>(find.byType(CandidatePortalView));
      final dynamic dynWidget = portalState.widget;
      final ApplicationsViewModel vm = dynWidget.viewModel as ApplicationsViewModel;
      final initialPgr12AppsCount = vm.applications.where((a) =>
          (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1') &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence).length;
      expect(initialPgr12AppsCount, equals(1));
      final authoritativeApp = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(authoritativeApp.stage, equals(ApplicationStage.supervisorVerification));
      expect(authoritativeApp.actualWordCount, equals(33334));

      // 3. Tap Section 8 launcher tile
      // The Section 8 tile is within "DOCTORAL APPLICATION FORMS" card
      final section8Tile = find.ancestor(
        of: find.text('PGR12-1'),
        matching: find.byType(ListTile),
      );
      expect(section8Tile, findsOneWidget);

      await tester.ensureVisible(section8Tile);
      await tester.pumpAndSettle();
      await tester.tap(section8Tile);
      await tester.pumpAndSettle();

      // 4. Verify Pgr121SubmissionModal opens in read-only mode
      expect(find.byType(Pgr121SubmissionModal), findsOneWidget);

      // Modal title indicates read-only submitted form
      expect(
        find.text('PGR12-1 — Submitted Proposal Defence Application (Read-Only)'),
        findsOneWidget,
      );

      // Read-only banner is displayed immediately below the title bar
      expect(find.byKey(const ValueKey('pgr12_1_post_pd_readonly_banner')), findsOneWidget);
      expect(
        find.text('PGR12-1 submitted — awaiting supervisor verification. Read-only.'),
        findsOneWidget,
      );

      // 5. Verify Save Draft and Submit buttons are absent
      expect(find.text('Save Draft'), findsNothing);
      expect(find.text('Submit for Supervisor Endorsement'), findsNothing);

      // 6. Verify Footer displays ONLY "View Submitted Proposal" and "Close"
      expect(find.byKey(const ValueKey('view_submitted_proposal_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('view_submitted_pgr12_1_close_button')), findsOneWidget);

      // 7. Verify Actual Word Count field is disabled (readOnly: true) and has authoritative count 33334
      final wordCountField = find.byWidgetPredicate((w) =>
          w is TextField && w.controller?.text == '33334');
      await tester.scrollUntilVisible(
        wordCountField,
        200,
        scrollable: find.descendant(
          of: find.byType(Pgr121SubmissionModal),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(wordCountField, findsOneWidget);
      final TextField wcWidget = tester.widget<TextField>(wordCountField);
      expect(wcWidget.enabled, isFalse);
      expect(wcWidget.readOnly, isTrue);

      // 8. Verify Checklist controls and Declaration checkbox are disabled (onChanged: null)
      final checkboxes = tester.widgetList<Checkbox>(find.byType(Checkbox));
      expect(checkboxes, isNotEmpty);
      for (final cb in checkboxes) {
        expect(cb.onChanged, isNull, reason: 'All checklist and declaration checkboxes must be disabled');
      }

      // 9. Verify attachment modification controls are absent (no Replace, no Delete icon)
      expect(find.text('Replace'), findsNothing);
      expect(find.text('Upload Proposal (PDF)'), findsNothing);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);

      // 10. Tap Close button
      await tester.tap(find.byKey(const ValueKey('view_submitted_pgr12_1_close_button')));
      await tester.pumpAndSettle();

      // Confirm modal is closed
      expect(find.byType(Pgr121SubmissionModal), findsNothing);

      // 11. Confirm no second application was created
      final finalPgr12AppsCount = vm.applications.where((a) =>
          (a.candidateId == 'CGS-2026-PROP' || a.id == 'APP-2026-SAZRIN-PGR12-1') &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence).length;
      expect(finalPgr12AppsCount, equals(1));
    });
  });
}
