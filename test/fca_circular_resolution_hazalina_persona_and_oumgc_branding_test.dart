import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/pgc_member_paper_review_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/circular_resolution_monitoring_modal.dart';
import 'package:orbit_platform/features/governance/views/widgets/faculty_pgc_workspace_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/pd_endorsement_modal.dart';
import 'package:orbit_platform/features/supervision/views/academic_home_view.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

const OrbitUserProfile _hazalinaVotingFixture = OrbitUserProfile(
    id: 'pd_hazalina_fca',
    displayName: 'Dr. Hazalina binti Hashim',
    roleTitle: 'Programme Director (PhD IT) & FCA PGC Member',
    initials: 'HH',
    email: 'hazalina_hashim@oum.edu.my',
    isAcademic: true,
    isSupervisor: true,
    isAssessor: true,
    isExaminer: true,
    isProgrammeDirector: true,
    isPgcMember: true,
    academicId: 'ACAD-HAZALINA-HASHIM',
    faculty: 'Faculty of Computing and Analytics',
    programme: 'Doctor of Philosophy (Information Technology)',
    assignedProgrammes: [
      'Doctor of Philosophy (Information Technology)',
      'PhD in Information Technology',
      'PhD (IT)',
      'PHD (IT)',
      'PRG-PHD-IT',
    ],
  );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FCA Canonical Gates, Circular Resolution Flow, Dr. Hazalina Persona & OUMGC Wording', () {
    late GovernanceViewModel govVm;
    late ApplicationsViewModel appVm;

    setUp(() {
      MockGovernanceRepository.resetPersistedData();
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
      '1. Upstream panel gate enforces supervisor + 3 external assessors on Mohd Hafiz bin Yusof and blocks Decision Recorded without OUMGC verification',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        // Mohd Hafiz bin Yusof (GOV-PRE-007) now has valid Supervisor & 3 External PhD Assessors
        final hafizYusof = govVm.cases.firstWhere((c) => c.id == 'GOV-PRE-007');
        expect(hafizYusof.paper.supervisors, isNotEmpty);
        expect(hafizYusof.paper.proposedExternalAssessors.length, greaterThanOrEqualTo(3));
        expect(hafizYusof.hasSufficientAssessorNominees, isTrue);
        expect(
          FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(hafizYusof),
          isFalse,
        );

        // A PhD PGR12-1 case missing Proposed External Assessors (< 3) must fail PD endorsement & Decision Recorded
        final incompleteCase = hafizYusof.copyWith(
          id: 'GOV-TEST-INCOMPLETE',
          pdEndorsement: null,
          oumgcVerification: null,
          paper: hafizYusof.paper.copyWith(
            caseId: 'GOV-TEST-INCOMPLETE',
            assessorProposalPool: hafizYusof.paper.assessorProposalPool.take(2).toList(),
            examinerNominees: const [],
          ),
        );
        expect(incompleteCase.hasSufficientAssessorNominees, isFalse);
        expect(
          FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(incompleteCase),
          isFalse,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PdEndorsementModal(
                governanceCase: incompleteCase,
                viewModel: govVm,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('UPSTREAM GATE INCOMPLETE — CANNOT ENDORSE'),
          findsOneWidget,
        );
        expect(find.text('Endorse Blocked'), findsOneWidget);

        // Mohd Hafiz bin Zainal (GOV-MJPAU-004): Even if localStorage has PD Endorsed + stale MJPAU snapshot while OUMGC Verification is pending,
        // self-healing strips premature Diperakukan/MJPAU artifacts and keeps him OUT of Decision Recorded.
        MockGovernanceRepository.resetPersistedData();
        SharedStorageService.setString(
          MockGovernanceRepository.kGovStorageSchemaVersionKey,
          MockGovernanceRepository.kGovStorageSchemaVersion.toString(),
        );
        SharedStorageService.setString(
          MockGovernanceRepository.kGovStorageCasesKey,
          jsonEncode({
            'GOV-MJPAU-004': {
              'stage': GovernanceStage.mjpauApprovedAwaitingExecution.index,
              'pgcDecisionStatus': 'Diperakukan',
              'pdEndorsement': {
                'endorserName': 'Dr. Hazalina binti Hashim (Program Director)',
                'endorserRole': 'Program Director',
                'programme': 'Doctor of Philosophy (Information Technology)',
                'faculty': 'Faculty of Computing and Analytics (FCA)',
                'endorsedAt': '23 Sep 2026',
                'status': PdEndorsementStatus.pdEndorsed.name,
              },
              'oumgcVerification': null,
              'pgcDecisionSnapshot': {
                'cycleCode': 'PGC Cycle 09/2026',
                'decision': 'Approved',
                'decisionNotes': 'Stale',
                'decisionDate': '28 Aug 2026',
                'recordedBy': 'Secretariat',
                'snapshotTimestamp': '2026-08-28T12:00:00Z',
                'isLocked': true,
              },
            },
          }),
        );

        final healedVm = GovernanceViewModel(applicationsViewModel: appVm);
        addTearDown(healedVm.dispose);
        final zainal = healedVm.cases.firstWhere((c) => c.id == 'GOV-MJPAU-004');
        expect(zainal.isOumgcVerified, isFalse);
        expect(FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(zainal), isFalse);
        expect(
          FacultyWorkspaceStageHelper.resolveStage(zainal),
          FacultyWorkspaceStage.oumgcVerification,
        );
        expect(
          healedVm.getFacultyCases('FCA', subTab: 'Decision Recorded').any((c) => c.id == 'GOV-MJPAU-004'),
          isFalse,
        );
      },
    );

    testWidgets(
      '2. Verify Tan Kah Seng does NOT slip into PGC Paper prematurely, and Circulate removes all 4 Ready for Staging cases into Published / Circulated',
      (tester) async {
        tester.view.physicalSize = const Size(1500, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        const fca = 'Faculty of Computing and Analytics (FCA)';

        // Verify the two unverified FCA cases (Nurul Ain binti Hassan & Tan Kah Seng)
        govVm.markReadyForPgc(
          caseId: 'GOV-PRE-003',
          verifierName: 'Nor Munira Binti Mahmood',
          notes: 'Verified for FCA staging',
        );
        govVm.markReadyForPgc(
          caseId: 'GOV-PRE-004',
          verifierName: 'Nor Munira Binti Mahmood',
          notes: 'Co-supervisor CV verified',
        );

        // Tan Kah Seng + 3 others sit in Ready for Staging (4 cases), and MUST NOT be on the FCA PGC Paper yet
        final stagedFca = govVm.getFacultyCases(fca, subTab: 'Ready for Staging');
        expect(stagedFca.length, 4);
        expect(stagedFca.any((c) => c.id == 'GOV-PRE-004'), isTrue);

        final paperBefore = govVm.getMasterPaper(
          CommitteeType.pgc,
          cycleCode: 'PGC Cycle 09/2026',
          faculty: fca,
        );
        expect(paperBefore.totalCases, 0);

        // Open FacultyPgcWorkspaceView (FCA) -> Ready for Staging tab -> Select All -> Send 4 Selected Cases for Circular Resolution
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: FacultyPgcWorkspaceView(
                  faculty: fca,
                  viewModel: govVm,
                  onBackToLanding: () {},
                  onNavigateToApplications: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('workspace_tab_Ready for Staging')));
        await tester.pumpAndSettle();

        expect(find.text('Tan Kah Seng'), findsOneWidget);
        expect(find.textContaining('Circulate Selected to PGC Members'), findsOneWidget);

        // Tick Select All
        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();

        expect(find.text('Send 4 Selected Cases for Circular Resolution'), findsOneWidget);
        await tester.tap(find.text('Send 4 Selected Cases for Circular Resolution'));
        await tester.pumpAndSettle();

        // Ready for Staging must now be empty (0 Cases) and Published / Circulated must hold all 4 cases
        expect(govVm.getFacultyCases(fca, subTab: 'Ready for Staging'), isEmpty);
        expect(govVm.getFacultyCases(fca, subTab: 'Published / Circulated').length, 4);

        final paperAfter = govVm.getMasterPaper(
          CommitteeType.pgc,
          cycleCode: 'PGC Cycle 09/2026',
          faculty: fca,
        );
        expect(paperAfter.totalCases, 4);
      },
    );

    testWidgets(
      '3. Dr. Hazalina binti Hashim (FCA PhD IT PD & PGC Member) reviews paper, submits vote & comment, and Admin receives notification & monitors vote',
      (tester) async {
        tester.view.physicalSize = const Size(1500, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        const fca = 'Faculty of Computing and Analytics (FCA)';
        expect(
          InstitutionConfig.availableProfiles.any((p) => p.id == 'pd_hazalina_fca'),
          isFalse,
        );
        expect(
          govVm.getFacultyPgcMembers(fca).any((m) => m.name == 'Dr. Hazalina binti Hashim'),
          isTrue,
        );

        // Circulate Tan Kah Seng (after verification) and Tan Siew Ling
        govVm.markReadyForPgc(
          caseId: 'GOV-PRE-004',
          verifierName: 'Nor Munira Binti Mahmood',
          notes: 'Verified',
        );
        govVm.sendForCircularResolution(
          caseIds: ['GOV-PRE-004', 'GOV-PGC-012'],
          faculty: fca,
          cycleCode: 'PGC Cycle 09/2026',
          openedBy: 'Nor Munira Binti Mahmood',
        );

        // Switch to Dr. Hazalina binti Hashim persona
        InstitutionConfig.activeProfileNotifier.value =
            _hazalinaVotingFixture;

        // AcademicHomeView shows Circular Resolution action banner for Dr. Hazalina
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AcademicHomeView(
                viewModel: appVm,
                onNavigateToRoute: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('PGC Circular Resolution Open — Action Required'),
          findsOneWidget,
        );
        expect(find.text('Open PGC Paper & Vote'), findsOneWidget);

        // Open PgcMemberPaperReviewView as Dr. Hazalina binti Hashim
        await tester.pumpWidget(
          MaterialApp(
            home: PgcMemberPaperReviewView(
              viewModel: govVm,
              onNavigateBack: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('KERTAS RESOLUSI EDARAN JAWATANKUASA AKADEMIK PASCASISWAZAH (PGC) — BIL. 09/2026'),
          findsOneWidget,
        );
        expect(
          find.text('Voting As: Dr. Hazalina binti Hashim'),
          findsOneWidget,
        );
        expect(find.textContaining('Tan Kah Seng'), findsWidgets);

        // Dr. Hazalina selects Agree with Amendment on Tan Kah Seng (first card) & enters comment
        await tester.tap(find.text('Agree with Amendment').first);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(
            TextField,
            'Required comment / amendment for "Agree with Amendment"...',
          ).first,
          'Ensure external co-supervisor GPU cluster TOR is attached.',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Submit Vote & Comment').first);
        await tester.pumpAndSettle();

        // Admin receives live vote + comment in CircularResolutionState & Notifications
        final updatedKahSeng = govVm.cases.firstWhere((c) => c.id == 'GOV-PRE-004');
        final hazalinaVote = updatedKahSeng.circularResolution!.votes.firstWhere(
          (v) => v.memberName.contains('Hazalina'),
        );
        expect(hazalinaVote.voteOption, CircularVoteOption.agreeWithAmendment);
        expect(
          hazalinaVote.comment,
          'Ensure external co-supervisor GPU cluster TOR is attached.',
        );

        final adminNotifications =
            OrbitNotificationService.instance.getNotifications('manager');
        expect(
          adminNotifications.any(
            (n) =>
                n.title == 'PGC Circular Resolution Vote Received' &&
                n.message.contains('Dr. Hazalina binti Hashim') &&
                n.message.contains('Agree with Amendment'),
          ),
          isTrue,
        );

        // Switch back to Manager and open CircularResolutionMonitoringModal to verify vote visibility
        InstitutionConfig.activeProfileNotifier.value =
            InstitutionConfig.managerProfile;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CircularResolutionMonitoringModal(
                governanceCase: updatedKahSeng,
                viewModel: govVm,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Dr. Hazalina binti Hashim'), findsWidgets);
        expect(find.textContaining('Agree with Amendment'), findsWidgets);
        expect(
          find.textContaining('Ensure external co-supervisor GPU cluster TOR is attached.'),
          findsOneWidget,
        );
      },
    );

    test('4. No legacy "Centre for Graduate Studies" wording remains anywhere in lib/', () {
      final libDir = Directory('lib');
      final offendingFiles = <String>[];
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final content = entity.readAsStringSync().toLowerCase();
          if (content.contains('centre for graduate studies')) {
            offendingFiles.add(entity.path);
          }
        }
      }
      expect(offendingFiles, isEmpty, reason: 'Found legacy CGS wording in: $offendingFiles');
    });
  });
}
