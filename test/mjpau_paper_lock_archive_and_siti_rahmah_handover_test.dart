import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/supervision_handoff_execution_service.dart';
import 'package:orbit_platform/canonical/services/supervision_resolver.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/features/candidate/views/admin_candidate_360_view.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/services/archived_committee_paper_service.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/faculty_mjpau_workspace_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/meeting_records_view.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/workload/views/widgets/governance_handoff_execution_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';

void main() {
  group('MJPAU Paper Lock, Past Papers Archive, Officer Personas & Siti Rahmah Handover', () {
    late GovernanceViewModel govVm;
    late ApplicationsViewModel appVm;

    setUp(() {
      MockGovernanceRepository.resetPersistedData();
      ArchivedCommitteePaperService.instance.resetForTesting();
      SupervisionHandoffExecutionService.instance.resetForTesting();
      OrbitNotificationService.instance.resetForTesting();
      CandidateSupervisionContext.clearSessionMap();
      InstitutionConfig.activeProfileNotifier.value =
          InstitutionConfig.managerProfile;
      appVm = ApplicationsViewModel();
      govVm = GovernanceViewModel(applicationsViewModel: appVm);
    });

    tearDown(() {
      govVm.dispose();
      InstitutionConfig.activeProfileNotifier.value =
          InstitutionConfig.managerProfile;
    });

    test('1. Prototype Officer A–D eliminated and replaced with real staff + Siti Rahmah persona', () {
      final names =
          InstitutionConfig.availableProfiles.map((p) => p.displayName).toList();

      expect(names.any((n) => n.startsWith('Prototype Officer')), isFalse);
      expect(names, contains('Nor Munira Binti Mahmood'));
      expect(names, contains('Muhammad Azrul Bin Mosri'));
      expect(names, contains('Siti Aminah binti Razali (Temp)'));
      expect(names, contains('Assoc. Prof. Dr. Siti Rahmah'));
      expect(names, contains('Prof. Dr. Ismail bin Zakaria'));

      // Verify governance repository assignments no longer use Prototype Officer A-D
      for (final c in govVm.cases) {
        expect(c.currentOwner.startsWith('Prototype Officer'), isFalse);
        expect(c.backupOwner.startsWith('Prototype Officer'), isFalse);
      }
    });

    testWidgets(
      '2. Recording MJPAU Bil. 09/2026 locks both PGC & MJPAU papers, fixes Record Decisions gate, and transfers both papers to Past Papers Archive',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        // Stage & endorse FBM case GOV-STAGE-003 (Siti Sarah binti Wan) through PGC -> MJPAU
        const caseId = 'GOV-STAGE-003';
        govVm.publishToPgcMembers(
          faculty: 'FBM',
          cycleCode: 'PGC Cycle 09/2026',
          publishedBy: 'Nor Munira Binti Mahmood',
        );
        govVm.recordPgcDecision(
          caseId: caseId,
          outcome: 'Diperakukan ke MJPAU',
          deliberationNotes: 'Endorsed unanimously by FBM PGC.',
          recordedBy: 'Nor Munira Binti Mahmood',
        );
        govVm.addCasesToFacultyMjpauMeeting(
          [caseId],
          'FBM',
          'MJPAU Cycle 09/2026',
        );
        govVm.submitFacultyMjpauPaperToSecretariat(
          'FBM',
          'MJPAU Cycle 09/2026',
          submittedBy: 'Nor Munira Binti Mahmood',
        );

        // Before MJPAU decision is recorded, case appears in Outcome Modal docket
        final beforeDocket = govVm.getMjpauCasesForOutcomeModal(
          facultyFilter: 'FBM',
        );
        expect(beforeDocket.any((c) => c.id == caseId), isTrue);

        // Record Official MJPAU Bil. 09/2026 Decision
        const header = MjpauMinutesHeader(
          mjpauCycle: 'MJPAU Cycle 09/2026',
          meetingDate: '15 Oct 2026',
          minutesReference: 'MIN-MJPAU-2026/09-ITEM-6.2',
          dateReceived: '16 Oct 2026',
          recordedBy: 'Nor Munira Binti Mahmood',
          verifiedBy: 'Prototype Manager',
        );
        govVm.recordMjpauPerCaseDecisions(
          header: header,
          caseDecisions: {
            for (final c in beforeDocket)
              c.id: MjpauCaseDecisionInput(
                caseId: c.id,
                decisionOutcome: MjpauDecisionOutcome.diluluskan.label,
                remarksConditions: 'Approved unconditionally by MJPAU Bil. 09/2026.',
              ),
          },
        );

        // Verify FBM MJPAU summary is now concluded & locked
        final fbmSummary = govVm.getFacultyMjpauSummary('FBM');
        expect(fbmSummary.isConcluded, isTrue);
        expect(fbmSummary.submissionStatus, contains('Approved by MJPAU'));
        expect(fbmSummary.submissionStatus, contains('Locked'));

        // Verify Outcome Modal docket no longer re-stages already-decided Operational Handoff cases
        final afterDocket = govVm.getMjpauCasesForOutcomeModal(
          facultyFilter: 'FBM',
        );
        expect(afterDocket, isEmpty);

        // Verify both PGC & MJPAU Master Papers and case paper are locked
        final updatedCase = govVm.cases.firstWhere((c) => c.id == caseId);
        expect(updatedCase.paper.isLocked, isTrue);
        expect(updatedCase.paper.status, contains('Approved by MJPAU'));

        final mjpauMaster = govVm.getMasterPaper(
          CommitteeType.mjpau,
          cycleCode: 'MJPAU Cycle 09/2026',
          faculty: 'Faculty of Business and Management (FBM)',
        );
        final pgcMaster = govVm.getMasterPaper(
          CommitteeType.pgc,
          cycleCode: 'PGC Cycle 09/2026',
          faculty: 'Faculty of Business and Management (FBM)',
        );
        expect(mjpauMaster.isLocked, isTrue);
        expect(pgcMaster.isLocked, isTrue);

        // Verify both concluded FBM PGC & MJPAU papers were transferred to Past Papers Archive
        final archivedEntries = ArchivedCommitteePaperService.instance.entries;
        expect(
          archivedEntries.any(
            (e) =>
                e.committee == CommitteeType.mjpau &&
                e.facultyCode == 'FBM' &&
                e.meetingRef.contains('09/2026'),
          ),
          isTrue,
        );
        expect(
          archivedEntries.any(
            (e) =>
                e.committee == CommitteeType.pgc &&
                e.facultyCode == 'FBM' &&
                e.statusLabel.contains('Concluded & Locked'),
          ),
          isTrue,
        );

        // Render FacultyMjpauWorkspaceView and verify Record Decisions & Create Revision are hidden
        govVm.selectMjpauFaculty('FBM');
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FacultyMjpauWorkspaceView(
                faculty: 'FBM',
                viewModel: govVm,
                onBackToLanding: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.textContaining('Approved by MJPAU'), findsWidgets);
        expect(find.text('Record Decisions'), findsNothing);
        expect(find.text('Create Revision'), findsNothing);
        expect(find.text('View in Past Papers Archive'), findsOneWidget);

        // Verify Historic PDF Upload & Year/Faculty Classification in Past Papers Archive
        ArchivedCommitteePaperService.instance.uploadHistoricPaper(
          committee: CommitteeType.pgc,
          year: '2023',
          facultyCode: 'FBM',
          facultyName: 'Faculty of Business and Management (FBM)',
          meetingRef: 'Bil. 04/2023',
          paperTitle: 'Historic FBM PGC Bil. 04/2023 Signed Paper',
          minutesReference: 'MIN-PGC-FBM-2023/04',
          meetingDate: '18 Apr 2023',
          uploadedBy: 'Prototype Manager',
          totalCases: 7,
          pdfFile: OrbitPlatformFile(
            name: 'Historic_FBM_PGC_04_2023.pdf',
            size: 51200,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: MeetingRecordsView(viewModel: govVm),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text('Upload Historic PGC / MJPAU Paper (PDF)'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Historic FBM PGC Bil. 04/2023 Signed Paper'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '3. Supervision Execution Desk previews letters, delivers offer to Siti Rahmah, records Admin-only Acceptance Slip, transfers progress & archives outgoing supervisor',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        // Prepare Siti Sarah binti Wan (GOV-STAGE-003 / CAND-8823 / PGR02) post-MJPAU
        const caseId = 'GOV-STAGE-003';
        govVm.publishToPgcMembers(
          faculty: 'FBM',
          cycleCode: 'PGC Cycle 09/2026',
          publishedBy: 'Nor Munira Binti Mahmood',
        );
        govVm.recordPgcDecision(
          caseId: caseId,
          outcome: 'Diperakukan ke MJPAU',
          deliberationNotes: 'Endorsed for PGR02 Change of Supervisor.',
          recordedBy: 'Nor Munira Binti Mahmood',
        );
        govVm.addCasesToFacultyMjpauMeeting(
          [caseId],
          'FBM',
          'MJPAU Cycle 09/2026',
        );
        govVm.submitFacultyMjpauPaperToSecretariat(
          'FBM',
          'MJPAU Cycle 09/2026',
          submittedBy: 'Nor Munira Binti Mahmood',
        );
        const header = MjpauMinutesHeader(
          mjpauCycle: 'MJPAU Cycle 09/2026',
          meetingDate: '15 Oct 2026',
          minutesReference: 'MIN-MJPAU-2026/09-ITEM-6.2',
          dateReceived: '16 Oct 2026',
          recordedBy: 'Nor Munira Binti Mahmood',
          verifiedBy: 'Prototype Manager',
        );
        govVm.recordMjpauPerCaseDecisions(
          header: header,
          caseDecisions: {
            caseId: MjpauCaseDecisionInput(
              caseId: caseId,
              decisionOutcome: MjpauDecisionOutcome.diluluskan.label,
            ),
          },
        );

        final sarahCase = govVm.cases.firstWhere((c) => c.id == caseId);
        expect(sarahCase.operationalHandoff, isNotNull);
        expect(
          sarahCase.operationalHandoff!.tasks.where((t) => t.isCompleted),
          isEmpty,
        );

        // Before acceptance, CAND-8823 is under outgoing supervisor Prof. Dr. Ismail bin Zakaria
        expect(
          SupervisionResolver.isSuperviseeOf('ACAD-ISMAIL-ZAKARIA', 'CAND-8823'),
          isTrue,
        );
        expect(
          SupervisionResolver.isSuperviseeOf('ACAD-SITI-RAHMAH', 'CAND-8823'),
          isFalse,
        );

        // Open Admin Supervision Execution & Official Letter Preview Workspace
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GovernanceHandoffExecutionModal(
                governanceCase: sarahCase,
                viewModel: govVm,
              ),
            ),
          ),
        );
        await tester.pump();

        // Admin sees who the appointed supervisor & outgoing supervisor are + live letter preview BEFORE dispatch
        expect(
          find.text('Supervision Execution & Official Letter Preview Workspace'),
          findsOneWidget,
        );
        expect(find.textContaining('Assoc. Prof. Dr. Siti Rahmah'), findsWidgets);
        expect(find.textContaining('Prof. Dr. Ismail bin Zakaria'), findsWidgets);
        expect(
          find.text('Outgoing End-of-Service Statement'),
          findsOneWidget,
        );

        // Admin dispatches Step 1 (Appointment Letter + End-of-Service Notice)
        await tester.tap(
          find.byKey(const ValueKey('dispatch_supervision_letters_GOV-STAGE-003')),
        );
        await tester.pump();

        // Verify notifications delivered to Siti Rahmah & Ismail bin Zakaria
        final rahmahNotifs = OrbitNotificationService.instance
            .getNotifications('supervisor_siti_rahmah');
        expect(
          rahmahNotifs.any((n) => n.title.contains('Siti Sarah binti Wan')),
          isTrue,
        );
        final ismailNotifs = OrbitNotificationService.instance
            .getNotifications('supervisor_ismail_zakaria');
        expect(
          ismailNotifs.any((n) => n.title.contains('End-of-Service Statement')),
          isTrue,
        );

        // Switch persona to Assoc. Prof. Dr. Siti Rahmah and open Supervisor Workspace
        InstitutionConfig.activeProfileNotifier.value =
            InstitutionConfig.supervisorSitiRahmahProfile;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SupervisorWorkspaceView(
                viewModel: appVm,
                supervisorName: 'Assoc. Prof. Dr. Siti Rahmah',
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.textContaining(
            'OFFICIAL SUPERVISION APPOINTMENT OFFER AWAITING YOUR ACCEPTANCE',
          ),
          findsOneWidget,
        );

        // Siti Rahmah clicks "Accept & Sign Slip"
        await tester.tap(
          find.byKey(const ValueKey('overview_accept_offer_OFFER-SVN-GOV-STAGE-003')),
        );
        await tester.pump();

        // 1. Admin & Officer automatically notified
        final managerNotifs =
            OrbitNotificationService.instance.getNotifications('manager');
        expect(
          managerNotifs.any(
            (n) =>
                n.title.contains('Supervision Appointment Accepted') &&
                n.message.contains('SLIP-SVN-CAND-8823-MJPAU09'),
          ),
          isTrue,
        );

        // 2. Step 2 in Governance Operational Handoff auto-completed (2/2 COMPLETED)
        final completedSarahCase = govVm.cases.firstWhere((c) => c.id == caseId);
        expect(
          completedSarahCase.operationalHandoff!.tasks
              .every((t) => t.isCompleted),
          isTrue,
        );

        // 3. Candidate automatically assigned to Assoc. Prof. Dr. Siti Rahmah with prior progress continuity
        expect(
          SupervisionResolver.isSuperviseeOf('ACAD-SITI-RAHMAH', 'CAND-8823'),
          isTrue,
        );
        final rahmahSupervisees =
            appVm.getDynamicSupervisees('Assoc. Prof. Dr. Siti Rahmah');
        expect(
          rahmahSupervisees.any(
            (s) =>
                s.candidateId == 'CAND-8823' &&
                s.latestProgressStatus.contains('Prior Progress Transferred'),
          ),
          isTrue,
        );

        // 4. Outgoing supervisor Prof. Dr. Ismail bin Zakaria no longer has active supervision,
        //    but retains CAND-8823 as Archived — Former Supervisee for credentials/claims
        expect(
          SupervisionResolver.isSuperviseeOf('ACAD-ISMAIL-ZAKARIA', 'CAND-8823'),
          isFalse,
        );
        expect(
          SupervisionResolver.getArchivedAppointmentsForSupervisor(
            'ACAD-ISMAIL-ZAKARIA',
          ).any((a) => a.candidateId == 'CAND-8823'),
          isTrue,
        );

        InstitutionConfig.activeProfileNotifier.value =
            InstitutionConfig.supervisorIsmailZakariaProfile;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SupervisorWorkspaceView(
                viewModel: appVm,
                supervisorName: 'Prof. Dr. Ismail bin Zakaria',
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.text(
            'Archived Former Supervisees (Personal Credential & Claim Record)',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Archived — Former Supervisee (Credential & Claim Eligible)',
          ),
          findsOneWidget,
        );

        // 5. Signed Acceptance Slip is recorded in Admin's Candidate Folder, NOT in Candidate view
        InstitutionConfig.activeProfileNotifier.value =
            InstitutionConfig.managerProfile;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AdminCandidate360View(
                candidateId: 'CAND-8823',
                candidateName: 'Siti Sarah binti Wan',
                programme: 'Doctor of Philosophy (Business Administration)',
                faculty: 'Faculty of Business and Management (FBM)',
                intake: 'January 2024 (Sem 5)',
                currentStage: 'Proposal Development Stage',
                researchTitle:
                    'Fintech Adoption in Micro-Enterprises Across ASEAN Markets',
                viewModel: appVm,
                isModal: true,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text('ADMIN CONFIDENTIAL GOVERNANCE & APPOINTMENT FOLDER'),
          findsOneWidget,
        );
        expect(
          find.textContaining('SLIP-SVN-CAND-8823-MJPAU09.pdf'),
          findsOneWidget,
        );

        // Switch to Candidate Persona -> Confidential folder & Acceptance Slip strictly hidden!
        InstitutionConfig.activeProfileNotifier.value =
            InstitutionConfig.candidateProfile;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AdminCandidate360View(
                candidateId: 'CAND-8823',
                candidateName: 'Siti Sarah binti Wan',
                programme: 'Doctor of Philosophy (Business Administration)',
                faculty: 'Faculty of Business and Management (FBM)',
                intake: 'January 2024 (Sem 5)',
                currentStage: 'Proposal Development Stage',
                researchTitle:
                    'Fintech Adoption in Micro-Enterprises Across ASEAN Markets',
                viewModel: appVm,
                isModal: true,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text('ADMIN CONFIDENTIAL GOVERNANCE & APPOINTMENT FOLDER'),
          findsNothing,
        );
        expect(
          find.textContaining('SLIP-SVN-CAND-8823-MJPAU09.pdf'),
          findsNothing,
        );
      },
    );
  });
}
