import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/circular_resolution_vote_modal.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    MockGovernanceRepository.clearMemoryCache();
    MockGovernanceRepository.resetPersistedData();
  });

  group('Correction 04B & 04B-A: PGR12-1 Semantic Clarity & Assessor Panel Completeness', () {
    test('Correction 04B: GOV-STAGE-002 canonical fixture contains complete assessor panel (External + Internal)', () {
      final repo = MockGovernanceRepository();
      final cases = repo.getCases();
      final harun = cases.firstWhere((c) => c.id == 'GOV-STAGE-002');

      expect(harun.candidateName, 'Harun bin Mat');
      expect(harun.applicationType, 'PGR12-1');
      expect(harun.stage, GovernanceStage.readyForPgc);
      expect(harun.readiness, 'Ready for Staging');
      expect(harun.isPdEndorsed, isTrue);
      expect(harun.isOumgcVerified, isTrue);

      // Verify Assessor panel completeness (Correction 04B)
      final examiners = harun.activeExaminers;
      expect(examiners.length, 2);

      final externalAssessor = examiners.firstWhere((e) => e.isExternal);
      expect(externalAssessor.name, 'Prof. Dr. Mazlan bin Hashim');
      expect(externalAssessor.role, 'External Assessor');
      expect(externalAssessor.institution, contains('UTM'));

      final internalAssessor = examiners.firstWhere((e) => !e.isExternal);
      expect(internalAssessor.name, 'Dr. Salimah binti Omar');
      expect(internalAssessor.role, 'Internal Assessor');
      expect(internalAssessor.institution, contains('Open University Malaysia'));

      // Verify supervisor
      expect(harun.paper.supervisors.length, 1);
      expect(harun.paper.supervisors.first.name, 'Assoc. Prof. Dr. Zulkifli bin Rahman');
    });

    testWidgets('Correction 04B-A: PGR12-1 Circular Resolution Vote Modal displays correct governance hierarchy',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Retrieve Harun case and simulate circular resolution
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
              memberName: 'Prof. Dr. Ahmad bin Yusof',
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

      // 1. Candidate & Application Details contains Candidate Info & Supervisory Context
      expect(find.text('Candidate & Application Details'), findsOneWidget);
      expect(find.text('Harun bin Mat'), findsOneWidget);
      expect(find.text('CAND-8822'), findsOneWidget);
      expect(find.text('SUPERVISORY INFORMATION (EXISTING CONTEXT)'), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Zulkifli bin Rahman'), findsOneWidget);

      // 2. Deliberation section has PGR12-1 specific header
      expect(find.text('Proposed Proposal Defence Assessor(s) for PGC Endorsement'), findsOneWidget);

      // 3. Assessors are displayed in the Deliberation Section
      expect(find.text('Prof. Dr. Mazlan bin Hashim'), findsOneWidget);
      expect(find.text('Dr. Salimah binti Omar'), findsOneWidget);
      expect(find.text('External Assessor'), findsOneWidget);
      expect(find.text('Internal Assessor'), findsOneWidget);

      // 4. Right Panel Voting section has PGR12-1 specific header and instructions
      expect(find.text('PGC Decision on Proposed Assessor Appointment(s)'), findsOneWidget);
      expect(
        find.text('Please indicate your decision on the proposed assessor appointment(s) for this Proposal Defence application.'),
        findsOneWidget,
      );

      // 5. Official Voting options are present (English only without redundant subtitles)
      expect(find.text('Agree'), findsOneWidget);
      expect(find.text('Agree with Amendment'), findsOneWidget);
      expect(find.text('Disagree'), findsOneWidget);
      expect(find.text('Abstain'), findsOneWidget);
      expect(find.text('Setuju'), findsNothing);
      expect(find.text('Setuju dengan Pindaan'), findsNothing);
    });

    testWidgets('Correction 04B-A: PGR12-2 Circular Resolution Vote Modal displays Viva Examiner hierarchy without Chairperson',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final vivaCase = GovernanceCase(
        id: 'GOV-VIVA-001',
        candidateId: 'CAND-9901',
        candidateName: 'Zainab binti Kassim',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        applicationType: 'PGR12-2',
        orbitCaseRef: 'ORB-2026-FOE-0099',
        submissionDate: '15 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: 'OUMGC Verified',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Progressions',
        managerOversight: 'Senior Officer C',
        ageDays: 5,
        readiness: 'Staged in PGC Cycle',
        paper: const CommitteePaper(
          caseId: 'GOV-VIVA-001',
          candidateName: 'Zainab binti Kassim',
          candidateId: 'CAND-9901',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education',
          applicationType: 'PGR12-2 Viva Voce Application',
          paperTitle: 'Kertas Cadangan Pelantikan Panel Pemeriksa Viva Voce',
          approvedResearchTitle: 'Pedagogical Frameworks in Higher Education Digital Transformation',
          supervisors: [
            AcademicSupervisor(
              name: 'Prof. Dr. Aminah binti Hashim',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              qualification: 'PhD in Education (UM)',
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Prof. Dr. Latifah binti Md Noh',
              role: 'Chairperson',
              institution: 'Open University Malaysia',
              designation: 'Professor',
            ),
            ExaminerNominee(
              name: 'Prof. Dr. Roslan bin Abdul',
              role: 'External Examiner',
              institution: 'Universiti Malaya (UM)',
              designation: 'Professor',
              isExternal: true,
            ),
            ExaminerNominee(
              name: 'Assoc. Prof. Dr. Kamal bin Idris',
              role: 'Internal Examiner',
              institution: 'Open University Malaysia',
              designation: 'Associate Professor',
              isExternal: false,
            ),
          ],
          academicJustification: 'Thesis submitted and approved for Viva Voce examination.',
          facultyRecommendation: 'Faculty Postgraduate Board endorsed.',
          administrativeVerification: 'Examiner COI cleared.',
          governanceRemarks: 'All requirements cleared.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '15 Sep 2026, 10:00 AM',
        ),
        circularResolution: const CircularResolutionState(
          cycleCode: 'PGC Cycle 09/2026',
          caseId: 'GOV-VIVA-001',
          votingOpenedAt: '22 Sep 2026, 09:00 AM',
          votingDeadline: '27 Sep 2026, 05:00 PM',
          votes: [
            CircularVoteRecord(
              memberId: 'MEM-001',
              memberName: 'Prof. Dr. Dean',
              memberRole: 'Dean / PGC Chair',
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CircularResolutionVoteModal(
              governanceCase: vivaCase,
              viewModel: vm,
              initialMemberId: 'MEM-001',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Supervisory context is in candidate details
      expect(find.text('SUPERVISORY INFORMATION (EXISTING CONTEXT)'), findsOneWidget);
      expect(find.text('Prof. Dr. Aminah binti Hashim'), findsOneWidget);

      // 2. Deliberation header is Viva specific
      expect(find.text('Proposed Viva Voce Examiner(s) for PGC Endorsement'), findsOneWidget);

      // 3. Examiners are present, Chairperson is NOT in the examiner nomination list
      expect(find.text('Prof. Dr. Roslan bin Abdul'), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Kamal bin Idris'), findsOneWidget);
      expect(find.text('External Examiner'), findsOneWidget);
      expect(find.text('Internal Examiner'), findsOneWidget);

      // 4. Voting panel refers to Viva Examiner Appointment(s)
      expect(find.text('PGC Decision on Proposed Viva Examiner Appointment(s)'), findsOneWidget);
      expect(
        find.text('Please indicate your decision on the proposed examination panel for this Viva Voce application.'),
        findsOneWidget,
      );
    });

    testWidgets('Correction 04B-A: PGR01 and PGR02 Circular Resolution Vote Modals maintain supervisor deliberation subjects',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // PGR01 Case
      final pgr01Case = GovernanceCase(
        id: 'GOV-SUP-001',
        candidateId: 'CAND-7701',
        candidateName: 'Tan Mei Ling',
        programme: 'Doctor of Education',
        faculty: 'Faculty of Education',
        applicationType: 'PGR01',
        orbitCaseRef: 'ORB-2026-FOE-0077',
        submissionDate: '10 Sep 2026',
        stage: GovernanceStage.pgcScheduled,
        verificationStatus: 'OUMGC Verified',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Progressions',
        managerOversight: 'Senior Officer C',
        ageDays: 6,
        readiness: 'Staged in PGC Cycle',
        paper: const CommitteePaper(
          caseId: 'GOV-SUP-001',
          candidateName: 'Tan Mei Ling',
          candidateId: 'CAND-7701',
          programme: 'Doctor of Education',
          faculty: 'Faculty of Education',
          applicationType: 'PGR01 Supervisor Nomination',
          paperTitle: 'Kertas Cadangan Pelantikan Penyelia',
          approvedResearchTitle: 'Curriculum Evaluation in Primary Schools',
          supervisors: [
            AcademicSupervisor(
              name: 'Dr. Fauziah binti Mohd',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              qualification: 'PhD (UKM)',
            ),
          ],
          academicJustification: 'Supervisor meets all criteria.',
          facultyRecommendation: 'Recommended.',
          administrativeVerification: 'Verified.',
          governanceRemarks: 'All requirements cleared.',
          version: 'V01',
          status: 'Draft',
          generatedDate: '10 Sep 2026, 10:00 AM',
        ),
        circularResolution: const CircularResolutionState(
          cycleCode: 'PGC Cycle 09/2026',
          caseId: 'GOV-SUP-001',
          votingOpenedAt: '22 Sep 2026, 09:00 AM',
          votingDeadline: '27 Sep 2026, 05:00 PM',
          votes: [
            CircularVoteRecord(
              memberId: 'MEM-001',
              memberName: 'Prof. Dr. Dean',
              memberRole: 'Dean / PGC Chair',
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CircularResolutionVoteModal(
              governanceCase: pgr01Case,
              viewModel: vm,
              initialMemberId: 'MEM-001',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Proposed Supervisory Panel for PGC Endorsement'), findsOneWidget);
      expect(find.text('PGC Decision on Proposed Supervisor Appointment'), findsOneWidget);
      expect(
        find.text('Please indicate your decision on the proposed supervisory appointment for this candidature.'),
        findsOneWidget,
      );
      expect(find.text('Dr. Fauziah binti Mohd'), findsOneWidget);
    });

    test('Gatekeeper panel composition completeness validation', () {
      final incompleteCase = GovernanceCase(
        id: 'GOV-INC-001',
        candidateId: 'CAND-9999',
        candidateName: 'Test Incomplete',
        programme: 'PhD (IT)',
        faculty: 'FTAS',
        applicationType: 'PGR12-1',
        orbitCaseRef: 'ORB-2026-TEST',
        submissionDate: '10 Sep 2026',
        stage: GovernanceStage.readyForPgc,
        verificationStatus: 'Draft',
        currentOwner: 'Officer A',
        backupOwner: 'Officer B',
        team: 'Progressions',
        managerOversight: 'Senior Officer C',
        ageDays: 1,
        readiness: 'Draft',
        pdEndorsement: const ProgramDirectorEndorsementRecord(
          endorserName: 'Dr. PD',
          endorserRole: 'Program Director',
          programme: 'PhD (IT)',
          faculty: 'FTAS',
          endorsedAt: '10 Sep 2026',
          status: PdEndorsementStatus.pdEndorsed,
        ),
        paper: const CommitteePaper(
          caseId: 'GOV-INC-001',
          candidateName: 'Test Incomplete',
          candidateId: 'CAND-9999',
          programme: 'PhD (IT)',
          faculty: 'FTAS',
          applicationType: 'PGR12-1 Proposal Defence Application',
          paperTitle: 'Kertas Cadangan',
          approvedResearchTitle: 'Research Title',
          supervisors: [
            AcademicSupervisor(
              name: 'Supervisor A',
              role: 'PENYELIA UTAMA',
              affiliation: 'Internal OUM',
              institutionName: 'OUM',
            ),
          ],
          examinerNominees: [
            ExaminerNominee(
              name: 'Internal Assessor Only',
              role: 'Internal Assessor',
              institution: 'Open University Malaysia',
              isExternal: false,
            ),
          ],
          academicJustification: 'Academic justification note',
          facultyRecommendation: 'Rec',
          administrativeVerification: 'Ver',
          governanceRemarks: 'Remarks',
          version: 'V01',
          status: 'Draft',
          generatedDate: '10 Sep 2026, 10:00 AM',
        ),
      );

      final result = GovernanceGatekeeper.validateApplicationCompleteness(incompleteCase);
      expect(result.isValid, isTrue); // Not blocked, but contains warning about missing external assessor
      expect(result.warnings, contains('External assessor nominee not yet recorded'));
    });
  });
}
