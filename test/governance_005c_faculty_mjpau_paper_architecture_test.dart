import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/governance_centre_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/mjpau_cycle_workspace.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  group('Governance 005C — MJPAU Faculty Paper Architecture Suite (Load 016 Corrected)', () {
    late MockGovernanceRepository repository;
    late GovernanceViewModel viewModel;

    setUp(() {
      SharedStorageService.clear();
      MockGovernanceRepository.resetPersistedData();
      repository = MockGovernanceRepository();
      viewModel = GovernanceViewModel(repository: repository);
    });

    // =========================================================================
    // A & J: MJPAU 09/2026 & DYNAMIC DERIVATION FROM MEETING RECORD
    // =========================================================================
    test('A & J. Active MJPAU meeting renders Bil. 09/2026 dynamically from meeting record without hard-coded fallbacks', () {
      final activeMjpau = viewModel.activeMjpauCycle;
      expect(activeMjpau, isNotNull);
      expect(activeMjpau!.cycleCode, equals('MJPAU Cycle 09/2026'));
      expect(viewModel.activeMjpauCycleCode, equals('MJPAU Cycle 09/2026'));

      final meetingTitle = GovernanceMeetingHelper.formatMeetingTitle(activeMjpau.committee, activeMjpau.cycleCode);
      expect(meetingTitle, equals('MJPAU Meeting Bil. 09/2026'));

      final meetingNumber = GovernanceMeetingHelper.formatMeetingNumber(activeMjpau.cycleCode);
      expect(meetingNumber, equals('Bil. 09/2026'));
    });

    // =========================================================================
    // B & C: INHERITANCE OF PARENT MEETING IDENTITY & NO INDEPENDENT COUNTER
    // =========================================================================
    test('B & C. All faculty papers inherit parent meeting reference (09/2026) without independent sequence counters', () {
      final summaries = viewModel.allFacultyMjpauSummaries;
      expect(summaries.length, equals(5));

      final activeMeetingNum = GovernanceMeetingHelper.formatMeetingNumber(viewModel.activeMjpauCycleCode);
      expect(activeMeetingNum, equals('Bil. 09/2026'));

      for (final s in summaries) {
        // Every faculty summary inherits the parent meeting number 09/2026 with faculty code in reference
        expect(s.mjpauMeetingRef, equals('Bil. 09/2026'));
        expect(s.paperReference, equals('KERTAS MJPAU ${s.facultyShort} BIL. 09/2026'));
      }

      // If a paper is compiled for FoE, FBM, FSSH, FTAS, each paper inherits the exact meeting number 09/2026 with faculty code
      final foePaper = viewModel.getFacultyMjpauMasterPaper('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      expect(foePaper.paperReference, equals('KERTAS MJPAU FoE BIL. 09/2026'));
      expect(foePaper.runningFooterText, contains('Bil. 09/2026'));

      final fbmPaper = viewModel.getFacultyMjpauMasterPaper('Faculty of Business and Management (FBM)', cycleCode: 'MJPAU Cycle 09/2026');
      expect(fbmPaper.paperReference, equals('KERTAS MJPAU FBM BIL. 09/2026'));
      expect(fbmPaper.runningFooterText, contains('Bil. 09/2026'));
    });

    // =========================================================================
    // D: ZERO-CASE FACULTY IN 09/2026 (NO PAPER GENERATED)
    // =========================================================================
    test('D. FCA with zero cases in MJPAU 09/2026 displays No Cases and generates no paper', () {
      final fcaSummary = viewModel.getFacultyMjpauSummary('Faculty of Computing and Analytics (FCA)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(fcaSummary.selectedCasesCount, equals(0));
      expect(fcaSummary.hasZeroCases, isTrue);
      expect(fcaSummary.paperStatus, equals('No Cases'));

      final inMeetingCases = viewModel.getFacultyMjpauInMeetingCases('Faculty of Computing and Analytics (FCA)', 'MJPAU Cycle 09/2026');
      expect(inMeetingCases, isEmpty);
    });

    // =========================================================================
    // E: ZERO-CASE CONTINUITY & NEXT MEETING JUMP TO 10/2026 (NO BACKFILL)
    // =========================================================================
    test('E. FCA with cases in MJPAU 10/2026 generates its 10/2026 paper directly without backfilling 09/2026', () {
      // Simulate adding a case for FCA in MJPAU Meeting 10/2026
      const fcaCase = GovernanceCase(
        id: 'CASE-FCA-1001',
        candidateId: 'CAND-FCA-1001',
        candidateName: 'FCA Test Candidate',
        programme: 'Doctor of Philosophy (Information Technology)',
        faculty: 'Faculty of Computing and Analytics (FCA)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FCA-001',
        submissionDate: '2026-09-01',
        stage: GovernanceStage.readyForMjpau,
        verificationStatus: '100% Verified in M02',
        currentOwner: 'Owner',
        backupOwner: 'Backup',
        team: 'Team',
        managerOversight: 'Manager',
        ageDays: 5,
        pgcDecisionStatus: 'Diperakukan',
        pgcMeetingRef: 'Bil. 09/2026',
        readiness: 'Ready for MJPAU Paper Preparation',
        paper: CommitteePaper(
          caseId: 'CASE-FCA-1001',
          candidateName: 'FCA Test Candidate',
          candidateId: 'CAND-FCA-1001',
          programme: 'Doctor of Philosophy (Information Technology)',
          faculty: 'Faculty of Computing and Analytics (FCA)',
          applicationType: 'PGR01',
          paperTitle: 'Title',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Justification',
          facultyRecommendation: 'Recommendation',
          administrativeVerification: 'Verification',
          governanceRemarks: 'Remarks',
          generatedDate: '2026-09-01',
        ),
      );

      // Add FCA case to viewModel
      repository.saveCase(fcaCase);
      viewModel = GovernanceViewModel(repository: repository);
      // Add case directly into 10/2026
      viewModel.addCasesToFacultyMjpauMeeting([fcaCase.id], 'Faculty of Computing and Analytics (FCA)', 'MJPAU Cycle 10/2026');

      // The 10/2026 FCA summary generates directly with 10/2026 reference
      final fcaSummary10 = viewModel.getFacultyMjpauSummary('Faculty of Computing and Analytics (FCA)', cycleCode: 'MJPAU Cycle 10/2026');
      expect(fcaSummary10.mjpauMeetingRef, equals('Bil. 10/2026'));
      expect(fcaSummary10.paperReference, equals('KERTAS MJPAU FCA BIL. 10/2026'));

      // The 09/2026 FCA summary remains zero cases (no backfill or placeholder)
      final fcaSummary09 = viewModel.getFacultyMjpauSummary('Faculty of Computing and Analytics (FCA)', cycleCode: 'MJPAU Cycle 09/2026');
      expect(fcaSummary09.selectedCasesCount, equals(0));
      expect(fcaSummary09.hasZeroCases, isTrue);
    });

    // =========================================================================
    // F: PGC & MJPAU PROVENANCE INDEPENDENCE (PGC 09/2026 -> MJPAU 10/2026)
    // =========================================================================
    test('F. PGC 09/2026 case proceeding to MJPAU 10/2026 preserves both independent provenance references', () {
      const testCase = GovernanceCase(
        id: 'CASE-PROV-002',
        candidateId: 'C-PROV2',
        candidateName: 'Delayed Destination Candidate',
        programme: 'Doctor of Education',
        faculty: 'Faculty of Education (FoE)',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-PGR01-002',
        submissionDate: '2026-09-01',
        stage: GovernanceStage.mjpauScheduled,
        verificationStatus: '100% Verified in M02',
        currentOwner: 'Owner',
        backupOwner: 'Backup',
        team: 'Team',
        managerOversight: 'Manager',
        ageDays: 5,
        assignedCycleCode: 'MJPAU Cycle 10/2026',
        pgcMeetingRef: 'Bil. 09/2026',
        mjpauMeetingRef: 'Bil. 10/2026',
        readiness: 'Ready for MJPAU Paper Preparation',
        paper: CommitteePaper(
          caseId: 'CASE-PROV-002',
          candidateName: 'Delayed Destination Candidate',
          candidateId: 'C-PROV2',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education (FoE)',
          applicationType: 'PGR01',
          paperTitle: 'Title',
          approvedResearchTitle: 'Research Title',
          academicJustification: 'Justification',
          facultyRecommendation: 'Recommendation',
          administrativeVerification: 'Verification',
          governanceRemarks: 'Remarks',
          generatedDate: '2026-09-01',
        ),
        pgcDecisionStatus: 'Diperakukan',
      );

      // PGC source is Bil. 09/2026
      expect(testCase.pgcSourceMeetingReference, equals('Bil. 09/2026'));
      expect(testCase.pgcSourceMeetingTitle, equals('PGC Meeting Bil. 09/2026'));

      // MJPAU destination is Bil. 10/2026
      expect(testCase.mjpauDestinationMeetingReference, equals('Bil. 10/2026'));
      expect(testCase.mjpauDestinationMeetingTitle, equals('MJPAU Meeting Bil. 10/2026'));

      // PGC is NOT overwritten by MJPAU
      expect(testCase.pgcSourceMeetingReference, isNot(equals(testCase.mjpauDestinationMeetingReference)));
    });

    // =========================================================================
    // G, H, I: MJPAU MEETING INDEPENDENCE / EXISTENCE
    // =========================================================================
    test('G. MJPAU meeting can exist with zero PGC-linked cases', () {
      const independentCycle = CommitteeCycle(
        id: 'mjpau_11_2026',
        committee: CommitteeType.mjpau,
        cycleCode: 'MJPAU Cycle 11/2026',
        meetingDate: '19 Nov 2026',
        meetingTime: '2:30 PM - 5:30 PM',
        venue: 'Chancellery Room',
        googleMeetUrl: 'https://meet.google.com/oum-mjpau-1126',
        cycleOwner: 'Secretariat',
        status: CycleLifecycleStatus.draftCycle,
        caseCount: 0,
        agendaStatus: 'Draft Docket',
        paperBundleStatus: 'Draft Ready',
        decisionCompletionStatus: '0 / 0 Decisions Recorded',
      );

      expect(independentCycle.committee, equals(CommitteeType.mjpau));
      expect(GovernanceMeetingHelper.formatMeetingTitle(independentCycle.committee, independentCycle.cycleCode),
          equals('MJPAU Meeting Bil. 11/2026'));
    });

    test('H. MJPAU meeting can exist when no PGC meeting exists for that period', () {
      // Formatted title and reference do not require a corresponding PGC meeting
      final title = GovernanceMeetingHelper.formatMeetingTitle(CommitteeType.mjpau, 'MJPAU Cycle 12/2026');
      expect(title, equals('MJPAU Meeting Bil. 12/2026'));
      final ref = GovernanceMeetingHelper.formatFacultyPaperReference('MJPAU Cycle 12/2026');
      expect(ref, equals('KERTAS MJPAU BIL. 12/2026'));
    });

    test('I. MJPAU meeting can exist with zero OUMGC faculty papers', () {
      final summaries = OrbitFaculty.allFaculties.map((f) => viewModel.getFacultyMjpauSummary(f, cycleCode: 'MJPAU Cycle 99/2026')).toList();
      expect(summaries.length, equals(5));
      for (final s in summaries) {
        expect(s.selectedCasesCount, equals(0));
      }
      // Zero papers generated
      for (final f in OrbitFaculty.allFaculties) {
        final inMeeting = viewModel.getFacultyMjpauInMeetingCases(f, 'MJPAU Cycle 99/2026');
        expect(inMeeting, isEmpty);
      }
    });

    // =========================================================================
    // 7: DECEMBER MEETING SUPPORT (NOT HARDCODED AS IMPOSSIBLE)
    // =========================================================================
    test('7. System supports exceptional December MJPAU meetings without hard-coded month block', () {
      const decCycle = CommitteeCycle(
        id: 'mjpau_12_2026',
        committee: CommitteeType.mjpau,
        cycleCode: 'MJPAU Cycle 12/2026',
        meetingDate: '17 Dec 2026',
        meetingTime: '2:30 PM - 5:30 PM',
        venue: 'Chancellery Room',
        googleMeetUrl: 'https://meet.google.com/oum-mjpau-1226',
        cycleOwner: 'Secretariat',
        status: CycleLifecycleStatus.draftCycle,
        caseCount: 0,
        agendaStatus: 'Draft Docket',
        paperBundleStatus: 'Draft Ready',
        decisionCompletionStatus: '0 / 0 Decisions Recorded',
      );

      expect(GovernanceMeetingHelper.formatMeetingNumber(decCycle.cycleCode), equals('Bil. 12/2026'));
      expect(GovernanceMeetingHelper.formatMeetingTitle(CommitteeType.mjpau, decCycle.cycleCode),
          equals('MJPAU Meeting Bil. 12/2026'));
      expect(GovernanceMeetingHelper.formatFacultyPaperReference(decCycle.cycleCode),
          equals('KERTAS MJPAU BIL. 12/2026'));
    });

    // =========================================================================
    // K: EXISTING LOAD 016 FACULTY INVARIANTS PRESERVED
    // =========================================================================
    test('K1. Each faculty paper maintains independent selected cases', () {
      final foeCases = viewModel.getFacultyMjpauInMeetingCases('Faculty of Education (FoE)', 'MJPAU Cycle 09/2026');
      final fbmCases = viewModel.getFacultyMjpauInMeetingCases('Faculty of Business and Management (FBM)', 'MJPAU Cycle 09/2026');

      for (final c in foeCases) {
        expect(c.facultyShort, equals('FoE'));
      }
      for (final c in fbmCases) {
        expect(c.facultyShort, equals('FBM'));
      }

      final foeIds = foeCases.map((c) => c.id).toSet();
      final fbmIds = fbmCases.map((c) => c.id).toSet();
      expect(foeIds.intersection(fbmIds), isEmpty);
    });

    test('K2. FoE V02 revision does not alter FBM V01', () {
      final foeEligible = viewModel.getFacultyMjpauEligibleCases('Faculty of Education (FoE)');
      if (foeEligible.isNotEmpty) {
        viewModel.addCasesToFacultyMjpauMeeting([foeEligible.first.id], 'Faculty of Education (FoE)', 'MJPAU Cycle 09/2026');
      }

      // Submit FoE paper
      viewModel.submitFacultyMjpauPaperToSecretariat('Faculty of Education (FoE)', 'MJPAU Cycle 09/2026');
      
      // Authorise revision for FoE
      viewModel.createFacultyMjpauPaperRevision(
        faculty: 'Faculty of Education (FoE)',
        cycleCode: 'MJPAU Cycle 09/2026',
        reason: 'Administrative correction requested by Dean',
        authorisedOfficer: 'Dean of Education',
      );

      final foeSummary = viewModel.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      final fbmSummary = viewModel.getFacultyMjpauSummary('Faculty of Business and Management (FBM)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(foeSummary.paperVersion, equals('V02'));
      expect(fbmSummary.paperVersion, equals('V01'));
    });

    test('K3. Faculty submission can occur independently', () {
      final foeEligible = viewModel.getFacultyMjpauEligibleCases('Faculty of Education (FoE)');
      if (foeEligible.isNotEmpty) {
        viewModel.addCasesToFacultyMjpauMeeting([foeEligible.first.id], 'Faculty of Education (FoE)', 'MJPAU Cycle 09/2026');
      }

      // Submit FoE
      final submitSuccess = viewModel.submitFacultyMjpauPaperToSecretariat('Faculty of Education (FoE)', 'MJPAU Cycle 09/2026');
      expect(submitSuccess, isTrue);

      final foeSummary = viewModel.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      final fbmSummary = viewModel.getFacultyMjpauSummary('Faculty of Business and Management (FBM)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(foeSummary.isSubmitted, isTrue);
      expect(foeSummary.submissionStatus, equals('Submitted to Secretariat'));
      expect(fbmSummary.isSubmitted, isFalse);
    });

    testWidgets('K4. UI renders MJPAU Meeting Bil. 09/2026 Workspace and No Consolidated Paper Bundle', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MjpauCycleWorkspace(
                viewModel: viewModel,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Meeting header dynamically displays Bil. 09/2026
      expect(find.textContaining('MJPAU Meeting Bil. 09/2026 Workspace'), findsOneWidget);

      // Consolidated Master Paper / Meeting Pack should NOT exist
      expect(find.text('Consolidated Master Paper'), findsNothing);
      expect(find.text('Consolidated Meeting Pack'), findsNothing);
      expect(find.text('Consolidated Paper Bundle'), findsNothing);

      // Faculty-based workspace title and cards exist
      expect(find.textContaining('Faculty Agenda Paper Architecture'), findsOneWidget);
      expect(find.text('Faculty of Education (FoE)'), findsWidgets);
      expect(find.text('Faculty of Business and Management (FBM)'), findsWidgets);
    });

    test('K5. Canonical Faculty Paper Reference naming format across all five faculties', () {
      final foeSummary = viewModel.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      final fbmSummary = viewModel.getFacultyMjpauSummary('Faculty of Business and Management (FBM)', cycleCode: 'MJPAU Cycle 09/2026');
      final fsshSummary = viewModel.getFacultyMjpauSummary('Faculty of Social Sciences & Humanities (FSSH)', cycleCode: 'MJPAU Cycle 09/2026');
      final ftasSummary = viewModel.getFacultyMjpauSummary('Faculty of Technology & Applied Sciences (FTAS)', cycleCode: 'MJPAU Cycle 09/2026');
      final fcaSummary = viewModel.getFacultyMjpauSummary('Faculty of Computing and Analytics (FCA)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(foeSummary.paperReference, equals('KERTAS MJPAU FoE BIL. 09/2026'));
      expect(fbmSummary.paperReference, equals('KERTAS MJPAU FBM BIL. 09/2026'));
      expect(fsshSummary.paperReference, equals('KERTAS MJPAU FSSH BIL. 09/2026'));
      expect(ftasSummary.paperReference, equals('KERTAS MJPAU FTAS BIL. 09/2026'));
      expect(fcaSummary.paperReference, equals('KERTAS MJPAU FCA BIL. 09/2026'));
    });

    testWidgets('K6. Top Governance Context Badge displays MJPAU Meeting Bil. 09/2026 on MJPAU Tab', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: GovernanceCentreView(
            viewModel: viewModel,
            initialTab: 2, // MJPAU Meeting Tab
            onNavigateToDashboard: () {},
            onNavigateToApplications: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Top badge beside ORB-UI-M03 displays MJPAU Meeting Bil. 09/2026
      expect(find.text('MJPAU Meeting Bil. 09/2026'), findsWidgets);
    });

    test('K7. PGC 09/2026 cases are eligible for same-cycle MJPAU 09/2026 meeting with matching numeric references', () {
      final foeEligible = viewModel.getFacultyMjpauEligibleCases('Faculty of Education (FoE)');
      expect(foeEligible, isNotEmpty);
      final foeCase = foeEligible.firstWhere((c) => c.id == 'GOV-PGC-008');
      expect(foeCase.candidateName, equals('Nurul Huda binti Mansor'));
      expect(foeCase.candidateId, equals('CAND-8809'));

      // Provenance checks: source PGC 09/2026
      expect(foeCase.pgcDecisionSnapshot, isNotNull);
      expect(foeCase.pgcDecisionSnapshot!.cycleCode, equals('PGC Cycle 09/2026'));
      expect(foeCase.pgcDecisionSnapshot!.isApproved, isTrue);
      expect(foeCase.pgcSourceMeetingReference, equals('Bil. 09/2026'));
      expect(foeCase.pgcSourceMeetingTitle, equals('PGC Meeting Bil. 09/2026'));

      // Destination proposed is MJPAU 09/2026
      expect(foeCase.proposedCycleCode, equals('MJPAU Cycle 09/2026'));
      expect(foeCase.isEligibleForMjpauGateway, isTrue);

      final fbmEligible = viewModel.getFacultyMjpauEligibleCases('Faculty of Business and Management (FBM)');
      expect(fbmEligible, isNotEmpty);
      final fbmCase = fbmEligible.firstWhere((c) => c.id == 'GOV-MJPAU-002');
      expect(fbmCase.candidateName, equals('Siti Sarah binti Idris'));

      final ftasEligible = viewModel.getFacultyMjpauEligibleCases('Faculty of Technology & Applied Sciences (FTAS)');
      expect(ftasEligible.length, equals(2));
      expect(ftasEligible.any((c) => c.id == 'GOV-MJPAU-003' && c.candidateName == 'Ahmad Farhan bin Osman'), isTrue);
      expect(ftasEligible.any((c) => c.id == 'GOV-MJPAU-004' && c.candidateName == 'Mohd Hafiz bin Zainal'), isTrue);

      // Verify all 5 faculty eligible counts for MJPAU 09/2026
      final foeSummary = viewModel.getFacultyMjpauSummary('Faculty of Education (FoE)', cycleCode: 'MJPAU Cycle 09/2026');
      final fbmSummary = viewModel.getFacultyMjpauSummary('Faculty of Business and Management (FBM)', cycleCode: 'MJPAU Cycle 09/2026');
      final ftasSummary = viewModel.getFacultyMjpauSummary('Faculty of Technology & Applied Sciences (FTAS)', cycleCode: 'MJPAU Cycle 09/2026');
      final fsshSummary = viewModel.getFacultyMjpauSummary('Faculty of Social Sciences and Humanities (FSSH)', cycleCode: 'MJPAU Cycle 09/2026');
      final fcaSummary = viewModel.getFacultyMjpauSummary('Faculty of Computing and Analytics (FCA)', cycleCode: 'MJPAU Cycle 09/2026');

      expect(foeSummary.eligibleCasesCount, equals(1));
      expect(fbmSummary.eligibleCasesCount, equals(1));
      expect(ftasSummary.eligibleCasesCount, equals(2));
      expect(fsshSummary.eligibleCasesCount, equals(0));
      expect(fcaSummary.eligibleCasesCount, equals(0));
    });

    testWidgets('K8. Faculty MJPAU Landing renders live eligible case counts and allows opening faculty workspace', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: GovernanceCentreView(
            viewModel: viewModel,
            initialTab: 2, // MJPAU Meeting Tab
            onNavigateToDashboard: () {},
            onNavigateToApplications: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Faculty cards render eligible metrics:
      // FoE and FBM have 1 Eligible Case
      expect(find.text('1 Cases'), findsNWidgets(2));
      // FTAS has 2 Eligible Cases
      expect(find.text('2 Cases'), findsOneWidget);
      // All cards show 0 selected cases plus FSSH & FCA have 0 eligible cases (total 7 "0 Cases" metrics)
      expect(find.text('0 Cases'), findsNWidgets(7));

      // Canonical paper references (appear in both card and summary table)
      expect(find.text('KERTAS MJPAU FoE BIL. 09/2026'), findsNWidgets(2));
      expect(find.text('KERTAS MJPAU FBM BIL. 09/2026'), findsNWidgets(2));
      expect(find.text('KERTAS MJPAU FTAS BIL. 09/2026'), findsNWidgets(2));
      expect(find.text('KERTAS MJPAU FSSH BIL. 09/2026'), findsNWidgets(2));
      expect(find.text('KERTAS MJPAU FCA BIL. 09/2026'), findsNWidgets(2));

      // Institutional Faculty Submissions Overview Table Header & Column Verification
      expect(find.text('Institutional Faculty Submissions Overview'), findsOneWidget);
      expect(find.text('PGC Eligible'), findsOneWidget);
      expect(find.text('In Meeting'), findsOneWidget);
    });

    test('K9. End-to-end repository hydration trace for GOV-PGC-008 and GOV-MJPAU-002 through 004 from stale storage', () {
      // Simulate stale storage with old schema version and stale assigned cycle
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageSchemaVersionKey, '11');
      SharedStorageService.setString(
        MockGovernanceRepository.kGovStorageCasesKey,
        jsonEncode({
          'GOV-PGC-008': {
            'stage': GovernanceStage.readyForMjpau.index,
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

      // Create new repository instance
      MockGovernanceRepository.clearMemoryCache();
      final freshRepo = MockGovernanceRepository();
      final hydratedCases = freshRepo.getCases();

      final c1 = hydratedCases.firstWhere((c) => c.id == 'GOV-PGC-008');
      expect(c1.candidateId, equals('CAND-8809'));
      expect(c1.candidateName, equals('Nurul Huda binti Mansor'));
      expect(c1.faculty, equals('Faculty of Education (FoE)'));
      expect(c1.stage, equals(GovernanceStage.readyForMjpau));
      expect(c1.pgcDecisionStatus, equals('Diperakukan'));
      expect(c1.pgcMeetingRef, equals('Bil. 09/2026'));
      expect(c1.mjpauMeetingRef, equals('Bil. 09/2026'));
      expect(c1.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(c1.isEligibleForMjpauGateway, isTrue);

      final c2 = hydratedCases.firstWhere((c) => c.id == 'GOV-MJPAU-002');
      expect(c2.candidateId, equals('CAND-8842'));
      expect(c2.candidateName, equals('Siti Sarah binti Idris'));
      expect(c2.faculty, equals('Faculty of Business and Management (FBM)'));
      expect(c2.stage, equals(GovernanceStage.readyForMjpau));
      expect(c2.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(c2.isEligibleForMjpauGateway, isTrue);

      final c3 = hydratedCases.firstWhere((c) => c.id == 'GOV-MJPAU-003');
      expect(c3.candidateId, equals('CAND-8843'));
      expect(c3.candidateName, equals('Ahmad Farhan bin Osman'));
      expect(c3.faculty, equals('Faculty of Technology & Applied Sciences (FTAS)'));
      expect(c3.stage, equals(GovernanceStage.readyForMjpau));
      expect(c3.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(c3.isEligibleForMjpauGateway, isTrue);

      final c4 = hydratedCases.firstWhere((c) => c.id == 'GOV-MJPAU-004');
      expect(c4.candidateId, equals('CAND-8844'));
      expect(c4.candidateName, equals('Mohd Hafiz bin Zainal'));
      expect(c4.faculty, equals('Faculty of Technology & Applied Sciences (FTAS)'));
      expect(c4.stage, equals(GovernanceStage.readyForMjpau));
      expect(c4.assignedCycleCode, equals('PGC Cycle 09/2026'));
      expect(c4.isEligibleForMjpauGateway, isTrue);

      // Create new ViewModel consuming this repository
      final freshVm = GovernanceViewModel(repository: freshRepo);
      expect(freshVm.readyForMjpauCases.length, equals(4));
      expect(freshVm.getFacultyMjpauEligibleCases('Faculty of Education (FoE)').length, equals(1));
      expect(freshVm.getFacultyMjpauEligibleCases('Faculty of Business and Management (FBM)').length, equals(1));
      expect(freshVm.getFacultyMjpauEligibleCases('Faculty of Technology & Applied Sciences (FTAS)').length, equals(2));
      expect(freshVm.getFacultyMjpauEligibleCases('Faculty of Social Sciences and Humanities (FSSH)').length, equals(0));
      expect(freshVm.getFacultyMjpauEligibleCases('Faculty of Computing and Analytics (FCA)').length, equals(0));

      final summaries = freshVm.allFacultyMjpauSummaries;
      expect(summaries.firstWhere((s) => s.facultyShort == 'FoE').eligibleCasesCount, equals(1));
      expect(summaries.firstWhere((s) => s.facultyShort == 'FBM').eligibleCasesCount, equals(1));
      expect(summaries.firstWhere((s) => s.facultyShort == 'FTAS').eligibleCasesCount, equals(2));
      expect(summaries.firstWhere((s) => s.facultyShort == 'FSSH').eligibleCasesCount, equals(0));
      expect(summaries.firstWhere((s) => s.facultyShort == 'FCA').eligibleCasesCount, equals(0));
    });

    testWidgets('K10. Institutional Faculty Submissions Overview table renders exact PGC Eligible values (1, 1, 0, 2, 0)', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      MockGovernanceRepository.clearMemoryCache();
      final testVm = GovernanceViewModel();

      await tester.pumpWidget(
        MaterialApp(
          home: GovernanceCentreView(
            viewModel: testVm,
            initialTab: 2, // MJPAU Meeting Tab
            onNavigateToDashboard: () {},
            onNavigateToApplications: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the Institutional Faculty Submissions Overview Card
      expect(find.text('Institutional Faculty Submissions Overview'), findsOneWidget);

      // Verify each faculty row in table
      final summaries = testVm.allFacultyMjpauSummaries;
      expect(summaries[0].facultyShort, equals('FoE'));
      expect(summaries[0].eligibleCasesCount, equals(1));

      expect(summaries[1].facultyShort, equals('FBM'));
      expect(summaries[1].eligibleCasesCount, equals(1));

      expect(summaries[2].facultyShort, equals('FSSH'));
      expect(summaries[2].eligibleCasesCount, equals(0));

      expect(summaries[3].facultyShort, equals('FTAS'));
      expect(summaries[3].eligibleCasesCount, equals(2));

      expect(summaries[4].facultyShort, equals('FCA'));
      expect(summaries[4].eligibleCasesCount, equals(0));
    });
  });
}
