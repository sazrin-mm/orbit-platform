import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/presentation/orbit_presentation_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/committee_paper_preview_modal.dart';
import 'package:orbit_platform/features/governance/views/widgets/record_decision_modal.dart';
import 'package:orbit_platform/shared/widgets/orbit_window_modal.dart';

void main() {
  group('ORB-UI-M03 Revision 02 — Window & Modal Management Tests', () {
    setUp(() {
      GovernanceViewModel.resetForTesting();
    });
    testWidgets('OrbitWindowModal renders normal mode, maximises, restores, minimises and restores without draft loss', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      bool presentationClicked = false;
      final textController = TextEditingController(text: 'Draft proposal remarks');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitWindowModal(
              title: 'Committee Paper Preview',
              subtitle: 'Test Subtitle',
              titleIcon: Icons.description_outlined,
              versionBadge: 'V01',
              statusBadge: 'Draft',
              onOpenPresentationWindow: () {
                presentationClicked = true;
              },
              body: TextField(
                controller: textController,
              ),
              footer: const Text('Autosave Active'),
            ),
          ),
        ),
      );

      // Verify normal state
      expect(find.text('Committee Paper Preview'), findsOneWidget);
      expect(find.text('V01'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
      expect(find.text('Draft proposal remarks'), findsOneWidget);
      expect(find.byIcon(Icons.tv_rounded), findsOneWidget);

      // Test Open in Presentation Window button click
      await tester.tap(find.text('Open in Presentation Window'));
      await tester.pump();
      expect(presentationClicked, isTrue);

      // Test Maximise window toggle
      final maximiseButton = find.byTooltip('Maximise window');
      expect(maximiseButton, findsOneWidget);
      await tester.tap(maximiseButton);
      await tester.pumpAndSettle();

      // Verify restore button is now shown
      expect(find.byTooltip('Restore window'), findsOneWidget);

      // Toggle back to Normal
      await tester.tap(find.byTooltip('Restore window'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Maximise window'), findsOneWidget);

      // Test Minimise to Dock
      final minimiseButton = find.byTooltip('Minimise to dock');
      expect(minimiseButton, findsOneWidget);
      await tester.tap(minimiseButton);
      await tester.pumpAndSettle();

      // Verify minimised dock bar is rendered
      expect(find.text('Minimised • Draft active'), findsOneWidget);
      expect(find.byTooltip('Restore Modal'), findsOneWidget);

      // Restore from Dock and verify draft text is preserved
      await tester.tap(find.byTooltip('Restore Modal'));
      await tester.pumpAndSettle();

      expect(find.text('Committee Paper Preview'), findsOneWidget);
      expect(textController.text, 'Draft proposal remarks');
    });

    testWidgets('OrbitPresentationView renders clean institutional branding, 6 sections, and read-only mode', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final viewModel = GovernanceViewModel();

      await tester.pumpWidget(
        MaterialApp(
          home: OrbitPresentationView(
            viewModel: viewModel,
            documentType: 'paper',
            documentId: 'gov_case_001',
            version: 'V01',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Institutional Identity
      expect(find.text('OUM'), findsWidgets);
      expect(find.textContaining('OUM GRADUATE CENTRE'), findsOneWidget);
      expect(find.textContaining('PRESENTATION MODE • READ-ONLY'), findsOneWidget);

      // Verify all 6 formal sections are rendered
      expect(find.textContaining('SECTION 1: CANDIDATE & PROGRAMME SNAPSHOT'), findsOneWidget);
      expect(find.textContaining('SECTION 2: RESEARCH TITLE CONTROL'), findsOneWidget);
      expect(find.textContaining('SECTION 3: SUPERVISORY TEAM'), findsOneWidget);
      expect(find.textContaining('SECTION 4: ACADEMIC JUSTIFICATION'), findsOneWidget);
      expect(find.textContaining('SECTION 5: VERIFICATION CHECKPOINTS'), findsOneWidget);
      expect(find.textContaining('SECTION 6: VERSION CONTROL & AUDIT TRAIL'), findsOneWidget);

      // Verify 16-Word Rule status in presentation view
      expect(find.textContaining('16 Words'), findsOneWidget);

      // Verify Zoom controls and Jump navigation exist
      expect(find.byIcon(Icons.zoom_in_rounded), findsOneWidget);
      expect(find.byIcon(Icons.zoom_out_rounded), findsOneWidget);
      expect(find.text('1. Candidate & Intake'), findsOneWidget);
      expect(find.text('2. Research Title'), findsOneWidget);
      expect(find.text('3. Supervisory Team'), findsOneWidget);

      // Verify that secretarial decision recording controls are EXCLUDED
      expect(find.text('Confirm PGC Decision'), findsNothing);
      expect(find.text('Confirm MJPAU Decision'), findsNothing);
      expect(find.text('Decision Outcome Catalogue'), findsNothing);
    });

    testWidgets('CommitteePaperPreviewModal opens with window controls and presentation action', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final viewModel = GovernanceViewModel();
      final sampleCase = viewModel.cases.first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  CommitteePaperPreviewModal.show(
                    context,
                    governanceCase: sampleCase,
                    viewModel: viewModel,
                    onFinalisePaper: (_) {},
                  );
                },
                child: const Text('Open Modal'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Committee Paper Preview'), findsOneWidget);
      expect(find.byTooltip('Minimise to dock'), findsOneWidget);
      expect(find.byTooltip('Maximise window'), findsOneWidget);
      expect(find.text('Open in Presentation Window'), findsWidgets);
    });

    testWidgets('RecordDecisionModal wraps with OrbitWindowModal for internal Screen 1 usage', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final viewModel = GovernanceViewModel();
      final sampleCase = viewModel.cases.first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  RecordDecisionModal.show(
                    context,
                    governanceCase: sampleCase,
                    committee: CommitteeType.pgc,
                    cycleCode: 'PGC Cycle 09/2026',
                    viewModel: viewModel,
                    onDecisionRecorded: () {},
                  );
                },
                child: const Text('Open Decision Modal'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Decision Modal'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Record PGC Decision'), findsOneWidget);
      expect(find.byTooltip('Minimise to dock'), findsOneWidget);
      expect(find.byTooltip('Maximise window'), findsOneWidget);
      expect(find.text('Confirm PGC Decision'), findsOneWidget);
    });

    testWidgets('OrbitPresentationView responds cleanly across desktop widths (1024, 1280, 1440, 1600, 1920, 2560)', (tester) async {
      final widths = [1024.0, 1280.0, 1440.0, 1600.0, 1920.0, 2560.0];
      final viewModel = GovernanceViewModel();

      for (final w in widths) {
        await tester.binding.setSurfaceSize(Size(w, 900));

        await tester.pumpWidget(
          MaterialApp(
            home: OrbitPresentationView(
              viewModel: viewModel,
              documentType: 'paper',
              documentId: 'GOV-PGC-001',
              version: 'V01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('OFFICIAL COMMITTEE PAPER'), findsOneWidget);
        expect(find.textContaining('SECTION 1: CANDIDATE & PROGRAMME SNAPSHOT'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });
  });
}
