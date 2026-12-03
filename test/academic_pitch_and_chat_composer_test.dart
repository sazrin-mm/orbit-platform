import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_communications_tab.dart';
import 'package:orbit_platform/features/candidate/data/academic_directory_repository.dart';
import 'package:orbit_platform/features/candidate/data/pre_nomination_inquiry_repository.dart';
import 'package:orbit_platform/features/candidate/views/widgets/supervisor_details_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/supervisor_discovery_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/views/widgets/supervisee_detail_drawer.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_preview_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_service.dart';
import 'package:orbit_platform/shared/widgets/orbit_chat_composer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Academic Profile Pitch & Chat Composer Comprehensive Suite', () {
    setUp(() {
      PreNominationInquiryRepository.clear();
      OrbitFileService.clearMock();
      AcademicProfileRepository.resetForTesting();
    });

    tearDown(() {
      OrbitFileService.clearMock();
    });

    // =========================================================================
    // 1. DATA LAYER & CANONICAL ID MAPPING
    // =========================================================================
    test('1. Repository maps canonical IDs and exposes verified About Me pitch', () {
      final profiles = AcademicDirectoryRepository.staffProfiles;

      // Hamzah Ibrahim (acad-01 -> supervisor_hamzah)
      final hamzah = profiles.firstWhere((p) => p.canonicalAcademicId == 'supervisor_hamzah');
      expect(hamzah.professionalPitch, isNotNull);
      expect(hamzah.professionalPitch, contains('Professor of Education specializing in Educational Leadership'));

      // Noraini Ahmad (acad-02 -> co_supervisor_noraini) has verified profile but aboutMe is null
      final noraini = profiles.firstWhere((p) => p.canonicalAcademicId == 'co_supervisor_noraini');
      expect(noraini.professionalPitch, isNull);

      // David Wong (acad-07 -> pd_david_wong) has verified profile where aboutMe is null
      final david = profiles.firstWhere((p) => p.canonicalAcademicId == 'pd_david_wong');
      expect(david.professionalPitch, isNull);

      // Direct AcademicProfileRepository verified lookup ensures unverified profiles never publish pitch
      final verifiedHamzah = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');
      expect(verifiedHamzah.aboutMe, isNotNull);
      expect(verifiedHamzah.aboutMe, contains('Professor of Education specializing'));

      // When unverified or reset to draft, toCandidateDiscoveryView returns null for aboutMe
      final currentHamzah = AcademicProfileRepository.getProfile('supervisor_hamzah');
      final draftProfile = currentHamzah.copyWith(
        id: 'draft_supervisor',
        verificationStatus: ProfileVerificationStatus.draft,
      );
      AcademicProfileRepository.saveProfile(draftProfile);
      final unverifiedView = AcademicProfileRepository.getVerifiedProfile('draft_supervisor');
      expect(unverifiedView.aboutMe, isNull);
    });

    // =========================================================================
    // 2. SUPERVISOR DISCOVERY MODAL - PITCH & SUITABILITY CONTEXT
    // =========================================================================
    testWidgets('2. Supervisor discovery dossier shows exact verified pitch and neutral empty state', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorDiscoveryModal(
              onSupervisorSelected: (profile, role) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the first academic (Prof. Dr. Hamzah Ibrahim) in the list to view dossier
      final hamzahCard = find.text('Prof. Dr. Hamzah Ibrahim');
      expect(hamzahCard, findsWidgets);
      await tester.tap(hamzahCard.first);
      await tester.pumpAndSettle();

      // Right pane dossier renders the pitch section heading
      expect(find.text('ABOUT ME / PROFESSIONAL PITCH'), findsOneWidget);
      // Both directory card snippet and dossier right pane render verified pitch
      expect(find.textContaining('Professor of Education specializing in Educational Leadership'), findsAtLeastNWidgets(2));

      // Verify suitability contexts are displayed
      expect(find.text('Supervisor Selection Eligible'), findsOneWidget);
      expect(find.text('Assessor Nomination Eligible'), findsOneWidget);
      expect(find.text('Examiner Nomination Eligible'), findsOneWidget);

      // Select Assoc. Prof. Dr. Noraini Ahmad from directory list
      final norainiFinder = find.text('Assoc. Prof. Dr. Noraini Ahmad');
      expect(norainiFinder, findsWidgets);
      await tester.tap(norainiFinder.first);
      await tester.pumpAndSettle();

      // For Noraini, pitch is null, so neutral empty state is displayed
      expect(find.text('ABOUT ME / PROFESSIONAL PITCH'), findsOneWidget);
      expect(find.text('No professional pitch has been published for this academic.'), findsOneWidget);
    });

    // =========================================================================
    // 3. SUPERVISOR DETAILS MODAL (CANDIDATE NOMINATION VIEW)
    // =========================================================================
    testWidgets('3. Supervisor details modal displays verified pitch from canonical ID', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const supervisorWithPitch = AcademicSupervisor(
        name: 'Prof. Dr. Hamzah Ibrahim',
        role: 'Main Supervisor',
        affiliation: 'Internal OUM',
        qualification: 'PhD',
        canonicalAcademicId: 'supervisor_hamzah',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => SupervisorDetailsModal.show(
                  ctx,
                  supervisors: const [supervisorWithPitch],
                ),
                child: const Text('Open Modal'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      expect(find.text('ABOUT ME / PROFESSIONAL PITCH'), findsOneWidget);
      expect(find.textContaining('Professor of Education specializing in Educational Leadership'), findsOneWidget);
    });

    // =========================================================================
    // 4. ORBIT CHAT COMPOSER: ATTACHMENT VALIDATION & WORKFLOW
    // =========================================================================
    testWidgets('4. OrbitChatComposer handles file attachment, size limits, format restrictions, and removals', (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      OrbitPlatformFile? sentFile;
      String? sentMessage;

      final testFile = OrbitPlatformFile(
        name: 'Research_Concept_Note_Draft.pdf',
        bytes: Uint8List(2048),
        size: 2048,
        extension: 'pdf',
      );

      // Provide mock file for the picker
      OrbitFileService.setMockResult(file: testFile);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitChatComposer(
              onSend: (text, file) {
                sentMessage = text;
                sentFile = file;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find attach file button by icon and tap
      final attachIcon = find.byIcon(Icons.attach_file_rounded);
      expect(attachIcon, findsOneWidget);

      await tester.tap(attachIcon);
      await tester.pumpAndSettle();

      // Selected file preview chip should appear
      expect(find.textContaining('Research_Concept_Note_Draft.pdf'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      // Remove attachment using the remove icon
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.textContaining('Research_Concept_Note_Draft.pdf'), findsNothing);

      // Re-attach and type message
      await tester.tap(attachIcon);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Here is my concept note for review');
      await tester.pumpAndSettle();

      // Tap Send
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();

      expect(sentMessage, 'Here is my concept note for review');
      expect(sentFile, isNotNull);
      expect(sentFile!.name, 'Research_Concept_Note_Draft.pdf');

      // Verify composer was cleared after sending
      expect(find.textContaining('Research_Concept_Note_Draft.pdf'), findsNothing);
    });

    testWidgets('4b. OrbitChatComposer rejects unsupported extensions and oversized files', (tester) async {
      final invalidExtFile = OrbitPlatformFile(
        name: 'malicious_script.exe',
        bytes: Uint8List(100),
        size: 100,
        extension: 'exe',
      );

      final oversizedFile = OrbitPlatformFile(
        name: 'huge_thesis.pdf',
        bytes: Uint8List(10),
        size: 16 * 1024 * 1024, // 16 MB > 15 MB
        extension: 'pdf',
      );

      final validFile = OrbitPlatformFile(
        name: 'synopsis.docx',
        bytes: Uint8List(1024),
        size: 1024,
        extension: 'docx',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitChatComposer(
              onSend: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final composerState = tester.state(find.byType(OrbitChatComposer)) as dynamic;

      // 1. Test unsupported file format
      composerState.handleFilePicked(invalidExtFile);
      await tester.pumpAndSettle();
      expect(find.textContaining('Unsupported file format'), findsOneWidget);
      expect(composerState.selectedFile, isNull);

      // 2. Test oversized file
      composerState.handleFilePicked(oversizedFile);
      await tester.pumpAndSettle();
      expect(find.textContaining('File size'), findsOneWidget);
      expect(find.textContaining('limit'), findsOneWidget);
      expect(composerState.selectedFile, isNull);

      // 3. Test valid DOCX
      composerState.handleFilePicked(validFile);
      await tester.pumpAndSettle();
      expect(find.textContaining('synopsis.docx'), findsOneWidget);
      expect(composerState.selectedFile, isNotNull);
    });

    // =========================================================================
    // 5. EMOJI PICKER WORKFLOW
    // =========================================================================
    testWidgets('5. OrbitEmojiPicker inserts emoji at cursor position and persists in sent message', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      String? sentMessage;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitChatComposer(
              onSend: (text, _) {
                sentMessage = text;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter text
      final textField = find.byType(TextField);
      await tester.enterText(textField, 'Good morning ');
      await tester.pumpAndSettle();

      // Open emoji picker
      final emojiBtn = find.byIcon(Icons.sentiment_satisfied_alt_outlined);
      expect(emojiBtn, findsOneWidget);
      await tester.tap(emojiBtn);
      await tester.pumpAndSettle();

      // Emoji picker dialog should appear with header "Insert Emoji"
      expect(find.text('Insert Emoji'), findsOneWidget);

      // Tap an academic emoji, e.g., '🎓'
      final gradHatEmoji = find.text('🎓');
      expect(gradHatEmoji, findsOneWidget);
      await tester.tap(gradHatEmoji);
      await tester.pumpAndSettle();

      // Send the message
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();

      expect(sentMessage, 'Good morning 🎓');
    });

    // =========================================================================
    // 6. RESPONSIVENESS AT 1.25 TEXT SCALE
    // =========================================================================
    testWidgets('6. Components render without RenderFlex overflow at 1.25 typography scale', (tester) async {
      // Narrow desktop with high font scaling
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.25),
              ),
              child: child!,
            );
          },
          home: Scaffold(
            body: SupervisorDiscoveryModal(
              onSupervisorSelected: (profile, role) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the first academic to open dossier
      final firstCard = find.text('Prof. Dr. Hamzah Ibrahim');
      expect(firstCard, findsWidgets);
      await tester.tap(firstCard.first);
      await tester.pumpAndSettle();

      // Verify no overflow exception was thrown and pitch section rendered
      expect(tester.takeException(), isNull);
      expect(find.text('ABOUT ME / PROFESSIONAL PITCH'), findsOneWidget);
    });

    // =========================================================================
    // 7. PRE-NOMINATION INQUIRY REPOSITORY CONVERSATION PERSISTENCE
    // =========================================================================
    test('7. PreNominationInquiryRepository correctly segregates threads and stores attachments', () {
      const candidateId = 'CGS-2023-8819';
      const academicId = 'supervisor_hamzah';

      final threadKey = PreNominationInquiryRepository.getThreadKey(candidateId, academicId);

      // Send initial inquiry with attachment
      PreNominationInquiryRepository.sendMessage(
        PreNominationMessage(
          id: 'inq-1',
          threadKey: threadKey,
          senderId: candidateId,
          senderName: 'Ahmad Razak Bin Ismail',
          senderRole: 'Doctoral Candidate',
          receiverId: academicId,
          receiverName: 'Prof. Dr. Hamzah Ibrahim',
          text: 'Dear Prof. Dr. Hamzah, seeking your academic advisement.',
          timestamp: DateTime.now(),
          attachment: OrbitPlatformFile(
            name: 'Concept_Synopsis.pdf',
            bytes: Uint8List.fromList([1, 2, 3]),
            size: 1024,
            extension: 'pdf',
          ),
        ),
      );

      final thread = PreNominationInquiryRepository.getMessages(
        candidateId: candidateId,
        academicId: academicId,
        viewerId: candidateId,
      );
      expect(thread.length, 1);
      expect(thread.first.text, contains('seeking your academic advisement'));
      expect(thread.first.attachment, isNotNull);
      expect(thread.first.attachment!.name, 'Concept_Synopsis.pdf');

      // Academic replies
      PreNominationInquiryRepository.sendMessage(
        PreNominationMessage(
          id: 'inq-2',
          threadKey: threadKey,
          senderId: academicId,
          senderName: 'Prof. Dr. Hamzah Ibrahim',
          senderRole: 'Prospective Supervisor',
          receiverId: candidateId,
          receiverName: 'Ahmad Razak Bin Ismail',
          text: 'Received with thanks. I would be pleased to evaluate your synopsis.',
          timestamp: DateTime.now(),
        ),
      );

      final updatedThread = PreNominationInquiryRepository.getMessages(
        candidateId: candidateId,
        academicId: academicId,
        viewerId: academicId,
      );
      expect(updatedThread.length, 2);
      expect(updatedThread.last.text, contains('pleased to evaluate your synopsis'));

      // Unauthorized candidate cannot read this thread
      final unauthorizedThread = PreNominationInquiryRepository.getMessages(
        candidateId: candidateId,
        academicId: academicId,
        viewerId: 'CGS-2022-7712',
      );
      expect(unauthorizedThread.isEmpty, isTrue);
    });

    // =========================================================================
    // 8. SUPERVISEE DETAIL DRAWER: ORBIT CHAT COMPOSER & ATTACHMENT PREVIEW
    // =========================================================================
    testWidgets('8. SuperviseeDetailDrawer uses OrbitChatComposer, sends attachments/emojis, and displays preview modal', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final vm = ApplicationsViewModel();
      final attachedFile = OrbitPlatformFile(
        name: 'Chapter_3_Methodology_Draft.pdf',
        bytes: Uint8List.fromList([10, 20, 30, 40]),
        size: 4096,
        extension: 'pdf',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SuperviseeDetailDrawer(
              viewModel: vm,
              candidateName: 'Ahmad Razak Bin Ismail',
              candidateId: 'CGS-2023-8819',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              intake: 'May 2023 (Sem 7)',
              researchTitle: 'Transformational Leadership in Malaysian Classrooms',
              currentStage: 'Proposal Stage',
              supervisors: const [
                AcademicSupervisor(
                  name: 'Prof. Dr. Hamzah Ibrahim',
                  role: 'Main Supervisor',
                  affiliation: 'Internal OUM',
                ),
              ],
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Supervisory Chat tab
      final chatTab = find.text('Supervisory Chat');
      expect(chatTab, findsOneWidget);
      await tester.tap(chatTab);
      await tester.pumpAndSettle();

      // OrbitChatComposer should be present
      expect(find.byType(OrbitChatComposer), findsOneWidget);
      expect(find.text('Write message to candidate & committee...'), findsOneWidget);

      // Set up mock file in OrbitFileService
      OrbitFileService.setMockResult(file: attachedFile);

      // Tap attach file
      final attachBtn = find.byIcon(Icons.attach_file_rounded);
      expect(attachBtn, findsOneWidget);
      await tester.tap(attachBtn);
      await tester.pumpAndSettle();

      // Preview chip should be visible
      expect(find.textContaining('Chapter_3_Methodology_Draft.pdf'), findsOneWidget);

      // Enter text
      final inputField = find.byType(TextField);
      await tester.enterText(inputField, 'Prof, please review Chapter 3 methodology.');
      await tester.pumpAndSettle();

      // Tap Send
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();

      // Verify message stored in ViewModel
      final chatMessages = vm.getSupervisoryMessages('CGS-2023-8819');
      expect(chatMessages.any((m) => m.body.contains('Chapter 3 methodology')), isTrue);

      // Drag ListView to reveal newest message at the bottom
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text('Prof, please review Chapter 3 methodology.'), findsOneWidget);
      final attachmentChip = find.text('Chapter_3_Methodology_Draft.pdf');
      expect(attachmentChip, findsOneWidget);

      // Tap the attachment chip to open OrbitFilePreviewModal
      await tester.tap(attachmentChip);
      await tester.pumpAndSettle();

      // Preview modal should be open
      expect(find.byType(OrbitFilePreviewModal), findsOneWidget);
      expect(find.text('Document Preview — Chapter_3_Methodology_Draft.pdf'), findsOneWidget);

      // Close modal
      final closeBtn = find.byIcon(Icons.close_rounded);
      expect(closeBtn, findsWidgets);
      await tester.tap(closeBtn.last);
      await tester.pumpAndSettle();

      // Switch to 🔒 Private Supervisors Channel
      final privateChip = find.text('🔒 Private Supervisors Channel');
      expect(privateChip, findsOneWidget);
      await tester.tap(privateChip);
      await tester.pumpAndSettle();

      // Candidate message should NOT be in private channel (channel isolation)
      expect(find.text('Prof, please review Chapter 3 methodology.'), findsNothing);
      expect(find.text('🔒 Private communication between Main and Co-Supervisor only (invisible to candidate).'), findsOneWidget);
    });

    // =========================================================================
    // 9. CASE COMMUNICATIONS TAB: QUICK SEND MODAL & ATTACHMENT DISPLAY
    // =========================================================================
    testWidgets('9. CaseCommunicationsTab uses OrbitChatComposer, dispatches attachments, and renders preview chip', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      String? capturedRecipient;
      String? capturedMsg;
      OrbitPlatformFile? capturedFile;

      final baseApp = ApplicationsViewModel().applications.first;
      final testApp = baseApp.copyWith(
        communications: [
          CommunicationMessage(
            id: 'COM-001',
            sender: 'OUMGC Staff',
            senderRole: 'Staff',
            recipient: 'Prof. Dr. Hamzah Ibrahim',
            timestamp: 'Yesterday',
            subject: 'PGR02 Action Required',
            body: 'Please verify nomination dossier.',
            isAutomaticReminder: false,
            attachmentName: 'PGR02_Nomination_Package.pdf',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: CaseCommunicationsTab(
              application: testApp,
              onSendFollowUp: (recipient, message, [file]) {
                capturedRecipient = recipient;
                capturedMsg = message;
                capturedFile = file;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Existing message attachment chip is displayed and tappable
      final existingChip = find.text('PGR02_Nomination_Package.pdf');
      expect(existingChip, findsOneWidget);
      await tester.tap(existingChip);
      await tester.pumpAndSettle();

      // Modal preview opens
      expect(find.byType(OrbitFilePreviewModal), findsOneWidget);
      expect(find.text('Document Preview — PGR02_Nomination_Package.pdf'), findsOneWidget);

      // Close modal
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      // Tap Send Follow-Up button to open modal
      final sendBtn = find.text('Send Follow-Up');
      expect(sendBtn, findsOneWidget);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Quick-send modal contains OrbitChatComposer
      expect(find.text('Send Additional Follow-Up Notice'), findsOneWidget);
      expect(find.byType(OrbitChatComposer), findsOneWidget);

      // Attach file
      final noticeDoc = OrbitPlatformFile(
        name: 'SLA_Escalation_Notice.docx',
        bytes: Uint8List.fromList([1, 2, 3]),
        size: 1024,
        extension: 'docx',
      );
      OrbitFileService.setMockResult(file: noticeDoc);

      final attachIcon = find.byIcon(Icons.attach_file_rounded);
      await tester.tap(attachIcon);
      await tester.pumpAndSettle();

      expect(find.textContaining('SLA_Escalation_Notice.docx'), findsOneWidget);

      // Type follow-up text and send
      await tester.enterText(find.byType(TextField).last, 'Please review urgently within 24 hours.');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send Notice'));
      await tester.pumpAndSettle();

      expect(capturedRecipient, testApp.waitingWith.label);
      expect(capturedMsg, 'Please review urgently within 24 hours.');
      expect(capturedFile, isNotNull);
      expect(capturedFile!.name, 'SLA_Escalation_Notice.docx');
    });

    // =========================================================================
    // 10. VERIFIED PHOTO, QUALIFICATIONS & AFFILIATIONS PROPAGATION
    // =========================================================================
    test('10. Verified profile photo, qualifications, and affiliations propagate from AcademicProfileRepository', () {
      final hamzahVerified = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');
      expect(hamzahVerified.aboutMe, isNotNull);
      expect(hamzahVerified.phdQualification, isNotNull);
      expect(hamzahVerified.phdQualification!.awardingInstitution, 'Universiti Malaya (UM)');

      final directoryHamzah = AcademicDirectoryRepository.staffProfiles.firstWhere(
        (p) => p.canonicalAcademicId == 'supervisor_hamzah',
      );
      expect(directoryHamzah.professionalPitch, equals(hamzahVerified.aboutMe));
      expect(directoryHamzah.qualification, contains('Doctor of Philosophy'));
      expect(directoryHamzah.affiliateInstitutions, contains('Malaysian Educational Research Association (MERA)'));

      // Test with custom verified avatar
      final customProfile = hamzahVerified.copyWith(
        avatarUrl: 'https://orbit.oum.edu.my/assets/avatars/hamzah_verified.jpg',
      );
      AcademicProfileRepository.saveProfile(customProfile);
      AcademicProfileRepository.verifyProfile('supervisor_hamzah', verifiedProfile: customProfile);

      final updatedDirectoryHamzah = AcademicDirectoryRepository.staffProfiles.firstWhere(
        (p) => p.canonicalAcademicId == 'supervisor_hamzah',
      );
      expect(updatedDirectoryHamzah.avatarUrl, 'https://orbit.oum.edu.my/assets/avatars/hamzah_verified.jpg');
    });
  });
}
