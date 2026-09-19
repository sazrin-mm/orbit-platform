import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    MockGovernanceRepository.clearMemoryCache();
    MockGovernanceRepository.resetPersistedData();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
  });

  group('OrbitApp Root Bootstrap & FTAS PGC Workspace Integration Test', () {
    testWidgets('1. True OrbitApp bootstrap without storage renders FTAS starting state with 2 verification cases, 1 staged case, and dynamic CTA', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Pump the real OrbitApp root widget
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

      // Navigate to PGC Meeting Tab (Tab 1: PGC Meeting)
      final pgcWorkspaceTab = find.text('PGC Meeting');
      expect(pgcWorkspaceTab, findsOneWidget);
      await tester.tap(pgcWorkspaceTab);
      await tester.pumpAndSettle();

      // Open FTAS Faculty Workspace
      final ftasTile = find.text('Faculty of Technology & Applied Sciences (FTAS)');
      expect(ftasTile, findsWidgets);
      await tester.scrollUntilVisible(
        ftasTile.first,
        100.0,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(ftasTile.first);
      await tester.pumpAndSettle();

      // Assert Workspace Header CTA (0 selected by default)
      expect(find.text('Send 0 Selected Cases for Circular Resolution'), findsOneWidget);
      expect(find.text('Send for Circular Resolution'), findsNothing);

      // Assert Sub-Tabs Badge Counts
      expect(find.text('OUMGC Verification (2)'), findsOneWidget);
      expect(find.text('Ready for Staging (1)'), findsOneWidget);

      // Verify OUMGC Verification Tab Content
      final oumgcTab = find.text('OUMGC Verification (2)');
      await tester.tap(oumgcTab);
      await tester.pumpAndSettle();

      // Verify positive and negative cases are present in the rendered UI
      expect(find.text('Nurul Ain binti Hassan'), findsOneWidget);
      expect(find.text('Mohd Hafiz bin Yusof'), findsOneWidget);

      // Switch to Ready for Staging Tab
      final stagingTab = find.text('Ready for Staging (1)');
      await tester.tap(stagingTab);
      await tester.pumpAndSettle();

      // Verify staged case is rendered
      expect(find.text('Harun bin Mat'), findsOneWidget);
    });

    testWidgets('2. OrbitApp bootstrap with stale v17/v18 localStorage auto-migrates to v19 and renders pristine FTAS starting state with Harun bin Mat', (tester) async {
      // Pre-seed stale storage where GOV-PRE-003, GOV-PRE-007, and GOV-STAGE-002 were all previously mutated
      final staleMap = <String, dynamic>{
        'GOV-PRE-003': {
          'stage': GovernanceStage.mjpauApprovedAwaitingExecution.index,
          'pgcDecisionStatus': 'Diperakukan',
          'mjpauSubmissionStatus': 'Diluluskan',
          'paperVersion': 'V02',
          'paperStatus': 'Diluluskan',
          'paperPublicationState': 'Circulated',
        },
        'GOV-PRE-007': {
          'stage': GovernanceStage.readyForMjpau.index,
          'pgcDecisionStatus': 'Diperakukan',
        },
        'GOV-STAGE-002': {
          'stage': GovernanceStage.mjpauApprovedAwaitingExecution.index,
          'pgcDecisionStatus': 'Diperakukan',
          'mjpauSubmissionStatus': 'Diluluskan',
          'paperPublicationState': 'Circulated',
        },
      };

      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(staleMap));
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '18');

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Pump the real OrbitApp root widget (simulates browser Ctrl+F5 with existing localStorage)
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

      await tester.tap(pgcSidebarItem);
      await tester.pumpAndSettle();

      // Open PGC Meeting -> FTAS
      await tester.tap(find.text('PGC Meeting'));
      await tester.pumpAndSettle();

      final ftasTile2 = find.text('Faculty of Technology & Applied Sciences (FTAS)');
      await tester.scrollUntilVisible(
        ftasTile2.first,
        100.0,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(ftasTile2.first);
      await tester.pumpAndSettle();

      // Assert Workspace Header CTA (0 selected by default)
      expect(find.text('Send 0 Selected Cases for Circular Resolution'), findsOneWidget);

      // Assert Sub-Tabs Badge Counts after v19 migration
      expect(find.text('OUMGC Verification (2)'), findsOneWidget);
      expect(find.text('Ready for Staging (1)'), findsOneWidget);

      // Verify OUMGC Verification Tab Content
      await tester.tap(find.text('OUMGC Verification (2)'));
      await tester.pumpAndSettle();

      expect(find.text('Nurul Ain binti Hassan'), findsOneWidget);
      expect(find.text('Mohd Hafiz bin Yusof'), findsOneWidget);

      // Verify Ready for Staging Tab Content
      await tester.tap(find.text('Ready for Staging (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Harun bin Mat'), findsOneWidget);

      // Verify schema version in storage was upgraded to 19
      final storedVersion = SharedStorageService.getString(MockGovernanceRepository.kGovStorageSchemaVersionKey);
      expect(storedVersion, equals('${MockGovernanceRepository.kGovStorageSchemaVersion}'));
    });
  });
}
