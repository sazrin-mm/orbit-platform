import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/main.dart';

void main() {
  testWidgets('Probe full OrbitApp with candidate_sazrin profile at all 4 sizes', (tester) async {
    final sizes = [
      const Size(800, 600),
      const Size(1024, 768),
      const Size(1280, 800),
      const Size(1920, 1080),
    ];

    InstitutionConfig.setActiveProfile(InstitutionConfig.candidateSazrinProfile);

    final List<String> overflowErrors = [];
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final text = details.exceptionAsString();
      if (text.contains('overflowed') || text.contains('RenderFlex')) {
        overflowErrors.add('${details.summary}');
        debugPrint('OVERFLOW IN TEST: ${details.summary}');
      }
      originalOnError?.call(details);
    };

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      expect(overflowErrors, isEmpty, reason: 'RenderFlex overflow occurred at size $size');

      // Verify launcher tile and wording
      expect(find.text('View Submitted PGR12-1'), findsWidgets);
      expect(find.text('PGR12-1 submitted — awaiting supervisor verification.'), findsWidgets);
      expect(find.textContaining('In Preparation'), findsNothing);
      expect(find.textContaining('Submit Chapters 1–3'), findsNothing);
      expect(find.textContaining('Apply for Proposal Defence'), findsNothing);

      // Verify Candidate details
      expect(find.textContaining('Sazrin bin Mohd'), findsWidgets);
      expect(find.textContaining('Doctor of Business Administration (DBA)'), findsWidgets);
      expect(find.textContaining('Faculty of Business and Management'), findsWidgets);
      expect(find.textContaining('Prof. Dr. Ahmad Zaidi'), findsWidgets);
      expect(find.textContaining('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'), findsWidgets);
    }

    // Now test opening the modal in read-only mode
    final viewBtn = find.widgetWithText(ElevatedButton, 'View Submitted PGR12-1').first;
    await tester.tap(viewBtn);
    await tester.pumpAndSettle();

    // Verify Read-only modal banner
    expect(find.text('PGR12-1 submitted — awaiting supervisor verification. Read-only.'), findsOneWidget);

    // Verify no edit or submit controls
    expect(find.text('Save Draft'), findsNothing);
    expect(find.text('Submit for Supervisor Endorsement'), findsNothing);
    expect(find.text('Replace'), findsNothing);
    expect(find.byTooltip('Remove file'), findsNothing);

    // Close modal
    final closeBtn = find.widgetWithText(ElevatedButton, 'Close');
    expect(closeBtn, findsOneWidget);
    await tester.tap(closeBtn);
    await tester.pumpAndSettle();

    expect(overflowErrors, isEmpty);
  });
}
