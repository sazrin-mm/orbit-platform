import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/canonical/registries/organisational_assignment_resolver.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/data/academic_directory_repository.dart';
import 'package:orbit_platform/features/candidate/data/pre_nomination_inquiry_repository.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pre_nomination_inquiries_view.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_preview_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/shell/orbit_header.dart';
import 'package:orbit_platform/shared/widgets/orbit_notification_panel.dart';
import 'package:orbit_platform/features/candidate/views/widgets/supervisor_discovery_modal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Recipient-side Pre-Nomination Inquiries in Supervisor Workspace', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      PreNominationInquiryRepository.clear();
      OrbitNotificationService.instance.resetForTesting();
      viewModel = ApplicationsViewModel();
    });

    tearDown(() {
      PreNominationInquiryRepository.clear();
    });

    final testAttachmentAhmad = OrbitPlatformFile(
      name: '73021.docx',
      size: 148500,
      bytes: Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 0x00]), // PK zip magic header
    );

    final testAttachmentAisyah = OrbitPlatformFile(
      name: '73022.docx',
      size: 148500,
      bytes: Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 0x01]),
    );

    void seedAhmadRazakInquiry() {
      final threadKey = PreNominationInquiryRepository.getThreadKey(
        'CGS-2023-8819',
        'supervisor_hamzah',
      );

      final msg = PreNominationMessage(
        id: 'pnm-test-101',
        threadKey: threadKey,
        senderId: 'CGS-2023-8819',
        senderName: 'Ahmad Razak Bin Ismail',
        senderRole: 'Candidate',
        receiverId: 'ACAD-HAMZAH-IBRAHIM',
        receiverName: 'Prof. Dr. Hamzah Ibrahim',
        text: 'Dear Prof. Dr. Hamzah, I would like to consult on prospective supervision for my PhD in Education.',
        timestamp: DateTime(2026, 10, 10, 10, 30),
        attachment: testAttachmentAhmad,
        isPrototypeInMemory: true,
        isRead: false,
      );

      PreNominationInquiryRepository.sendMessage(msg);
    }

    void seedNurAisyahInquiry() {
      final threadKey = PreNominationInquiryRepository.getThreadKey(
        'CGS-2024-9102',
        'ACAD-HAMZAH-IBRAHIM',
      );

      final msg = PreNominationMessage(
        id: 'pnm-test-202',
        threadKey: threadKey,
        senderId: 'CGS-2024-9102',
        senderName: 'Nur Aisyah Binti Rahman',
        senderRole: 'Candidate',
        receiverId: 'ACAD-HAMZAH-IBRAHIM',
        receiverName: 'Prof. Dr. Hamzah Ibrahim',
        text: 'Dear Prof. Dr. Hamzah, I would like to submit my research synopsis for prospective doctoral supervision in Business Administration.',
        timestamp: DateTime(2026, 10, 10, 11, 15),
        attachment: testAttachmentAisyah,
        isPrototypeInMemory: true,
        isRead: false,
      );

      PreNominationInquiryRepository.sendMessage(msg);
    }

    test('1. Exact canonical and legacy Hamzah and candidate identifiers are normalized', () {
      // Academic canonicalization
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('supervisor_hamzah'),
        equals('ACAD-HAMZAH-IBRAHIM'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('acad-hamzah-ibrahim'),
        equals('ACAD-HAMZAH-IBRAHIM'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('ACAD-HAMZAH-IBRAHIM'),
        equals('ACAD-HAMZAH-IBRAHIM'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('acad-01'),
        equals('ACAD-HAMZAH-IBRAHIM'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('Prof. Dr. Hamzah Ibrahim'),
        equals('ACAD-HAMZAH-IBRAHIM'),
      );

      // Other academics canonicalization
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('co_supervisor_noraini'),
        equals('ACAD-NORAINI-AHMAD'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('pd_david_wong'),
        equals('ACAD-DAVID-WONG'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('pd_faridah'),
        equals('ACAD-FARIDAH-HASSAN'),
      );

      // Candidate canonicalization
      expect(
        PreNominationInquiryRepository.canonicalizeCandidateId('candidate_aisyah'),
        equals('CGS-2024-9102'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeCandidateId('CGS-2024-9102'),
        equals('CGS-2024-9102'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeCandidateId('candidate_ahmad'),
        equals('CGS-2023-8819'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeCandidateId('CGS-2023-8819'),
        equals('CGS-2023-8819'),
      );
    });

    test('2. Nur Aisyah pre-nomination message appears for Prof. Dr. Hamzah Ibrahim', () {
      seedNurAisyahInquiry();

      // Hamzah views his threads using canonical academic ID
      final threads = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'ACAD-HAMZAH-IBRAHIM',
      );

      expect(threads, hasLength(1));
      final thread = threads.first;
      expect(thread.candidateId, equals('CGS-2024-9102'));
      expect(thread.candidateName, equals('Nur Aisyah Binti Rahman'));
      expect(thread.recipientAcademicId, equals('ACAD-HAMZAH-IBRAHIM'));
      expect(thread.hasUnread, isTrue);
      expect(thread.unreadCount, equals(1));
      expect(thread.messages.first.text, contains('doctoral supervision in Business Administration'));
      expect(thread.hasAttachment, isTrue);
      expect(thread.messages.first.attachment?.name, equals('73022.docx'));

      // Also accessible when queried via legacy alias 'supervisor_hamzah'
      final legacyThreads = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'supervisor_hamzah',
        viewerId: 'supervisor_hamzah',
      );
      expect(legacyThreads, hasLength(1));
      expect(legacyThreads.first.candidateId, equals('CGS-2024-9102'));
    });

    test('3. Ahmad Razak pre-nomination message still appears for Hamzah', () {
      seedAhmadRazakInquiry();

      // Hamzah views his threads
      final threads = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'ACAD-HAMZAH-IBRAHIM',
      );

      expect(threads, hasLength(1));
      final thread = threads.first;
      expect(thread.candidateId, equals('CGS-2023-8819'));
      expect(thread.candidateName, equals('Ahmad Razak Bin Ismail'));
      expect(thread.recipientAcademicId, equals('ACAD-HAMZAH-IBRAHIM'));
      expect(thread.hasUnread, isTrue);
      expect(thread.unreadCount, equals(1));
      expect(thread.messages.first.text, contains('prospective supervision for my PhD in Education'));
      expect(thread.hasAttachment, isTrue);
      expect(thread.messages.first.attachment?.name, equals('73021.docx'));
    });

    test('4. Both Nur Aisyah and Ahmad Razak inquiries remain separate threads for Hamzah', () {
      seedAhmadRazakInquiry();
      seedNurAisyahInquiry();

      final threads = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'ACAD-HAMZAH-IBRAHIM',
      );

      expect(threads, hasLength(2));
      final candidateIds = threads.map((t) => t.candidateId).toList();
      expect(candidateIds, contains('CGS-2024-9102'));
      expect(candidateIds, contains('CGS-2023-8819'));

      // Check distinct thread keys
      final threadKeys = threads.map((t) => t.threadKey).toSet();
      expect(threadKeys.length, equals(2));
      expect(threadKeys, contains('CGS-2024-9102_ACAD-HAMZAH-IBRAHIM'));
      expect(threadKeys, contains('CGS-2023-8819_ACAD-HAMZAH-IBRAHIM'));
    });

    test('5. Both attachments remain previewable through OrbitFilePreviewModal', () {
      seedAhmadRazakInquiry();
      seedNurAisyahInquiry();

      final threads = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'ACAD-HAMZAH-IBRAHIM',
      );

      final ahmadThread = threads.firstWhere((t) => t.candidateId == 'CGS-2023-8819');
      final aisyahThread = threads.firstWhere((t) => t.candidateId == 'CGS-2024-9102');

      expect(ahmadThread.messages.first.attachment?.name, equals('73021.docx'));
      expect(aisyahThread.messages.first.attachment?.name, equals('73022.docx'));

      for (final thread in threads) {
        final attachment = thread.messages.first.attachment;
        expect(attachment, isNotNull);
        expect(attachment!.formattedSize, contains('KB'));
        expect(attachment.cleanExtension, equals('docx'));
      }
    });

    test('6. Recipient-scoped notifications are created for both inquiries with exact destination', () {
      seedAhmadRazakInquiry();
      seedNurAisyahInquiry();

      // Retrieve notifications for Hamzah (accessible via canonical ID or legacy profile ID)
      final notifsByCanonical = OrbitNotificationService.instance.getNotifications('ACAD-HAMZAH-IBRAHIM');
      final notifsByLegacy = OrbitNotificationService.instance.getNotifications('supervisor_hamzah');

      expect(notifsByCanonical, hasLength(4)); // 2 seeded defaults + 2 pre-nomination inquiries
      expect(notifsByLegacy, hasLength(4));

      final inquiryNotifs = notifsByCanonical.where((n) => n.id.startsWith('NOTIF-PNM-')).toList();
      expect(inquiryNotifs, hasLength(2));

      for (final notif in inquiryNotifs) {
        expect(notif.personaId, equals('ACAD-HAMZAH-IBRAHIM'));
        expect(notif.effectiveDestination, equals('supervisor_workspace?tab=pre_nomination_inquiries'));
        expect(notif.destinationRoute, equals('supervisor_workspace?tab=pre_nomination_inquiries'));
        expect(notif.isRead, isFalse);
      }

      // Check unread count consistency
      final unreadCount = OrbitNotificationService.instance.getUnreadCount('supervisor_hamzah');
      expect(unreadCount, equals(3)); // 1 unread default (NOTIF-H1) + 2 unread inquiries
    });

    test('7. Inquiry does NOT appear for Noraini, David Wong, Faridah, or unrelated academics', () {
      seedAhmadRazakInquiry();
      seedNurAisyahInquiry();

      // Assoc. Prof. Dr. Noraini Ahmad queries her own threads
      final norainiThreads = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'ACAD-NORAINI-AHMAD',
        viewerId: 'ACAD-NORAINI-AHMAD',
      );
      expect(norainiThreads, isEmpty, reason: 'Noraini must not see Hamzah prospective inquiries');

      // Noraini attempts unauthorized access to Hamzah inquiries
      final unauthorizedNorainiAccess = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'ACAD-NORAINI-AHMAD',
      );
      expect(unauthorizedNorainiAccess, isEmpty, reason: 'Unauthorized access to Hamzah must be rejected');

      // Prof. Dr. David Wong queries his own threads
      final davidThreads = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'ACAD-DAVID-WONG',
        viewerId: 'ACAD-DAVID-WONG',
      );
      expect(davidThreads, isEmpty, reason: 'David Wong must not see Hamzah prospective inquiries');

      // Dr. Faridah queries her own threads
      final faridahThreads = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'ACAD-FARIDAH-HASSAN',
        viewerId: 'ACAD-FARIDAH-HASSAN',
      );
      expect(faridahThreads, isEmpty, reason: 'Faridah must not see Hamzah prospective inquiries');

      // Unrelated candidate queries inquiries
      final candidateAccess = PreNominationInquiryRepository.getThreadsForAcademic(
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'CGS-2022-7712',
      );
      expect(candidateAccess, isEmpty, reason: 'Other candidates must not access supervisor inquiry inbox');

      // Noraini does NOT receive Hamzah's notifications
      final norainiNotifs = OrbitNotificationService.instance.getNotifications('co_supervisor_noraini');
      expect(norainiNotifs.any((n) => n.id.startsWith('NOTIF-PNM-')), isFalse);
    });

    test('8. Pre-nomination inquiries do NOT appear in active Supervisory Chat', () {
      seedAhmadRazakInquiry();
      seedNurAisyahInquiry();

      final ahmadChat = viewModel.getSupervisoryMessages('CGS-2023-8819');
      final aisyahChat = viewModel.getSupervisoryMessages('CGS-2024-9102');

      expect(
        ahmadChat.any((m) => m.body.contains('prospective supervision')),
        isFalse,
        reason: 'Ahmad Razak pre-nomination inquiry must not bleed into active supervisory chat',
      );
      expect(
        aisyahChat.any((m) => m.body.contains('prospective doctoral supervision')),
        isFalse,
        reason: 'Nur Aisyah pre-nomination inquiry must not bleed into active supervisory chat',
      );
    });

    test('9. Supervisor replies persist in the correct pre-nomination thread and appear for candidate', () {
      seedAhmadRazakInquiry();
      seedNurAisyahInquiry();

      final aisyahThreadKey = PreNominationInquiryRepository.getThreadKey(
        'CGS-2024-9102',
        'ACAD-HAMZAH-IBRAHIM',
      );

      // Hamzah replies to Nur Aisyah
      final reply = PreNominationInquiryRepository.replyToThread(
        threadKey: aisyahThreadKey,
        senderAcademicId: 'ACAD-HAMZAH-IBRAHIM',
        senderAcademicName: 'Prof. Dr. Hamzah Ibrahim',
        candidateId: 'CGS-2024-9102',
        candidateName: 'Nur Aisyah Binti Rahman',
        text: 'Dear Nur Aisyah, your concept paper (73022.docx) on Business Administration has been noted. Please prepare your draft proposal.',
      );

      expect(reply.senderRole, equals('Prospective Supervisor'));
      expect(reply.threadKey, equals(aisyahThreadKey));

      // Candidate Nur Aisyah views her thread and sees Hamzah's reply
      final aisyahMessages = PreNominationInquiryRepository.getMessages(
        candidateId: 'CGS-2024-9102',
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'CGS-2024-9102',
      );
      expect(aisyahMessages, hasLength(2));
      expect(aisyahMessages.first.senderRole, equals('Candidate'));
      expect(aisyahMessages.last.senderRole, equals('Prospective Supervisor'));
      expect(aisyahMessages.last.text, contains('draft proposal'));

      // Ahmad Razak thread remains strictly at 1 message
      final ahmadMessages = PreNominationInquiryRepository.getMessages(
        candidateId: 'CGS-2023-8819',
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'CGS-2023-8819',
      );
      expect(ahmadMessages, hasLength(1));

      // Outbound candidate notification verified for Nur Aisyah
      final aisyahNotifs = OrbitNotificationService.instance.getNotifications('candidate_aisyah');
      final replyNotif = aisyahNotifs.firstWhere(
        (n) => n.id.startsWith('NOTIF-PNM-REPLY-'),
      );
      expect(replyNotif.title, contains('Prof. Dr. Hamzah Ibrahim'));
      expect(replyNotif.message, contains('concept paper'));
      expect(replyNotif.destinationRoute, equals('candidate_supervision'));
      expect(
        OrbitNotificationService.instance.isAuthorizedForProfile(
          InstitutionConfig.preResearchCandidateProfile,
          replyNotif,
        ),
        isTrue,
      );
    });

    test('10. PART B: Assoc. Prof. Dr. Harvinder Kaur canonical identity audit', () {
      // 1. Authoritative canonical identity resolves to ACAD-HARVINDER-KAUR
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('ACAD-HARVINDER-KAUR'),
        equals('ACAD-HARVINDER-KAUR'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('pd_harvinder'),
        equals('ACAD-HARVINDER-KAUR'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('Assoc. Prof. Dr. Harvinder Kaur'),
        equals('ACAD-HARVINDER-KAUR'),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('harvinder kaur'),
        equals('ACAD-HARVINDER-KAUR'),
      );

      // 2. ACAD-HARVINDER-SINGH does NOT silently resolve to Harvinder Kaur
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('ACAD-HARVINDER-SINGH'),
        isNot(equals('ACAD-HARVINDER-KAUR')),
      );
      expect(
        PreNominationInquiryRepository.canonicalizeAcademicId('Harvinder Singh'),
        isNot(equals('ACAD-HARVINDER-KAUR')),
      );

      // 3. Academic Registry check
      expect(
        AcademicRegistry.assocProfHarvinderKaur.academicId,
        equals('ACAD-HARVINDER-KAUR'),
      );
      expect(
        AcademicRegistry.assocProfHarvinderKaur.title,
        equals('Assoc. Prof. Dr.'),
      );
      expect(
        AcademicRegistry.assocProfHarvinderKaur.legalName,
        equals('Harvinder Kaur a/p Dharam Singh'),
      );

      // 4. Organisational Assignment Resolver check
      final resolvedPdKaur = OrganisationalAssignmentResolver.resolveAcademicId(
        academicId: 'ACAD-HARVINDER-KAUR',
      );
      expect(resolvedPdKaur, equals('ACAD-HARVINDER-KAUR'));

      // ACAD-HARVINDER-SINGH is rejected by OrganisationalAssignmentResolver
      final resolvedPdSingh = OrganisationalAssignmentResolver.resolveAcademicId(
        academicId: 'ACAD-HARVINDER-SINGH',
      );
      expect(resolvedPdSingh, isNull, reason: 'ACAD-HARVINDER-SINGH must never resolve to Harvinder Kaur');

      final resolvedPdSinghName = OrganisationalAssignmentResolver.resolveAcademicId(
        name: 'Harvinder Singh',
      );
      expect(resolvedPdSinghName, isNull, reason: 'Harvinder Singh must never resolve to Harvinder Kaur');

      // 5. InstitutionConfig profile check: Harvinder authorized only for PhD (Education)
      final pdProfile = InstitutionConfig.pdHarvinderProfile;
      expect(pdProfile.displayName, equals('Assoc. Prof. Dr. Harvinder Kaur'));
      expect(pdProfile.academicId, equals('ACAD-HARVINDER-KAUR'));
      expect(pdProfile.faculty, equals('Faculty of Education'));
      expect(pdProfile.assignedProgrammes.contains('Doctor of Philosophy (Education)'), isTrue);
      expect(pdProfile.assignedProgrammes.every((p) => p.toLowerCase().contains('edu')), isTrue);

      // 6. AcademicProfileRepository check
      final drHarvinder = AcademicProfileRepository.drHarvinderProfile;
      expect(drHarvinder.academicId, equals('ACAD-HARVINDER-KAUR'));
      expect(drHarvinder.displayNameWithTitle, contains('Harvinder Kaur'));

      // AcademicDirectoryRepository check
      expect(
        AcademicDirectoryRepository.getProfileByCanonicalId('ACAD-HARVINDER-KAUR'),
        isNull, // Not in candidate supervisor discovery directory unless registered as prospective supervisor
      );
    });

    testWidgets('11. PreNominationInquiriesView UI renders candidate details, attachment, and preview modal', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      seedNurAisyahInquiry();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: PreNominationInquiriesView(
              supervisorAcademicId: 'ACAD-HAMZAH-IBRAHIM',
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify header banner
      expect(find.textContaining('PROSPECTIVE PRE-NOMINATION INQUIRIES'), findsOneWidget);

      // Verify Nur Aisyah Candidate Name and ID
      expect(find.text('Nur Aisyah Binti Rahman'), findsWidgets);
      expect(find.text('CGS-2024-9102'), findsWidgets);

      // Verify Message Text
      expect(find.textContaining('doctoral supervision in Business Administration'), findsWidgets);

      // Verify Attachment Name
      expect(find.textContaining('73022.docx'), findsWidgets);

      // Verify Preview / Download Button
      final previewButton = find.text('View / Download');
      expect(previewButton, findsOneWidget);

      // Tap Preview button
      await tester.tap(previewButton);
      await tester.pumpAndSettle();

      // Confirm OrbitFilePreviewModal opened
      expect(find.byType(OrbitFilePreviewModal), findsOneWidget);
      expect(find.textContaining('73022.docx'), findsWidgets);
    });

    testWidgets('12. SupervisorWorkspaceView displays tab 9 and overview alert with unread badge', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      seedNurAisyahInquiry();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // On Overview Tab (Tab 0), prospective inquiries alert should appear
      expect(find.textContaining('PROSPECTIVE PRE-NOMINATION INQUIRIES'), findsOneWidget);
      final viewAndReplyBtn = find.text('View & Reply');
      expect(viewAndReplyBtn, findsOneWidget);

      // Tap View & Reply to navigate to tab 9
      await tester.tap(viewAndReplyBtn);
      await tester.pumpAndSettle();

      // Now on Pre-Nomination Inquiries tab
      expect(find.byType(PreNominationInquiriesView), findsOneWidget);
      expect(find.textContaining('doctoral supervision in Business Administration'), findsWidgets);
    });

    testWidgets('13. SupervisorWorkspaceView opens tab 9 directly via initialTab: 9', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      seedNurAisyahInquiry();

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: viewModel,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              initialTab: 9,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PreNominationInquiriesView), findsOneWidget);
      expect(find.textContaining('doctoral supervision in Business Administration'), findsWidgets);
    });

    testWidgets('14. Notification Bell icon size is exactly 33.0 logical pixels (50% increase) with >= 48x48 hitbox', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.preResearchCandidateProfile;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            body: OrbitHeader(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bellButtonFinder = find.byKey(const Key('global_notification_bell'));
      expect(bellButtonFinder, findsOneWidget);

      final iconButton = tester.widget<IconButton>(bellButtonFinder);
      expect(iconButton.iconSize, equals(33.0));
      expect(iconButton.constraints?.minWidth, greaterThanOrEqualTo(48.0));
      expect(iconButton.constraints?.minHeight, greaterThanOrEqualTo(48.0));

      final iconFinder = find.descendant(
        of: bellButtonFinder,
        matching: find.byType(Icon),
      );
      expect(iconFinder, findsOneWidget);
      final icon = tester.widget<Icon>(iconFinder);
      expect(icon.size, equals(33.0));
      expect(icon.icon, equals(Icons.notifications_none_rounded));
    });

    testWidgets('15. Hamzah replies appear in both Ahmad and Aisyah notification panels with isolated thread keys', (tester) async {
      seedAhmadRazakInquiry();
      seedNurAisyahInquiry();

      final ahmadThreadKey = PreNominationInquiryRepository.getThreadKey(
        'CGS-2023-8819',
        'ACAD-HAMZAH-IBRAHIM',
      );
      final aisyahThreadKey = PreNominationInquiryRepository.getThreadKey(
        'CGS-2024-9102',
        'ACAD-HAMZAH-IBRAHIM',
      );

      // Verify thread keys remain isolated
      expect(ahmadThreadKey, isNot(equals(aisyahThreadKey)));
      expect(ahmadThreadKey, equals('CGS-2023-8819_ACAD-HAMZAH-IBRAHIM'));
      expect(aisyahThreadKey, equals('CGS-2024-9102_ACAD-HAMZAH-IBRAHIM'));

      // Hamzah replies to Ahmad
      final ahmadReply = PreNominationInquiryRepository.replyToThread(
        threadKey: ahmadThreadKey,
        senderAcademicId: 'ACAD-HAMZAH-IBRAHIM',
        senderAcademicName: 'Prof. Dr. Hamzah Ibrahim',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        text: 'Dear Ahmad, your research topic on TVET digital leadership is aligned with my laboratory.',
      );

      // Hamzah replies to Nur Aisyah
      final aisyahReply = PreNominationInquiryRepository.replyToThread(
        threadKey: aisyahThreadKey,
        senderAcademicId: 'ACAD-HAMZAH-IBRAHIM',
        senderAcademicName: 'Prof. Dr. Hamzah Ibrahim',
        candidateId: 'CGS-2024-9102',
        candidateName: 'Nur Aisyah Binti Rahman',
        text: 'Dear Nur Aisyah, I have reviewed your Business Administration synopsis and welcome your application.',
      );

      // Compare 14 exact fields for both replies:
      // 1. Message ID
      expect(ahmadReply.id, startsWith('pnm-'));
      expect(aisyahReply.id, startsWith('pnm-'));
      // 2. Sender ID & Sender Role
      expect(ahmadReply.senderId, equals('ACAD-HAMZAH-IBRAHIM'));
      expect(ahmadReply.senderRole, equals('Prospective Supervisor'));
      expect(aisyahReply.senderId, equals('ACAD-HAMZAH-IBRAHIM'));
      expect(aisyahReply.senderRole, equals('Prospective Supervisor'));
      // 3. Receiver ID
      expect(ahmadReply.receiverId, equals('CGS-2023-8819'));
      expect(aisyahReply.receiverId, equals('CGS-2024-9102'));
      // 4. Candidate ID
      expect(ahmadReply.receiverId, equals('CGS-2023-8819'));
      expect(aisyahReply.receiverId, equals('CGS-2024-9102'));
      // 5. Canonical Candidate ID
      expect(PreNominationInquiryRepository.canonicalizeCandidateId(ahmadReply.receiverId), equals('CGS-2023-8819'));
      expect(PreNominationInquiryRepository.canonicalizeCandidateId(aisyahReply.receiverId), equals('CGS-2024-9102'));
      // 6. Persona ID
      expect(PreNominationInquiryRepository.canonicalizeCandidatePersonaId(ahmadReply.receiverId), equals('candidate_ahmad'));
      expect(PreNominationInquiryRepository.canonicalizeCandidatePersonaId(aisyahReply.receiverId), equals('candidate_aisyah'));
      // 7. Canonical Persona ID
      expect(OrbitNotificationService.canonicalizePersonaId('candidate_ahmad'), equals('candidate_ahmad'));
      expect(OrbitNotificationService.canonicalizePersonaId('candidate_aisyah'), equals('candidate_aisyah'));
      // 8. Academic ID
      expect(ahmadReply.senderId, equals('ACAD-HAMZAH-IBRAHIM'));
      expect(aisyahReply.senderId, equals('ACAD-HAMZAH-IBRAHIM'));
      // 9. Thread Key
      expect(ahmadReply.threadKey, equals(ahmadThreadKey));
      expect(aisyahReply.threadKey, equals(aisyahThreadKey));
      // 10. Notification ID & Verification in service
      final ahmadNotifs = OrbitNotificationService.instance.getNotifications('candidate_ahmad');
      final aisyahNotifs = OrbitNotificationService.instance.getNotifications('candidate_aisyah');
      final ahmadReplyNotif = ahmadNotifs.firstWhere((n) => n.id == 'NOTIF-PNM-REPLY-${ahmadReply.id}');
      final aisyahReplyNotif = aisyahNotifs.firstWhere((n) => n.id == 'NOTIF-PNM-REPLY-${aisyahReply.id}');
      expect(ahmadReplyNotif.id, equals('NOTIF-PNM-REPLY-${ahmadReply.id}'));
      expect(aisyahReplyNotif.id, equals('NOTIF-PNM-REPLY-${aisyahReply.id}'));
      // 11. Required Role
      expect(ahmadReplyNotif.requiredRole, equals('candidate'));
      expect(aisyahReplyNotif.requiredRole, equals('candidate'));
      // 12. Destination Route
      expect(ahmadReplyNotif.destinationRoute, equals('candidate_supervision'));
      expect(aisyahReplyNotif.destinationRoute, equals('candidate_supervision'));
      // 13. Unread State
      expect(ahmadReplyNotif.isRead, isFalse);
      expect(aisyahReplyNotif.isRead, isFalse);
      // 14. Created Timestamp
      expect(ahmadReplyNotif.timestamp, equals(ahmadReply.timestamp));
      expect(aisyahReplyNotif.timestamp, equals(aisyahReply.timestamp));

      // Negative Cross-Persona Isolation:
      expect(OrbitNotificationService.instance.getNotifications('co_supervisor_noraini')
          .any((n) => n.id.contains('PNM-REPLY')), isFalse);
      expect(OrbitNotificationService.instance.getNotifications('pd_david_wong')
          .any((n) => n.id.contains('PNM-REPLY')), isFalse);
      expect(OrbitNotificationService.instance.getNotifications('pd_faridah')
          .any((n) => n.id.contains('PNM-REPLY')), isFalse);
      expect(OrbitNotificationService.instance.getNotifications('candidate_siti_hajar')
          .any((n) => n.id.contains('PNM-REPLY')), isFalse);

      // Rendered Widget Assertion: Ahmad notification panel
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitNotificationPanel(
              activeProfile: InstitutionConfig.candidateProfile,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reply from Prof. Dr. Hamzah Ibrahim'), findsOneWidget);
      expect(find.textContaining('TVET digital leadership'), findsOneWidget);

      // Rendered Widget Assertion: Aisyah notification panel
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitNotificationPanel(
              activeProfile: InstitutionConfig.preResearchCandidateProfile,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reply from Prof. Dr. Hamzah Ibrahim'), findsOneWidget);
      expect(find.textContaining('Business Administration synopsis'), findsOneWidget);
      // Aisyah baseline PGR01 notification also visible
      expect(find.text('PGR01 Supervisor Nomination Required'), findsOneWidget);
    });

    testWidgets('16. Clicking reply notification opens exact pre-nomination inquiry thread and marks read', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      seedNurAisyahInquiry();

      final aisyahThreadKey = PreNominationInquiryRepository.getThreadKey(
        'CGS-2024-9102',
        'ACAD-HAMZAH-IBRAHIM',
      );

      final reply = PreNominationInquiryRepository.replyToThread(
        threadKey: aisyahThreadKey,
        senderAcademicId: 'ACAD-HAMZAH-IBRAHIM',
        senderAcademicName: 'Prof. Dr. Hamzah Ibrahim',
        candidateId: 'CGS-2024-9102',
        candidateName: 'Nur Aisyah Binti Rahman',
        text: 'Dear Nur Aisyah, please send through your proposal draft.',
      );

      // Active user: Nur Aisyah
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.preResearchCandidateProfile;

      // Unread count is 2 (baseline PGR01 + reply)
      final headerUnread = OrbitNotificationService.instance.getUnreadCount(InstitutionConfig.preResearchCandidateProfile.id);
      expect(headerUnread, equals(2));

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(64),
              child: OrbitHeader(),
            ),
            body: Center(child: Text('Main Body')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header badge shows '2'
      expect(find.text('2'), findsOneWidget);

      // Open notification panel via bell button
      await tester.tap(find.byKey(const Key('global_notification_bell')));
      await tester.pumpAndSettle();

      // Panel unread badge displays '2 new'
      expect(find.text('2 new'), findsOneWidget);

      // Find the reply notification tile
      final replyTileFinder = find.text('Reply from Prof. Dr. Hamzah Ibrahim');
      expect(replyTileFinder, findsOneWidget);

      // Tap the reply notification tile
      await tester.tap(replyTileFinder);
      await tester.pumpAndSettle();

      // PreNominationContactDialog opened
      expect(find.byType(PreNominationContactDialog), findsOneWidget);
      expect(find.textContaining('Initiate supervision consultation with Prof. Dr. Hamzah Ibrahim'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.textContaining('please send through your proposal draft.'), findsOneWidget);

      // Read state updated: notification is now read
      final notif = OrbitNotificationService.instance
          .getNotifications('candidate_aisyah')
          .firstWhere((n) => n.id == 'NOTIF-PNM-REPLY-${reply.id}');
      expect(notif.isRead, isTrue);

      // Remaining unread is 1 (PGR01 baseline)
      expect(OrbitNotificationService.instance.getUnreadCount('candidate_aisyah'), equals(1));
    });

    testWidgets('17. Refreshing or rebuilding does not duplicate notifications', (tester) async {
      seedNurAisyahInquiry();

      final aisyahThreadKey = PreNominationInquiryRepository.getThreadKey(
        'CGS-2024-9102',
        'ACAD-HAMZAH-IBRAHIM',
      );

      final reply = PreNominationInquiryRepository.replyToThread(
        threadKey: aisyahThreadKey,
        senderAcademicId: 'ACAD-HAMZAH-IBRAHIM',
        senderAcademicName: 'Prof. Dr. Hamzah Ibrahim',
        candidateId: 'CGS-2024-9102',
        candidateName: 'Nur Aisyah Binti Rahman',
        text: 'Duplicate check reply.',
      );

      final countBefore = OrbitNotificationService.instance.getNotifications('candidate_aisyah').length;

      // Re-dispatching the exact message
      PreNominationInquiryRepository.sendMessage(reply);

      final countAfter = OrbitNotificationService.instance.getNotifications('candidate_aisyah').length;
      expect(countAfter, equals(countBefore));
    });

    test('18. Academic dossier maintains About Me (pitch) distinct from Research Profile (summary)', () {
      final hamzahProfile = AcademicDirectoryRepository.staffProfiles
          .firstWhere((p) => p.canonicalAcademicId == 'ACAD-HAMZAH-IBRAHIM');

      // Ensure professional pitch is not empty and contains the pitch
      expect(hamzahProfile.professionalPitch, isNotNull);
      expect(hamzahProfile.professionalPitch!.isNotEmpty, isTrue);

      // Ensure research summary is not empty and contains the research summary
      expect(hamzahProfile.researchSummary.isNotEmpty, isTrue);

      // CRITICAL: They MUST NOT be identical
      expect(hamzahProfile.professionalPitch, isNot(equals(hamzahProfile.researchSummary)));
      expect(hamzahProfile.researchSummary, contains('transformative educational leadership'));
    });

    testWidgets('19. Full browser refresh (Ctrl+R) without clearing storage preserves replies and notifications', (tester) async {
      seedAhmadRazakInquiry();
      seedNurAisyahInquiry();

      final ahmadThreadKey = PreNominationInquiryRepository.getThreadKey(
        'CGS-2023-8819',
        'ACAD-HAMZAH-IBRAHIM',
      );
      final aisyahThreadKey = PreNominationInquiryRepository.getThreadKey(
        'CGS-2024-9102',
        'ACAD-HAMZAH-IBRAHIM',
      );

      final ahmadReply = PreNominationInquiryRepository.replyToThread(
        threadKey: ahmadThreadKey,
        senderAcademicId: 'ACAD-HAMZAH-IBRAHIM',
        senderAcademicName: 'Prof. Dr. Hamzah Ibrahim',
        candidateId: 'CGS-2023-8819',
        candidateName: 'Ahmad Razak Bin Ismail',
        text: 'Reply to Ahmad on TVET proposal.',
      );

      final aisyahReply = PreNominationInquiryRepository.replyToThread(
        threadKey: aisyahThreadKey,
        senderAcademicId: 'ACAD-HAMZAH-IBRAHIM',
        senderAcademicName: 'Prof. Dr. Hamzah Ibrahim',
        candidateId: 'CGS-2024-9102',
        candidateName: 'Nur Aisyah Binti Rahman',
        text: 'Reply to Aisyah on Business Administration synopsis.',
      );

      // Verify both are present before refresh
      expect(OrbitNotificationService.instance.getNotifications('candidate_ahmad').any((n) => n.id == 'NOTIF-PNM-REPLY-${ahmadReply.id}'), isTrue);
      expect(OrbitNotificationService.instance.getNotifications('candidate_aisyah').any((n) => n.id == 'NOTIF-PNM-REPLY-${aisyahReply.id}'), isTrue);

      // Simulate browser Ctrl+R without clearing storage:
      // In-memory runtime state is reset, but SharedStorageService (localStorage) is preserved.
      PreNominationInquiryRepository.clearMemoryCacheOnly();
      OrbitNotificationService.instance.simulateBrowserRefresh();

      // Confirm 1: Both reply notifications remain available
      final ahmadNotifs = OrbitNotificationService.instance.getNotifications('candidate_ahmad');
      final aisyahNotifs = OrbitNotificationService.instance.getNotifications('candidate_aisyah');

      final ahmadNotif = ahmadNotifs.firstWhere((n) => n.id == 'NOTIF-PNM-REPLY-${ahmadReply.id}');
      final aisyahNotif = aisyahNotifs.firstWhere((n) => n.id == 'NOTIF-PNM-REPLY-${aisyahReply.id}');

      expect(ahmadNotif.title, contains('Hamzah Ibrahim'));
      expect(aisyahNotif.title, contains('Hamzah Ibrahim'));

      // Confirm 2: No duplicate notification is created
      expect(ahmadNotifs.where((n) => n.id == 'NOTIF-PNM-REPLY-${ahmadReply.id}').length, equals(1));
      expect(aisyahNotifs.where((n) => n.id == 'NOTIF-PNM-REPLY-${aisyahReply.id}').length, equals(1));

      // Confirm 3: Each notification still opens correct candidate-specific thread
      final ahmadMsgs = PreNominationInquiryRepository.getMessages(
        candidateId: 'CGS-2023-8819',
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'CGS-2023-8819',
      );
      final aisyahMsgs = PreNominationInquiryRepository.getMessages(
        candidateId: 'CGS-2024-9102',
        academicId: 'ACAD-HAMZAH-IBRAHIM',
        viewerId: 'CGS-2024-9102',
      );
      expect(ahmadMsgs.any((m) => m.text.contains('Reply to Ahmad on TVET proposal.')), isTrue);
      expect(aisyahMsgs.any((m) => m.text.contains('Reply to Aisyah on Business Administration synopsis.')), isTrue);

      // Confirm 4: Ahmad and Aisyah remain isolated by their own thread keys
      expect(ahmadMsgs.any((m) => m.text.contains('Business Administration synopsis')), isFalse);
      expect(aisyahMsgs.any((m) => m.text.contains('TVET proposal')), isFalse);

      // Confirm 5: Read state remains correct
      expect(ahmadNotif.isRead, isFalse);
      OrbitNotificationService.instance.markAsRead('candidate_ahmad', ahmadNotif.id);
      expect(OrbitNotificationService.instance.getNotifications('candidate_ahmad').firstWhere((n) => n.id == ahmadNotif.id).isRead, isTrue);

      // Simulate a second refresh to confirm read state persisted
      PreNominationInquiryRepository.clearMemoryCacheOnly();
      OrbitNotificationService.instance.simulateBrowserRefresh();
      expect(OrbitNotificationService.instance.getNotifications('candidate_ahmad').firstWhere((n) => n.id == ahmadNotif.id).isRead, isTrue);
    });
  });
}
