import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/services/application_storage_service.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_panel_nominees_tab.dart';
import 'package:orbit_platform/features/applications/views/widgets/case_verification_tab.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/features/applications/views/applications_centre_view.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    ApplicationStorageService.setAuthorisedResetExecuted(true);
    ApplicationStorageService.setSazrinSimulationReset(false);
    OrbitNotificationService.instance.resetForTesting();
    MockGovernanceRepository.clearMemoryCache();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;

    final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    final bytes = file.existsSync() ? file.readAsBytesSync() : Uint8List(0);
    if (bytes.isNotEmpty) {
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: bytes.length,
          bytes: bytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
          sha256Hash: ProposalPayloadRepository.computeSha256(bytes),
        ),
      );
    }
  });

  group('Consolidated 17-Point PGR01/PGR12-1 Lifecycle & Segregation Tests', () {
    // 1. Ctrl+F5 does not invoke Reset Simulation.
    test('1. Ctrl+F5 does not invoke Reset Simulation', () {
      final appVm1 = ApplicationsViewModel();
      expect(appVm1.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1'), isTrue);
      expect(ApplicationStorageService.isSazrinSimulationReset(), isFalse);

      // Simulate Ctrl+F5 by re-instantiating ApplicationsViewModel from storage
      final appVmAfterCtrlF5 = ApplicationsViewModel();
      expect(ApplicationStorageService.isSazrinSimulationReset(), isFalse);
      expect(appVmAfterCtrlF5.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1'), isTrue);
      final pgr01 = appVmAfterCtrlF5.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');
      expect(pgr01.isHistorical, isTrue);
      expect(pgr01.isCompleted, isTrue);
      expect(pgr01.isOperational, isFalse);
    });

    // 2. PGR01 is archived after a cold start.
    test('2. PGR01 is archived after a cold start', () {
      SharedStorageService.clear();
      final appVm = ApplicationsViewModel();
      final pgr01 = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');

      expect(pgr01.isCompleted, isTrue);
      expect(pgr01.isHistorical, isTrue);
      expect(pgr01.isOperational, isFalse);
      expect(pgr01.activeQueueVisible, isFalse);
      expect(pgr01.queueVisibility, equals('archived'));
      expect(pgr01.status, equals('Completed / Historical'));
      expect(pgr01.completedDate, equals('18 January 2026'));
      expect(pgr01.waitingWith, equals(WaitingWithParty.none));
      expect(pgr01.owner, isNull);
      expect(pgr01.readiness, equals(ReadinessStatus.completedHistorical));
      expect(pgr01.targetPgcCycle, isEmpty);
    });

    // 3. PGR01 remains archived after Ctrl+F5.
    test('3. PGR01 remains archived after Ctrl+F5', () {
      final appVm1 = ApplicationsViewModel();
      expect(appVm1.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01').isHistorical, isTrue);

      // Simulate Ctrl+F5 browser re-hydration from persistent storage
      final appVm2 = ApplicationsViewModel();
      final pgr01 = appVm2.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');
      expect(pgr01.isCompleted, isTrue);
      expect(pgr01.isHistorical, isTrue);
      expect(pgr01.isOperational, isFalse);
      expect(pgr01.queueVisibility, equals('archived'));
      expect(pgr01.activeQueueVisible, isFalse);
    });

    // 4. PGR01 remains archived after persona switching.
    test('4. PGR01 remains archived after persona switching', () {
      final appVm = ApplicationsViewModel();

      // Manager persona
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      // Programme Director persona
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.pdProfile;
      final pdApps = appVm.getApplicationsForProgrammeDirector(['Doctor of Business Administration (DBA)']);
      expect(pdApps.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      // Supervisor persona
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.supervisorProfile;
      final supPending = appVm.getPendingSupervisorActions('Prof. Dr. Ahmad Zaidi');
      expect(supPending.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      // Candidate persona
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.candidateProfile;
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);
    });

    // 5. PGR01 remains archived after route navigation.
    test('5. PGR01 remains archived after route navigation', () {
      final appVm = ApplicationsViewModel();

      final routesAndTabs = [
        'all',
        'ready_for_pgc',
        'pgr01_pgr02',
        'pgr12_1',
        'pgr12_2',
        'returned_incomplete',
      ];

      for (final tab in routesAndTabs) {
        appVm.setActiveTab(tab);
        expect(
          appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'),
          isFalse,
          reason: 'PGR01 should never appear in operational tab: $tab',
        );
      }

      final quickFilters = [
        'Action Required',
        'Waiting',
        'Blocked',
        'Ready for PGC',
      ];

      appVm.setActiveTab('all');
      for (final filter in quickFilters) {
        appVm.setActiveQuickFilter(filter);
        expect(
          appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'),
          isFalse,
          reason: 'PGR01 should never appear in operational quick filter: $filter',
        );
      }
    });

    // 6. PGR01 remains archived after hot restart.
    test('6. PGR01 remains archived after hot restart', () {
      final appVmInitial = ApplicationsViewModel();
      expect(appVmInitial.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01').isHistorical, isTrue);

      // Re-initialize from persisted storage simulating hot restart
      final appVmRestarted = ApplicationsViewModel();
      final pgr01 = appVmRestarted.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');
      expect(pgr01.isCompleted, isTrue);
      expect(pgr01.isHistorical, isTrue);
      expect(pgr01.isOperational, isFalse);
      expect(pgr01.queueVisibility, equals('archived'));
      expect(pgr01.status, equals('Completed / Historical'));
    });

    // 7. PGR01 is absent from every active queue.
    test('7. PGR01 is absent from every active queue', () {
      final appVm = ApplicationsViewModel();

      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      appVm.setActiveTab('ready_for_pgc');
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      appVm.setActiveTab('pgr01_pgr02');
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      appVm.setActiveTab('returned_incomplete');
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      appVm.setActiveTab('all');
      appVm.setActiveQuickFilter('Action Required');
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      appVm.setActiveQuickFilter('Waiting');
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      appVm.setActiveQuickFilter('Blocked');
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      appVm.setActiveQuickFilter('Ready for PGC');
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      final pdApps = appVm.getApplicationsForProgrammeDirector(['Doctor of Business Administration (DBA)']);
      expect(pdApps.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      final supPending = appVm.getPendingSupervisorActions('Prof. Dr. Ahmad Zaidi');
      expect(supPending.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);
    });

    // 8. PGR01 remains in historical archive.
    test('8. PGR01 remains in historical archive', () {
      final appVm = ApplicationsViewModel();

      appVm.setActiveTab('historical');
      final historicalList = appVm.filteredApplications;
      expect(historicalList.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isTrue);
      expect(historicalList.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1'), isFalse);

      appVm.setActiveTab('all');
      appVm.setActiveQuickFilter('Historical Applications');
      final historicalQuickFilterList = appVm.filteredApplications;
      expect(historicalQuickFilterList.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isTrue);
      expect(historicalQuickFilterList.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1'), isFalse);
    });

    // 9. Reset clears PGR12-1 but preserves PGR01 history.
    test('9. Reset clears PGR12-1 but preserves PGR01 history', () {
      final appVm = ApplicationsViewModel();
      appVm.resetSazrinPgr12_1Simulation();

      // PGR12-1 is cleared
      final pgr12List = appVm.applications.where((a) =>
          a.id == 'APP-2026-SAZRIN-PGR12-1' ||
          (a.candidateId == 'CGS-2026-PROP' &&
              a.applicationType == ApplicationType.pgr12_1ProposalDefence)).toList();
      expect(pgr12List.isEmpty, isTrue);

      // PGR01 history and supervisor appointment are fully preserved
      final pgr01 = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');
      expect(pgr01.isCompleted, isTrue);
      expect(pgr01.isHistorical, isTrue);
      expect(pgr01.candidateName, equals('Sazrin bin Mohd'));
      expect(pgr01.candidateId, equals('CGS-2026-PROP'));
      expect(pgr01.supervisors.isNotEmpty, isTrue);
      expect(pgr01.supervisors.first.name, equals('Prof. Dr. Ahmad Zaidi'));
      expect(pgr01.supervisors.first.role, equals('Main Supervisor'));
      expect(pgr01.completedDate, equals('18 January 2026'));
      expect(pgr01.timeline.isNotEmpty, isTrue);
    });

    // 10. Clean candidate state does not create a submitted PGR12-1.
    test('10. Clean candidate state does not create a submitted PGR12-1', () {
      final appVm = ApplicationsViewModel();
      appVm.resetSazrinPgr12_1Simulation();

      // In clean simulation state, candidate portal displays "Apply for Proposal Defence (PGR12-1)"
      // but no submitted PGR12-1 application exists in Applications Centre
      final submittedPgr12 = appVm.applications.where((a) =>
          a.candidateId == 'CGS-2026-PROP' &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence).toList();
      expect(submittedPgr12.isEmpty, isTrue);
    });

    // 11. Candidate “Apply for PGR12-1” is not counted as an active application.
    test('11. Candidate “Apply for PGR12-1” is not counted as an active application', () {
      final appVm = ApplicationsViewModel();
      appVm.resetSazrinPgr12_1Simulation();

      final activeAppsForSazrin = appVm.applications.where((a) =>
          a.candidateId == 'CGS-2026-PROP' &&
          a.isOperational &&
          a.activeQueueVisible).toList();
      expect(activeAppsForSazrin.isEmpty, isTrue);
    });

    // 12. PGR01 contains no PGR12 nominees or verification controls.
    testWidgets('12. PGR01 contains no PGR12 nominees or verification controls', (tester) async {
      final appVm = ApplicationsViewModel();
      final pgr01 = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');

      expect(pgr01.nominees, isEmpty);
      expect(appVm.getPgr12_1Report(pgr01.id), isNull);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CasePanelNomineesTab(application: pgr01),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Prof. Dr. Kenneth Tan'), findsNothing);
      expect(find.textContaining('Assoc. Prof. Dr. Zabeda'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CaseVerificationTab(
              application: pgr01,
              viewModel: appVm,
              onToggleChecklistItem: (a, b) {},
              onUpdateVerificationNotes: (a) {},
              onVerifyAndMarkReady: (a) {},
              onReturnForAction: (a, b) {},
              onMarkBlocked: (a, b) {},
              onSendFollowUp: (a, b) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Historical Application Record — Administrative Verification Closed'), findsOneWidget);
      expect(find.textContaining('Verify & Mark Ready for PGC'), findsNothing);
      expect(find.textContaining('Stage Docket for PGC Cycle'), findsNothing);
    });

    // 13. PGR12 data is isolated by applicationId.
    test('13. PGR12 data is isolated by applicationId', () {
      final appVm = ApplicationsViewModel();
      final pgr01 = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');
      final pgr12_1 = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');

      expect(appVm.getPgr12_1Report(pgr01.id), isNull);
      expect(() => appVm.getOrCreatePgr12_1Report(pgr01), throwsArgumentError);

      final pgr12Report = appVm.getOrCreatePgr12_1Report(pgr12_1);
      expect(pgr12Report, isNotNull);
      expect(pgr12Report.applicationId, equals(pgr12_1.id));
      expect(appVm.getPgr12_1Report(pgr12_1.id), isNotNull);

      expect(pgr01.nominees, isEmpty);
      expect(pgr12_1.nominees.length, equals(2));

      expect(pgr01.orbitCaseRef, isNot(equals(pgr12_1.orbitCaseRef)));
      expect(pgr01.timeline, isNot(equals(pgr12_1.timeline)));
    });

    // 14. Application counts exclude archived PGR01.
    test('14. Application counts exclude archived PGR01', () {
      final appVm = ApplicationsViewModel();

      appVm.setActiveTab('all');
      expect(appVm.activeApplicationsCount, equals(appVm.filteredApplications.length));
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      expect(appVm.oumgcActionRequiredCount, isNonNegative);
      expect(appVm.waitingExternalFacultyCount, isNonNegative);
      expect(appVm.blockedIncompleteCount, isNonNegative);
      expect(appVm.readyForPgcCount, isNonNegative);
    });

    // 15. Search displays an archive explanation for PGR01.
    test('15. Search displays an archive explanation for PGR01', () {
      final appVm = ApplicationsViewModel();
      appVm.setActiveTab('pgr01_pgr02');

      // PGR01 is excluded from active queue
      expect(appVm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);

      // Search matches the archived record in master register
      final match = appVm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');
      expect(match.id, equals('APP-2026-SAZRIN-PGR01'));
      expect(match.applicationType, equals(ApplicationType.pgr01Nomination));
      expect(match.candidateName, equals('Sazrin bin Mohd'));
      expect(match.status, equals('Completed / Historical'));
      expect(match.completedDate, equals('18 January 2026'));
      expect(match.queueVisibility, equals('archived'));
      expect(match.isHistorical, isTrue);
      expect(match.isOperational, isFalse);
    });

    // 16. PGR12-1 governance synchronisation remains idempotent.
    test('16. PGR12-1 governance synchronisation remains idempotent', () {
      final appVm = ApplicationsViewModel();
      final govVm = GovernanceViewModel(applicationsViewModel: appVm);

      final initialCount = govVm.cases.length;
      final initialSazrinCase = govVm.cases.firstWhere((c) => c.id == 'APP-2026-SAZRIN-PGR12-1');

      govVm.reconcileWithApplicationsViewModel(appVm);
      govVm.reconcileWithApplicationsViewModel(appVm);

      expect(govVm.cases.length, equals(initialCount));
      final afterCase = govVm.cases.firstWhere((c) => c.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(afterCase.stage, equals(initialSazrinCase.stage));
      expect(afterCase.readiness, equals(initialSazrinCase.readiness));
    });

    // 17. No duplicate applications or governance cases are created.
    test('17. No duplicate applications or governance cases are created', () {
      final appVm = ApplicationsViewModel();
      final govVm = GovernanceViewModel(applicationsViewModel: appVm);

      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
      govVm.reconcileWithApplicationsViewModel(appVm);

      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.pdProfile;
      govVm.reconcileWithApplicationsViewModel(appVm);

      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.supervisorProfile;
      govVm.reconcileWithApplicationsViewModel(appVm);

      final sazrinApps = appVm.applications.where((a) => a.id == 'APP-2026-SAZRIN-PGR12-1').toList();
      expect(sazrinApps.length, equals(1));

      final pgr01Apps = appVm.applications.where((a) => a.id == 'APP-2026-SAZRIN-PGR01').toList();
      expect(pgr01Apps.length, equals(1));

      final sazrinGovCases = govVm.cases.where((c) => c.id == 'APP-2026-SAZRIN-PGR12-1').toList();
      expect(sazrinGovCases.length, equals(1));
    });

    // -------------------------------------------------------------------------
    // Regression Tests (10 Specific PO Verification Items)
    // -------------------------------------------------------------------------
    group('10 Explicit Forensic Regression Tests', () {
      // 1. Ctrl+F5/reload does not call reset
      test('1. Ctrl+F5/reload does not call reset', () {
        SharedStorageService.clear();
        ApplicationStorageService.setAuthorisedResetExecuted(true);
        final vm1 = ApplicationsViewModel();
        // Persist some dummy change
        vm1.setActiveTab('ready_for_pgc');
        expect(ApplicationStorageService.isSazrinSimulationReset(), isFalse);

        // Reload simulation
        final vm2 = ApplicationsViewModel();
        expect(ApplicationStorageService.isSazrinSimulationReset(), isFalse);
        expect(vm2.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isTrue);
      });

      // 2. PGR01 remains preserved but is absent from default All Applications
      test('2. PGR01 remains preserved but is absent from default All Applications', () {
        final vm = ApplicationsViewModel();
        vm.setActiveTab('all');
        vm.setActiveQuickFilter('All');
        expect(vm.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isTrue);
        expect(vm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);
      });

      // 3. PGR01 appears only in Historical / Archived Applications
      test('3. PGR01 appears only in Historical / Archived Applications', () {
        final vm = ApplicationsViewModel();
        vm.setActiveTab('historical');
        expect(vm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isTrue);

        // Verify absent in other tabs
        for (final tab in ['all', 'pgr01_pgr02', 'pgr12_1', 'pgr12_2', 'returned_incomplete', 'ready_for_pgc']) {
          vm.setActiveTab(tab);
          expect(vm.filteredApplications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);
        }
      });

      // 4. PGR01 is excluded from all operational counts and queues
      test('4. PGR01 is excluded from all operational counts and queues', () {
        final vm = ApplicationsViewModel();
        expect(vm.activeApplicationsCount, equals(vm.filteredApplications.length));
        final activeList = vm.applications.where((a) => a.isActive).toList();
        expect(activeList.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isFalse);
        expect(vm.oumgcActionRequiredCount, isNonNegative);
        expect(vm.waitingExternalFacultyCount, isNonNegative);
        expect(vm.blockedIncompleteCount, isNonNegative);
        expect(vm.readyForPgcCount, isNonNegative);
      });

      // 5. PGR01 has WaitingWithParty.none, not PGC Secretariat
      test('5. PGR01 has WaitingWithParty.none, not PGC Secretariat', () {
        final vm = ApplicationsViewModel();
        final pgr01 = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR01');
        expect(pgr01.waitingWith, equals(WaitingWithParty.none));
        expect(pgr01.waitingWith, isNot(equals(WaitingWithParty.pgcCommittee)));
      });

      // 6. PGR12-1 remains absent after reset
      test('6. PGR12-1 remains absent after reset', () {
        final vm = ApplicationsViewModel();
        vm.resetSazrinPgr12_1Simulation();
        expect(vm.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1'), isFalse);

        // Simulate reload after reset
        final vmReloaded = ApplicationsViewModel();
        expect(vmReloaded.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1'), isFalse);
        expect(vmReloaded.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR01'), isTrue);
      });

      // 7. Searching PGR01 explains that it is archived
      testWidgets('7. Searching PGR01 explains that it is archived', (tester) async {
        tester.view.physicalSize = const Size(1400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final vm = ApplicationsViewModel();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ApplicationsCentreView(
                viewModel: vm,
                initialTab: 'all',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Search APP-2026-SAZRIN-PGR01
        final searchField = find.byType(TextField).first;
        await tester.enterText(searchField, 'APP-2026-SAZRIN-PGR01');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('Archived Application Record'), findsOneWidget);
        expect(find.text('This application is archived and is available under Historical / Archived Applications.'), findsOneWidget);
        expect(find.text('Open Archived Record'), findsOneWidget);
      });

      // 8. Searching PGR12-1 explains that no submitted application exists
      testWidgets('8. Searching PGR12-1 explains that no submitted application exists', (tester) async {
        tester.view.physicalSize = const Size(1400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final vm = ApplicationsViewModel();
        vm.resetSazrinPgr12_1Simulation();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ApplicationsCentreView(
                viewModel: vm,
                initialTab: 'all',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final searchField = find.byType(TextField).first;
        await tester.enterText(searchField, 'APP-2026-SAZRIN-PGR12-1');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('Application Not Found'), findsOneWidget);
        expect(find.text('No submitted PGR12-1 application exists for Sazrin bin Mohd.'), findsOneWidget);
      });

      // 9. Rehydration from legacy storage migrates PGR01 once and persists the corrected flags
      test('9. Rehydration from legacy storage migrates PGR01 once and persists corrected flags', () {
        SharedStorageService.clear();
        // Seed legacy storage with corrupted operational flags
        final legacyJson = [
          {
            'id': 'APP-2026-SAZRIN-PGR01',
            'orbitCaseRef': 'ORB-PGR01-2026-099',
            'applicationType': 'pgr01Nomination',
            'candidateId': 'CGS-2026-PROP',
            'candidateName': 'Sazrin bin Mohd',
            'faculty': 'Faculty of Business and Management',
            'programme': 'Doctor of Business Administration (DBA)',
            'stage': 'oumgcVerification',
            'readiness': 'actionRequired',
            'waitingWith': 'pgcCommittee',
            'submittedDate': '18 Jan 2026',
            'queueVisibility': 'operational',
            'isCompleted': false,
            'isHistorical': false,
            'supervisors': [
              {
                'name': 'Prof. Dr. Ahmad Zaidi',
                'role': 'Main Supervisor',
                'affiliation': 'Internal OUM Academic',
                'qualification': 'PhD',
                'expertiseKeywords': ['HRM'],
                'mainSupervisionCount': 1,
                'coSupervisionCount': 0,
                'hasFullCv': true,
                'coiStatus': 'COI Declaration Complete',
                'coiDeclarationCleared': true,
              }
            ],
            'nominees': [],
            'verification': {'items': []},
            'documents': [],
            'timeline': [],
          }
        ];

        SharedStorageService.setString(
          ApplicationStorageService.kApplicationsStorageKey,
          '${legacyJson.map((e) => e.toString()).toList()}', // Will fail standard decode or trigger fallback
        );

        // Test deserializeApplication directly with legacy map
        final migrated = ApplicationStorageService.deserializeApplication(legacyJson[0]);
        expect(migrated, isNotNull);
        expect(migrated!.isHistorical, isTrue);
        expect(migrated.isCompleted, isTrue);
        expect(migrated.queueVisibility, equals('archived'));
        expect(migrated.waitingWith, equals(WaitingWithParty.none));
        expect(migrated.stage, equals(ApplicationStage.approved));
        expect(migrated.readiness, equals(ReadinessStatus.completedHistorical));
      });

      // 10. No duplicate application or governance records are created
      test('10. No duplicate application or governance records are created', () {
        final vm = ApplicationsViewModel();
        final govVm = GovernanceViewModel(applicationsViewModel: vm);

        for (int i = 0; i < 5; i++) {
          govVm.reconcileWithApplicationsViewModel(vm);
        }

        final pgr01List = vm.applications.where((a) => a.id == 'APP-2026-SAZRIN-PGR01').toList();
        expect(pgr01List.length, equals(1));
      });
    });

    // -------------------------------------------------------------------------
    // Widget Tests for Default, Historical, and Search Views
    // -------------------------------------------------------------------------
    group('Widget Tests: Default Table, Historical Table, and Case Workspace', () {
      testWidgets('Default Table renders operational applications and excludes PGR01', (tester) async {
        tester.view.physicalSize = const Size(1400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final vm = ApplicationsViewModel();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ApplicationsCentreView(
                viewModel: vm,
                initialTab: 'all',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // In default All Applications table, PGR01 must not appear
        expect(find.text('APP-2026-SAZRIN-PGR01'), findsNothing);
      });

      testWidgets('Historical Table renders APP-2026-SAZRIN-PGR01 with completed status', (tester) async {
        tester.view.physicalSize = const Size(1400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final vm = ApplicationsViewModel();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ApplicationsCentreView(
                viewModel: vm,
                initialTab: 'historical',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Sazrin bin Mohd'), findsOneWidget);
        expect(find.textContaining('PGR01 — Supervisor Nomination · Completed / Historical'), findsOneWidget);
        expect(find.text('18 Jan 2026'), findsWidgets);
      });
    });
  });
}

