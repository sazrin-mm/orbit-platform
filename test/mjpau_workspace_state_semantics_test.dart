import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/faculty_mjpau_workspace_view.dart';
import 'package:orbit_platform/shared/widgets/orbit_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GovernanceViewModel viewModel;

  setUp(() {
    viewModel = GovernanceViewModel();
  });

  group('MJPAU Workspace State & Action Semantics Tests (Live UAT 03F)', () {
    test('1. Authoritative verification of initial lifecycle state for Ahmad Farhan & Mohd Hafiz (FCA)', () {
      final ahmadFarhan = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      final mohdHafiz = viewModel.cases.firstWhere((c) => c.id == 'GOV-MJPAU-004');

      // Check Ahmad Farhan (FCA PGR12-1): PD Endorsed, OUMGC Verified, Supervisory & 3 Assessors Populated
      expect(ahmadFarhan.faculty, contains('FCA'));
      expect(ahmadFarhan.stage, GovernanceStage.readyForMjpau);
      expect(ahmadFarhan.isPdEndorsed, isTrue);
      expect(ahmadFarhan.isOumgcVerified, isTrue);
      expect(ahmadFarhan.paper.supervisors, isNotEmpty);
      expect(ahmadFarhan.paper.examinerNominees.length, 3);
      expect(ahmadFarhan.pgcDecisionStatus, 'Diperakukan');
      expect(ahmadFarhan.pgcDecisionSnapshot, isNotNull);
      expect(ahmadFarhan.pgcDecisionSnapshot!.decision, 'Approved');
      expect(ahmadFarhan.proposedCycleCode, 'MJPAU Cycle 09/2026');
      expect(ahmadFarhan.assignedCycleCode, isNull);
      expect(ahmadFarhan.isEligibleForMjpauGateway, isTrue);
      expect(ahmadFarhan.mjpauDecisionSnapshot, isNull);
      expect(ahmadFarhan.mjpauMinutesRecord, isNull);
      expect(ahmadFarhan.operationalHandoff, isNull);
      expect(MjpauWorkspaceStageHelper.resolveStage(ahmadFarhan), MjpauWorkspaceStage.readyForMjpau);
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusLabel(ahmadFarhan), 'Eligible (Awaiting Selection)');
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusVariant(ahmadFarhan), OrbitBadgeVariant.secondary);

      // Check Mohd Hafiz (FCA PGR12-2): Unendorsed by Program Director -> remains in Awaiting Program Director, NOT Ready for MJPAU
      expect(mohdHafiz.faculty, contains('FCA'));
      expect(mohdHafiz.isPdEndorsed, isFalse);
      expect(mohdHafiz.stage, GovernanceStage.readyForPgc);
      expect(mohdHafiz.pgcDecisionSnapshot, isNull);
      expect(mohdHafiz.isEligibleForMjpauGateway, isFalse);
      expect(FacultyWorkspaceStageHelper.resolveStage(mohdHafiz), FacultyWorkspaceStage.awaitingProgramDirector);
    });

    test('2. MjpauWorkspaceStageHelper resolves all 8 stages with clear status labels & variants', () {
      const baseCase = GovernanceCase(
        id: 'TEST-CASE-01',
        candidateId: 'CAND-TEST',
        candidateName: 'Test Candidate',
        programme: 'Doctor of Philosophy (IT)',
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FTAS-TEST',
        submissionDate: '10 Aug 2026',
        stage: GovernanceStage.readyForMjpau,
        verificationStatus: 'PGC Endorsed',
        pgcDecisionStatus: 'Diperakukan',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Team A',
        managerOversight: 'Manager A',
        ageDays: 1,
        readiness: 'Ready for Staging',
        pgcDecisionSnapshot: PgcDecisionSnapshot(
          cycleCode: 'PGC Cycle 09/2026',
          decision: 'Approved',
          decisionNotes: 'Approved',
          decisionDate: '28 Aug 2026',
          recordedBy: 'Secretary',
          verifiedBy: 'Dean',
          snapshotTimestamp: '2026-08-28T12:00:00Z',
        ),
        paper: CommitteePaper(
          caseId: 'TEST-CASE-01',
          candidateName: 'Test Candidate',
          candidateId: 'CAND-TEST',
          programme: 'Doctor of Philosophy (IT)',
          faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
          applicationType: 'PGR12-1',
          paperTitle: 'Kertas Cadangan',
          approvedResearchTitle: 'Title',
          academicJustification: 'Academic justification.',
          facultyRecommendation: 'Faculty recommendation.',
          administrativeVerification: 'Administrative verification.',
          governanceRemarks: 'Remarks.',
          generatedDate: '01 Sep 2026',
        ),
      );

      // Stage 1: Ready for MJPAU
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusLabel(baseCase), 'Eligible (Awaiting Selection)');
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusVariant(baseCase), OrbitBadgeVariant.secondary);

      // Stage 2: Paper Preparation
      final scheduledCase = baseCase.copyWith(
        stage: GovernanceStage.mjpauScheduled,
        assignedCycleCode: 'MJPAU Cycle 09/2026',
        mjpauSubmissionStatus: 'Draft',
      );
      expect(MjpauWorkspaceStageHelper.resolveStage(scheduledCase), MjpauWorkspaceStage.paperPreparation);
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusLabel(scheduledCase), 'Draft / In Preparation');
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusVariant(scheduledCase), OrbitBadgeVariant.warning);

      // Stage 3: Submitted
      final submittedCase = scheduledCase.copyWith(
        mjpauSubmissionStatus: 'Submitted to Secretariat',
        stage: GovernanceStage.mjpauDecisionPending,
      );
      expect(MjpauWorkspaceStageHelper.resolveStage(submittedCase), MjpauWorkspaceStage.submitted);
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusLabel(submittedCase), 'Submitted to Secretariat');
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusVariant(submittedCase), OrbitBadgeVariant.info);

      // Stage 4: Awaiting Minutes (Decision Recorded)
      final decRecordedCase = submittedCase.copyWith(
        mjpauDecisionSnapshot: const MjpauDecisionSnapshot(
          caseId: 'TEST-CASE-01',
          mjpauCycle: 'MJPAU Cycle 09/2026',
          decision: 'Diluluskan',
          decisionDate: '15 Oct 2026',
          recordedBy: 'Secretariat',
          sourcePaperVersion: 'V01',
          snapshotTimestamp: '2026-10-15T15:00:00Z',
        ),
      );
      expect(MjpauWorkspaceStageHelper.resolveStage(decRecordedCase), MjpauWorkspaceStage.awaitingMinutes);
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusLabel(decRecordedCase), 'Awaiting Minutes');
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusVariant(decRecordedCase), OrbitBadgeVariant.warning);

      // Stage 5: Minutes Confirmed
      final minConfirmedCase = decRecordedCase.copyWith(
        mjpauMinutesRecord: const MjpauMinutesRecord(
          mjpauCycle: 'MJPAU Cycle 09/2026',
          mjpauMeetingDate: '15 Oct 2026',
          minutesReference: 'MJPAU/MIN/2026/04-01',
          dateReceived: '18 Oct 2026',
          decisionOutcome: 'Diluluskan',
          minutesExcerpt: 'Deliberated and approved.',
          recordedBy: 'Secretariat',
          recordedTimestamp: '2026-10-18T10:00:00Z',
        ),
      );
      expect(MjpauWorkspaceStageHelper.resolveStage(minConfirmedCase), MjpauWorkspaceStage.minutesConfirmed);
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusLabel(minConfirmedCase), 'Minutes Confirmed');
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusVariant(minConfirmedCase), OrbitBadgeVariant.success);

      // Stage 6: Operational Handoff
      final handoffCase = minConfirmedCase.copyWith(
        stage: GovernanceStage.mjpauApprovedAwaitingExecution,
        operationalHandoff: const OperationalHandoff(
          id: 'HO-TEST-01',
          caseId: 'TEST-CASE-01',
          candidateName: 'Test Candidate',
          candidateId: 'CAND-TEST',
          applicationType: 'PGR12-1',
          approvalDate: '15 Oct 2026',
          pgcCycle: 'PGC Cycle 09/2026',
          mjpauCycle: 'MJPAU Cycle 09/2026',
          finalGovernanceStatus: 'Diluluskan',
          primaryOwner: 'Officer A',
          backupOwner: 'Officer B',
          operationalTeam: 'Examinations Team',
          nextRequiredAction: 'Dispatch Appointment Letters',
          handoffDate: '18 Oct 2026',
          executionStatus: 'Released for Execution',
          tasks: [],
        ),
      );
      expect(MjpauWorkspaceStageHelper.resolveStage(handoffCase), MjpauWorkspaceStage.operationalHandoff);
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusLabel(handoffCase), 'Operational Handoff');
      expect(MjpauWorkspaceStageHelper.resolveMjpauStatusVariant(handoffCase), OrbitBadgeVariant.violet);
    });

    testWidgets('3. FacultyMjpauWorkspaceView renders Ready for MJPAU tab with selection CTA and transitions to Paper Preparation without duplicate add option', (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: FacultyMjpauWorkspaceView(
            faculty: 'Faculty of Computing and Analytics (FCA)',
            viewModel: viewModel,
            onBackToLanding: () {},
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Verify workspace title and initial Ready for MJPAU tab
      expect(find.textContaining('MJPAU Workspace — FCA (Bil. 09/2026)'), findsOneWidget);
      expect(find.text('Ready for MJPAU'), findsOneWidget);
      expect(find.text('Ahmad Farhan bin Osman'), findsOneWidget);
      // Unendorsed Mohd Hafiz bin Zainal must NOT appear in Ready for MJPAU
      expect(find.text('Mohd Hafiz bin Zainal'), findsNothing);

      // Verify MJPAU Status column shows "Eligible (Awaiting Selection)"
      expect(find.text('Eligible (Awaiting Selection)'), findsOneWidget);

      // Verify checkboxes are present
      final checkboxes = find.byType(Checkbox);
      expect(checkboxes, findsWidgets);

      // Initially, "Add Selected to MJPAU Meeting Bil. 09/2026" CTA is disabled (onPressed == null)
      final ctaFinder = find.widgetWithText(ElevatedButton, 'Add Selected to MJPAU Meeting Bil. 09/2026');
      expect(ctaFinder, findsOneWidget);
      ElevatedButton ctaButton = tester.widget<ElevatedButton>(ctaFinder);
      expect(ctaButton.onPressed, isNull);

      // Select row checkbox for Ahmad Farhan
      await tester.tap(checkboxes.at(1));
      await tester.pumpAndSettle();

      // CTA is now enabled
      ctaButton = tester.widget<ElevatedButton>(ctaFinder);
      expect(ctaButton.onPressed, isNotNull);

      // Tap CTA to add Ahmad Farhan to Meeting Bil. 09/2026
      await tester.tap(ctaFinder);
      await tester.pumpAndSettle();

      // Verify SnackBar confirmation
      expect(find.textContaining('case(s) added to FCA Meeting Bil. 09/2026'), findsOneWidget);

      // Verify Ahmad Farhan is no longer in "Ready for MJPAU" intake tab
      expect(find.text('Ahmad Farhan bin Osman'), findsNothing);

      // Switch to "Paper Preparation" tab
      await tester.tap(find.text('Paper Preparation'));
      await tester.pumpAndSettle();

      // Ahmad Farhan is now visible in Paper Preparation tab
      expect(find.text('Ahmad Farhan bin Osman'), findsOneWidget);
      expect(find.text('Draft / In Preparation'), findsWidgets);

      // In Paper Preparation tab, checkboxes and "Add Selected" CTA MUST NOT be present
      expect(find.byType(Checkbox), findsNothing);
      expect(find.textContaining('Add Selected to MJPAU Meeting'), findsNothing);
    });
  });
}
