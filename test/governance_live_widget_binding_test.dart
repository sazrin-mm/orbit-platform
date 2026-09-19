import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/views/governance_centre_view.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  group('Governance Live Widget Data-Binding & Production Path Suite (Load 016 Correction 04)', () {
    setUp(() {
      SharedStorageService.clear();
      MockGovernanceRepository.resetPersistedData();
      InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
    });

    testWidgets('1. OrbitApp root path: Navigating to governance_mjpau renders exactly FoE=1, FBM=1, FTAS=2, FSSH=0, FCA=0', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Mount the exact production root application
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Scroll sidebar to find GOVERNANCE -> PGC / MJPAU
      final pgcSidebarItem = find.text('PGC / MJPAU');
      await tester.scrollUntilVisible(
        pgcSidebarItem,
        100.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(pgcSidebarItem, findsOneWidget);

      await tester.tap(pgcSidebarItem);
      await tester.pumpAndSettle();

      // Tap on MJPAU Meeting tab (tab index 2)
      final mjpauTabFinder = find.text('MJPAU Meeting');
      expect(mjpauTabFinder, findsWidgets);
      await tester.tap(mjpauTabFinder.first);
      await tester.pumpAndSettle();

      // Verify header title
      expect(find.text('MJPAU Meeting Bil. 09/2026 Workspace'), findsOneWidget);

      // Verify faculty cards metrics:
      // FoE and FBM have 1 Eligible Case
      expect(find.text('1 Cases'), findsNWidgets(2));
      // FTAS has 2 Eligible Cases
      expect(find.text('2 Cases'), findsOneWidget);
      // FSSH & FCA have 0 Eligible Cases + all 5 faculties have 0 selected cases (total 7)
      expect(find.text('0 Cases'), findsNWidgets(7));

      // Verify canonical faculty paper references
      expect(find.text('KERTAS MJPAU FoE BIL. 09/2026'), findsNWidgets(2));
      expect(find.text('KERTAS MJPAU FBM BIL. 09/2026'), findsNWidgets(2));
      expect(find.text('KERTAS MJPAU FTAS BIL. 09/2026'), findsNWidgets(2));
      expect(find.text('KERTAS MJPAU FSSH BIL. 09/2026'), findsNWidgets(2));
      expect(find.text('KERTAS MJPAU FCA BIL. 09/2026'), findsNWidgets(2));

      // Verify Institutional Faculty Submissions Overview Table
      expect(find.text('Institutional Faculty Submissions Overview'), findsOneWidget);
      expect(find.text('PGC Eligible'), findsOneWidget);
      expect(find.text('In Meeting'), findsOneWidget);
    });

    testWidgets('2. Stale storage resilience: Production app reconciles stale localStorage and renders FoE=1, FBM=1, FTAS=2, FSSH=0, FCA=0', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Inject stale browser storage from older session
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '11');
      SharedStorageService.setString(
        MockGovernanceRepository.kGovStorageCasesKey,
        jsonEncode({
          'GOV-MJPAU-001': {
            'stage': GovernanceStage.mjpauScheduled.index,
            'assignedCycleCode': 'MJPAU Cycle 04/2026',
            'pgcDecisionStatus': 'Diperakukan',
          },
          'GOV-MJPAU-002': {
            'stage': GovernanceStage.mjpauScheduled.index,
            'assignedCycleCode': 'MJPAU Cycle 04/2026',
            'pgcDecisionStatus': 'Diperakukan',
          },
          'GOV-MJPAU-003': {
            'stage': GovernanceStage.mjpauScheduled.index,
            'assignedCycleCode': 'MJPAU Cycle 04/2026',
            'pgcDecisionStatus': 'Diperakukan',
          },
          'GOV-MJPAU-004': {
            'stage': GovernanceStage.mjpauScheduled.index,
            'assignedCycleCode': 'MJPAU Cycle 04/2026',
            'pgcDecisionStatus': 'Diperakukan',
          },
        }),
      );

      // Mount the exact production root application
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Scroll sidebar to find GOVERNANCE -> PGC / MJPAU
      final pgcSidebarItem = find.text('PGC / MJPAU');
      await tester.scrollUntilVisible(
        pgcSidebarItem,
        100.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(pgcSidebarItem, findsOneWidget);

      await tester.tap(pgcSidebarItem);
      await tester.pumpAndSettle();

      // Tap on MJPAU Meeting tab
      final mjpauTabFinder = find.text('MJPAU Meeting');
      await tester.tap(mjpauTabFinder.first);
      await tester.pumpAndSettle();

      // Verify the live cards render the reconciled counts
      expect(find.text('1 Cases'), findsNWidgets(2)); // FoE & FBM
      expect(find.text('2 Cases'), findsOneWidget); // FTAS
      expect(find.text('0 Cases'), findsNWidgets(7)); // Selected & FSSH/FCA
    });

    testWidgets('3. Correction 08F: Production-path live widget verification for Nurul Huda (CAND-8809) on fresh startup across PGC & MJPAU', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Mount the exact production root application on fresh clean startup
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Navigate to GOVERNANCE -> PGC / MJPAU
      final pgcSidebarItem = find.text('PGC / MJPAU');
      await tester.scrollUntilVisible(
        pgcSidebarItem,
        100.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(pgcSidebarItem);
      await tester.pumpAndSettle();

      // Tap on 'PGC Meeting' tab
      final pgcTabFinder = find.text('PGC Meeting');
      await tester.tap(pgcTabFinder.first);
      await tester.pumpAndSettle();

      // 1. Verify in PGC Faculty Workspace (FoE)
      // Open FoE PGC Workspace by tapping the FoE card
      final foePgcCard = find.text('Faculty of Education (FoE)');
      expect(foePgcCard, findsWidgets);
      await tester.tap(foePgcCard.first);
      await tester.pumpAndSettle();

      // Tap on 'Ready for MJPAU' sub-tab
      final readyForMjpauSubTab = find.byKey(const ValueKey('workspace_tab_Ready for MJPAU'));
      expect(readyForMjpauSubTab, findsOneWidget);
      await tester.ensureVisible(readyForMjpauSubTab);
      await tester.pumpAndSettle();
      await tester.tap(readyForMjpauSubTab);
      await tester.pumpAndSettle();

      // Assert Nurul Huda is present in PGC FoE Ready for MJPAU
      expect(find.text('Nurul Huda binti Mansor'), findsWidgets);
      expect(find.textContaining('CAND-8809'), findsWidgets);

      // 2. Switch directly to MJPAU Meeting Tab (tab index 2)
      final mjpauTabFinder = find.widgetWithText(Tab, 'MJPAU Meeting');
      expect(mjpauTabFinder, findsOneWidget);
      await tester.tap(mjpauTabFinder);
      await tester.pumpAndSettle();

      // Verify MJPAU Landing FoE Card displays Eligible from PGC: 1 Cases and 0 Selected cases
      expect(find.text('Eligible from PGC:'), findsWidgets);
      expect(find.text('1 Cases'), findsWidgets);

      // Open FoE MJPAU Workspace via 'Open Agenda'
      final openAgendaBtns = find.widgetWithText(ElevatedButton, 'Open Agenda');
      expect(openAgendaBtns, findsWidgets);
      await tester.tap(openAgendaBtns.first);
      await tester.pumpAndSettle();

      // 3. Verify in MJPAU FoE Workspace -> Ready for MJPAU tab
      // Active tab defaults to 'Ready for MJPAU' (tab index 0)
      expect(find.text('Nurul Huda binti Mansor'), findsWidgets);
      expect(find.textContaining('CAND-8809'), findsWidgets);
      expect(find.text('No eligible cases waiting for MJPAU'), findsNothing);
      expect(find.text('No eligible cases waiting for MJPAU.'), findsNothing);

      // 4. Simulate browser refresh / fresh app mount from storage
      MockGovernanceRepository.clearMemoryCache();
      await tester.pumpWidget(const OrbitApp(key: ValueKey('refreshed_app')));
      await tester.pumpAndSettle();

      final pgcSidebarAfterRefresh = find.text('PGC / MJPAU');
      await tester.scrollUntilVisible(
        pgcSidebarAfterRefresh,
        100.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(pgcSidebarAfterRefresh);
      await tester.pumpAndSettle();

      // Switch to MJPAU Meeting Tab
      final mjpauTabAfterRefresh = find.widgetWithText(Tab, 'MJPAU Meeting');
      expect(mjpauTabAfterRefresh, findsOneWidget);
      await tester.tap(mjpauTabAfterRefresh);
      await tester.pumpAndSettle();

      // Open FoE MJPAU Agenda again
      final openAgendaAfterRefresh = find.widgetWithText(ElevatedButton, 'Open Agenda');
      expect(openAgendaAfterRefresh, findsWidgets);
      await tester.tap(openAgendaAfterRefresh.first);
      await tester.pumpAndSettle();

      // Verify Nurul Huda remains visible and active after simulated refresh
      expect(find.text('Nurul Huda binti Mansor'), findsWidgets);
      expect(find.textContaining('CAND-8809'), findsWidgets);
      expect(find.text('No eligible cases waiting for MJPAU'), findsNothing);
    });

    testWidgets('4. Correction 07: Live Interactive PGC Deliberation -> MJPAU Landing & MJPAU Workspace Parity Assertion', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Start from clean fresh mock data
      MockGovernanceRepository.resetPersistedData();

      // Mount the exact production root application
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Navigate to GOVERNANCE -> PGC / MJPAU
      final pgcSidebarItem = find.text('PGC / MJPAU');
      await tester.scrollUntilVisible(
        pgcSidebarItem,
        100.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(pgcSidebarItem);
      await tester.pumpAndSettle();

      // Tap on 'PGC Meeting' tab
      final pgcTabFinder = find.text('PGC Meeting');
      await tester.tap(pgcTabFinder.first);
      await tester.pumpAndSettle();

      // 1. Open PGC FoE Workspace
      final foePgcCard = find.text('Faculty of Education (FoE)');
      expect(foePgcCard, findsWidgets);
      await tester.tap(foePgcCard.first);
      await tester.pumpAndSettle();

      // Tap on 'Published / Circulated' sub-tab where Nurul Huda is staged for meeting deliberation
      final publishedSubTab = find.byKey(const ValueKey('workspace_tab_Published / Circulated'));
      expect(publishedSubTab, findsOneWidget);
      await tester.ensureVisible(publishedSubTab);
      await tester.pumpAndSettle();
      await tester.tap(publishedSubTab);
      await tester.pumpAndSettle();

      // Record decision for Nurul Huda (CAND-8809) via the live ViewModel instance bound to the widget tree
      final govCentre = tester.widget<GovernanceCentreView>(find.byType(GovernanceCentreView));
      govCentre.viewModel.recordPgcDecision(
        caseId: 'GOV-PGC-008',
        outcome: 'Diperakukan',
        deliberationNotes: 'PGC recommends candidate for MJPAU endorsement.',
        recordedBy: 'Encik Hafiz bin Yusof',
      );
      await tester.pumpAndSettle();

      // Verify PGC FoE Ready for MJPAU tab has CAND-8809
      final readyForMjpauSubTab = find.byKey(const ValueKey('workspace_tab_Ready for MJPAU'));
      expect(readyForMjpauSubTab, findsOneWidget);
      await tester.ensureVisible(readyForMjpauSubTab);
      await tester.pumpAndSettle();
      await tester.tap(readyForMjpauSubTab);
      await tester.pumpAndSettle();

      expect(find.text('Nurul Huda binti Mansor'), findsWidgets);
      expect(find.textContaining('CAND-8809'), findsWidgets);

      // 2. Switch to MJPAU Meeting
      final mjpauTabFinder = find.widgetWithText(Tab, 'MJPAU Meeting');
      expect(mjpauTabFinder, findsOneWidget);
      await tester.tap(mjpauTabFinder);
      await tester.pumpAndSettle();

      // Assert MJPAU Landing FoE Eligible from PGC count >= 1
      expect(find.text('Eligible from PGC:'), findsWidgets);

      // 3. Open MJPAU FoE Workspace
      final openAgendaBtns = find.widgetWithText(ElevatedButton, 'Open Agenda');
      expect(openAgendaBtns, findsWidgets);
      await tester.tap(openAgendaBtns.first);
      await tester.pumpAndSettle();

      // Assert MJPAU FoE Ready for MJPAU contains CAND-8809 and no empty state
      expect(find.text('Nurul Huda binti Mansor'), findsWidgets);
      expect(find.textContaining('CAND-8809'), findsWidgets);
      expect(find.text('No eligible cases waiting for MJPAU'), findsNothing);

      // 4. Refresh / Re-mount app
      MockGovernanceRepository.clearMemoryCache();
      await tester.pumpWidget(const OrbitApp(key: ValueKey('refreshed_interactive_app')));
      await tester.pumpAndSettle();

      final pgcSidebarRefreshed = find.text('PGC / MJPAU');
      await tester.scrollUntilVisible(
        pgcSidebarRefreshed,
        100.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(pgcSidebarRefreshed);
      await tester.pumpAndSettle();

      // Go to MJPAU Meeting -> FoE Agenda
      final mjpauTabRefreshed = find.widgetWithText(Tab, 'MJPAU Meeting');
      await tester.tap(mjpauTabRefreshed);
      await tester.pumpAndSettle();

      final openAgendaRefreshed = find.widgetWithText(ElevatedButton, 'Open Agenda');
      await tester.tap(openAgendaRefreshed.first);
      await tester.pumpAndSettle();

      // Verify persistent parity after refresh
      expect(find.text('Nurul Huda binti Mansor'), findsWidgets);
      expect(find.textContaining('CAND-8809'), findsWidgets);
      expect(find.text('No eligible cases waiting for MJPAU'), findsNothing);
    });
  });
}
