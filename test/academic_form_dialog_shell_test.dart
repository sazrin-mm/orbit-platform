import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_2_supervisor_report_modal.dart';
import 'package:orbit_platform/shared/widgets/academic_form_dialog_shell.dart';

void main() {
  Pgr12_2SupervisorReport createTestReport({
    bool isTurnitinConfirmed = false,
    bool isChecklistVerified = false,
    String? learningCentre,
    String? icPassportNumber,
    String? intake,
    String? currentSemester,
    int? candidateActualWordCount = 80000,
  }) {
    return Pgr12_2SupervisorReport(
      id: 'PGR12-2-APP-2026-0201',
      applicationId: 'APP-2026-0201',
      candidateId: 'CGS-2022-7712',
      candidateName: 'Siti Hajar binti Osman',
      programme: 'Doctor of Philosophy (Education)',
      learningCentre: learningCentre,
      icPassportNumber: icPassportNumber,
      intake: intake,
      currentSemester: currentSemester,
      researchTitle: 'AI-Driven Adaptive Learning in Malaysian Higher Education',
      supervisorName: 'Prof. Dr. Hamzah Ibrahim',
      supervisorAffiliation: 'Faculty of Education',
      isSupervisorTurnitinConfirmed: isTurnitinConfirmed,
      isFormattingChecklistVerifiedBySupervisor: isChecklistVerified,
      candidateActualWordCount: candidateActualWordCount,
    );
  }

  group('Academic Form Modal UX Correction & Responsiveness Tests (A–H)', () {
    testWidgets('A. Normal modal opens within viewport with sensible default dimensions', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: createTestReport()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Modal is visible
      expect(find.byType(AcademicFormDialogShell), findsOneWidget);
      expect(find.byKey(const ValueKey('academic_modal_header')), findsOneWidget);
      expect(find.byKey(const ValueKey('academic_modal_footer')), findsOneWidget);

      // Find AnimatedContainer inside shell
      final animatedContainers = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer));
      final modalContainer = animatedContainers.firstWhere((c) => (c.constraints?.maxWidth ?? 0) > 0 || c.decoration is BoxDecoration);

      final box = tester.renderObject(find.byWidget(modalContainer)) as RenderBox;
      final size = box.size;

      // Normal modal is ~78-85vw and ~82-88vh
      expect(size.width, greaterThanOrEqualTo(1440 * 0.75));
      expect(size.width, lessThanOrEqualTo(1440 * 0.88));
      expect(size.height, greaterThanOrEqualTo(900 * 0.80));
      expect(size.height, lessThanOrEqualTo(900 * 0.90));

      expect(tester.takeException(), isNull);
    });

    testWidgets('B. Maximize changes modal to near-full-screen and changes icon to restore', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: createTestReport()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final maxBtn = find.byKey(const ValueKey('academic_modal_maximize_button'));
      expect(maxBtn, findsOneWidget);
      expect(find.byIcon(Icons.crop_square_rounded), findsOneWidget);

      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      // Tooltip / Icon changed to Restore
      expect(find.byIcon(Icons.filter_none_rounded), findsOneWidget);

      // Sizing is near full viewport calc(100vw - 24px) x calc(100vh - 24px) = 1416 x 876
      final shellState = tester.state<AcademicFormDialogShellState>(find.byType(AcademicFormDialogShell));
      expect(shellState.isMaximized, isTrue);

      final animatedContainers = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer));
      final modalContainer = animatedContainers.firstWhere((c) => (c.constraints?.maxWidth ?? 0) > 0 || c.decoration is BoxDecoration);
      final box = tester.renderObject(find.byWidget(modalContainer)) as RenderBox;

      expect(box.size.width, equals(1440 - 24));
      expect(box.size.height, equals(900 - 24));

      expect(tester.takeException(), isNull);
    });

    testWidgets('C. Restore returns to previous modal size and position', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: createTestReport()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final animatedContainers = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer));
      final modalContainer = animatedContainers.firstWhere((c) => (c.constraints?.maxWidth ?? 0) > 0 || c.decoration is BoxDecoration);
      final initialBox = tester.renderObject(find.byWidget(modalContainer)) as RenderBox;
      final initialSize = initialBox.size;

      // Maximize
      final maxBtn = find.byKey(const ValueKey('academic_modal_maximize_button'));
      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      // Restore
      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      final restoredContainers = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer));
      final restoredContainer = restoredContainers.firstWhere((c) => (c.constraints?.maxWidth ?? 0) > 0 || c.decoration is BoxDecoration);
      final restoredBox = tester.renderObject(find.byWidget(restoredContainer)) as RenderBox;

      expect(restoredBox.size.width, equals(initialSize.width));
      expect(restoredBox.size.height, equals(initialSize.height));
      expect(find.byIcon(Icons.crop_square_rounded), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('D. Browser constraint reduction causes responsive reflow', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: createTestReport()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Wide desktop - 4 column candidate info
      expect(find.text('PART A: CANDIDATE INFORMATION'), findsOneWidget);

      // Reduce to medium screen 1024x768
      tester.view.physicalSize = const Size(1024, 768);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Reduce to compact desktop / tablet 800x600
      tester.view.physicalSize = const Size(800, 600);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Reduce to mobile screen 480x800
      tester.view.physicalSize = const Size(480, 800);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Mobile fullscreen mode hides maximize button because already full screen
      expect(find.byKey(const ValueKey('academic_modal_maximize_button')), findsNothing);
      expect(find.byKey(const ValueKey('academic_modal_close_button')), findsOneWidget);
    });

    testWidgets('E. Footer remains accessible and sticky', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: createTestReport()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final footerFinder = find.byKey(const ValueKey('academic_modal_footer'));
      expect(footerFinder, findsOneWidget);

      final closeBtn = find.widgetWithText(TextButton, 'Close');
      final saveDraftBtn = find.widgetWithText(OutlinedButton, 'Save Draft');
      final submitBtn = find.widgetWithText(ElevatedButton, 'Certify & Submit PGR12-2');

      expect(closeBtn, findsOneWidget);
      expect(saveDraftBtn, findsOneWidget);
      expect(submitBtn, findsOneWidget);

      // Scroll form body to bottom
      await tester.drag(find.text('PART A: CANDIDATE INFORMATION'), const Offset(0, -600));
      await tester.pumpAndSettle();

      // Footer is still visible and pinned
      expect(footerFinder, findsOneWidget);
      expect(closeBtn, findsOneWidget);
      expect(saveDraftBtn, findsOneWidget);
      expect(submitBtn, findsOneWidget);
    });

    testWidgets('F. No RenderFlex overflow at representative widths', (tester) async {
      final representativeSizes = [
        const Size(1920, 1080),
        const Size(1440, 900),
        const Size(1200, 800),
        const Size(1024, 768),
        const Size(800, 600),
        const Size(600, 800),
        const Size(480, 800),
        const Size(380, 700),
      ];

      addTearDown(tester.view.resetPhysicalSize);

      for (final size in representativeSizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(
              body: Pgr12_2SupervisorReportModal(report: createTestReport()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'RenderFlex overflow occurred at size $size');
      }
    });

    testWidgets('G. Formatting checklist remains accessible in narrow and wide layouts', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);

      // Wide layout (1440x900)
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: createTestReport()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final verifyBtn = find.widgetWithText(OutlinedButton, 'Verify Formatting Checklist');
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      // In wide checklist dialog
      expect(find.text('THESIS / DISSERTATION FORMAT CHECKLIST'), findsOneWidget);
      expect(find.text('Front Cover'), findsOneWidget);
      expect(find.text('Verify & Endorse Checklist'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Close checklist dialog
      await tester.tap(find.widgetWithText(TextButton, 'Close').last);
      await tester.pumpAndSettle();

      // Narrow layout (750x650)
      tester.view.physicalSize = const Size(750, 650);
      await tester.pumpAndSettle();

      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      // In narrow checklist dialog
      expect(find.text('THESIS / DISSERTATION FORMAT CHECKLIST'), findsOneWidget);
      expect(find.text('Front Cover'), findsOneWidget);
      expect(find.text('Verify & Endorse Checklist'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('H. Entered form state survives maximize/restore', (tester) async {
      tester.view.physicalSize = const Size(1300, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: createTestReport()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fill in Assessment text field 1
      final overallField = find.byType(TextField).first;
      await tester.ensureVisible(overallField);
      await tester.enterText(overallField, 'The thesis shows outstanding depth and rigor in adaptive learning algorithms.');
      await tester.pumpAndSettle();

      // Check Turnitin confirmation
      final turnitinCheckbox = find.byType(Checkbox).first;
      await tester.ensureVisible(turnitinCheckbox);
      await tester.tap(turnitinCheckbox);
      await tester.pumpAndSettle();

      // Select Option 1 Certification
      final option1Finder = find.textContaining('[Option 1]');
      await tester.ensureVisible(option1Finder);
      await tester.tap(option1Finder);
      await tester.pumpAndSettle();

      // Verify before maximize
      expect(find.text('The thesis shows outstanding depth and rigor in adaptive learning algorithms.'), findsOneWidget);
      final checkboxBefore = tester.widget<Checkbox>(turnitinCheckbox);
      expect(checkboxBefore.value, isTrue);

      // Maximize
      final maxBtn = find.byKey(const ValueKey('academic_modal_maximize_button'));
      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      // Verify state survived maximize
      expect(find.text('The thesis shows outstanding depth and rigor in adaptive learning algorithms.'), findsOneWidget);
      final checkboxAfterMax = tester.widget<Checkbox>(turnitinCheckbox);
      expect(checkboxAfterMax.value, isTrue);

      // Restore
      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      // Verify state survived restore
      expect(find.text('The thesis shows outstanding depth and rigor in adaptive learning algorithms.'), findsOneWidget);
      final checkboxAfterRestore = tester.widget<Checkbox>(turnitinCheckbox);
      expect(checkboxAfterRestore.value, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Manual resize handles are interactive on desktop', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: AcademicFormDialogShell(
              title: 'TEST SHELL',
              body: const Center(child: Text('Content')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all 8 resize handles exist
      expect(find.byKey(const ValueKey('resize_handle_top')), findsOneWidget);
      expect(find.byKey(const ValueKey('resize_handle_bottom')), findsOneWidget);
      expect(find.byKey(const ValueKey('resize_handle_left')), findsOneWidget);
      expect(find.byKey(const ValueKey('resize_handle_right')), findsOneWidget);
      expect(find.byKey(const ValueKey('resize_handle_topLeft')), findsOneWidget);
      expect(find.byKey(const ValueKey('resize_handle_topRight')), findsOneWidget);
      expect(find.byKey(const ValueKey('resize_handle_bottomLeft')), findsOneWidget);
      expect(find.byKey(const ValueKey('resize_handle_bottomRight')), findsOneWidget);

      final animatedContainers = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer));
      final modalContainer = animatedContainers.firstWhere((c) => (c.constraints?.maxWidth ?? 0) > 0 || c.decoration is BoxDecoration);
      final initialBox = tester.renderObject(find.byWidget(modalContainer)) as RenderBox;
      final initialW = initialBox.size.width;
      final initialH = initialBox.size.height;

      // Drag bottom-right corner to expand
      final brHandle = find.byKey(const ValueKey('resize_handle_bottomRight'));
      await tester.drag(brHandle, const Offset(60, 40));
      await tester.pumpAndSettle();

      final resizedContainers = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer));
      final resizedContainer = resizedContainers.firstWhere((c) => (c.constraints?.maxWidth ?? 0) > 0 || c.decoration is BoxDecoration);
      final resizedBox = tester.renderObject(find.byWidget(resizedContainer)) as RenderBox;

      final double widthAfterBr = resizedBox.size.width;
      final double heightAfterBr = resizedBox.size.height;
      expect(widthAfterBr, greaterThan(initialW));
      expect(heightAfterBr, greaterThan(initialH));

      // Drag top-right corner inwards to adjust dimensions
      final trHandle = find.byKey(const ValueKey('resize_handle_topRight'));
      await tester.drag(trHandle, const Offset(-50, 40));
      await tester.pumpAndSettle();

      final trContainers = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer));
      final trContainer = trContainers.firstWhere((c) => (c.constraints?.maxWidth ?? 0) > 0 || c.decoration is BoxDecoration);
      final trBox = tester.renderObject(find.byWidget(trContainer)) as RenderBox;

      expect(trBox.size.width, lessThan(widthAfterBr));
      expect(trBox.size.height, lessThan(heightAfterBr));
    });
  });

  group('PGR12-2 Visual UAT Data & Checklist Reconciliation Tests (A–I)', () {
    testWidgets('A. Unsupported candidate LC renders Not Recorded and underlying value is null', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = createTestReport(learningCentre: null);
      expect(report.learningCentre, isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Learning Centre'), findsOneWidget);
      expect(find.text('Not Recorded'), findsAtLeastNWidgets(1));
      expect(find.text('Main Campus (Kuala Lumpur)'), findsNothing);
    });

    testWidgets('B. Synthetic IC is not displayed as factual candidate data', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = createTestReport(icPassportNumber: null);
      expect(report.icPassportNumber, isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('IC / Passport'), findsOneWidget);
      expect(find.text('850320-10-5231'), findsNothing);
      expect(find.text('880112-14-5589'), findsNothing);
      expect(find.text('Not Recorded'), findsAtLeastNWidgets(1));
    });

    testWidgets('C. Candidate intake and semester are Not Recorded when unsupported, or formatted when provided', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // When null / unsupported in authoritative source
      final unrecordedReport = createTestReport(intake: null, currentSemester: null);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: unrecordedReport),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Intake / Semester'), findsOneWidget);
      expect(find.text('January 2021 Intake (Semester 8)'), findsNothing);
      expect(find.text('Not Recorded'), findsAtLeastNWidgets(1));

      // When authoritative intake & semester are provided
      final providedReport = createTestReport(intake: 'September 2022', currentSemester: 'Semester 6');

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: providedReport),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('September 2022 (Semester 6)'), findsOneWidget);
    });

    testWidgets('D. Prof Hamzah label is "OUM Faculty Association"', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = createTestReport();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('OUM Faculty Association'), findsOneWidget);
      expect(find.text('Faculty of Education'), findsOneWidget);
      expect(find.text('Affiliation'), findsNothing);
    });

    testWidgets('E. Each of 15 checklist items supports Pending / Verified / Requires Correction & candidate declaration', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = createTestReport();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open checklist with ensureVisible
      final verifyBtn = find.widgetWithText(OutlinedButton, 'Verify Formatting Checklist');
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      // Candidate declaration wording
      expect(find.text('Candidate: Declared Compliant'), findsAtLeastNWidgets(1));

      // Items have Pending Review, Verified, Requires Correction
      expect(find.text('Pending Review'), findsAtLeastNWidgets(1));
      expect(find.text('Verified'), findsAtLeastNWidgets(1));
      expect(find.text('Requires Correction'), findsAtLeastNWidgets(1));

      // Tap Requires Correction on item 1
      await tester.tap(find.text('Requires Correction').first);
      await tester.pumpAndSettle();

      // Remarks input appears for item 1
      expect(find.text('Supervisor Remark (Required for Correction)'), findsOneWidget);
    });

    testWidgets('F. Requires Correction prevents global endorsement', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = createTestReport();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final verifyBtn = find.widgetWithText(OutlinedButton, 'Verify Formatting Checklist');
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      // First verify all
      await tester.tap(find.widgetWithText(OutlinedButton, 'Verify All 15 Items'));
      await tester.pumpAndSettle();

      // Endorse button is enabled
      final endorseBtnBefore = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Verify & Endorse Checklist'));
      expect(endorseBtnBefore.onPressed, isNotNull);

      // Now set item 1 to Requires Correction
      await tester.tap(find.text('Requires Correction').first);
      await tester.pumpAndSettle();

      // Endorse button is now disabled!
      final endorseBtnAfter = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Verify & Endorse Checklist'));
      expect(endorseBtnAfter.onPressed, isNull);
      expect(find.textContaining('require candidate correction · Endorsement blocked'), findsOneWidget);
    });

    testWidgets('G. All 15 Verified enables Verify & Endorse Checklist and records supervisor timestamp', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = createTestReport();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final verifyBtn = find.widgetWithText(OutlinedButton, 'Verify Formatting Checklist');
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      // Verify all 15 items
      await tester.tap(find.widgetWithText(OutlinedButton, 'Verify All 15 Items'));
      await tester.pumpAndSettle();

      // Endorse button is enabled
      final endorseBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Verify & Endorse Checklist'));
      expect(endorseBtn.onPressed, isNotNull);

      // Tap endorse
      await tester.tap(find.widgetWithText(ElevatedButton, 'Verify & Endorse Checklist'));
      await tester.pumpAndSettle();

      // Dialog closed, main modal now shows Supervisor: Verified
      expect(find.text('Supervisor: Verified'), findsOneWidget);
      expect(report.isFormattingChecklistVerifiedBySupervisor, isTrue);
      expect(report.formattingChecklistVerifiedBy, equals('Prof. Dr. Hamzah Ibrahim'));
      expect(report.formattingChecklistVerifiedAt, isNotNull);
    });

    testWidgets('H. Supervisor cannot modify Office Use Only status (Locked)', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = createTestReport();
      expect(report.isFormattingChecklistOfficeVerified, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final verifyBtn = find.widgetWithText(OutlinedButton, 'Verify Formatting Checklist');
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      // Office Use Only (Locked) badges exist and have lock icon
      expect(find.text('Office Use Only (Locked)'), findsAtLeastNWidgets(1));
      expect(find.byIcon(Icons.lock_outline), findsAtLeastNWidgets(1));
    });

    testWidgets('I. PGR12-2 submission gate remains blocked until checklist endorsement', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final report = createTestReport(
        isTurnitinConfirmed: true,
        isChecklistVerified: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Submit button is disabled because checklist is not endorsed
      final submitBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Certify & Submit PGR12-2'));
      expect(submitBtn.onPressed, isNull);

      // Endorse checklist
      final verifyBtn = find.widgetWithText(OutlinedButton, 'Verify Formatting Checklist');
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Verify All 15 Items'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Verify & Endorse Checklist'));
      await tester.pumpAndSettle();

      // Submit button is now enabled!
      final submitBtnEnabled = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Certify & Submit PGR12-2'));
      expect(submitBtnEnabled.onPressed, isNotNull);
    });

    testWidgets('J. Minimize collapses active modal to persistent chip and restores state intact', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: createTestReport()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure modal is open and minimize button exists
      final minBtn = find.byKey(const ValueKey('academic_modal_minimize_button'));
      expect(minBtn, findsOneWidget);

      // Tap minimize
      await tester.tap(minBtn);
      await tester.pumpAndSettle();

      // Minimized chip is displayed at bottom right
      expect(find.byKey(const ValueKey('academic_modal_minimized_chip')), findsOneWidget);
      expect(find.byKey(const ValueKey('academic_modal_restore_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('academic_modal_minimized_close_button')), findsOneWidget);

      // Restore
      await tester.tap(find.byKey(const ValueKey('academic_modal_restore_button')));
      await tester.pumpAndSettle();

      // Modal is restored to normal state
      expect(find.byKey(const ValueKey('academic_modal_minimized_chip')), findsNothing);
      expect(find.byType(AcademicFormDialogShell), findsOneWidget);
    });

    testWidgets('K. Text SelectionArea encloses modal content and inputs retain editing behaviour', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_2SupervisorReportModal(report: createTestReport()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // SelectionArea is present in the tree
      expect(find.byType(SelectionArea), findsWidgets);

      // Editable TextField accepts input
      final textFields = find.byType(TextField);
      expect(textFields, findsWidgets);
      await tester.enterText(textFields.first, 'Tested editable clipboard input');
      await tester.pumpAndSettle();
      expect(find.text('Tested editable clipboard input'), findsOneWidget);
    });

    testWidgets('L. PGR12-1 modal uses AcademicFormDialogShell and supports responsive controls and state preservation', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final pgr12_1Report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-UAT',
        applicationId: 'APP-2026-RETURNED-01',
        candidateId: 'CAND-UAT-RET01',
        candidateName: '[UAT Test Fixture] Zainal Ariffin (Returned for Action)',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'May 2023 Intake',
        currentSemester: 'Semester 4',
        researchTitle: 'Developing an Adaptive Digital Pedagogy Framework for TVET',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(report: pgr12_1Report),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Uses AcademicFormDialogShell
      expect(find.byType(AcademicFormDialogShell), findsOneWidget);
      expect(find.text('FORM PGR12-1'), findsOneWidget);
      expect(find.text('Supervisor Readiness Verification for Proposal Defence Application'), findsOneWidget);

      // Maximize
      final maxBtn = find.byKey(const ValueKey('academic_modal_maximize_button'));
      expect(maxBtn, findsOneWidget);
      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      final shellState = tester.state<AcademicFormDialogShellState>(find.byType(AcademicFormDialogShell));
      expect(shellState.isMaximized, isTrue);

      // Restore
      await tester.tap(maxBtn);
      await tester.pumpAndSettle();
      expect(shellState.isMaximized, isFalse);

      // Minimize
      final minBtn = find.byKey(const ValueKey('academic_modal_minimize_button'));
      expect(minBtn, findsOneWidget);
      await tester.tap(minBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('academic_modal_minimized_chip')), findsOneWidget);

      // Restore from chip
      await tester.tap(find.byKey(const ValueKey('academic_modal_restore_button')));
      await tester.pumpAndSettle();

      expect(find.byType(AcademicFormDialogShell), findsOneWidget);
      expect(find.text('FORM PGR12-1'), findsOneWidget);
    });
  });
}
