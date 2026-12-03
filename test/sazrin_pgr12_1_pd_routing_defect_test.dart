import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/programme_director/views/programme_director_action_view.dart';
import 'package:orbit_platform/features/programme_director/views/widgets/pd_review_modal.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/shared/widgets/orbit_notification_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    OrbitNotificationService.instance.resetForTesting();
    MockGovernanceRepository.clearMemoryCache();
    ProposalPayloadRepository.clearSession();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.pdNusrahProfile;
  });

  group('Dr. Nusrah Programme Director Routing Defect Tests', () {
    const candidateId = 'CGS-2026-PROP';
    const applicationId = 'APP-2026-SAZRIN-PGR12-1';
    const candidateName = 'Sazrin bin Mohd';

    // -------------------------------------------------------------------------
    // TEST 1: Dr. Nusrah Pending My Decision changes from 0 to 1
    // -------------------------------------------------------------------------
    test('1. Dr. Nusrah Pending My Decision is 1 when case is in facultyReview awaiting PD', () {
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == applicationId);

      expect(app.stage, equals(ApplicationStage.facultyReview));
      expect(app.waitingWith, equals(WaitingWithParty.programmeDirector));

      final pendingActions = vm.getPendingPdActions(
        const ['Doctor of Business Administration (DBA)'],
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );

      expect(pendingActions.length, equals(1));
      expect(pendingActions.first.id, equals(applicationId));

      // Endorsing transitions case to oumgcVerification, reducing pending count to 0
      final success = vm.endorseByProgrammeDirector(
        applicationId,
        endorserName: 'Dr. Nusrah binti Samat',
        comments: 'Endorsed for OUMGC verification.',
      );
      expect(success, isTrue);

      final updatedPending = vm.getPendingPdActions(
        const ['Doctor of Business Administration (DBA)'],
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );
      expect(updatedPending.length, equals(0));
    });

    // -------------------------------------------------------------------------
    // TEST 2: Sazrin appears in the PD Pending Decision list
    // -------------------------------------------------------------------------
    test('2. Sazrin appears in the PD Pending Decision list', () {
      final vm = ApplicationsViewModel();
      final pendingActions = vm.getPendingPdActions(
        const ['Doctor of Business Administration (DBA)'],
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );

      expect(pendingActions.any((a) => a.id == applicationId), isTrue);
      final sazrin = pendingActions.firstWhere((a) => a.id == applicationId);
      expect(sazrin.candidateName, equals(candidateName));
      expect(sazrin.candidateId, equals(candidateId));
      expect(sazrin.applicationType, equals(ApplicationType.pgr12_1ProposalDefence));
      expect(sazrin.stage, equals(ApplicationStage.facultyReview));
      expect(sazrin.waitingWith, equals(WaitingWithParty.programmeDirector));
      expect(sazrin.ownership.primaryOwner, contains('Dr. Nusrah'));
    });

    // -------------------------------------------------------------------------
    // TEST 3: The notification recipient is ACAD-NUSRAH-SAMAT
    // -------------------------------------------------------------------------
    test('3. The notification recipient is ACAD-NUSRAH-SAMAT with valid deep link', () {
      final notifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(notifs.isNotEmpty, isTrue);

      final sazrinNotif = notifs.firstWhere(
        (n) => n.targetEntityId == applicationId || n.message.contains('Sazrin'),
      );

      expect(sazrinNotif.personaId, equals('ACAD-NUSRAH-SAMAT'));
      expect(sazrinNotif.targetEntityId, equals(applicationId));
      expect(sazrinNotif.destinationRoute, equals('programme_director'));
      expect(sazrinNotif.subTab, equals('pending'));
      expect(sazrinNotif.effectiveDestination, equals('programme_director?tab=pending&app=$applicationId'));
    });

    // -------------------------------------------------------------------------
    // TEST 4: Clicking the notification opens APP-2026-SAZRIN-PGR12-1 directly
    // -------------------------------------------------------------------------
    testWidgets('4. Clicking the notification opens APP-2026-SAZRIN-PGR12-1 directly without manual navigation', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      String? navigatedRoute;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    OrbitNotificationPanel.show(
                      context,
                      activeProfile: InstitutionConfig.pdNusrahProfile,
                      onNavigateToRoute: (route) {
                        navigatedRoute = route;
                      },
                    );
                  },
                  child: const Text('Open Notifications'),
                );
              },
            ),
          ),
        ),
      );

      // Open notification panel
      await tester.tap(find.text('Open Notifications'));
      await tester.pumpAndSettle();

      // Find Dr. Nusrah's notification for Sazrin
      final tileFinder = find.textContaining('DBA Proposal Defence Readiness Endorsement Required');
      expect(tileFinder, findsOneWidget);

      // Tap the notification
      await tester.tap(tileFinder);
      await tester.pumpAndSettle();

      // Verify the deterministic deep link
      expect(navigatedRoute, equals('programme_director?tab=pending&app=APP-2026-SAZRIN-PGR12-1'));

      // Now verify that mounting ProgrammeDirectorActionView with this deep link directly opens the review modal
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProgrammeDirectorActionView(
              viewModel: vm,
              initialTab: 'pending',
              initialApplicationId: applicationId,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // PdReviewModal is displayed directly without manual clicks
      expect(find.byType(PdReviewModal), findsOneWidget);
      expect(find.textContaining('Sazrin bin Mohd'), findsWidgets);
      expect(find.textContaining('CGS-2026-PROP'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // TEST 5: The opened form is PGR12-1, not PGR12-2
    // -------------------------------------------------------------------------
    testWidgets('5. The opened form is PGR12-1, not PGR12-2', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == applicationId);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PdReviewModal(
              viewModel: vm,
              applicationCase: app,
              programmeDirectorName: 'Dr. Nusrah binti Samat',
              programmeDirectorProgramme: 'Doctor of Business Administration (DBA)',
              authorizedProgrammes: const ['Doctor of Business Administration'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('PGR12-1'), findsWidgets);
      expect(find.textContaining('Proposal Defence'), findsWidgets);
      expect(find.textContaining('PGR12-2 ·'), findsNothing);
      expect(find.textContaining('PGR12-2 Viva'), findsNothing);
      expect(find.textContaining('Viva Voce Examination'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // TEST 6: The case is excluded from the PGR12-2 queue
    // -------------------------------------------------------------------------
    testWidgets('6. The case is excluded from the PGR12-2 queue', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();

      // Ensure no PGR12-2 list in ViewModel contains Sazrin
      final pgr12_2Apps = vm.applications.where((a) => a.applicationType == ApplicationType.pgr12_2VivaVoce).toList();
      expect(pgr12_2Apps.any((a) => a.id == applicationId || a.candidateId == candidateId), isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProgrammeDirectorActionView(
              viewModel: vm,
              initialTab: 'pgr12_2',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sazrin must not be present in the PGR12-2 tab
      expect(find.text('Sazrin bin Mohd (CGS-2026-PROP) · Doctor of Business Administration (DBA)'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // TEST 7: Exactly one notification and one active PGR12-1 record exist
    // -------------------------------------------------------------------------
    test('7. Exactly one notification and one active PGR12-1 record exist', () {
      final vm = ApplicationsViewModel();

      // 1. Exactly one active Sazrin PGR12-1 application
      final matchingCases = vm.applications.where(
        (a) =>
            (a.id == applicationId || a.candidateId == candidateId) &&
            a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
            !a.isReturnedResubmission,
      ).toList();
      expect(matchingCases.length, equals(1));
      expect(matchingCases.first.id, equals(applicationId));

      // 2. Exactly one notification for Dr. Nusrah regarding Sazrin
      final notifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      final sazrinNotifs = notifs.where(
        (n) => n.targetEntityId == applicationId || n.message.contains('Sazrin'),
      ).toList();
      expect(sazrinNotifs.length, equals(1));
    });

    // -------------------------------------------------------------------------
    // TEST 8: The proposal attachment and assessor nominees remain unchanged
    // -------------------------------------------------------------------------
    test('8. The proposal attachment and assessor nominees remain unchanged', () {
      final vm = ApplicationsViewModel();
      final app = vm.applications.firstWhere((a) => a.id == applicationId);

      // Proposal document preserved
      expect(app.documents.any((d) => d.name.toLowerCase().contains('proposal')), isTrue);
      final doc = app.documents.firstWhere((d) => d.name.toLowerCase().contains('proposal'));
      expect(doc.name, equals('Proposal for PD_Sazrin Bin Mohd.pdf'));

      // Assessor nominees preserved
      expect(app.nominees.length, greaterThanOrEqualTo(2));
      expect(app.nominees.any((n) => n.name.contains('Kenneth Tan')), isTrue);
      expect(app.nominees.any((n) => n.name.contains('Zabeda')), isTrue);

      final kenneth = app.nominees.firstWhere((n) => n.name.contains('Kenneth Tan'));
      expect(kenneth.role, equals('External Assessor'));
      expect(kenneth.institution, equals('Universiti Malaya'));
      expect(kenneth.isExternal, isTrue);

      final zabeda = app.nominees.firstWhere((n) => n.name.contains('Zabeda'));
      expect(zabeda.role, equals('External Assessor'));
      expect(zabeda.institution, equals('International Islamic University Malaysia'));
      expect(zabeda.isExternal, isTrue);
    });
  });
}
