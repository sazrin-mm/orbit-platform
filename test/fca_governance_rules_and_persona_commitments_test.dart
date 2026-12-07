import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/supervision_handoff_execution_service.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/services/archived_committee_paper_service.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/governance_centre_view.dart';
import 'package:orbit_platform/features/governance/views/institutional_document_repository_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/master_paper_table_templates.dart';
import 'package:orbit_platform/features/supervision/views/academic_home_view.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FCA Governance Canonical Rules, Archive Discovery & Siti Rahmah Persona Isolation', () {
    late GovernanceViewModel govVm;
    late ApplicationsViewModel appVm;

    setUp(() {
      MockGovernanceRepository.resetPersistedData();
      ArchivedCommitteePaperService.instance.resetForTesting();
      SupervisionHandoffExecutionService.instance.resetForTesting();
      OrbitNotificationService.instance.resetForTesting();
      InstitutionConfig.activeProfileNotifier.value =
          InstitutionConfig.managerProfile;
      appVm = ApplicationsViewModel();
      govVm = GovernanceViewModel(applicationsViewModel: appVm);
    });

    tearDown(() {
      govVm.dispose();
      appVm.dispose();
      InstitutionConfig.activeProfileNotifier.value =
          InstitutionConfig.managerProfile;
    });

    testWidgets(
      '1. Past Papers & Archive Workspace is exposed in Governance Tabs and Governance Documents',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GovernanceCentreView(
                viewModel: govVm,
                onNavigateToDashboard: () {},
                onNavigateToApplications: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Past Papers & Archive'), findsOneWidget);
        expect(find.text('Meeting Records'), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: InstitutionalDocumentRepositoryView(
                  onNavigateBack: () {},
                  onNavigateToRoute: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Past PGC & MJPAU Committee Papers & Historic Minutes Archive (PDF)'),
          findsOneWidget,
        );
        expect(find.text('Open Past Papers & Archive Workspace'), findsOneWidget);
        expect(
          find.text('${ArchivedCommitteePaperService.instance.entries.length} Locked PDF Papers'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '2. Assoc. Prof. Dr. Siti Rahmah Academic Commitments Tracker & Home metrics are strictly persona-scoped',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        InstitutionConfig.activeProfileNotifier.value =
            InstitutionConfig.supervisorSitiRahmahProfile;

        await tester.pumpWidget(
          MaterialApp(
            home: ValueListenableBuilder<OrbitUserProfile>(
              valueListenable: InstitutionConfig.activeProfileNotifier,
              builder: (context, _, _) => Scaffold(
                body: AcademicHomeView(
                  viewModel: appVm,
                  onNavigateToRoute: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Assessor (0) · Examiner (0)'),
          findsOneWidget,
        );
        expect(find.text('Dr. Nusrah binti Samat'), findsNothing);

        await tester.tap(find.text('Academic Commitments Tracker'));
        await tester.pumpAndSettle();

        expect(
          find.text('Academic Commitments & Responsibilities Hub (Assoc. Prof. Dr. Siti Rahmah)'),
          findsOneWidget,
        );
        expect(find.textContaining('siti.rahmah@oum.edu.my'), findsOneWidget);
        expect(find.textContaining('Dr. Nusrah'), findsNothing);
        expect(find.textContaining('nusrah_samat@oum.edu.my'), findsNothing);

        // Close modal and switch to Dr. Nusrah to confirm her multi-role tracker still works for her persona
        await tester.tap(find.text('Close Hub'));
        await tester.pumpAndSettle();

        InstitutionConfig.activeProfileNotifier.value =
            InstitutionConfig.pdNusrahProfile;
        await tester.pumpAndSettle();

        await tester.tap(find.text('Academic Commitments Tracker'));
        await tester.pumpAndSettle();

        expect(
          find.text('Academic Commitments & Responsibilities Hub (Dr. Nusrah binti Samat)'),
          findsOneWidget,
        );
        expect(find.textContaining('nusrah_samat@oum.edu.my'), findsOneWidget);
      },
    );

    testWidgets(
      '3. FCA MJPAU Paper for Ahmad Farhan bin Osman has PD Endorsement, OUMGC Verification, Penyelia & Penilai 1..3 + self-healing',
      (tester) async {
        tester.view.physicalSize = const Size(1600, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final ahmad = govVm.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
        expect(ahmad.isPdEndorsed, isTrue);
        expect(ahmad.isOumgcVerified, isTrue);
        expect(ahmad.paper.supervisors.first.name, 'Prof. Dr. David Wong');
        expect(ahmad.paper.examinerNominees.length, 3);
        expect(
          ahmad.paper.examinerNominees.every((n) => n.nominationStatus == 'DIPERAKUKAN PGC'),
          isTrue,
        );

        govVm.addCasesToFacultyMjpauMeeting(
          ['GOV-MJPAU-003'],
          'Faculty of Computing and Analytics (FCA)',
          'MJPAU Cycle 09/2026',
        );

        final fcaPaper = govVm.getFacultyMjpauMasterPaper(
          'Faculty of Computing and Analytics (FCA)',
          cycleCode: 'MJPAU Cycle 09/2026',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final section in fcaPaper.sections)
                      MasterPaperTableTemplates(
                        section: section,
                        isPrintMode: true,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ahmad Farhan bin Osman'), findsOneWidget);
        expect(find.text('Prof. Dr. David Wong, OUM'), findsOneWidget);
        expect(find.textContaining('Prof. Dr. Nantha Kumar a/l Subramaniam'), findsOneWidget);
        expect(find.textContaining('Prof. Dr. Ahmad Kamil bin Mahmud'), findsOneWidget);
        expect(find.textContaining('Prof. Ts. Dr. Rabiah binti Ahmad'), findsOneWidget);
        expect(find.textContaining('Belum Dilantik'), findsNothing);
        expect(find.text('Penyelia OUM'), findsNothing);

        // Self-healing test: write stale schema v25 payload simulating browser localStorage before fix
        MockGovernanceRepository.resetPersistedData();
        SharedStorageService.setString(
          MockGovernanceRepository.kGovStorageSchemaVersionKey,
          MockGovernanceRepository.kGovStorageSchemaVersion.toString(),
        );
        SharedStorageService.setString(
          MockGovernanceRepository.kGovStorageCasesKey,
          jsonEncode({
            'GOV-MJPAU-003': {
              'stage': GovernanceStage.readyForMjpau.index,
              'pgcDecisionStatus': 'Diperakukan',
              'pdEndorsement': null,
              'oumgcVerification': null,
              'supervisors': [],
              'examinerNominees': [],
              'assessorProposalPool': [],
            },
            'GOV-MJPAU-004': {
              'stage': GovernanceStage.readyForMjpau.index,
              'pgcDecisionStatus': 'Diperakukan',
              'pdEndorsement': null,
              'oumgcVerification': null,
              'pgcDecisionSnapshot': {
                'cycleCode': 'PGC Cycle 09/2026',
                'decision': 'Approved',
                'decisionNotes': 'Stale premature snapshot',
                'decisionDate': '28 Aug 2026',
                'recordedBy': 'Encik Hafiz',
                'snapshotTimestamp': '2026-08-28T12:00:00Z',
                'isLocked': true,
              },
            },
            'GOV-STAGE-002': {
              'stage': GovernanceStage.readyForPgc.index,
              'oumgcVerification': {
                'verifierName': 'Nor Munira Binti Mahmood',
                'verifiedAt': '19 Sep 2026',
                'status': OumgcVerificationStatus.verifiedReadyForPgc.name,
                'isReadyForPgc': true,
              },
              'assessorProposalPool': [
                {'name': 'Prof. Dr. Mazlan bin Hashim', 'role': 'Penilai Luar', 'isExternal': true},
                {'name': 'Prof. Madya Dr. Azman bin Kassim', 'role': 'Penilai Luar', 'isExternal': true},
              ],
            },
          }),
        );

        final healedRepo = MockGovernanceRepository();
        final healedCases = healedRepo.getCases();
        final healedAhmad = healedCases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
        final healedHafiz = healedCases.firstWhere((c) => c.id == 'GOV-MJPAU-004');
        final healedHarun = healedCases.firstWhere((c) => c.id == 'GOV-STAGE-002');

        expect(healedAhmad.isPdEndorsed, isTrue);
        expect(healedAhmad.isOumgcVerified, isTrue);
        expect(healedAhmad.paper.supervisors, isNotEmpty);
        expect(healedAhmad.paper.examinerNominees.length, 3);

        expect(healedHafiz.stage, GovernanceStage.readyForPgc);
        expect(healedHafiz.pgcDecisionSnapshot, isNull);
        expect(healedHafiz.pgcDecisionStatus, 'Pending');
        expect(FacultyWorkspaceStageHelper.resolveStage(healedHafiz), FacultyWorkspaceStage.awaitingProgramDirector);

        expect(healedHarun.isReadyForPgcStaging, isTrue);
        expect(FacultyWorkspaceStageHelper.resolveStage(healedHarun), FacultyWorkspaceStage.readyForStaging);
      },
    );

    test('4. FCA pipeline separates Awaiting PD (Mohd Hafiz), OUMGC Verification (3), Ready for Staging (Harun & Tan Siew Ling), and Decision Recorded (Ahmad Farhan)', () {
      const fca = 'Faculty of Computing and Analytics (FCA)';

      final awaitingPd = govVm.getFacultyCases(fca, subTab: 'Awaiting Program Director');
      final oumgcVerif = govVm.getFacultyCases(fca, subTab: 'OUMGC Verification');
      final readyStaging = govVm.getFacultyCases(fca, subTab: 'Ready for Staging');
      final publishedCirc = govVm.getFacultyCases(fca, subTab: 'Published / Circulated');
      final decRecorded = govVm.getFacultyCases(fca, subTab: 'Decision Recorded');
      final readyMjpau = govVm.getFacultyCases(fca, subTab: 'Ready for MJPAU');

      expect(awaitingPd.map((c) => c.id).toList(), ['GOV-MJPAU-004']);
      expect(oumgcVerif.length, 3);
      expect(oumgcVerif.every((c) => !c.isOumgcVerified), isTrue);
      expect(
        readyStaging.map((c) => c.id).toSet(),
        {'GOV-STAGE-002', 'GOV-PGC-012'},
      );
      expect(publishedCirc, isEmpty);
      expect(decRecorded.map((c) => c.id).toList(), ['GOV-MJPAU-003']);
      expect(readyMjpau.map((c) => c.id).toList(), ['GOV-MJPAU-003']);
    });

    test('5. Top-level PGC Meeting & MJPAU Meeting tab badges reconcile with All Faculties & FCA workspaces', () {
      // Overview mode (no faculty filter)
      final expectedOverviewPgc = govVm.allFacultySummaries.fold<int>(
        0,
        (sum, s) {
          final uniqueIds = {
            ...govVm.getFacultyCases(s.faculty).map((c) => c.id),
            ...govVm.getFacultyMjpauEligibleCases(s.faculty).map((c) => c.id),
          };
          return sum + uniqueIds.length;
        },
      );
      final expectedOverviewMjpau = govVm.allFacultyMjpauSummaries.fold<int>(
        0,
        (sum, s) => sum + s.eligibleCasesCount + s.selectedCasesCount,
      );

      expect(govVm.activePgcTabBadgeCount, expectedOverviewPgc);
      expect(govVm.activeMjpauTabBadgeCount, expectedOverviewMjpau);

      // Drill down into FCA
      govVm.selectFaculty('Faculty of Computing and Analytics (FCA)');
      govVm.selectMjpauFaculty('Faculty of Computing and Analytics (FCA)');

      expect(govVm.activePgcTabBadgeCount, 7);
      expect(govVm.activeMjpauTabBadgeCount, 1);

      // Returning to overview restores combined counts
      govVm.selectFaculty(null);
      govVm.selectMjpauFaculty(null);
      expect(govVm.activePgcTabBadgeCount, expectedOverviewPgc);
      expect(govVm.activeMjpauTabBadgeCount, expectedOverviewMjpau);
    });
  });
}
