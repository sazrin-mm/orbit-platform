import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/circular_resolution_vote_modal.dart';
import 'package:orbit_platform/features/governance/views/widgets/committee_paper_preview_modal.dart';
import 'package:orbit_platform/features/governance/views/widgets/faculty_pgc_workspace_view.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    MockGovernanceRepository.clearMemoryCache();
    MockGovernanceRepository.resetPersistedData();
  });

  group('Correction 04B-B: Doctoral-Only Phase 1 Scope & Programme Level Gates', () {
    test('ProgrammeLevelHelper correctly classifies programmes', () {
      expect(ProgrammeLevelHelper.resolve('Doctor of Philosophy (Information Technology)'), ProgrammeLevel.doctoral);
      expect(ProgrammeLevelHelper.resolve('Doctor of Education (EdD)'), ProgrammeLevel.doctoral);
      expect(ProgrammeLevelHelper.resolve('Doctor of Business Administration (DBA)'), ProgrammeLevel.doctoral);
      expect(ProgrammeLevelHelper.resolve('PhD in Educational Technology'), ProgrammeLevel.doctoral);

      expect(ProgrammeLevelHelper.resolve('Master of Science (Information Technology)'), ProgrammeLevel.master);
      expect(ProgrammeLevelHelper.resolve('Master of Business Administration'), ProgrammeLevel.master);
      expect(ProgrammeLevelHelper.resolve('MSc (IT)'), ProgrammeLevel.master);
      expect(ProgrammeLevelHelper.resolve('Sarjana Pendidikan'), ProgrammeLevel.master);

      expect(ProgrammeLevelHelper.resolve('Bachelor of Software Engineering'), ProgrammeLevel.other);
    });

    test('Master candidate is blocked from Phase 1 PGC/MJPAU governance completeness gate', () {
      const mastersCase = GovernanceCase(
        id: 'GOV-TEST-M01',
        candidateId: 'CAND-TEST',
        candidateName: 'Test Master Candidate',
        programme: 'Master of Science (Information Technology)',
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-FTAS-TEST',
        submissionDate: '18 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Pending',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Progressions',
        managerOversight: 'Manager C',
        ageDays: 2,
        readiness: 'Ready for Staging',
        pdEndorsement: ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. PD',
          endorserRole: 'Program Director',
          programme: 'Master of Science (Information Technology)',
          faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
          endorsedAt: '18 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        paper: CommitteePaper(
          caseId: 'GOV-TEST-M01',
          candidateName: 'Test Master Candidate',
          candidateId: 'CAND-TEST',
          programme: 'Master of Science (Information Technology)',
          faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Cadangan',
          approvedResearchTitle: 'Valid Research Title For Masters Candidate',
          academicJustification: 'Academic justification note',
          facultyRecommendation: 'Faculty recommendation note',
          administrativeVerification: 'Admin check note',
          governanceRemarks: 'Remarks',
          generatedDate: '18 Sep 2026, 10:00 AM',
          supervisors: [
            AcademicSupervisor(
              name: 'Dr. Supervisor',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Prof. External',
              role: 'External Assessor',
              institution: 'UTM',
              isExternal: true,
            ),
            ExaminerNominee(
              name: 'Dr. Internal',
              role: 'Internal Assessor',
              institution: 'OUM',
              isExternal: false,
            ),
          ],
        ),
      );

      expect(mastersCase.isMasters, isTrue);
      expect(mastersCase.isDoctoral, isFalse);

      final result = GovernanceGatekeeper.validateApplicationCompleteness(mastersCase);
      expect(result.isValid, isFalse);
      expect(
        result.blockers.any((b) => b.contains('Phase 1 Governance Scope: Only Doctoral-level programmes are eligible')),
        isTrue,
      );

      // Gatekeeper guards block transitions
      expect(GovernanceGatekeeper.canVerifyApplication(mastersCase).isAllowed, isFalse);
      expect(GovernanceGatekeeper.canStageForPgc(mastersCase).isAllowed, isFalse);
      expect(GovernanceGatekeeper.canTransition(mastersCase, GovernanceStage.pgcScheduled).isAllowed, isFalse);
      expect(GovernanceGatekeeper.canTransition(mastersCase, GovernanceStage.readyForMjpau).isAllowed, isFalse);
    });

    test('Valid Doctoral candidate clears Phase 1 governance gatekeeper checks', () {
      final repo = MockGovernanceRepository();
      final cases = repo.getCases();
      final harun = cases.firstWhere((c) => c.id == 'GOV-STAGE-002');

      expect(harun.isDoctoral, isTrue);
      expect(harun.programme, equals('Doctor of Philosophy (Information Technology)'));
      expect(harun.programmeLevel, equals(ProgrammeLevel.doctoral));

      final result = GovernanceGatekeeper.validateApplicationCompleteness(harun);
      expect(result.isValid, isTrue);
      expect(result.blockers.isEmpty, isTrue);
      expect(GovernanceGatekeeper.canStageForPgc(harun).isAllowed, isTrue);
      expect(GovernanceGatekeeper.canCirculateCase(harun), isTrue);
    });

    test('Dataset Audit: All 32 repository fixtures are doctoral-eligible in Phase 1', () {
      final repo = MockGovernanceRepository();
      final cases = repo.getCases();
      expect(cases.length, equals(32));

      for (final c in cases) {
        expect(
          c.isDoctoral,
          isTrue,
          reason: 'Case ${c.id} (${c.candidateName}) has programme "${c.programme}" which must be doctoral.',
        );
      }
    });
  });

  group('Correction 04B-B: Explicit Selection Control for Circular Resolution', () {
    test('sendForCircularResolution with empty caseIds causes zero mutations', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final ftasStagedBefore = vm.getUncirculatedStagedCases('Faculty of Technology & Applied Sciences (FTAS)');
      expect(ftasStagedBefore.isNotEmpty, isTrue);

      // Call with empty list
      vm.sendForCircularResolution(
        caseIds: [],
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        cycleCode: 'PGC Cycle 09/2026',
        openedBy: 'Officer A',
      );

      final ftasStagedAfter = vm.getUncirculatedStagedCases('Faculty of Technology & Applied Sciences (FTAS)');
      expect(ftasStagedAfter.length, equals(ftasStagedBefore.length));
    });

    test('sendForCircularResolution circulates only the explicitly specified case IDs', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Verify GOV-STAGE-002 is staged
      final staged = vm.getUncirculatedStagedCases('Faculty of Technology & Applied Sciences (FTAS)');
      expect(staged.any((c) => c.id == 'GOV-STAGE-002'), isTrue);

      // Circulate only GOV-STAGE-002
      vm.sendForCircularResolution(
        caseIds: ['GOV-STAGE-002'],
        faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
        cycleCode: 'PGC Cycle 09/2026',
        openedBy: 'Officer A',
      );

      final circulatedHarun = vm.cases.firstWhere((c) => c.id == 'GOV-STAGE-002');
      expect(circulatedHarun.stage, equals(GovernanceStage.pgcScheduled));
      expect(circulatedHarun.paper.publicationState, equals('Circular Resolution Open'));
      expect(circulatedHarun.circularResolution, isNotNull);
    });

    testWidgets('Faculty workspace UI CTA reflects selection state (0 selected disabled, 1 selected enabled)',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FacultyPgcWorkspaceView(
              faculty: 'Faculty of Technology & Applied Sciences (FTAS)',
              viewModel: vm,
              onBackToLanding: () {},
              onNavigateToApplications: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Ready for Staging tab
      await tester.tap(find.byKey(const ValueKey('workspace_tab_Ready for Staging')));
      await tester.pumpAndSettle();

      // With 0 selected, CTA should say "Send 0 Selected Cases for Circular Resolution"
      expect(find.text('Send 0 Selected Cases for Circular Resolution'), findsOneWidget);

      // Checkbox is unticked initially
      final checkboxes = find.byType(Checkbox);
      expect(checkboxes, findsWidgets);

      // Tap on the first row checkbox (Select Harun bin Mat)
      await tester.tap(checkboxes.last);
      await tester.pumpAndSettle();

      // CTA now updates dynamically to "Send 1 Selected Case for Circular Resolution"
      expect(find.text('Send 1 Selected Case for Circular Resolution'), findsOneWidget);

      // Untap the checkbox
      await tester.tap(checkboxes.last);
      await tester.pumpAndSettle();

      // CTA returns to 0 selected (disabled)
      expect(find.text('Send 0 Selected Cases for Circular Resolution'), findsOneWidget);
    });
  });

  group('Correction 04B-B: PGR12-1 Information Hierarchy & Language Governance', () {
    testWidgets('Committee Paper Preview displays supervisor in Section 1 and only Assessors in Section 3',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final harun = vm.cases.firstWhere((c) => c.id == 'GOV-STAGE-002');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CommitteePaperPreviewModal(
              governanceCase: harun,
              viewModel: vm,
              onFinalisePaper: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Supervisory context is grouped under Section 1 Candidate & Programme Profile
      expect(find.text('1. Candidate & Programme Profile'), findsOneWidget);
      expect(find.text('1.1 Maklumat Penyeliaan Calon'), findsOneWidget);
      expect(find.textContaining('Assoc. Prof. Dr. Zulkifli bin Rahman'), findsOneWidget);

      // 2. Section 2 is title control
      expect(find.text('2. Kawalan Tajuk Penyelidikan & Peraturan 16 Patah Perkataan'), findsOneWidget);

      // 3. Section 3 contains only Assessor Nominees
      expect(find.text('3. Cadangan Panel Penilai Proposal Defence'), findsOneWidget);
      expect(find.textContaining('Prof. Dr. Mazlan bin Hashim'), findsOneWidget);
      expect(find.textContaining('Dr. Salimah binti Omar'), findsOneWidget);
    });

    testWidgets('Circular Resolution Voting Modal uses English operational controls without Malay subtitles',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final harun = vm.cases.firstWhere((c) => c.id == 'GOV-STAGE-002');
      final circularHarun = harun.copyWith(
        circularResolution: const CircularResolutionState(
          cycleCode: 'PGC Cycle 09/2026',
          caseId: 'GOV-STAGE-002',
          votingOpenedAt: '22 Sep 2026, 09:00 AM',
          votingDeadline: '27 Sep 2026, 05:00 PM',
          votes: [
            CircularVoteRecord(
              memberId: 'MEM-001',
              memberName: 'Prof. Dr. Ahmad Zakaria',
              memberRole: 'Dean / PGC Chair',
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CircularResolutionVoteModal(
              governanceCase: circularHarun,
              viewModel: vm,
              initialMemberId: 'MEM-001',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Voting options: English only
      expect(find.text('Agree'), findsOneWidget);
      expect(find.text('Agree with Amendment'), findsOneWidget);
      expect(find.text('Disagree'), findsOneWidget);
      expect(find.text('Abstain'), findsOneWidget);

      // Redundant Malay subtitles must NOT appear
      expect(find.text('Setuju'), findsNothing);
      expect(find.text('Setuju dengan Pindaan'), findsNothing);
      expect(find.text('Tidak Setuju'), findsNothing);
      expect(find.text('Berkecuali'), findsNothing);

      // Operational role badges are in English
      expect(find.text('Main Supervisor'), findsOneWidget);
      expect(find.text('External Assessor'), findsOneWidget);
      expect(find.text('Internal Assessor'), findsOneWidget);
    });
  });
}
