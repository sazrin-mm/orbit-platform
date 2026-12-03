import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/data/academic_directory_repository.dart';
import 'package:orbit_platform/features/candidate/views/widgets/supervisor_discovery_modal.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/views/academic_profile_verification_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/shell/orbit_sidebar.dart';

void main() {
  setUp(() {
    AcademicProfileRepository.resetForTesting();
    OrbitNotificationService.instance.resetForTesting();
    InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
  });

  tearDown(() {
    AcademicProfileRepository.resetForTesting();
    OrbitNotificationService.instance.resetForTesting();
    InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
  });

  group('Academic Profile Verification - Lifecycle & Repository Governance', () {
    test('Explicit verification lifecycle statuses are correctly defined', () {
      expect(ProfileVerificationStatus.draft.label, equals('Draft'));
      expect(ProfileVerificationStatus.submitted.label, equals('Submitted for Verification'));
      expect(ProfileVerificationStatus.returned.label, equals('Returned for Correction'));
      expect(ProfileVerificationStatus.verified.label, equals('Verified & Public'));
    });

    test('Academic draft saving remains strictly isolated from candidate discovery', () {
      final initialVerified = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');
      final initialAboutMe = initialVerified.aboutMe;
      final initialPhd = initialVerified.phdQualification?.summary;

      // Academic edits profile and saves as draft
      final draftProfile = initialVerified.copyWith(
        aboutMe: 'Updated Draft Biography: Pioneering modern TVET educational frameworks.',
        phdQualification: const AcademicQualification(
          level: 'PhD',
          degreeTitle: 'Doctor of Philosophy in Advanced Educational Research',
          fieldOfStudy: 'Educational Analytics & AI Pedagogy',
          awardingInstitution: 'Universiti Malaya (UM)',
          graduationYear: 2005,
          isVerified: false,
        ),
        verificationStatus: ProfileVerificationStatus.draft,
      );

      AcademicProfileRepository.saveProfile(draftProfile);

      // Working profile in repository reflects draft
      final workingProfile = AcademicProfileRepository.getProfile('supervisor_hamzah');
      expect(workingProfile.verificationStatus, equals(ProfileVerificationStatus.draft));
      expect(workingProfile.aboutMe, contains('Updated Draft Biography'));

      // Authoritative Candidate Discovery STILL returns initial verified data
      final candidateDiscovery = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');
      expect(candidateDiscovery.aboutMe, equals(initialAboutMe));
      expect(candidateDiscovery.aboutMe, isNot(contains('Updated Draft Biography')));
      expect(candidateDiscovery.phdQualification?.summary, equals(initialPhd));

      // Public staff directory also still returns initial verified data
      final staffDiscovery = AcademicDirectoryRepository.staffProfiles
          .firstWhere((p) => p.name.contains('Hamzah'));
      expect(staffDiscovery.professionalPitch, equals(initialAboutMe));
      expect(staffDiscovery.researchSummary, contains('transformative educational leadership'));
      expect(staffDiscovery.researchSummary, isNot(equals(staffDiscovery.professionalPitch)));
    });

    test('Submission for verification queues profile without altering candidate discovery', () {
      final initialVerified = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');

      final submittedProfile = initialVerified.copyWith(
        aboutMe: 'Submitted Profile: Focused on ODL higher education transformation.',
        profileVersion: 'v1.1',
        verificationStatus: ProfileVerificationStatus.submitted,
        submittedAt: DateTime(2026, 10, 9, 10, 0),
      );

      AcademicProfileRepository.saveProfile(submittedProfile);

      // Pending queue in repository sees Hamzah
      final pendingList = AcademicProfileRepository.getPendingSubmissions();
      expect(pendingList.any((p) => p.id == 'supervisor_hamzah'), isTrue);
      expect(AcademicProfileRepository.getPendingVerificationCount(), greaterThanOrEqualTo(1));

      // Candidate discovery STILL shows previous verified snapshot
      final candidateDiscovery = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');
      expect(candidateDiscovery.aboutMe, equals(initialVerified.aboutMe));
      expect(candidateDiscovery.aboutMe, isNot(contains('Submitted Profile')));
    });

    test('Approve & Publish promotes submitted snapshot and updates candidate discovery', () {
      final dummyPhotoBytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
      final initialVerified = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');

      // Academic prepares and submits updated profile
      final updatedDraft = initialVerified.copyWith(
        aboutMe: 'Approved Biography: Leading quantitative empirical modeling across ASEAN.',
        phdQualification: const AcademicQualification(
          level: 'PhD',
          degreeTitle: 'PhD in Educational Leadership & AI Modeling',
          fieldOfStudy: 'Educational Analytics',
          awardingInstitution: 'Universiti Malaya (UM)',
          graduationYear: 2005,
          isVerified: false, // Unverified until admin approval
        ),
        masterQualification: const AcademicQualification(
          level: 'Master',
          degreeTitle: 'M.Ed in Curriculum Transformation',
          fieldOfStudy: 'Pedagogy & Distance Learning',
          awardingInstitution: 'Universiti Kebangsaan Malaysia (UKM)',
          graduationYear: 1999,
          isVerified: false,
        ),
        affiliateInstitutionRecords: const [
          AffiliateInstitution(
            institutionName: 'UNESCO Institute for Information Technologies in Education',
            relationshipOrRole: 'Senior Advisory Consultant',
            periodOrYear: '2024–Present',
            isVerified: false,
          ),
        ],
        avatarBytes: dummyPhotoBytes,
        verificationStatus: ProfileVerificationStatus.submitted,
        profileVersion: 'v1.1',
        submittedAt: DateTime(2026, 10, 9, 9, 30),
      );

      AcademicProfileRepository.saveProfile(updatedDraft);

      // Verify before approval: candidate discovery unchanged
      var discBefore = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');
      expect(discBefore.aboutMe, equals(initialVerified.aboutMe));

      // OUMGC Manager reviews and approves
      AcademicProfileRepository.approveAndPublish(
        id: 'supervisor_hamzah',
        reviewerName: 'Prototype Manager',
        remarks: 'Approved academic credentials and accredited photo.',
      );

      // Authoritative Candidate Discovery now reflects approved version
      final discAfter = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');
      expect(discAfter.aboutMe, equals('Approved Biography: Leading quantitative empirical modeling across ASEAN.'));
      expect(discAfter.phdQualification?.degreeTitle, equals('PhD in Educational Leadership & AI Modeling'));
      expect(discAfter.masterQualification?.degreeTitle, equals('M.Ed in Curriculum Transformation'));
      expect(discAfter.avatarBytes, equals(dummyPhotoBytes));
      expect(discAfter.effectiveAffiliateInstitutions.any((a) => a.institutionName.contains('UNESCO')), isTrue);
      expect(discAfter.verificationStatus, equals(ProfileVerificationStatus.verified));

      // Staff directory reflects newly approved data
      final staffAfter = AcademicDirectoryRepository.staffProfiles
          .firstWhere((p) => p.name.contains('Hamzah'));
      expect(staffAfter.professionalPitch, equals('Approved Biography: Leading quantitative empirical modeling across ASEAN.'));
      expect(staffAfter.researchSummary, contains('transformative educational leadership'));
      expect(staffAfter.researchSummary, isNot(equals(staffAfter.professionalPitch)));
      expect(staffAfter.avatarBytes, equals(dummyPhotoBytes));

      // Audit trail and notification created
      final workingProfile = AcademicProfileRepository.getProfile('supervisor_hamzah');
      expect(workingProfile.auditTrail.any((a) => a.action.contains('Approved & Published')), isTrue);
      final notifs = OrbitNotificationService.instance.getNotifications('supervisor_hamzah');
      expect(notifs.any((n) => n.title.contains('Approved & Published')), isTrue);
    });

    test('Return for Correction keeps previous verified profile unchanged and records reason', () {
      final initialVerified = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');

      final submittedProfile = initialVerified.copyWith(
        aboutMe: 'Draft content with typo.',
        verificationStatus: ProfileVerificationStatus.submitted,
        profileVersion: 'v1.2',
        submittedAt: DateTime.now(),
      );
      AcademicProfileRepository.saveProfile(submittedProfile);

      // Admin returns for correction
      const returnReason = 'Please provide official English translation for Master qualification award.';
      AcademicProfileRepository.returnForCorrection(
        id: 'supervisor_hamzah',
        reviewerName: 'Prototype Manager',
        reason: returnReason,
      );

      // Verified candidate discovery is UNCHANGED
      final candidateDiscovery = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');
      expect(candidateDiscovery.aboutMe, equals(initialVerified.aboutMe));

      // Working profile reflects returned status and reason
      final workingProfile = AcademicProfileRepository.getProfile('supervisor_hamzah');
      expect(workingProfile.verificationStatus, equals(ProfileVerificationStatus.returned));
      expect(workingProfile.returnReason, equals(returnReason));
      expect(workingProfile.returnedBy, equals('Prototype Manager'));
      expect(workingProfile.auditTrail.any((a) => a.action.contains('Returned Profile for Correction')), isTrue);

      // Notification delivered to academic
      final notifs = OrbitNotificationService.instance.getNotifications('supervisor_hamzah');
      expect(notifs.any((n) => n.title.contains('Returned for Correction') && n.message.contains(returnReason)), isTrue);
    });

    test('Private field suppression is preserved in candidate discovery', () {
      final fullProfile = AcademicProfileRepository.getProfile('supervisor_hamzah');
      final publicView = fullProfile.toCandidateDiscoveryView();

      expect(publicView.icPassportNumber, isEmpty);
      expect(publicView.mobilePhone, isEmpty);
      expect(publicView.alternateEmail, isEmpty);
      expect(publicView.emergencyContactPhone, isEmpty);
      expect(publicView.emergencyContactName, isEmpty);
      expect(publicView.paymentAccount, isNull);
      expect(publicView.bankAccountHistory, isEmpty);
      expect(publicView.identityDocument, isNull);
      expect(publicView.isMasked, isTrue);
    });

    test('Canonical Hamzah identity and supervisory relationships are preserved', () {
      final profile = AcademicProfileRepository.getProfile('supervisor_hamzah');
      expect(profile.academicId, equals('ACAD-HAMZAH-IBRAHIM'));
      expect(profile.displayNameWithTitle, contains('Prof. Dr. Hamzah Ibrahim'));
      expect(profile.authenticPrimaryFaculty, equals('Faculty of Education'));

      // Check resolver and capacity limits
      expect(profile.maxDoctoralCapacity, equals(50));
      expect(profile.availableDoctoralCapacity, equals(46));
      expect(profile.currentSuperviseesCount, equals(4));
    });
  });

  group('Role Authority & Route Guards', () {
    test('canVerifyAcademicProfiles authority is strictly restricted to Managers and Verification Officers', () {
      // Prototype Manager
      expect(InstitutionConfig.managerProfile.canVerifyAcademicProfiles, isTrue);

      // Academics & Supervisors
      expect(InstitutionConfig.supervisorProfile.canVerifyAcademicProfiles, isFalse);
      expect(InstitutionConfig.coSupervisorProfile.canVerifyAcademicProfiles, isFalse);

      // Candidates
      expect(InstitutionConfig.candidateProfile.canVerifyAcademicProfiles, isFalse);
      expect(InstitutionConfig.thesisCandidateProfile.canVerifyAcademicProfiles, isFalse);
      expect(InstitutionConfig.preResearchCandidateProfile.canVerifyAcademicProfiles, isFalse);

      // Programme Directors
      expect(InstitutionConfig.pdHarvinderProfile.canVerifyAcademicProfiles, isFalse);
      expect(InstitutionConfig.pdProfile.canVerifyAcademicProfiles, isFalse);
      expect(InstitutionConfig.pdFbmProfile.canVerifyAcademicProfiles, isFalse);

      // General Officers without verification role
      expect(InstitutionConfig.officerAProfile.canVerifyAcademicProfiles, isFalse);
      expect(InstitutionConfig.officerBProfile.canVerifyAcademicProfiles, isFalse);
    });

    testWidgets('OrbitSidebar renders Academic Profile Verification only for managers', (tester) async {
      tester.view.physicalSize = const Size(1280, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // 1. As Candidate: Sidebar must NOT contain Academic Profile Verification
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateProfile);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitSidebar(
              selectedRoute: 'candidates',
              onRouteSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Academic Profile Verification'), findsNothing);

      // 2. As Supervisor (Hamzah): Sidebar must NOT contain Academic Profile Verification
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitSidebar(
              selectedRoute: 'supervision',
              onRouteSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Academic Profile Verification'), findsNothing);

      // 3. As Programme Director (Harvinder): Sidebar must NOT contain Academic Profile Verification
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitSidebar(
              selectedRoute: 'programme_director',
              onRouteSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Academic Profile Verification'), findsNothing);

      // 3b. As Prototype Officer B: Sidebar must NOT contain Academic Profile Verification
      InstitutionConfig.setActiveProfile(InstitutionConfig.officerBProfile);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitSidebar(
              selectedRoute: 'home',
              onRouteSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Academic Profile Verification'), findsNothing);
      expect(find.text('PGC / MJPAU'), findsOneWidget);

      // 4. As Prototype Manager: Sidebar MUST render Academic Profile Verification
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitSidebar(
              selectedRoute: 'home',
              onRouteSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Academic Profile Verification'), findsOneWidget);
    });

    testWidgets('Complete OrbitApp shell rendered persona selector, sidebar, and direct route access', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // 1. Starts complete OrbitApp shell
      await tester.pumpWidget(
        const OrbitApp(
          key: Key('orbit_app_rendered_shell_test'),
          initialRoute: 'home',
        ),
      );
      await tester.pumpAndSettle();

      // 2. Selects the actual Prototype Manager persona through the header persona selector
      final personaSelector = find.byTooltip('Switch User Role / Identity');
      expect(personaSelector, findsOneWidget);
      await tester.tap(personaSelector);
      await tester.pumpAndSettle();

      final managerMenuItem = find.text('Prototype Manager').last;
      await tester.tap(managerMenuItem);
      await tester.pumpAndSettle();

      // Ensure active identity is manager
      expect(InstitutionConfig.activeProfile.id, equals('manager'));
      expect(InstitutionConfig.activeProfile.canVerifyAcademicProfiles, isTrue);

      // 3. Asserts the rendered sidebar contains "Academic Profile Verification"
      final sidebarScrollable = find.descendant(
        of: find.byType(OrbitSidebar),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        find.text('Academic Profile Verification'),
        200.0,
        scrollable: sidebarScrollable,
      );
      expect(find.text('Academic Profile Verification'), findsOneWidget);

      // Clicking Academic Profile Verification opens the verification workspace
      await tester.tap(find.text('Academic Profile Verification'));
      await tester.pumpAndSettle();
      expect(find.byType(AcademicProfileVerificationView), findsOneWidget);

      // 4. Selects Prototype Officer B through persona selector
      await tester.tap(personaSelector);
      await tester.pumpAndSettle();

      final officerBMenuItem = find.text('Prototype Officer B').last;
      await tester.tap(officerBMenuItem);
      await tester.pumpAndSettle();

      // Ensure active identity is officer_b
      expect(InstitutionConfig.activeProfile.id, equals('officer_b'));
      expect(InstitutionConfig.activeProfile.canVerifyAcademicProfiles, isFalse);

      // 5. Asserts the rendered sidebar does not contain it
      await tester.scrollUntilVisible(
        find.text('PGC / MJPAU'),
        200.0,
        scrollable: sidebarScrollable,
      );
      expect(find.text('Academic Profile Verification'), findsNothing);
      expect(find.text('PGC / MJPAU'), findsOneWidget);

      // 6. Verifies direct route access for both personas:
      // Officer B attempt to access direct verification route is rejected
      await tester.binding.handlePushRoute('academic_profile_verification');
      await tester.pumpAndSettle();
      expect(find.byType(AcademicProfileVerificationView), findsNothing);

      // Switch back to Manager: direct route opens verification view
      await tester.tap(personaSelector);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prototype Manager').last);
      await tester.pumpAndSettle();

      await tester.binding.handlePushRoute('academic_profile_verification');
      await tester.pumpAndSettle();
      expect(find.byType(AcademicProfileVerificationView), findsOneWidget);
    });

    testWidgets('Route guard in OrbitApp blocks unauthorized personas from verification route', (tester) async {
      tester.view.physicalSize = const Size(2400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // 1. Try navigating to academic_profile_verification as Prototype Officer B
      InstitutionConfig.setActiveProfile(InstitutionConfig.officerBProfile);
      await tester.pumpWidget(
        const OrbitApp(
          key: Key('app_officer_b_guard_test'),
          initialRoute: 'academic_profile_verification',
        ),
      );
      await tester.pumpAndSettle();

      // Must be redirected away from verification screen to home
      expect(find.byType(AcademicProfileVerificationView), findsNothing);

      // 2. Try navigating to academic_profile_verification as Supervisor (Hamzah)
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);
      await tester.pumpWidget(
        const OrbitApp(
          key: Key('app_supervisor_guard_test'),
          initialRoute: 'academic_profile_verification',
        ),
      );
      await tester.pumpAndSettle();

      // Must be redirected away from verification screen
      expect(find.byType(AcademicProfileVerificationView), findsNothing);

      // 3. Now as Prototype Manager: direct route is allowed
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      await tester.pumpWidget(
        const OrbitApp(
          key: Key('app_manager_guard_test'),
          initialRoute: 'academic_profile_verification',
        ),
      );
      await tester.pumpAndSettle();

      // Manager successfully loads AcademicProfileVerificationView
      expect(find.byType(AcademicProfileVerificationView), findsOneWidget);
    });
  });

  group('Academic Profile Verification View UI & Dossier Flow', () {
    testWidgets('Admin view lists submitted profile, opens dossier, and approves', (tester) async {
      tester.view.physicalSize = const Size(1400, 950);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // 1. Stage Hamzah profile as submitted
      final initial = AcademicProfileRepository.getProfile('supervisor_hamzah');
      final submitted = initial.copyWith(
        aboutMe: 'Empirically tested pedagogy models for ODL learners.',
        profileVersion: 'v1.1',
        submittedAt: DateTime(2026, 10, 9, 11, 0),
        verificationStatus: ProfileVerificationStatus.submitted,
      );
      AcademicProfileRepository.saveProfile(submitted);

      // 2. Open Verification View as Manager
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      final vm = ApplicationsViewModel();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AcademicProfileVerificationView(
              viewModel: vm,
              onNavigateToRoute: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check pending list renders Hamzah
      expect(find.textContaining('Hamzah Ibrahim'), findsAtLeastNWidgets(1));
      expect(find.text('Canonical ID: ACAD-HAMZAH-IBRAHIM'), findsOneWidget);
      expect(find.text('Version: v1.1'), findsOneWidget);

      // Open dossier
      final reviewBtn = find.byKey(const Key('review_dossier_ACAD-HAMZAH-IBRAHIM'));
      expect(reviewBtn, findsOneWidget);
      await tester.tap(reviewBtn);
      await tester.pumpAndSettle();

      // Dossier modal is open
      expect(find.text('ACADEMIC PROFILE VERIFICATION DOSSIER'), findsOneWidget);
      expect(find.text('Review Submitted Profile'), findsOneWidget);
      expect(find.text('Compare with Previous Verified Version'), findsOneWidget);

      // Check comparison tab
      await tester.tap(find.text('Compare with Previous Verified Version'));
      await tester.pumpAndSettle();
      expect(find.text('PROFILE PHOTO'), findsOneWidget);
      expect(find.text('ABOUT ME / PROFESSIONAL PROFILE'), findsOneWidget);

      // Switch back and click Approve & Publish
      final reviewTab = find.text('Review Submitted Profile');
      await tester.tap(reviewTab);
      await tester.pumpAndSettle();

      final approveBtn = find.byKey(const Key('approve_and_publish_btn'));
      expect(approveBtn, findsOneWidget);
      await tester.tap(approveBtn);
      await tester.pumpAndSettle();

      // Modal closed, verification status updated
      final verifiedProfile = AcademicProfileRepository.getVerifiedProfile('supervisor_hamzah');
      expect(verifiedProfile.aboutMe, equals('Empirically tested pedagogy models for ODL learners.'));
      expect(verifiedProfile.verificationStatus, equals(ProfileVerificationStatus.verified));
    });

    testWidgets('Candidate supervisor discovery modal displays newly approved About Me, qualifications, affiliates, photo', (tester) async {
      tester.view.physicalSize = const Size(1400, 950);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Valid 1x1 transparent PNG bytes for test environment
      final validPngBytes = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
        0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
        0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
        0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
        0x42, 0x60, 0x82,
      ]);

      // Approve profile with new credentials
      final approved = AcademicProfileRepository.getProfile('supervisor_hamzah').copyWith(
        aboutMe: 'Newly Approved Biography for Candidate UAT.',
        phdQualification: const AcademicQualification(
          level: 'PhD',
          degreeTitle: 'PhD in Educational Sciences & Pedagogy',
          fieldOfStudy: 'Educational Analytics',
          awardingInstitution: 'Universiti Malaya (UM)',
          graduationYear: 2004,
          isVerified: true,
        ),
        affiliateInstitutionRecords: const [
          AffiliateInstitution(
            institutionName: 'Commonwealth Education Council',
            relationshipOrRole: 'Fellow',
            isVerified: true,
          ),
        ],
        avatarBytes: validPngBytes,
        verificationStatus: ProfileVerificationStatus.verified,
      );
      AcademicProfileRepository.saveProfile(approved);

      // As Candidate, open Supervisor Discovery Modal
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateProfile);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorDiscoveryModal(
              targetRole: 'Main Supervisor',
              onSupervisorSelected: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select Hamzah
      final hamzahCard = find.textContaining('Prof. Dr. Hamzah Ibrahim').first;
      expect(hamzahCard, findsOneWidget);
      await tester.tap(hamzahCard);
      await tester.pumpAndSettle();

      // Verify newly approved details appear
      expect(find.textContaining('Newly Approved Biography for Candidate UAT.'), findsAtLeastNWidgets(1));
      expect(find.textContaining('PhD in Educational Sciences & Pedagogy'), findsAtLeastNWidgets(1));
      expect(find.textContaining('Commonwealth Education Council'), findsOneWidget);

      // Verify private fields remain hidden
      expect(find.textContaining('710412-10-5431'), findsNothing); // IC
      expect(find.textContaining('+60 12-345 6789'), findsNothing); // Personal mobile
      expect(find.textContaining('Sarah binti Ahmad'), findsNothing); // Emergency contact
      expect(find.textContaining('hamzah.ibrahim.personal@gmail.com'), findsNothing); // Personal email
      expect(find.textContaining('Maybank'), findsNothing); // Banking info
    });
  });
}
