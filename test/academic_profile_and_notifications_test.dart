import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/candidate/views/widgets/candidate_supervisor_discovery_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/supervisor_discovery_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/views/academic_profile_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/academic_profile_edit_modal.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/widgets/orbit_notification_panel.dart';
import 'package:orbit_platform/shared/shell/orbit_header.dart';
import 'package:orbit_platform/shared/widgets/orbit_window_modal.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';

void main() {
  setUp(() {
    InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
    OrbitNotificationService.instance.resetForTesting();
    AcademicProfileRepository.resetForTesting();
  });

  tearDown(() {
    AcademicProfileRepository.resetForTesting();
    OrbitNotificationService.instance.resetForTesting();
    InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
  });

  group('Academic Profile - Model & Privacy Boundaries', () {
    test('Verified profile includes About Me, qualifications, and affiliate institutions in candidate discovery', () {
      final profile = AcademicProfileRepository.getProfile('supervisor_hamzah');
      final discovery = profile.toCandidateDiscoveryView();

      // Verified values are exposed
      expect(discovery.aboutMe, isNotNull);
      expect(discovery.aboutMe, contains('Professor of Education specializing in Educational Leadership'));
      expect(discovery.phdQualification, isNotNull);
      expect(discovery.phdQualification!.degreeTitle, equals('Doctor of Philosophy'));
      expect(discovery.effectiveAffiliateInstitutions.isNotEmpty, isTrue);

      // Private PII is strictly stripped/masked
      expect(discovery.icPassportNumber, isEmpty);
      expect(discovery.mobilePhone, isEmpty);
      expect(discovery.alternateEmail, isEmpty);
      expect(discovery.emergencyContactName, isEmpty);
      expect(discovery.emergencyContactPhone, isEmpty);
      expect(discovery.officeAddress, isEmpty);
      expect(discovery.paymentAccount, isNull);
      expect(discovery.bankHistory, isEmpty);
    });

    test('Unverified profile masks About Me, unverified qualifications, and unverified affiliates in candidate discovery', () {
      final unverified = SupervisorAcademicProfile(
        id: 'test_unverified',
        personalTitle: 'Dr.',
        fullName: 'Test Academic',
        institutionalEmail: 'test@oum.edu.my',
        currentPosition: 'Senior Lecturer',
        department: 'Education',
        faculty: 'Faculty of Education',
        primaryProgramme: 'PhD (Edu)',
        academicRank: 'Senior Lecturer',
        aboutMe: 'Draft pitch not yet approved by OUMGC.',
        verificationStatus: ProfileVerificationStatus.draft,
        phdQualification: const AcademicQualification(
          level: 'PhD',
          degreeTitle: 'PhD in Education',
          fieldOfStudy: 'Curriculum',
          awardingInstitution: 'Unverified University',
          graduationYear: 2024,
          isVerified: false,
        ),
        masterQualification: const AcademicQualification(
          level: 'Master',
          degreeTitle: 'MEd',
          fieldOfStudy: 'Education',
          awardingInstitution: 'Unverified College',
          graduationYear: 2018,
          isVerified: false,
        ),
        affiliateInstitutionRecords: const [
          AffiliateInstitution(
            institutionName: 'Unverified External Org',
            relationshipOrRole: 'Advisor',
            isVerified: false,
          ),
        ],
        icPassportNumber: '800101-14-1234',
        mobilePhone: '+6012-9998888',
      );

      final discovery = unverified.toCandidateDiscoveryView();

      // Unverified data must NOT be exposed publicly
      expect(discovery.aboutMe, isNull);
      expect(discovery.phdQualification, isNull);
      expect(discovery.masterQualification, isNull);
      expect(discovery.effectiveAffiliateInstitutions, isEmpty);

      // Private PII must be completely stripped
      expect(discovery.icPassportNumber, isEmpty);
      expect(discovery.mobilePhone, isEmpty);
    });
  });

  group('Academic Profile Edit Modal', () {
    testWidgets('Edit modal renders About Me, structured qualifications, and affiliate institutions', (tester) async {
      final profile = AcademicProfileRepository.getProfile('supervisor_hamzah');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AcademicProfileEditModal(
              initialProfile: profile,
              onProfileSaved: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // About Me field exists with label and helper text
      expect(find.text('About Me / Professional Profile'), findsWidgets);
      expect(
        find.text('Describe your academic background, research interests, supervision strengths, and areas in which you can support postgraduate candidates.'),
        findsOneWidget,
      );

      // Qualifications section exists with separate Doctoral and Master's
      expect(find.text('Academic Qualifications'), findsWidgets);
      expect(find.text('A. Doctoral Qualification'), findsOneWidget);
      expect(find.text('B. Master’s Qualification'), findsOneWidget);

      // Affiliate Institutions section exists
      expect(find.textContaining('Affiliate Institutions'), findsWidgets);
      expect(find.text('Add Affiliate Institution'), findsOneWidget);
    });

    testWidgets('Save Draft persists About Me, qualifications, and affiliate institutions', (tester) async {
      final initial = AcademicProfileRepository.getProfile('supervisor_hamzah');
      SupervisorAcademicProfile? savedProfile;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AcademicProfileEditModal(
              initialProfile: initial,
              onProfileSaved: (updated) => savedProfile = updated,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find About Me field and enter custom text
      final aboutMeFinder = find.byKey(const Key('academic_profile_about_me_field'));
      expect(aboutMeFinder, findsOneWidget);
      await tester.enterText(aboutMeFinder, 'Updated verified academic background and supervision excellence.');
      await tester.pumpAndSettle();

      // Click Save Draft
      final saveDraftBtn = find.text('Save Draft');
      expect(saveDraftBtn, findsOneWidget);
      await tester.tap(saveDraftBtn);
      await tester.pumpAndSettle();

      // Verify that callback received updated profile
      expect(savedProfile, isNotNull);
      expect(savedProfile!.aboutMe, equals('Updated verified academic background and supervision excellence.'));
      expect(savedProfile!.verificationStatus, equals(ProfileVerificationStatus.draft));
    });
  });

  group('Read-Only Academic Profile View', () {
    testWidgets('Renders About Me, structured qualifications, and affiliate institutions', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AcademicProfileView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // About Me card
      expect(find.text('ABOUT ME / PROFESSIONAL PROFILE'), findsOneWidget);
      expect(find.textContaining('Professor of Education specializing in Educational Leadership'), findsOneWidget);

      // Academic Qualifications card
      expect(find.text('ACADEMIC QUALIFICATIONS'), findsOneWidget);
      expect(find.text('A. Doctoral Qualification'), findsOneWidget);
      expect(find.text('Doctor of Philosophy'), findsWidgets);

      // Affiliate Institutions card
      expect(find.text('AFFILIATE INSTITUTIONS'), findsOneWidget);
      expect(find.text('Open University Malaysia (OUM)'), findsOneWidget);
      expect(find.text('Primary OUM'), findsOneWidget);
    });

    testWidgets('Displays accurate empty state when no affiliate institutions exist', (tester) async {
      // Temporarily set profile with no affiliate institutions
      final noAffiliates = AcademicProfileRepository.getProfile('supervisor_hamzah').copyWith(
        affiliateInstitutionRecords: const [],
        affiliateInstitutions: const ['Open University Malaysia'],
      );
      AcademicProfileRepository.saveProfile(noAffiliates);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AcademicProfileView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No verified affiliate institutions recorded.'), findsOneWidget);

      // Restore original profile
      AcademicProfileRepository.saveProfile(
        AcademicProfileRepository.getProfile('supervisor_hamzah').copyWith(
          affiliateInstitutionRecords: const [
            AffiliateInstitution(
              institutionName: 'Malaysian Educational Research Association (MERA)',
              relationshipOrRole: 'Executive Council Member',
              periodOrYear: '2018–Present',
              isVerified: true,
            ),
          ],
        ),
      );
    });
  });

  group('Candidate Supervisor Discovery Modal', () {
    testWidgets('Exposes only verified About Me, qualifications, and affiliates', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisorDiscoveryModal(
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              onSupervisorSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find supervisor card
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsOneWidget);
      expect(find.text('About Me / Professional Profile'), findsWidgets);
      expect(find.textContaining('Professor of Education specializing in Educational Leadership'), findsOneWidget);
      expect(find.textContaining('Doctoral: Doctor of Philosophy'), findsOneWidget);
      expect(find.textContaining('Affiliations: Malaysian Educational Research Association (MERA)'), findsOneWidget);

      // Check that private PII does NOT appear in the UI
      expect(find.textContaining('800101-14-1234'), findsNothing);
      expect(find.textContaining('+6012-3456789'), findsNothing);
      expect(find.textContaining('Sarah binti Ahmad'), findsNothing);
      expect(find.textContaining('Maybank'), findsNothing);
    });
  });

  group('Notification Bell & Panel', () {
    testWidgets('Notification bell opens visible panel scoped to active persona', (tester) async {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: OrbitHeader(),
            body: Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Click the notification bell
      final bellFinder = find.byKey(const Key('global_notification_bell'));
      expect(bellFinder, findsOneWidget);
      await tester.tap(bellFinder);
      await tester.pumpAndSettle();

      // Panel opens
      expect(find.byType(OrbitNotificationPanel), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Account: Prof. Dr. Hamzah Ibrahim'), findsOneWidget);

      // Scoped notifications for Prof Hamzah appear
      expect(find.text('PGR09-2 Nomination Pending Verification'), findsOneWidget);
      expect(find.text('Honorarium Voucher Certified'), findsOneWidget);

      // Does NOT display other personas' notifications (e.g. Harvinder or candidate notifications)
      expect(find.text('Supervisory Appointment Review'), findsNothing);
      expect(find.text('Supervisor Nomination Endorsed'), findsNothing);
    });

    testWidgets('Displays "No new notifications." when persona has no notifications', (tester) async {
      // Set persona to David Wong who has no notifications
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdFtasProfile);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: OrbitHeader(),
            body: Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Click notification bell
      final bellFinder = find.byKey(const Key('global_notification_bell'));
      expect(bellFinder, findsOneWidget);
      await tester.tap(bellFinder);
      await tester.pumpAndSettle();

      // Panel opens and shows empty state
      expect(find.byType(OrbitNotificationPanel), findsOneWidget);
      expect(find.text('No new notifications.'), findsOneWidget);
      expect(find.text('Notifications for Prof. Dr. David Wong will appear here.'), findsOneWidget);
    });

    testWidgets('Marking notification read updates and persists read state', (tester) async {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      final service = OrbitNotificationService.instance;
      expect(service.getUnreadCount('supervisor_hamzah'), equals(1));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: OrbitHeader(),
            body: Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open panel
      await tester.tap(find.byKey(const Key('global_notification_bell')));
      await tester.pumpAndSettle();

      // Tap on the unread notification
      await tester.tap(find.text('PGR09-2 Nomination Pending Verification'));
      await tester.pumpAndSettle();

      // Panel closed
      expect(find.byType(OrbitNotificationPanel), findsNothing);

      // Unread count is now 0
      expect(service.getUnreadCount('supervisor_hamzah'), equals(0));
    });

    testWidgets('Panel closes cleanly when close button is tapped', (tester) async {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: OrbitHeader(),
            body: Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open panel
      await tester.tap(find.byKey(const Key('global_notification_bell')));
      await tester.pumpAndSettle();
      expect(find.byType(OrbitNotificationPanel), findsOneWidget);

      // Close panel
      await tester.tap(find.byKey(const Key('notification_panel_close_button')));
      await tester.pumpAndSettle();
      expect(find.byType(OrbitNotificationPanel), findsNothing);
    });
  });

  group('Notification Typed Destinations & Navigation', () {
    testWidgets('Clicking notification marks read, navigates to canonical route/sub-tab, binds entity, and closes panel', (tester) async {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      String? navigatedRoute;

      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: Scaffold(
            appBar: OrbitHeader(
              onNavigateToRoute: (route) => navigatedRoute = route,
            ),
            body: const Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open notification panel
      await tester.tap(find.byKey(const Key('global_notification_bell')));
      await tester.pumpAndSettle();
      expect(find.byType(OrbitNotificationPanel), findsOneWidget);

      // Tap the supervisor report/nomination notification
      await tester.tap(find.text('PGR09-2 Nomination Pending Verification'));
      await tester.pumpAndSettle();

      // Panel closed cleanly
      expect(find.byType(OrbitNotificationPanel), findsNothing);

      // Notification marked as read
      expect(OrbitNotificationService.instance.getUnreadCount('supervisor_hamzah'), equals(0));

      // Correct route, sub-tab, and target entity bound
      expect(navigatedRoute, equals('supervision?tab=pgr09_2&candidate=CGS-2023-8819'));

      // Active academic identity strictly preserved
      expect(InstitutionConfig.activeProfile.id, equals('supervisor_hamzah'));
    });

    testWidgets('Honorarium notification navigates to honorarium_payments with target voucher ID', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      String? navigatedRoute;

      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: Scaffold(
            appBar: OrbitHeader(
              onNavigateToRoute: (route) => navigatedRoute = route,
            ),
            body: const Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open notification panel
      await tester.tap(find.byKey(const Key('global_notification_bell')));
      await tester.pumpAndSettle();

      // Tap honorarium certified notification
      final honorariumFinder = find.text('Honorarium Voucher Certified');
      await tester.ensureVisible(honorariumFinder);
      await tester.tap(honorariumFinder);
      await tester.pumpAndSettle();

      expect(find.byType(OrbitNotificationPanel), findsNothing);
      expect(navigatedRoute, equals('honorarium_payments?id=HON-2026-0881'));
    });

    testWidgets('Unauthorized or stale notification displays neutral details unavailable state without leaking data', (tester) async {
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      String? navigatedRoute;

      // Add a stale notification targeting a removed/stale application
      OrbitNotificationService.instance.addNotification(
        OrbitNotificationItem(
          id: 'NOTIF-STALE-1',
          personaId: 'supervisor_hamzah',
          title: 'Dossier Access Restricted',
          message: 'Review request for archived candidate record.',
          timestamp: DateTime.now(),
          destinationRoute: 'supervision',
          subTab: 'pgr12_1',
          targetEntityId: 'CGS-UNKNOWN-999',
          isStale: true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: Scaffold(
            appBar: OrbitHeader(
              onNavigateToRoute: (route) => navigatedRoute = route,
            ),
            body: const Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open panel
      await tester.tap(find.byKey(const Key('global_notification_bell')));
      await tester.pumpAndSettle();

      // Tap stale notification
      await tester.tap(find.text('Dossier Access Restricted'));
      await tester.pumpAndSettle();

      // Does not navigate to unauthorized target
      expect(navigatedRoute, isNull);

      // Neutral unavailable message displayed
      expect(find.textContaining('Details unavailable'), findsOneWidget);
    });

    testWidgets('Cross-persona notifications are strictly isolated with zero leakage', (tester) async {
      // Switch persona to Harvinder (PD)
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: OrbitHeader(),
            body: Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open panel
      await tester.tap(find.byKey(const Key('global_notification_bell')));
      await tester.pumpAndSettle();

      // Only Harvinder's notifications appear
      expect(find.text('Supervisory Appointment Review'), findsOneWidget);

      // Prof Hamzah's or candidates' notifications must NOT appear
      expect(find.text('PGR09-2 Nomination Pending Verification'), findsNothing);
      expect(find.text('Honorarium Voucher Certified'), findsNothing);
      expect(find.text('Supervisor Nomination Endorsed'), findsNothing);
      expect(find.text('PGR12-2 Thesis Stage Milestone'), findsNothing);
    });
  });

  group('Academic Profile Editing - Paste Support & Retention', () {
    testWidgets('Pasted text appears in editable fields and persists after Save Draft', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final initial = AcademicProfileRepository.getProfile('supervisor_hamzah');
      SupervisorAcademicProfile? savedProfile;

      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: Scaffold(
            body: AcademicProfileEditModal(
              initialProfile: initial,
              onProfileSaved: (updated) => savedProfile = updated,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify that OrbitWindowModal has enableSelectionArea: false to allow native paste & context menus
      final modalFinder = find.byType(OrbitWindowModal);
      expect(modalFinder, findsOneWidget);
      final modalWidget = tester.widget<OrbitWindowModal>(modalFinder);
      expect(modalWidget.enableSelectionArea, isFalse);

      // Simulate pasting into About Me field
      const pastedAboutMe = 'Pasted professional profile with comprehensive research focus in educational analytics.';
      final aboutMeFinder = find.byKey(const Key('academic_profile_about_me_field'));
      expect(aboutMeFinder, findsOneWidget);
      await tester.enterText(aboutMeFinder, pastedAboutMe);
      await tester.pumpAndSettle();

      // Click Save Draft
      await tester.tap(find.text('Save Draft'));
      await tester.pumpAndSettle();

      // Verify persistence
      expect(savedProfile, isNotNull);
      expect(savedProfile!.aboutMe, equals(pastedAboutMe));
      expect(savedProfile!.verificationStatus, equals(ProfileVerificationStatus.draft));
    });
  });

  group('Academic Profile - Rank Dropdown Assertion Prevention & Hamzah Identity Canonicalization', () {
    testWidgets('Edit modal renders with unique rank dropdown items for unverified profile without assertion', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final unverifiedProfile = AcademicProfileRepository.getProfile('pd_nor_aziah');
      expect(unverifiedProfile.academicRank, equals('Academic rank pending authoritative confirmation'));

      // Pumping this modal with the unverified rank must NOT throw the Flutter DropdownButton duplicate assertion
      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: Scaffold(
            body: AcademicProfileEditModal(
              initialProfile: unverifiedProfile,
              onProfileSaved: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Modal rendered cleanly
      expect(find.text('Academic Rank (MJPAU Capacity)'), findsWidgets);
      final rankDropdownFinder = find.byKey(const Key('academic_profile_rank_dropdown'));
      expect(rankDropdownFinder, findsOneWidget);

      // Selected value displays the explicit unverified rank option
      expect(
        find.text('Academic rank pending authoritative confirmation (Capacity Verification Required)'),
        findsOneWidget,
      );
    });

    test('Both Hamzah role-specific personas resolve to the exact same canonical academic profile', () {
      final mainSupervisorProfile = AcademicProfileRepository.getProfile('supervisor_hamzah');
      final assessorExaminerProfile = AcademicProfileRepository.getProfile('assessor_examiner_hamzah');

      // Both must resolve to the identical canonical identity
      expect(mainSupervisorProfile.fullName, equals('Hamzah Ibrahim'));
      expect(assessorExaminerProfile.fullName, equals('Hamzah Ibrahim'));
      expect(mainSupervisorProfile.id, equals(assessorExaminerProfile.id));
      expect(mainSupervisorProfile.academicRank, equals(assessorExaminerProfile.academicRank));
      expect(mainSupervisorProfile.faculty, equals(assessorExaminerProfile.faculty));

      // Updating via assessor persona canonicalizes to the single profile
      final updated = mainSupervisorProfile.copyWith(aboutMe: 'Updated canonical profile for Prof Hamzah.');
      AcademicProfileRepository.saveProfile(updated);

      final reloadedFromAssessor = AcademicProfileRepository.getProfile('assessor_examiner_hamzah');
      final reloadedFromSupervisor = AcademicProfileRepository.getProfile('supervisor_hamzah');
      expect(reloadedFromAssessor.aboutMe, equals('Updated canonical profile for Prof Hamzah.'));
      expect(reloadedFromSupervisor.aboutMe, equals('Updated canonical profile for Prof Hamzah.'));
    });
  });

  group('Centralized 25% Typography Scaling & Overflow Checks', () {
    testWidgets('Centralized 25% typography scale renders with no RenderFlex overflow in AcademicProfileEditModal', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final profile = AcademicProfileRepository.getProfile('supervisor_hamzah');

      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: Scaffold(
            body: AcademicProfileEditModal(
              initialProfile: profile,
              onProfileSaved: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No RenderFlex overflow
      expect(tester.takeException(), isNull);
      expect(find.text('EDIT ACADEMIC PROFILE & OUM DOSSIER'), findsOneWidget);
      expect(find.text('Save Draft'), findsOneWidget);
      expect(find.text('Submit for Verification'), findsOneWidget);
    });

    testWidgets('Centralized 25% typography scale renders with no RenderFlex overflow in OrbitNotificationPanel', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: const Scaffold(
            appBar: OrbitHeader(),
            body: Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open notification panel
      await tester.tap(find.byKey(const Key('global_notification_bell')));
      await tester.pumpAndSettle();

      // No RenderFlex overflow in panel
      expect(tester.takeException(), isNull);
      expect(find.byType(OrbitNotificationPanel), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
    });

    testWidgets('Centralized 25% typography scale renders with no RenderFlex overflow in OrbitHeader and Persona Selector', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: const Scaffold(
            appBar: OrbitHeader(),
            body: Center(child: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No RenderFlex overflow in header
      expect(tester.takeException(), isNull);
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsWidgets);
    });
  });

  group('Hamzah Ibrahim Canonical Identity & Multi-Role Capabilities', () {
    test('Only one Hamzah selector entry exists in availableProfiles with multi-role capabilities', () {
      final hamzahEntries = InstitutionConfig.availableProfiles
          .where((p) => p.displayName.contains('Hamzah'))
          .toList();
      expect(hamzahEntries.length, equals(1));
      final hamzah = hamzahEntries.first;
      expect(hamzah.displayName, equals('Prof. Dr. Hamzah Ibrahim'));
      expect(hamzah.isSupervisor, isTrue);
      expect(hamzah.isAssessor, isTrue);
      expect(hamzah.isExaminer, isTrue);
      expect(hamzah.isAcademic, isTrue);
      expect(hamzah.academicId, equals('ACAD-HAMZAH-IBRAHIM'));

      // Direct routes authorized according to assigned roles
      expect(InstitutionConfig.getInitialProfile(initialRoute: 'supervisor_workspace').id, equals(InstitutionConfig.supervisorProfile.id));
      expect(InstitutionConfig.getInitialProfile(initialRoute: 'assessor_workspace').id, equals(InstitutionConfig.supervisorProfile.id));
      expect(InstitutionConfig.getInitialProfile(initialRoute: 'examiner_workspace').id, equals(InstitutionConfig.supervisorProfile.id));
    });

    test('Ahmad Razak and Siti Hajar retain Hamzah supervisory relationship and canonical academic ID', () {
      final canonicalProfile = AcademicProfileRepository.getProfile('ACAD-HAMZAH-IBRAHIM');
      expect(canonicalProfile.academicId, equals('ACAD-HAMZAH-IBRAHIM'));
      expect(canonicalProfile.fullName, equals('Hamzah Ibrahim'));
      expect(canonicalProfile.currentSuperviseesCount, equals(4));

      // Legacy role aliases map to canonical supervisor profile
      final aliasProfile = InstitutionConfig.assessorExaminerProfile;
      expect(aliasProfile.academicId, equals('ACAD-HAMZAH-IBRAHIM'));
      expect(aliasProfile.id, equals(InstitutionConfig.supervisorProfile.id));
    });

    test('Draft vs Verified Directory Synchronization: Save Draft is isolated while verified status propagates', () {
      // 1. Initial verified state
      final verifiedBefore = AcademicProfileRepository.getVerifiedProfile('ACAD-HAMZAH-IBRAHIM');
      final initialAboutMe = verifiedBefore.aboutMe;

      // 2. Academic saves an unverified draft with updated text
      final draftProfile = AcademicProfileRepository.getProfile('ACAD-HAMZAH-IBRAHIM').copyWith(
        aboutMe: 'Draft unverified pitch awaiting review.',
        verificationStatus: ProfileVerificationStatus.draft,
      );
      AcademicProfileRepository.saveProfile(draftProfile);

      // Academic profile view gets the draft
      expect(AcademicProfileRepository.getProfile('ACAD-HAMZAH-IBRAHIM').aboutMe, equals('Draft unverified pitch awaiting review.'));

      // Candidate directory STILL shows the previously verified data (draft NOT exposed)
      final candidateView = AcademicProfileRepository.getVerifiedProfile('ACAD-HAMZAH-IBRAHIM');
      expect(candidateView.aboutMe, equals(initialAboutMe));
      expect(candidateView.aboutMe, isNot(equals('Draft unverified pitch awaiting review.')));

      // 3. Admin verification promoted
      final newlyVerified = draftProfile.copyWith(
        aboutMe: 'Newly verified pitch endorsed by OUMGC.',
        verificationStatus: ProfileVerificationStatus.verified,
      );
      AcademicProfileRepository.verifyProfile('ACAD-HAMZAH-IBRAHIM', verifiedProfile: newlyVerified);

      // Candidate directory now reflects the verified data
      final updatedCandidateView = AcademicProfileRepository.getVerifiedProfile('ACAD-HAMZAH-IBRAHIM');
      expect(updatedCandidateView.aboutMe, equals('Newly verified pitch endorsed by OUMGC.'));

      // Privacy fields remain masked
      expect(updatedCandidateView.icPassportNumber, isEmpty);
      expect(updatedCandidateView.mobilePhone, isEmpty);
      expect(updatedCandidateView.paymentAccount, isNull);
    });

    testWidgets('Supervisor photo lifecycle: upload, persistence, candidate discovery, and initials fallback', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // 1. Without photo: candidate discovery displays initials fallback
      final noPhotoProfile = AcademicProfileRepository.getProfile('ACAD-HAMZAH-IBRAHIM').copyWith(
        avatarBytes: null,
        avatarUrl: null,
        verificationStatus: ProfileVerificationStatus.verified,
      );
      AcademicProfileRepository.saveProfile(noPhotoProfile);
      AcademicProfileRepository.verifyProfile('ACAD-HAMZAH-IBRAHIM', verifiedProfile: noPhotoProfile);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisorDiscoveryModal(
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              onSupervisorSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initials 'HI' rendered in CircleAvatar child
      expect(find.text('HI'), findsWidgets);

      // 2. Seed verified photo
      final photoBytes = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
      ]);
      final withPhotoProfile = noPhotoProfile.copyWith(avatarBytes: photoBytes);
      AcademicProfileRepository.saveProfile(withPhotoProfile);
      AcademicProfileRepository.verifyProfile('ACAD-HAMZAH-IBRAHIM', verifiedProfile: withPhotoProfile);

      // Verify that candidate discovery view includes avatarBytes
      final verifiedInRepo = AcademicProfileRepository.getVerifiedProfile('ACAD-HAMZAH-IBRAHIM');
      expect(verifiedInRepo.avatarBytes, equals(photoBytes));

      // Pump candidate discovery modal again to verify photo is displayed
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisorDiscoveryModal(
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              onSupervisorSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 3. Verify that an unverified draft photo is NOT exposed to candidate discovery
      final draftPhotoProfile = withPhotoProfile.copyWith(
        avatarBytes: Uint8List.fromList([0x01, 0x02]),
        verificationStatus: ProfileVerificationStatus.draft,
      );
      // Save draft without admin verification
      AcademicProfileRepository.saveProfile(draftPhotoProfile);
      final discoveryMasked = draftPhotoProfile.toCandidateDiscoveryView();
      expect(discoveryMasked.avatarBytes, isNull);
    });

    testWidgets('1.25x typography scale and narrow desktop (800x600) prevents RenderFlex overflow across audited views', (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final profile = AcademicProfileRepository.getProfile('ACAD-HAMZAH-IBRAHIM');

      // 1. AcademicProfileEditModal at 800x600 with 1.25x scale
      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: Scaffold(
            body: AcademicProfileEditModal(
              initialProfile: profile,
              onProfileSaved: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 2. AcademicProfileView at 800x600 with 1.25x scale
      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: const Scaffold(
            body: AcademicProfileView(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 3. CandidateSupervisorDiscoveryModal at 800x600 with 1.25x scale
      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: Scaffold(
            body: CandidateSupervisorDiscoveryModal(
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              onSupervisorSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 4. SupervisorDiscoveryModal at 800x600 with 1.25x scale
      await tester.pumpWidget(
        MaterialApp(
          builder: OrbitTheme.textScaleBuilder,
          home: Scaffold(
            body: SupervisorDiscoveryModal(
              onSupervisorSelected: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
