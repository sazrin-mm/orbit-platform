import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/data/academic_directory_repository.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/features/candidate/views/admin_candidate_360_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_community_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_profile_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/doctoral_community_thread_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr01_submission_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/supervisor_discovery_modal.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_service.dart';
import 'package:orbit_platform/shared/shell/orbit_header.dart';
import 'package:orbit_platform/shared/widgets/orbit_window_modal.dart';

void main() {
  group('ORBIT V1 — WAVE 1 CANDIDATE UAT CORRECTION 08E AUTOMATED TEST SUITE', () {
    late ApplicationsViewModel applicationsViewModel;

    setUp(() {
      applicationsViewModel = ApplicationsViewModel();
      OrbitFileService.clearMock();
      CandidateSupervisionContext.clearSessionMap();
      InstitutionConfig.candidateAvatarNotifier.value = null;
      InstitutionConfig.candidateAvatarBytesNotifier.value = null;
      InstitutionConfig.candidatePhotoBytesMap.clear();
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.candidateProfile;
    });

    tearDown(() {
      OrbitFileService.clearMock();
      CandidateSupervisionContext.clearSessionMap();
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.candidateProfile;
    });

    // -------------------------------------------------------------------------
    // 1. Universal File Service & OrbitPlatformFile Model
    // -------------------------------------------------------------------------
    test('1. Universal File Service correctly formats size, cleans extension, and manages file picks', () async {
      final samplePdf = OrbitPlatformFile(
        name: 'PhD_Proposal_Draft.PDF',
        size: 3670016, // 3.5 MB
        bytes: Uint8List.fromList('PDF file mock bytes content'.codeUnits),
      );

      expect(samplePdf.cleanExtension, 'pdf');
      expect(samplePdf.isPdf, isTrue);
      expect(samplePdf.isDocument, isTrue);
      expect(samplePdf.isImage, isFalse);
      expect(samplePdf.formattedSize, '3.50 MB');

      final sampleImage = OrbitPlatformFile(
        name: 'Passport_Photo.PNG',
        size: 512000, // 500 KB
        bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
      );

      expect(sampleImage.cleanExtension, 'png');
      expect(sampleImage.isImage, isTrue);
      expect(sampleImage.formattedSize, '500.0 KB');

      // Test mock file picker mechanism
      OrbitFileService.setMockResult(file: sampleImage);
      final pickResult = await OrbitFileService.pickImage();
      expect(pickResult.isSuccess, isTrue);
      expect(pickResult.file?.name, 'Passport_Photo.PNG');

      OrbitFileService.clearMock();
    });

    // -------------------------------------------------------------------------
    // 2. Profile Photo Upload & Header Avatar MemoryImage Synchronization
    // -------------------------------------------------------------------------
    testWidgets('2. Candidate Profile photo picker updates preview, allows remove/replace, and synchronizes global header avatar bytes',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      final testBytes = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
      ]);
      final mockPhoto = OrbitPlatformFile(
        name: 'Ahmad_Formal_Portrait.png',
        size: 1572864, // 1.5 MB
        bytes: testBytes,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(64),
              child: OrbitHeader(),
            ),
            body: CandidateProfileView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Profile View Title
      expect(find.text('MY PROFILE'), findsOneWidget);
      expect(find.text('Replace Photo'), findsOneWidget);

      // Open Photo Modal
      await tester.tap(find.text('Replace Photo'));
      await tester.pumpAndSettle();

      expect(find.text('Update Profile Photo'), findsOneWidget);
      expect(find.text('Click to Browse / Select Photo from Device'), findsOneWidget);

      // Simulate genuine file picker selection
      OrbitFileService.setMockResult(file: mockPhoto);
      await tester.tap(find.text('Click to Browse / Select Photo from Device'));
      await tester.pumpAndSettle();

      // Verify photo metadata is updated and Replace/Remove buttons appear
      expect(find.text('Ahmad_Formal_Portrait.png'), findsOneWidget);
      expect(find.textContaining('1.50 MB'), findsWidgets);
      expect(find.text('Apply Photo'), findsOneWidget);

      // Apply photo
      await tester.tap(find.text('Apply Photo'));
      await tester.pumpAndSettle();

      // Verify global candidateAvatarBytesNotifier and candidatePhotoBytesMap are synchronized
      expect(InstitutionConfig.candidateAvatarNotifier.value, equals('Ahmad_Formal_Portrait.png'));
      expect(InstitutionConfig.candidateAvatarBytesNotifier.value, equals(testBytes));
      expect(InstitutionConfig.candidatePhotoBytesMap['CGS-2023-8819'], equals(testBytes));
    });

    // -------------------------------------------------------------------------
    // 3. Doctoral Community Forum: Direct Inline Reply & Thread Modal Attachment
    // -------------------------------------------------------------------------
    testWidgets('3. Doctoral Community supports genuine file attachment in both direct inline Reply and Thread Modal',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      final testReplyDoc = OrbitPlatformFile(
        name: 'Survey_Sample_Calculation.pdf',
        size: 1048576, // 1.0 MB
        bytes: Uint8List.fromList('Survey Calculation content'.codeUnits),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CandidateCommunityView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 3A. Test Direct Inline Reply on a post (without needing to click reply count first)
      final directReplyBtn = find.text('Reply').first;
      await tester.ensureVisible(directReplyBtn);
      await tester.tap(directReplyBtn);
      await tester.pumpAndSettle();

      // Verify direct inline composer is visible with Attach Document button and quoted context
      expect(find.byTooltip('Attach Document'), findsOneWidget);

      // Attach file to inline reply
      OrbitFileService.setMockResult(file: testReplyDoc);
      await tester.tap(find.byTooltip('Attach Document'));
      await tester.pumpAndSettle();

      // Verify attached file chip appears in the inline composer
      expect(find.textContaining('Survey_Sample_Calculation.pdf'), findsWidgets);
      expect(find.textContaining('1.00 MB'), findsWidgets);

      // Enter text and post inline reply
      await tester.enterText(
        find.byType(TextField).first,
        'Here is the sample size formula document.',
      );
      await tester.tap(find.text('Post Reply').first);
      await tester.pumpAndSettle();

      // Verify reply is posted with attachment pill
      expect(find.text('Here is the sample size formula document.'), findsOneWidget);
      expect(find.text('Survey_Sample_Calculation.pdf'), findsWidgets);

      // Tap attachment pill to verify preview modal opens
      await tester.tap(find.text('Survey_Sample_Calculation.pdf').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Document Preview'), findsOneWidget);
      expect(find.text('Close Preview'), findsOneWidget);
      await tester.tap(find.text('Close Preview'));
      await tester.pumpAndSettle();

      // 3B. Test Start New Topic Modal uses OrbitWindowModal
      final startTopicBtn = find.byKey(const Key('community_start_new_topic_button'));
      await tester.ensureVisible(startTopicBtn);
      await tester.tap(startTopicBtn);
      await tester.pumpAndSettle();

      expect(find.byType(OrbitWindowModal), findsOneWidget);
      expect(find.text('Start New Community Discussion'), findsOneWidget);
      expect(find.text('Publish Topic'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // 3C. Test Full Thread Modal Reply Attachment Flow
      final viewThreadBtn = find.text('View Thread / Reply').first;
      await tester.ensureVisible(viewThreadBtn);
      await tester.tap(viewThreadBtn);
      await tester.pumpAndSettle();

      expect(find.byType(DoctoralCommunityThreadModal), findsOneWidget);
      expect(find.byTooltip('Attach Academic Document'), findsOneWidget);

      final threadTestDoc = OrbitPlatformFile(
        name: 'Thread_Additional_Data.pdf',
        size: 524288,
        bytes: Uint8List.fromList('Thread Additional Data'.codeUnits),
      );
      OrbitFileService.setMockResult(file: threadTestDoc);
      await tester.tap(find.byTooltip('Attach Academic Document'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Thread_Additional_Data.pdf'), findsWidgets);
      final closeBtn = find.byIcon(Icons.close_rounded).first;
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // 4. Academic Directory & Supervisor Discovery with Contact Actions
    // -------------------------------------------------------------------------
    testWidgets('4. Academic Directory & Supervisor Discovery Modal provides Contact, Call, and Pre-Nomination dialogs',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      AcademicStaffProfile? selectedStaff;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => SupervisorDiscoveryModal.show(
                  context,
                  preselectedFaculty: 'Faculty of Education',
                  targetRole: 'Main Supervisor',
                  onSupervisorSelected: (s, role) => selectedStaff = s,
                ),
                child: const Text('Open Supervisor Discovery'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Supervisor Discovery'));
      await tester.pumpAndSettle();

      // Verify Supervisor Discovery Modal
      expect(find.text('Academic Staff Directory — Supervisor Discovery'), findsOneWidget);
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsWidgets);

      // Select Prof. Dr. Hamzah Ibrahim
      await tester.tap(find.textContaining('Prof. Dr. Hamzah Ibrahim').first);
      await tester.pumpAndSettle();

      expect(find.text('Nominate as Proposed Main Supervisor'), findsOneWidget);
      expect(find.text('Chat / Contact'), findsOneWidget);
      expect(find.textContaining('Call ('), findsOneWidget);

      // Open Pre-Nomination Contact Dialog
      await tester.tap(find.text('Chat / Contact'));
      await tester.pumpAndSettle();

      expect(find.text('Pre-Nomination Academic Contact'), findsOneWidget);
      expect(find.text('Send Inquiry Message'), findsOneWidget);

      await tester.tap(find.text('Send Inquiry Message'));
      await tester.pumpAndSettle();

      // Nominate supervisor
      await tester.tap(find.text('Nominate as Proposed Main Supervisor'));
      await tester.pumpAndSettle();

      expect(selectedStaff?.name, 'Prof. Dr. Hamzah Ibrahim');
      expect(selectedStaff?.faculty, 'Faculty of Education');
    });

    // -------------------------------------------------------------------------
    // 5. PGR01 Support for Up to 2 Co-Supervisors & Duplicate Validation
    // -------------------------------------------------------------------------
    testWidgets('5. PGR01 allows Main + Co-SV1 + Co-SV2 and rejects duplicate supervisor nominations',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr01SubmissionModal(
              viewModel: applicationsViewModel,
              candidateId: 'CGS-2024-9102',
              candidateName: 'Nur Aisyah Binti Rahman',
              candidateEmail: 'aisyah.rahman@oum.edu.my',
              programme: 'Doctor of Philosophy (Business Administration)',
              faculty: 'Faculty of Business and Management',
              initialTitle: 'Self-Directed Learning in Distance Education',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Helper to deterministically scroll lazy ListView to unique section anchor
      Future<void> scrollTargetIntoSafeView(
        Finder uniqueTarget, {
        bool down = true,
        int maxAttempts = 20,
        double step = 80.0,
      }) async {
        final listFinder = find.byType(ListView).first;
        for (int i = 0; i < maxAttempts; i++) {
          if (uniqueTarget.evaluate().isNotEmpty) {
            await tester.ensureVisible(uniqueTarget.first);
            await tester.pumpAndSettle();
            final renderBox = tester.firstRenderObject(uniqueTarget) as RenderBox;
            final position = renderBox.localToGlobal(Offset.zero);
            if (position.dy > 650) {
              await tester.drag(listFinder, const Offset(0, -60));
              await tester.pumpAndSettle();
            } else if (position.dy < 150) {
              await tester.drag(listFinder, const Offset(0, 60));
              await tester.pumpAndSettle();
            }
            return;
          }
          await tester.drag(listFinder, Offset(0, down ? -step : step));
          await tester.pumpAndSettle();
        }
        expect(uniqueTarget.evaluate().isNotEmpty, isTrue,
            reason: 'Anchor target $uniqueTarget could not be scrolled into safe view after $maxAttempts attempts.');
      }

      final co1Anchor = find.byKey(const Key('pgr01_include_co_supervisor_checkbox'));
      final co2AddBtn = find.byKey(const Key('pgr01_add_co_supervisor_2_button'));
      final co2RemoveBtn = find.byKey(const Key('pgr01_remove_co_supervisor_2_button'));
      final declCheckbox = find.byKey(const Key('pgr01_declaration_checkbox'));
      final submitBtn = find.text('Submit PGR01 Nomination');

      final sharedNameFinder = find.widgetWithText(TextField, 'Full Name (with Title)');
      final sharedEmailFinder = find.widgetWithText(TextField, 'Official Email');

      expect(find.text('PGR01 — Supervisor Nomination'), findsOneWidget);
      expect(find.text('2. PROPOSED MAIN SUPERVISOR (REQUIRED)'), findsOneWidget);

      // 1. Enable Co-Supervisor 1 (Section 3)
      await scrollTargetIntoSafeView(co1Anchor, down: true);
      expect(find.text('3. PROPOSED CO-SUPERVISOR 1 (OPTIONAL)'), findsOneWidget);
      await tester.tap(co1Anchor);
      await tester.pumpAndSettle();

      // 2. Enable Co-Supervisor 2 (Section 4) via "+ Add Another Co-Supervisor"
      await scrollTargetIntoSafeView(co2AddBtn, down: true);
      expect(co2AddBtn, findsOneWidget);
      await tester.tap(co2AddBtn);
      await tester.pumpAndSettle();

      // 3. Verify Section 4 appears with Remove button
      await scrollTargetIntoSafeView(co2RemoveBtn, down: true);
      expect(find.text('4. PROPOSED CO-SUPERVISOR 2 (OPTIONAL)'), findsOneWidget);
      expect(co2RemoveBtn, findsOneWidget);

      // 4. Fill in Main Supervisor (Section 2)
      final mainNameField = find.widgetWithText(TextField, 'Full Name (with Title) *');
      await scrollTargetIntoSafeView(mainNameField, down: false);
      await tester.enterText(mainNameField, 'Prof. Dr. Hamzah Ibrahim');
      final mainEmailField = find.widgetWithText(TextField, 'Official Email *');
      await tester.enterText(mainEmailField, 'hamzah.ibrahim@oum.edu.my');
      await tester.pumpAndSettle();

      // 5A: Duplicate Validation — Main Supervisor vs Co-Supervisor 1
      // Anchor Section 3 and enter duplicate Main Supervisor data
      await scrollTargetIntoSafeView(co1Anchor, down: true);
      await tester.enterText(sharedNameFinder.first, 'Prof. Dr. Hamzah Ibrahim');
      await tester.enterText(sharedEmailFinder.first, 'hamzah.ibrahim@oum.edu.my');
      await tester.pumpAndSettle();

      // Check declaration and submit
      await scrollTargetIntoSafeView(declCheckbox, down: true);
      await tester.tap(declCheckbox);
      await tester.pumpAndSettle();

      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Expect duplicate error for Main vs Co-SV1
      expect(find.textContaining('Duplicate supervisor nomination detected: Main Supervisor and Co-Supervisor 1'), findsOneWidget);

      // 5B: Duplicate Validation — Main Supervisor vs Co-Supervisor 2
      // Anchor Section 3 to give Co-Supervisor 1 unique details
      await scrollTargetIntoSafeView(co1Anchor, down: true);
      await tester.enterText(sharedNameFinder.first, 'Assoc. Prof. Dr. Siti Aminah');
      await tester.enterText(sharedEmailFinder.first, 'siti.aminah@oum.edu.my');
      await tester.pumpAndSettle();

      // Anchor Section 4 to give Co-Supervisor 2 Main Supervisor details
      await scrollTargetIntoSafeView(co2RemoveBtn, down: true);
      await tester.enterText(sharedNameFinder.last, 'Prof. Dr. Hamzah Ibrahim');
      await tester.enterText(sharedEmailFinder.last, 'hamzah.ibrahim@oum.edu.my');
      await tester.pumpAndSettle();

      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Expect duplicate error for Main vs Co-SV2
      expect(find.textContaining('Duplicate supervisor nomination detected: Main Supervisor and Co-Supervisor 2'), findsOneWidget);

      // 5C: Duplicate Validation — Co-Supervisor 1 vs Co-Supervisor 2
      // Anchor Section 4 to give Co-Supervisor 2 Co-Supervisor 1 details
      await scrollTargetIntoSafeView(co2RemoveBtn, down: true);
      await tester.enterText(sharedNameFinder.last, 'Assoc. Prof. Dr. Siti Aminah');
      await tester.enterText(sharedEmailFinder.last, 'siti.aminah@oum.edu.my');
      await tester.pumpAndSettle();

      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Expect duplicate error for Co-SV1 vs Co-SV2
      expect(find.textContaining('Duplicate supervisor nomination detected: Co-Supervisor 1 and Co-Supervisor 2'), findsOneWidget);

      // 5D: Remove Co-Supervisor 2 slot
      await scrollTargetIntoSafeView(co2RemoveBtn, down: true);
      await tester.tap(co2RemoveBtn);
      await tester.pumpAndSettle();
      expect(find.text('4. PROPOSED CO-SUPERVISOR 2 (OPTIONAL)'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 6. PGR12-1 Real File Controls & Strict Zero Turnitin Enforcement
    // -------------------------------------------------------------------------
    testWidgets('6. PGR12-1 Submission Modal provides real file controls and preserves Zero Turnitin strictly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: applicationsViewModel,
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak Bin Ismail',
              candidateEmail: 'ahmad.razak@oum.edu.my',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              researchTitle: 'Transformational Leadership and Digital Competency',
              supervisors: const [
                AcademicSupervisor(
                  name: 'Prof. Dr. Hamzah Ibrahim',
                  role: 'Main Supervisor',
                  affiliation: 'Internal OUM',
                  institutionName: 'Open University Malaysia',
                  email: 'hamzah.ibrahim@oum.edu.my',
                  qualification: 'PhD in Educational Leadership',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Strict Zero Turnitin check
      expect(find.textContaining('Turnitin'), findsNothing);
      expect(find.textContaining('Similarity Index'), findsNothing);

      // Verify Real File Controls: View, Replace
      expect(find.text('Research Proposal Manuscript (PDF)'), findsOneWidget);
      expect(find.text('Digital Proposal Formatting Checklist (13 Authoritative Items)'), findsOneWidget);
      expect(find.text('View'), findsWidgets);
      expect(find.text('Replace'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // 7. Admin Candidate 360 Separation & Document Preview
    // -------------------------------------------------------------------------
    testWidgets('7. Admin Candidate 360 View separates administrative actions and supports Document Preview export',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminCandidate360View(
              viewModel: applicationsViewModel,
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak Bin Ismail',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('APPROVED RESEARCH TITLE'), findsOneWidget);
      expect(find.text('Export Candidate 360 Record'), findsOneWidget);
      await tester.ensureVisible(find.text('Export Candidate 360 Record'));
      await tester.tap(find.text('Export Candidate 360 Record'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Document Preview'), findsOneWidget);
      expect(find.text('Close Preview'), findsOneWidget);
      await tester.tap(find.text('Close Preview'));
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // 8. Universal OrbitWindowModal 8-Direction Drag Resizing & Controls
    // -------------------------------------------------------------------------
    testWidgets('8. OrbitWindowModal supports 8-direction drag resizing, window controls, and size persistence',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      OrbitWindowState? lastState;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: OrbitWindowModal(
                title: 'Liquid Modal Test Frame',
                subtitle: 'Automated Window Sizing & Controls Test',
                titleIcon: Icons.aspect_ratio_rounded,
                statusBadge: 'Active Test',
                onWindowStateChanged: (state) => lastState = state,
                body: const Text('Modal Inner Content Area'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Liquid Modal Test Frame'), findsOneWidget);
      expect(find.text('Modal Inner Content Area'), findsOneWidget);
      expect(find.byIcon(Icons.crop_square_rounded), findsOneWidget);

      final dialogFinder = find.byType(AnimatedContainer).first;
      final initialSize = tester.getSize(dialogFinder);

      // Drag right edge to resize width
      final rightEdgeHandle = find.byWidgetPredicate((w) =>
          w is MouseRegion && w.cursor == SystemMouseCursors.resizeLeftRight).last;
      await tester.drag(rightEdgeHandle, const Offset(30, 0));
      await tester.pumpAndSettle();
      final resizedWidth = tester.getSize(dialogFinder).width;
      expect(resizedWidth, greaterThan(initialSize.width));

      // Drag bottom edge to resize height
      final bottomEdgeHandle = find.byWidgetPredicate((w) =>
          w is MouseRegion && w.cursor == SystemMouseCursors.resizeUpDown).last;
      await tester.drag(bottomEdgeHandle, const Offset(0, 30));
      await tester.pumpAndSettle();
      final resizedHeight = tester.getSize(dialogFinder).height;
      expect(resizedHeight, greaterThan(initialSize.height));

      // Test Maximize toggle
      await tester.tap(find.byIcon(Icons.crop_square_rounded));
      await tester.pumpAndSettle();

      expect(lastState, OrbitWindowState.maximised);
      expect(find.byIcon(Icons.filter_none_rounded), findsOneWidget);

      // Test Restore toggle
      await tester.tap(find.byIcon(Icons.filter_none_rounded));
      await tester.pumpAndSettle();

      expect(lastState, OrbitWindowState.normal);

      // Test Minimize toggle
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pumpAndSettle();

      expect(lastState, OrbitWindowState.minimised);
      expect(find.byTooltip('Restore Modal'), findsOneWidget);

      // Restore from minimized dock
      await tester.tap(find.byTooltip('Restore Modal'));
      await tester.pumpAndSettle();

      expect(lastState, OrbitWindowState.normal);
      expect(find.text('Modal Inner Content Area'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 9. Pre-Research Business State (Nur Aisyah / CGS-2024-9102)
    // -------------------------------------------------------------------------
    testWidgets('9. Nur Aisyah displays Proposed Research Title without Authoritative badge or Title Change, and lifecycle-aware calendar',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
              candidateId: 'CGS-2024-9102',
              candidateName: 'Nur Aisyah Binti Rahman',
              candidateEmail: 'aisyah.rahman@oum.edu.my',
              programme: 'Doctor of Philosophy (Business Administration)',
              faculty: 'Faculty of Business and Management',
              intake: 'September 2024 (Semester 1)',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 9A. Research Title Box Verifications
      expect(find.text('PROPOSED RESEARCH TITLE'), findsOneWidget);
      expect(find.text('CURRENT APPROVED RESEARCH TITLE'), findsNothing);
      expect(find.text('Authoritative'), findsNothing);
      expect(find.text('Apply for Title Change'), findsNothing);

      // 9B. Calendar / Upcoming Lifecycle Verifications
      expect(find.text('MY CALENDAR / UPCOMING'), findsOneWidget);
      expect(find.text('PGR01 Supervisor Nomination Window (Semester 1)'), findsOneWidget);
      expect(find.text('Postgraduate Colloquium & Orientation Series'), findsOneWidget);
      expect(find.text('Supervisor Directory'), findsOneWidget);

      // Verify proposal-stage downstream events are NOT present
      expect(find.text('Supervision Meeting (PGR12-1 Readiness Review)'), findsNothing);
      expect(find.text('PGR12-1 Proposal Defence Application Deadline (Nov Session)'), findsNothing);
      expect(find.text('PGR03 Bi-Annual Progress Report Cycle'), findsNothing);
      expect(find.text('Tentative Proposal Defence Session Window'), findsNothing);
      expect(find.text('Supervision Schedule'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 10. Synchronous Persona Switching & Supervision Workspace Isolation
    // -------------------------------------------------------------------------
    testWidgets('10. Persona switch Ahmad <-> Nur Aisyah synchronously updates Header, Home, Profile, and Supervision Workspace with strict candidate isolation',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      final ahmadCustomAvatarBytes = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
      ]);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Step 1: Initial state is Ahmad Razak
      expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);
      expect(find.text('CURRENT APPROVED RESEARCH TITLE'), findsOneWidget);
      expect(find.text('Authoritative'), findsWidgets);
      expect(find.text('Apply for Title Change'), findsOneWidget);

      // Set Ahmad's custom avatar photo
      InstitutionConfig.candidateAvatarNotifier.value = 'Ahmad_Custom_Photo.png';
      InstitutionConfig.candidateAvatarBytesNotifier.value = ahmadCustomAvatarBytes;
      InstitutionConfig.candidatePhotoBytesMap['CGS-2023-8819'] = ahmadCustomAvatarBytes;
      await tester.pumpAndSettle();

      // Step 2: Navigate to Supervision Workspace as Ahmad
      final supervisionNav = find.text('Supervision Workspace').first;
      await tester.tap(supervisionNav);
      await tester.pumpAndSettle();

      // Verify Ahmad's established supervision workspace is rendered
      expect(find.text('SUPERVISION WORKSPACE'), findsOneWidget);
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsWidgets);
      expect(find.textContaining('Assoc. Prof. Dr. Noraini Ahmad'), findsWidgets);
      expect(find.textContaining('65%'), findsWidgets);
      expect(find.text('Draft Submission Tray'), findsOneWidget);
      expect(find.textContaining('Supervision Group'), findsWidgets);

      // Step 3: Switch to Nur Aisyah while inside Supervision Workspace
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.preResearchCandidateProfile;
      await tester.pumpAndSettle();

      // Verify Header AND Supervision Workspace atomically refreshed for Nur Aisyah
      expect(find.text('Nur Aisyah Binti Rahman'), findsWidgets);
      expect(find.text('Supervisor Nomination / Pre-Research Stage'), findsOneWidget);
      expect(find.text('Supervision Workspace Not Yet Available'), findsOneWidget);
      expect(find.textContaining('Your supervisory committee has not yet been appointed'), findsOneWidget);
      expect(find.text('Nominate Supervisor (PGR01)'), findsOneWidget);
      expect(find.text('Browse Academic Directory'), findsOneWidget);

      // Verify STRICT ISOLATION: Ahmad's supervisor data and progress are absent
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsNothing);
      expect(find.textContaining('Assoc. Prof. Dr. Noraini Ahmad'), findsNothing);
      expect(find.textContaining('65%'), findsNothing);
      expect(find.text('Draft Submission Tray'), findsNothing);
      expect(find.textContaining('Supervision Group'), findsNothing);

      // Step 4: Test action button (Nominate Supervisor PGR01) opens modal
      await tester.tap(find.text('Nominate Supervisor (PGR01)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Supervisor Nomination'), findsWidgets);
      // Close modal
      final closeBtn = find.byIcon(Icons.close_rounded);
      if (closeBtn.evaluate().isNotEmpty) {
        await tester.tap(closeBtn.first);
        await tester.pumpAndSettle();
      }

      // Step 5: Switch back to Ahmad Razak while in Supervision Workspace
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.candidateProfile;
      await tester.pumpAndSettle();

      // Verify Ahmad's workspace is completely restored
      expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsWidgets);
      expect(find.textContaining('Assoc. Prof. Dr. Noraini Ahmad'), findsWidgets);
      expect(find.textContaining('65%'), findsWidgets);
      expect(find.text('Draft Submission Tray'), findsOneWidget);
      expect(find.textContaining('Supervision Group'), findsWidgets);
      expect(find.text('Supervision Workspace Not Yet Available'), findsNothing);

      // Verify Ahmad's custom avatar photo was preserved
      expect(InstitutionConfig.candidateAvatarBytesNotifier.value, equals(ahmadCustomAvatarBytes));

      // Step 6: Navigate to My Profile
      final profileNav = find.text('My Profile').first;
      await tester.tap(profileNav);
      await tester.pumpAndSettle();

      expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);
      expect(find.text('Doctor of Philosophy (Education)'), findsWidgets);
      expect(find.text('Faculty of Education'), findsWidgets);
      expect(find.text('CGS-2023-8819'), findsWidgets);

      // Step 7: Switch to Nur Aisyah in My Profile
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.preResearchCandidateProfile;
      await tester.pumpAndSettle();

      expect(find.text('Nur Aisyah Binti Rahman'), findsWidgets);
      expect(find.text('Doctor of Philosophy (Business Administration)'), findsWidgets);
      expect(find.text('Faculty of Business and Management'), findsWidgets);
      expect(find.text('CGS-2024-9102'), findsWidgets);

      // Step 8: Repeated switching back to Ahmad
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.candidateProfile;
      await tester.pumpAndSettle();
      expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // 11. Defect H: Candidate Draft Submission Tray Genuine Upload & Isolation
    // -------------------------------------------------------------------------
    testWidgets('11. Draft Submission Tray supports genuine file selection, upload validation, immediate rendering, session persistence, and candidate isolation',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      final testDraftPdf = OrbitPlatformFile(
        name: 'PhD_Proposal_Chapters_1_to_3_Final_Ahmad.pdf',
        size: 2850000,
        bytes: Uint8List.fromList('Test PDF Draft Content for Ahmad'.codeUnits),
        extension: 'pdf',
      );

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Step 1: Navigate to Supervision Workspace as Ahmad
      final supervisionNav = find.text('Supervision Workspace').first;
      await tester.tap(supervisionNav);
      await tester.pumpAndSettle();

      // Verify Draft Tray is visible with historical drafts
      expect(find.text('Draft Submission Tray'), findsOneWidget);
      expect(find.text('Upload Draft'), findsOneWidget);
      expect(find.textContaining('Proposal_Draft_v3_Ahmad_Razak.pdf'), findsOneWidget);

      // Step 2: Open Upload Draft Modal
      await tester.ensureVisible(find.text('Upload Draft'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload Draft'));
      await tester.pumpAndSettle();

      expect(find.text('Upload Draft into Submission Tray'), findsOneWidget);

      // Verify Initial state MUST NOT have pre-selected file or fake filename
      expect(find.text('Proposal_Draft_v4_Ahmad_Razak.pdf'), findsNothing);
      expect(find.text('Select Proposal or Thesis Draft'), findsOneWidget);
      expect(find.text('Browse File'), findsOneWidget);

      // Verify Upload to Tray button is disabled / blocked without a selected file
      final uploadBtnFinder = find.byKey(const Key('draft_tray_upload_to_tray_button'));
      expect(uploadBtnFinder, findsOneWidget);
      final ElevatedButton uploadBtn = tester.widget(uploadBtnFinder);
      expect(uploadBtn.onPressed, isNull);

      // Step 3: Set mock file in OrbitFileService and pick file
      OrbitFileService.setMockResult(file: testDraftPdf);
      await tester.tap(find.text('Browse File'));
      await tester.pumpAndSettle();

      // Verify genuine file metadata is now displayed in the modal
      expect(find.text('PhD_Proposal_Chapters_1_to_3_Final_Ahmad.pdf'), findsOneWidget);
      expect(find.textContaining('Ready to upload'), findsOneWidget);
      expect(find.text('Replace'), findsOneWidget);

      // Verify Upload button is now enabled
      final ElevatedButton enabledUploadBtn = tester.widget(uploadBtnFinder);
      expect(enabledUploadBtn.onPressed, isNotNull);

      // Step 4: Click Upload to Tray
      await tester.tap(uploadBtnFinder);
      await tester.pumpAndSettle();

      // Verify modal is closed and new draft immediately appears in Ahmad's Draft Submission Tray
      expect(find.text('Upload Draft into Submission Tray'), findsNothing);
      expect(find.textContaining('File: PhD_Proposal_Chapters_1_to_3_Final_Ahmad.pdf'), findsOneWidget);
      expect(find.text('Submitted'), findsWidgets);

      // Verify historical drafts remain intact
      expect(find.textContaining('Proposal_Draft_v3_Ahmad_Razak.pdf'), findsOneWidget);
      expect(find.textContaining('Proposal_Draft_v2_Chapter2.pdf'), findsOneWidget);

      // Step 5: Test Download button on newly uploaded draft
      final downloadButtons = find.widgetWithText(OutlinedButton, 'Download');
      expect(downloadButtons, findsWidgets);
      await tester.ensureVisible(downloadButtons.first);
      await tester.pumpAndSettle();
      await tester.tap(downloadButtons.first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Downloading PhD_Proposal_Chapters_1_to_3_Final_Ahmad.pdf'), findsOneWidget);

      // Step 6: Candidate Isolation — Switch to Nur Aisyah
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.preResearchCandidateProfile;
      await tester.pumpAndSettle();

      // Verify Nur Aisyah is in pre-supervision state and Ahmad's draft is strictly absent
      expect(find.text('Supervision Workspace Not Yet Available'), findsOneWidget);
      expect(find.textContaining('PhD_Proposal_Chapters_1_to_3_Final_Ahmad.pdf'), findsNothing);
      expect(find.text('Draft Submission Tray'), findsNothing);

      // Step 7: Persona restoration — Switch back to Ahmad
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.candidateProfile;
      await tester.pumpAndSettle();

      // Verify Ahmad's uploaded draft and historical drafts are restored within the session
      expect(find.text('Draft Submission Tray'), findsOneWidget);
      expect(find.textContaining('File: PhD_Proposal_Chapters_1_to_3_Final_Ahmad.pdf'), findsOneWidget);
      expect(find.textContaining('Proposal_Draft_v3_Ahmad_Razak.pdf'), findsOneWidget);
    });
  });
}
