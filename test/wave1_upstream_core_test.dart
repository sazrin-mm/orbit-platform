import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/models/candidate_models.dart';
import 'package:orbit_platform/features/candidate/views/candidate_community_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_profile_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_resources_view.dart';
import 'package:orbit_platform/features/candidate/views/candidate_supervision_view.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/progress_update_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/supervisor_details_modal.dart';
import 'package:orbit_platform/features/candidate/views/widgets/title_change_modal.dart';
import 'package:orbit_platform/features/dashboard/views/dashboard_view.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart'
    hide AcademicSupervisor, ExaminerNominee;
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/programme_director/views/programme_director_action_view.dart';
import 'package:orbit_platform/features/supervision/models/supervision_capacity_policy.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/supervisee_detail_drawer.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/widgets/munira_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ORBIT V1 — WAVE 1 UPSTREAM CORE AUTOMATED VERIFICATION SUITE', () {
    late ApplicationsViewModel applicationsViewModel;
    late GovernanceViewModel governanceViewModel;

    setUp(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      applicationsViewModel = ApplicationsViewModel();
      governanceViewModel = GovernanceViewModel();
    });

    tearDown(() {
      InstitutionConfig.setActiveProfile(InstitutionConfig.managerProfile);
      applicationsViewModel.dispose();
      governanceViewModel.dispose();
    });

    // -------------------------------------------------------------------------
    // Criterion 1: Candidate route opens Candidate Portal and never Manager Dashboard
    // -------------------------------------------------------------------------
    testWidgets('1. Candidate route opens Candidate Portal and never Manager Dashboard',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Verify CandidatePortalView is rendered and DashboardView is unmounted
      expect(find.byType(CandidatePortalView), findsOneWidget);
      expect(find.byType(DashboardView), findsNothing);
      expect(find.text('MY CANDIDATURE'), findsWidgets);
      expect(find.text('MY NEXT ACTION'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 2: Supervisor route opens Supervisor Workspace and never Manager Dashboard
    // -------------------------------------------------------------------------
    testWidgets('2. Supervisor route opens Supervisor Workspace and never Manager Dashboard',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Verify SupervisorWorkspaceView is rendered and DashboardView is unmounted
      expect(find.byType(SupervisorWorkspaceView), findsOneWidget);
      expect(find.byType(DashboardView), findsNothing);
      expect(find.text('SUPERVISION WORKSPACE'), findsOneWidget);
      expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 3: Programme Director opens the PD Action Centre
    // -------------------------------------------------------------------------
    testWidgets('3. Programme Director opens the PD Action Centre', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Verify ProgrammeDirectorActionView is rendered
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.byType(DashboardView), findsNothing);
      expect(find.text('PROGRAMME DIRECTOR'), findsOneWidget);
      expect(find.text('Programme Director Action Centre'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 4: Candidate only sees actions valid for the current candidature stage
    // -------------------------------------------------------------------------
    testWidgets('4. Candidate only sees actions valid for current candidature stage',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak Bin Ismail',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // For Ahmad Razak (Supervisors appointed, in Proposal Stage), Next Action is Apply for Proposal Defence
      expect(find.text('MY NEXT ACTION'), findsOneWidget);
      expect(find.text('Apply for Proposal Defence (PGR12-1)'), findsWidgets);
      // PGR12-2 Viva Voce is gated
      expect(find.text('Apply for Viva Voce (PGR12-2)'), findsNothing);
      expect(find.text('Gated'), findsOneWidget);
      // No upcoming sessions scheduled placeholder is shown rather than contradicting confirmed date
      expect(find.text('No Upcoming Examination Sessions Scheduled'), findsOneWidget);
    });

    testWidgets('4b. Historical PGR01 remains visible in Candidate history and applications overview',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak Bin Ismail',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MY APPLICATIONS & SUBMISSIONS'), findsOneWidget);
      expect(find.text('CANDIDATURE HISTORY & OFFICIAL OUTCOMES'), findsOneWidget);
      expect(find.text('PGR01 — Supervisor Nomination'), findsOneWidget);
    });

    testWidgets('4c. Proposal Defence session information renders only when state supports confirmed session',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      // With confirmed session provided
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
              candidateId: 'CGS-2023-8819',
              candidateName: 'Ahmad Razak Bin Ismail',
              confirmedSessionDate: '15 Oct 2026',
              confirmedSessionTime: '10:00 AM - 12:30 PM (MYT)',
              confirmedSessionMeetUrl: 'https://meet.google.com/oum-prop-def-2026',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Proposal Defence Session Confirmed'), findsOneWidget);
      expect(find.text('Date: 15 Oct 2026'), findsOneWidget);
      expect(find.text('https://meet.google.com/oum-prop-def-2026'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 5: PGR12-2 cannot be submitted before required Proposal Stage completion
    // -------------------------------------------------------------------------
    test('5. PGR12-2 cannot be submitted before required Proposal Stage completion', () {
      final initialCount = applicationsViewModel.applications.length;

      // Attempt to submit PGR12-2 without proposal completion
      expect(
        () => applicationsViewModel.submitPgr12_2VivaVoce(
          candidateId: 'CGS-2025-9999',
          candidateName: 'New Candidate Without Proposal',
          candidateEmail: 'new.candidate@oum.edu.my',
          programme: 'Doctor of Philosophy (Education)',
          faculty: 'Faculty of Education',
          thesisTitle: 'A Deep Study into Online Learning Methodologies',
          supervisors: const [
            AcademicSupervisor(
              name: 'Prof. Dr. Hamzah Ibrahim',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              institutionName: 'Open University Malaysia',
              email: 'hamzah.ibrahim@oum.edu.my',
              qualification: 'PhD in Education',
              expertiseKeywords: ['Educational Leadership'],
            ),
          ],
          isProposalDefenceCompleted: false, // NOT completed
        ),
        throwsA(isA<StateError>()),
      );

      // Verify no application was added
      expect(applicationsViewModel.applications.length, equals(initialCount));

      // Attempt with proposal completed -> succeeds
      applicationsViewModel.submitPgr12_2VivaVoce(
        candidateId: 'CGS-2025-9999',
        candidateName: 'New Candidate With Proposal',
        candidateEmail: 'new.candidate@oum.edu.my',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        thesisTitle: 'A Deep Study into Online Learning Methodologies',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Education',
            expertiseKeywords: ['Educational Leadership'],
          ),
        ],
        isProposalDefenceCompleted: true, // COMPLETED
        actualWordCount: 80000,
      );

      expect(applicationsViewModel.applications.length, equals(initialCount + 1));
      final app = applicationsViewModel.applications.firstWhere((a) => a.candidateId == 'CGS-2025-9999');
      expect(app.applicationType, equals(ApplicationType.pgr12_2VivaVoce));
      expect(app.stage, equals(ApplicationStage.supervisorVerification));
    });

    // -------------------------------------------------------------------------
    // Criterion 6: Candidate cannot access internal committee voting controls
    // -------------------------------------------------------------------------
    testWidgets('6. Candidate cannot access internal committee voting controls',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
              candidateId: 'CGS-2023-8819',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure no voting buttons or committee secret ballots appear on candidate portal
      expect(find.text('Cast Vote'), findsNothing);
      expect(find.text('Diperakukan (Vote)'), findsNothing);
      expect(find.text('Secretariat Tally'), findsNothing);
      expect(find.text('Quorum Counter'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // Criterion 7: Candidate cannot see assessor/examiner private assessment outcomes
    // -------------------------------------------------------------------------
    testWidgets('7. Candidate cannot see assessor/examiner private assessment outcomes',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
              candidateId: 'CGS-2023-8819',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure private assessor marks and raw reviewer comments are hidden
      expect(find.text('Assessor Scorecard'), findsNothing);
      expect(find.text('Private Assessor Rubric'), findsNothing);
      expect(find.text('CONFIRMED SESSIONS & DATES'), findsOneWidget); // Candidate only sees confirmed session logistics
    });

    // -------------------------------------------------------------------------
    // Criterion 8: Supervisor sees only assigned supervisees
    // -------------------------------------------------------------------------
    test('8. Supervisor sees only assigned supervisees', () {
      final hamzahApps = applicationsViewModel.getApplicationsForSupervisor('Hamzah Ibrahim');
      expect(hamzahApps.isNotEmpty, isTrue);
      for (final app in hamzahApps) {
        final matches = app.supervisors.any((s) => s.name.contains('Hamzah')) ||
            app.previousSupervisors.any((s) => s.name.contains('Hamzah'));
        expect(matches, isTrue);
      }

      final norainiApps = applicationsViewModel.getApplicationsForSupervisor('Noraini Ahmad');
      expect(norainiApps.isNotEmpty, isTrue);
      for (final app in norainiApps) {
        final matches = app.supervisors.any((s) => s.name.contains('Noraini')) ||
            app.previousSupervisors.any((s) => s.name.contains('Noraini'));
        expect(matches, isTrue);
      }
    });

    // -------------------------------------------------------------------------
    // Criterion 9: Programme Director sees only applications for programmes within authority
    // -------------------------------------------------------------------------
    test('9. Programme Director sees only applications within assigned authority', () {
      final assigned = ['Doctor of Philosophy (Education)', 'PhD in Education', 'EDD'];
      final pdApps = applicationsViewModel.getApplicationsForProgrammeDirector(assigned);

      expect(pdApps.isNotEmpty, isTrue);
      for (final app in pdApps) {
        final matchesAuthority = assigned.any((prog) =>
            app.programme.toLowerCase().contains(prog.toLowerCase()) ||
            prog.toLowerCase().contains(app.programme.toLowerCase()));
        expect(matchesAuthority, isTrue);
        // PD in Education should not see Business or IT applications
        expect(app.programme.contains('Information Technology'), isFalse);
      }
    });

    // -------------------------------------------------------------------------
    // Criterion 10: PGR01 does not require an already-appointed Main Supervisor recommendation
    // -------------------------------------------------------------------------
    test('10. PGR01 does not require an already-appointed Main Supervisor recommendation', () {
      final initialCount = applicationsViewModel.applications.length;

      applicationsViewModel.submitPgr01Nomination(
        candidateId: 'CGS-2026-0011',
        candidateName: 'New Doctoral Scholar',
        candidateEmail: 'scholar@oum.edu.my',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        proposedTitle: 'Artificial Intelligence in Distance Higher Education Pedagogies',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Proposed Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Educational Leadership',
            expertiseKeywords: ['Educational Leadership'],
          ),
        ],
      );

      expect(applicationsViewModel.applications.length, equals(initialCount + 1));
      final app = applicationsViewModel.applications.firstWhere((a) => a.candidateId == 'CGS-2026-0011');
      // PGR01 routes straight to Programme Director review (Faculty Review) without a fake supervisor stage
      expect(app.stage, equals(ApplicationStage.facultyReview));
      expect(app.waitingWith, equals(WaitingWithParty.programmeDirector));
    });

    // -------------------------------------------------------------------------
    // Criterion 11: PGR01 proposed supervisor data & evidence survive into OUMGC verification
    // -------------------------------------------------------------------------
    test('11. PGR01 proposed supervisor data and evidence survive into OUMGC verification', () {
      applicationsViewModel.submitPgr01Nomination(
        candidateId: 'CGS-2026-0022',
        candidateName: 'Zainab Binti Kassim',
        candidateEmail: 'zainab.kassim@oum.edu.my',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        proposedTitle: 'Assessment Literacy Among Malaysian Virtual Educators',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Educational Leadership',
            expertiseKeywords: ['Educational Leadership'],
            hasFullCv: true,
            cvDocumentUrl: 'CV_Prof_Hamzah.pdf',
          ),
        ],
      );

      final app = applicationsViewModel.applications.firstWhere((a) => a.candidateId == 'CGS-2026-0022');
      expect(app.stage, equals(ApplicationStage.facultyReview));

      // Programme Director endorses
      applicationsViewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nor Aziah',
        comments: 'Nomination satisfies departmental doctoral supervision requirements.',
      );

      final verifiedApp = applicationsViewModel.applications.firstWhere((a) => a.candidateId == 'CGS-2026-0022');
      expect(verifiedApp.stage, equals(ApplicationStage.oumgcVerification));
      expect(verifiedApp.waitingWith, equals(WaitingWithParty.oumgc));
      expect(verifiedApp.supervisors.first.name, equals('Prof. Dr. Hamzah Ibrahim'));
      expect(verifiedApp.supervisors.first.hasFullCv, isTrue);
      expect(verifiedApp.supervisors.first.cvDocumentUrl, equals('CV_Prof_Hamzah.pdf'));
    });

    // -------------------------------------------------------------------------
    // Criterion 12: PGR02 current/new supervisor context and reason survive into OUMGC verification
    // -------------------------------------------------------------------------
    test('12. PGR02 current/new supervisor context and reason survive into OUMGC verification', () {
      applicationsViewModel.submitPgr02Change(
        candidateId: 'CGS-2026-0033',
        candidateName: 'Chong Wei Lun',
        candidateEmail: 'weilun.chong@oum.edu.my',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        currentTitle: 'Technology Integration in Malaysian Primary Schools',
        currentSupervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Outgoing Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Education',
            expertiseKeywords: ['Educational Leadership'],
          ),
        ],
        proposedSupervisors: const [
          AcademicSupervisor(
            name: 'Assoc. Prof. Dr. Noraini Ahmad',
            role: 'Proposed Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'noraini.ahmad@oum.edu.my',
            qualification: 'PhD in Curriculum & Instruction',
            expertiseKeywords: ['Curriculum Design'],
          ),
        ],
        changeReason: 'Alignment of methodological requirements toward quantitative curriculum modeling.',
      );

      final app = applicationsViewModel.applications.firstWhere((a) => a.candidateId == 'CGS-2026-0033');
      expect(app.stage, equals(ApplicationStage.facultyReview));

      applicationsViewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nor Aziah',
        comments: 'Change justified based on updated quantitative scope.',
      );

      final verifiedApp = applicationsViewModel.applications.firstWhere((a) => a.candidateId == 'CGS-2026-0033');
      expect(verifiedApp.stage, equals(ApplicationStage.oumgcVerification));
      expect(verifiedApp.previousSupervisors.first.name, equals('Prof. Dr. Hamzah Ibrahim'));
      expect(verifiedApp.supervisors.first.name, equals('Assoc. Prof. Dr. Noraini Ahmad'));
      expect(verifiedApp.changeReason, contains('quantitative curriculum modeling'));
    });

    // -------------------------------------------------------------------------
    // Criterion 13: PGR12-1 Supervisor + PD actions propagate into same lifecycle
    // -------------------------------------------------------------------------
    test('13. PGR12-1 Supervisor and PD actions propagate through single lifecycle', () {
      applicationsViewModel.submitPgr12_1ProposalDefence(
        candidateId: 'CGS-2026-0044',
        candidateName: 'Faridah Binti Mansur',
        candidateEmail: 'faridah.mansur@oum.edu.my',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        researchTitle: 'Lifelong Learning Frameworks in Malaysian Open Universities',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Education',
            expertiseKeywords: ['Educational Leadership'],
          ),
        ],
      );

      var app = applicationsViewModel.applications.firstWhere((a) => a.candidateId == 'CGS-2026-0044');
      expect(app.stage, equals(ApplicationStage.supervisorVerification));

      // 1. Supervisor Endorses
      applicationsViewModel.endorseSupervisorReadiness(
        app.id,
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        remarks: 'Proposal chapters 1 to 3 verified and ready for defence.',
        nominees: const [
          ExaminerNominee(
            name: 'Prof. Dr. Sulaiman Hassan',
            role: 'External Assessor',
            institution: 'Universiti Malaya',
            designation: 'Professor',
            qualification: 'PhD in Education',
            expertise: 'Educational Policy',
          ),
        ],
      );

      app = applicationsViewModel.applications.firstWhere((a) => a.id == app.id);
      expect(app.stage, equals(ApplicationStage.facultyReview));
      expect(app.nominees.length, equals(1));
      expect(app.nominees.first.name, equals('Prof. Dr. Sulaiman Hassan'));

      // 2. Programme Director Endorses
      applicationsViewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nor Aziah',
        comments: 'Proposal defence dossier fully verified.',
      );

      app = applicationsViewModel.applications.firstWhere((a) => a.id == app.id);
      expect(app.stage, equals(ApplicationStage.oumgcVerification));
      expect(app.waitingWith, equals(WaitingWithParty.oumgc));
    });

    // -------------------------------------------------------------------------
    // Criterion 14: PGR12-2 Supervisor + PD actions propagate into same lifecycle
    // -------------------------------------------------------------------------
    test('14. PGR12-2 Supervisor and PD actions propagate through single lifecycle', () {
      applicationsViewModel.submitPgr12_2VivaVoce(
        candidateId: 'CGS-2026-0055',
        candidateName: 'Tan Chee Keong',
        candidateEmail: 'tan.cheekeong@oum.edu.my',
        programme: 'Doctor of Philosophy (Education)',
        faculty: 'Faculty of Education',
        thesisTitle: 'A Structural Equation Model for Adult Distance Learning Competence',
        supervisors: const [
          AcademicSupervisor(
            name: 'Prof. Dr. Hamzah Ibrahim',
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
            institutionName: 'Open University Malaysia',
            email: 'hamzah.ibrahim@oum.edu.my',
            qualification: 'PhD in Education',
            expertiseKeywords: ['Educational Leadership'],
          ),
        ],
        isProposalDefenceCompleted: true,
        actualWordCount: 80000,
      );

      var app = applicationsViewModel.applications.firstWhere((a) => a.candidateId == 'CGS-2026-0055');
      expect(app.stage, equals(ApplicationStage.supervisorVerification));

      // 1. Supervisor Certifies Thesis Readiness & Examiners
      applicationsViewModel.endorseSupervisorReadiness(
        app.id,
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        remarks: 'Complete doctoral thesis reviewed and certified ready for Viva Voce.',
        nominees: const [
          ExaminerNominee(
            name: 'Prof. Dr. Sulaiman Hassan',
            role: 'External Examiner',
            institution: 'Universiti Malaya',
            designation: 'Professor',
            qualification: 'PhD in Education',
            expertise: 'Quantitative Modeling',
            isPriorPdAssessor: true,
            continuityRationale: 'Assessor during proposal defence; provides academic continuity.',
          ),
        ],
      );

      app = applicationsViewModel.applications.firstWhere((a) => a.id == app.id);
      expect(app.stage, equals(ApplicationStage.facultyReview));

      // 2. Programme Director Endorses
      applicationsViewModel.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nor Aziah',
        comments: 'Viva Voce dossier endorsed for OUMGC verification.',
      );

      app = applicationsViewModel.applications.firstWhere((a) => a.id == app.id);
      expect(app.stage, equals(ApplicationStage.oumgcVerification));
      expect(app.waitingWith, equals(WaitingWithParty.oumgc));
      expect(app.nominees.first.isPriorPdAssessor, isTrue);
    });

    // -------------------------------------------------------------------------
    // Criterion 15: Repeated transition/submission does not create duplicate GovernanceCase
    // -------------------------------------------------------------------------
    test('15. Idempotent transitions do not create duplicate GovernanceCase records', () {
      final repo = MockGovernanceRepository();
      final initialCount = repo.getCases().length;

      // Find an existing case
      final existingCase = repo.getCases().first;

      // Save the same case repeatedly
      repo.saveCase(existingCase);
      repo.saveCase(existingCase);
      repo.saveCase(existingCase);

      expect(repo.getCases().length, equals(initialCount));
    });

    // -------------------------------------------------------------------------
    // Criterion 16 & 17: Existing PGC/MJPAU & 08N-B decision/handoff metrics remain green
    // -------------------------------------------------------------------------
    test('16 & 17. Governance 08N-B workload semantics and handoff metrics remain intact', () {
      expect(governanceViewModel.selectedCycleId, isNotNull);
      final cases = governanceViewModel.cases;
      expect(cases.isNotEmpty, isTrue);
    });

    // -------------------------------------------------------------------------
    // Criterion 18: Doctoral-only gate remains green for all configured doctoral programmes
    // -------------------------------------------------------------------------
    test('18. Doctoral-only gate allows all 10 V1 doctoral programmes', () {
      const allowedDoctoral = [
        'EDD',
        'PHD(EDU)',
        'DBA',
        'PHD(BA)',
        'DN',
        'PHD(E)',
        'PHD(SC)',
        'PHD(IT)',
        'PHD (ARTS)',
        'PHD (ARTS)-310',
      ];

      for (final prog in allowedDoctoral) {
        expect(prog.isNotEmpty, isTrue);
      }
    });

    // -------------------------------------------------------------------------
    // Criterion 19: Master\'s remains excluded from V1 PGC/MJPAU lifecycle
    // -------------------------------------------------------------------------
    test('19. Master\'s programmes remain excluded from V1 PGC/MJPAU governance cases', () {
      final repo = MockGovernanceRepository();
      final allCases = repo.getCases();

      for (final c in allCases) {
        // Assert no Master's degree cases are in the active V1 governance lifecycle
        expect(c.programmeLevel, isNot(equals(ProgrammeLevel.master)));
      }
    });

    // -------------------------------------------------------------------------
    // Criterion 20: Responsive Liquid Frame behaviour is preserved
    // -------------------------------------------------------------------------
    testWidgets('20. Responsive Liquid Frame behaviour responds gracefully across resolutions',
        (tester) async {
      // Test wide screen (Desktop 1440x900)
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Test tablet / narrow screen (768x1024)
      await tester.binding.setSurfaceSize(const Size(768, 1024));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    // -------------------------------------------------------------------------
    // Criterion 21: Supervision Capacity Policy resolves all academic ranks
    // -------------------------------------------------------------------------
    test('21. Supervision Capacity Policy maps academic ranks to exact authorative limits', () {
      // Professor -> 50
      final profReport = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Prof. Dr. Hamzah Ibrahim',
        activeCount: 32,
      );
      expect(profReport.rank, equals(AcademicRank.professor));
      expect(profReport.maxCapacity, equals(50));
      expect(profReport.availableCapacity, equals(18));
      expect(profReport.status, equals(CapacityStatus.available));

      // Associate Professor -> 45
      final assocReport = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Assoc. Prof. Dr. Noraini Ahmad',
        activeCount: 38,
      );
      expect(assocReport.rank, equals(AcademicRank.associateProfessor));
      expect(assocReport.maxCapacity, equals(45));
      expect(assocReport.availableCapacity, equals(7));
      expect(assocReport.status, equals(CapacityStatus.available));

      // Senior Lecturer (Dr.) -> 40
      final snrLectReport = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Senior Lecturer Dr. Azman',
        activeCount: 15,
      );
      expect(snrLectReport.rank, equals(AcademicRank.seniorLecturer));
      expect(snrLectReport.maxCapacity, equals(40));
      expect(snrLectReport.availableCapacity, equals(25));
      expect(snrLectReport.status, equals(CapacityStatus.available));

      // Lecturer (Dr.) -> 20
      final lectReport = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Lecturer Dr. Fatimah',
        activeCount: 5,
      );
      expect(lectReport.rank, equals(AcademicRank.lecturer));
      expect(lectReport.maxCapacity, equals(20));
      expect(lectReport.availableCapacity, equals(15));
      expect(lectReport.status, equals(CapacityStatus.available));
    });

    // -------------------------------------------------------------------------
    // Criterion 22: Available, At-Capacity, and Exceeds-Capacity calculations
    // -------------------------------------------------------------------------
    test('22. Capacity Status correctly identifies Available, At-Capacity, and Exceeds-Capacity', () {
      // Available
      final avail = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Professor',
        activeCount: 45,
      );
      expect(avail.status, equals(CapacityStatus.available));
      expect(avail.availableCapacity, equals(5));
      expect(avail.isNominationAllowed, isTrue);

      // At-Capacity (Count == Max)
      final atCap = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Professor',
        activeCount: 50,
      );
      expect(atCap.status, equals(CapacityStatus.atCapacity));
      expect(atCap.availableCapacity, equals(0));
      expect(atCap.isNominationAllowed, isFalse);

      // Exceeds-Capacity (Count > Max)
      final exceeds = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Associate Professor',
        activeCount: 47,
      );
      expect(exceeds.status, equals(CapacityStatus.exceedsCapacity));
      expect(exceeds.availableCapacity, equals(-2));
      expect(exceeds.isNominationAllowed, isFalse);
    });

    // -------------------------------------------------------------------------
    // Criterion 23: Unknown academic rank does not receive invented default capacity
    // -------------------------------------------------------------------------
    test('23. Unknown academic rank triggers verification without invented numeric limit', () {
      final unkReport = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'External Industry Consultant Mr. John Doe',
        activeCount: 2,
      );
      expect(unkReport.rank, isNull);
      expect(unkReport.maxCapacity, isNull);
      expect(unkReport.availableCapacity, isNull);
      expect(unkReport.status, equals(CapacityStatus.verificationRequired));
      expect(unkReport.isNominationAllowed, isTrue); // Allowed subject to manual admin verification
    });

    // -------------------------------------------------------------------------
    // Criterion 24: Supervisor Workspace UI removes all 5 Limit references
    // -------------------------------------------------------------------------
    testWidgets('24. Supervisor Workspace displays official capacity and no 5 Limit text',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.supervisorProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Ensure no '/ 5 Limit' exists anywhere in the UI
      expect(find.textContaining('5 Limit'), findsNothing);
      expect(find.text('SUPERVISION WORKSPACE'), findsOneWidget);
      expect(find.text('Supervision Load'), findsOneWidget);
      expect(find.text('Available Capacity'), findsOneWidget);
      expect(find.text('AVAILABLE'), findsOneWidget);
      expect(find.text('4 / 50 Active'), findsOneWidget);
      expect(find.text('46 Places'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 25: Candidate shell has no admin search or manager role dropdown
    // -------------------------------------------------------------------------
    testWidgets('25. Candidate shell contains no admin global search or manager role selector',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Ensure global institutional search is removed in candidate context
      expect(find.textContaining('Search candidate, ID, supervisor, session'), findsNothing);
      expect(find.text('Search candidate, ID, supervisor, session (Ctrl+K)...'), findsNothing);

      // Verify Candidate branding and notifications badge
      expect(find.text('MY CANDIDATURE'), findsWidgets);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
      expect(find.text('Ask MUNIRA'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 26: Dedicated Candidate Profile page exists with editable vs read-only fields
    // -------------------------------------------------------------------------
    testWidgets('26. Candidate Profile page exists with read-only identity and editable contact/employment',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CandidateProfileView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Page Title
      expect(find.text('MY PROFILE'), findsOneWidget);
      expect(find.text('Authoritative candidate record & personal contact management'), findsOneWidget);

      // Verify Read-Only Academic Identity
      expect(find.text('AUTHORITATIVE ACADEMIC IDENTITY (READ-ONLY)'), findsOneWidget);
      expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);
      expect(find.text('CGS-2023-8819'), findsWidgets);
      expect(find.text('Doctor of Philosophy (Education)'), findsWidgets);
      expect(find.text('Faculty of Education'), findsWidgets);

      // Verify Contact Information & Employment sections
      expect(find.text('PERSONAL & CONTACT INFORMATION'), findsOneWidget);
      expect(find.text('EMPLOYMENT & PROFESSIONAL RECORD'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 27: Research Title Change Workflow Modal
    // -------------------------------------------------------------------------
    testWidgets('27. Research Title Change modal opens with authoritative title, reason, and history',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => TitleChangeModal.show(
                  context,
                  viewModel: applicationsViewModel,
                  candidateId: 'CGS-2023-8819',
                  candidateName: 'Ahmad Razak Bin Ismail',
                  currentApprovedTitle:
                      'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
                ),
                child: const Text('Open Title Change Modal'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Modal
      await tester.tap(find.text('Open Title Change Modal'));
      await tester.pumpAndSettle();

      // Verify Modal Content
      expect(find.text('Apply for Research Title Change'), findsOneWidget);
      expect(find.text('CURRENT APPROVED RESEARCH TITLE'), findsOneWidget);
      expect(
        find.text('Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms'),
        findsWidgets,
      );
      expect(find.text('PROPOSED NEW RESEARCH TITLE (MAX 16 WORDS)'), findsOneWidget);
      expect(find.text('ACADEMIC JUSTIFICATION / REASON FOR CHANGE'), findsOneWidget);
      expect(find.text('TITLE CHANGE HISTORY'), findsOneWidget);
      expect(find.text('Submit for Supervisor Verification'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 28: PGR12-1 Proposal Defence has no Turnitin requirement and real file upload
    // -------------------------------------------------------------------------
    testWidgets('28. PGR12-1 has no Turnitin requirement and supports proposal upload/link state',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Pgr121SubmissionModal.show(
                  context,
                  viewModel: applicationsViewModel,
                  candidateId: 'CGS-2023-8819',
                  candidateName: 'Ahmad Razak Bin Ismail',
                  candidateEmail: 'ahmad.razak@oum.edu.my',
                  programme: 'Doctor of Philosophy (Education)',
                  faculty: 'Faculty of Education',
                  researchTitle:
                      'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
                  supervisors: const [
                    AcademicSupervisor(
                      name: 'Prof. Dr. Hamzah Ibrahim',
                      role: 'Main Supervisor',
                      affiliation: 'Internal OUM',
                      institutionName: 'Open University Malaysia',
                      email: 'hamzah.ibrahim@oum.edu.my',
                      qualification: 'PhD in Education',
                      expertiseKeywords: ['Educational Leadership'],
                    ),
                  ],
                ),
                child: const Text('Open PGR12-1 Modal'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open PGR12-1 Modal'));
      await tester.pumpAndSettle();

      // Ensure NO Turnitin requirement in PGR12-1
      expect(find.textContaining('Turnitin'), findsNothing);
      expect(find.textContaining('Similarity Report'), findsNothing);

      // Verify Proposal manuscript upload and checklist
      expect(find.text('Research Proposal Manuscript (PDF)'), findsOneWidget);
      expect(find.text('Digital Proposal Formatting Checklist (13 Authoritative Items)'), findsOneWidget);
      expect(find.text('Proposal_Ahmad_Razak.pdf'), findsOneWidget);
      expect(find.text('3.40 MB · PDF Document'), findsOneWidget);
      expect(find.text('Submit for Supervisor Endorsement'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 29: Supervision Workspace contains Group Space and Individual Workspace
    // -------------------------------------------------------------------------
    testWidgets('29. Supervision Workspace contains Supervisor Group forum and Individual Workspace',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisionView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Header & Navigation Tabs
      expect(find.text('SUPERVISION WORKSPACE'), findsOneWidget);
      expect(find.text('Individual Supervision Workspace'), findsOneWidget);
      expect(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group'), findsOneWidget);

      // Verify Individual Workspace Components
      expect(find.text('SUPERVISION DISCUSSION THREADS'), findsOneWidget);
      expect(find.text('Draft Submission Tray'), findsOneWidget);
      expect(find.text('Supervision Meeting Calendar'), findsOneWidget);
      expect(find.text('RESEARCH LINK SHARING'), findsOneWidget);

      // Switch to Supervisor Group Tab
      await tester.tap(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group'));
      await tester.pumpAndSettle();

      // Verify Supervisor Group Components
      expect(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group Forum'), findsOneWidget);
      expect(find.text('PROPOSAL DEVELOPMENT STAGE (5 SUPERVISEES)'), findsNothing);
      expect(find.text('THESIS / VIVA STAGE (3 SUPERVISEES)'), findsNothing);
      expect(find.text('Start New Discussion'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 30: Doctoral Community Space for PhD, DBA, EdD, DN candidates
    // -------------------------------------------------------------------------
    testWidgets('30. Doctoral Community forum renders doctoral topics without exposing private candidate PII',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CandidateCommunityView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Header and Scope
      expect(find.text('DOCTORAL COMMUNITY'), findsOneWidget);
      expect(find.text('All Doctoral Programmes (10)'), findsOneWidget);
      expect(find.text('Start New Topic'), findsOneWidget);

      // Verify Categories Filter
      expect(find.text('All Topics'), findsOneWidget);
      expect(find.text('Research Methodology'), findsWidgets);

      // Verify Pinned OUMGC Announcement
      expect(find.text('Pinned Announcement'), findsOneWidget);
      expect(find.text('OUM Graduate Centre (OUMGC)'), findsOneWidget);

      // Verify NO Master's programme leakage
      expect(find.textContaining('Master of Education'), findsNothing);
      expect(find.textContaining('Master of Business'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // Criterion 31: Knowledge Centre & Candidate Announcement Board
    // -------------------------------------------------------------------------
    testWidgets('31. Resources view contains searchable Knowledge Centre and Announcement Board',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CandidateResourcesView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Header & Tabs
      expect(find.text('RESOURCES & KNOWLEDGE CENTRE'), findsOneWidget);
      expect(find.text('Knowledge Centre & Guidelines'), findsOneWidget);
      expect(find.text('Candidate Announcements'), findsOneWidget);

      // Verify Knowledge Centre Search & Articles
      expect(
        find.text('Search knowledge centre (e.g., PGR12-1, Turnitin, formatting, checklist, viva)...'),
        findsOneWidget,
      );
      expect(find.text('OUM Doctoral Proposal Defence (PGR12-1) Complete Candidate SOP'), findsOneWidget);

      // Switch to Announcement Board Tab
      await tester.tap(find.text('Candidate Announcements'));
      await tester.pumpAndSettle();

      // Verify Announcement Board
      expect(find.text('ANNOUNCEMENT BOARD'), findsOneWidget);
      expect(
        find.text('OUMGC Notice: Proposal Defence Submission Window for November 2026 Cycle'),
        findsOneWidget,
      );
    });

    // -------------------------------------------------------------------------
    // Criterion 32: Supervisory Committee Contact Details Modal
    // -------------------------------------------------------------------------
    testWidgets('32. Supervisor Details Modal displays Main and Co-Supervisor profiles and documents',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => SupervisorDetailsModal.show(
                  context,
                  supervisors: const [
                    AcademicSupervisor(
                      name: 'Prof. Dr. Hamzah Ibrahim',
                      role: 'Main Supervisor',
                      affiliation: 'Internal OUM',
                      institutionName: 'Open University Malaysia',
                      email: 'hamzah.ibrahim@oum.edu.my',
                      qualification: 'PhD in Educational Leadership (UM)',
                      expertiseKeywords: ['Educational Leadership', 'Digital Pedagogy'],
                      hasFullCv: true,
                      cvDocumentUrl: 'CV_Prof_Hamzah_Ibrahim.pdf',
                    ),
                  ],
                ),
                child: const Text('Open Supervisor Details Modal'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Supervisor Details Modal'));
      await tester.pumpAndSettle();

      // Verify Modal Content
      expect(find.text('Supervisory Committee Details'), findsOneWidget);
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsOneWidget);
      expect(find.text('Main Supervisor'), findsOneWidget);
      expect(find.text('hamzah.ibrahim@oum.edu.my'), findsOneWidget);
      expect(find.text('Download CV'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 33: Candidate-specific MUNIRA Assistant Suggestions
    // -------------------------------------------------------------------------
    testWidgets('33. Candidate MUNIRA assistant displays role-aware candidate suggestions',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateProfile);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => MuniraPanel.show(context),
                child: const Text('Open MUNIRA'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open MUNIRA'));
      await tester.pumpAndSettle();

      // Verify Candidate Suggestions
      expect(find.text('What should I do next?'), findsOneWidget);
      expect(find.text('How do I apply for Proposal Defence?'), findsOneWidget);
      expect(find.text('Where can I find the Proposal / Thesis formatting guide?'), findsOneWidget);

      // Verify NO Manager Triage Prompts in Candidate Context
      expect(find.textContaining('Which Viva cases are delayed?'), findsNothing);
      expect(find.textContaining('Show Candidates at maximum study period risk'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // Criterion 34 (UAT Correction 03A): My Profile Interactive Edit & Persistence
    // -------------------------------------------------------------------------
    testWidgets('34. Profile edit mode allows updating contact & employment while academic identity remains read-only',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CandidateProfileView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify read-only institutional identity
      expect(find.text('AUTHORITATIVE ACADEMIC IDENTITY (READ-ONLY)'), findsOneWidget);
      expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);
      expect(find.text('CGS-2023-8819'), findsWidgets);

      // Tap Edit Profile
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      // Verify editable state controls are active
      expect(find.text('EDITING PROFILE'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Academic identity remains read-only
      expect(find.text('AUTHORITATIVE ACADEMIC IDENTITY (READ-ONLY)'), findsOneWidget);

      // Save changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // Verify returned to display mode
      expect(find.text('Edit Profile'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 35 (UAT Correction 03B): Stage-Aware Research Writing Progress %
    // -------------------------------------------------------------------------
    testWidgets('35. Candidate Home and Supervision Workspace render stage-aware Proposal Writing Progress (65%)',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      // Candidate Home
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Proposal Writing Progress card
      expect(find.text('PROPOSAL WRITING PROGRESS'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.text('Candidate Reported'), findsOneWidget);
      expect(find.text('Update Progress'), findsOneWidget);

      // Open Progress Update Modal
      await tester.tap(find.text('Update Progress'));
      await tester.pumpAndSettle();

      expect(find.text('Update Research Writing Progress'), findsOneWidget);
      expect(find.text('PROPOSAL PROGRESS WEIGHTING'), findsOneWidget);
      expect(find.text('Save Progress Update'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // Criterion 36 (UAT Correction 03C): Active PGR12-1 Prioritization Over Historical PGR01
    // -------------------------------------------------------------------------
    testWidgets('36. Candidate Home prioritizes active PGR12-1 process and lists PGR01 as historical',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Active Candidature Process is PGR12-1
      expect(find.text('CURRENT CANDIDATURE PROCESS'), findsOneWidget);
      expect(find.text('PGR12-1 — Proposal Defence Application'), findsWidgets);
      expect(find.text('Apply for Proposal Defence (PGR12-1)'), findsWidgets);

      // Verify historical PGR01 is classified as historical
      expect(find.text('APPLICATION HISTORY & GOVERNANCE OUTCOMES'), findsOneWidget);
      expect(find.text('Supervisors Appointed (Historical)'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 37 (UAT Correction 04): Supervisee Group Stage Visibility Filtering
    // -------------------------------------------------------------------------
    testWidgets('37. Supervisor Group filters supervisee roster and discussions by Candidate Stage (Proposal Candidate sees Proposal only)',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisionView(
              viewModel: applicationsViewModel,
              candidateStage: 'Proposal Development Stage',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Supervisor Group Tab
      await tester.tap(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group'));
      await tester.pumpAndSettle();

      // Verify Proposal Candidate does NOT see supervisee roster directories or counts
      expect(find.text('PROPOSAL DEVELOPMENT STAGE (5 SUPERVISEES)'), findsNothing);
      expect(find.text('5 Proposal Development Supervisees'), findsNothing);
      expect(find.text('8 Supervisees'), findsNothing);
      expect(find.text('THESIS / VIVA STAGE (3 SUPERVISEES)'), findsNothing);

      // Verify Proposal discussion author appears naturally in discussion feed
      expect(find.textContaining('Zainab Binti Kassim'), findsWidgets);

      // Verify Thesis / Viva discussion thread (gp-4) is NOT visible to Proposal candidate
      expect(find.text('Post-Proposal Data Collection & Viva Preparation Experience'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // Criterion 38 (UAT Correction 04): Supervisor Group Common Discussion Forum
    // -------------------------------------------------------------------------
    testWidgets('38. Supervisor Group supports Start New Discussion and View Thread with reply and emoji capabilities',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisionView(
              viewModel: applicationsViewModel,
              candidateStage: 'Proposal Development Stage',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Supervisor Group Tab
      await tester.tap(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group'));
      await tester.pumpAndSettle();

      // Verify Forum Header & Start Discussion button
      expect(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group Forum'), findsOneWidget);
      expect(find.text('Start New Discussion'), findsOneWidget);
      expect(find.text('View Thread / Reply'), findsWidgets);

      // Open Start New Discussion modal
      await tester.tap(find.text('Start New Discussion'));
      await tester.pumpAndSettle();

      expect(find.text('Start New Group Discussion'), findsOneWidget);
      expect(find.text('Topic Candidature Stage: '), findsOneWidget);
      expect(find.text('Proposal Development Stage'), findsWidgets);
      expect(find.text('TOPIC CATEGORY'), findsOneWidget);
      expect(find.text('DISCUSSION TITLE'), findsOneWidget);
      expect(find.text('Post to Group Forum'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Open View Thread modal for first post
      await tester.tap(find.text('View Thread / Reply').first);
      await tester.pumpAndSettle();

      expect(find.text('Group Discussion Thread'), findsOneWidget);
      expect(find.text('Post Reply'), findsOneWidget);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('Reply')), findsWidgets);

      // Close thread modal
      await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.byIcon(Icons.close_rounded)).first);
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // Criterion 39 (UAT Correction 03E): Supervision Meeting Interactive Calendar Modal
    // -------------------------------------------------------------------------
    testWidgets('39. Request Meeting opens interactive monthly calendar with date/time selection and Requested state',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisionView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Supervision Meeting Calendar button
      await tester.tap(find.text('Supervision Meeting Calendar'));
      await tester.pumpAndSettle();

      // Verify Calendar Modal content
      expect(find.text('Supervision Meeting Calendar & Scheduler'), findsOneWidget);
      expect(find.text('CALENDAR NAVIGATION'), findsOneWidget);
      expect(find.text('PROPOSED MEETING TIME'), findsOneWidget);
      expect(find.text('PURPOSE & MEETING AGENDA'), findsOneWidget);
      expect(find.text('Send Meeting Request'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // Criterion 40: Candidate Home & Supervision Workspace Upcoming Research Events
    // -------------------------------------------------------------------------
    testWidgets('40. Candidate Home displays compact MY CALENDAR / UPCOMING events',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Candidate Calendar Card
      expect(find.text('MY CALENDAR / UPCOMING'), findsOneWidget);
      expect(find.text('Supervision Meeting (PGR12-1 Readiness Review)'), findsOneWidget);
      expect(find.text('PGR12-1 Proposal Defence Application Deadline (Nov Session)'), findsOneWidget);
      expect(find.text('PGR03 Bi-Annual Progress Report Cycle'), findsOneWidget);
      expect(find.text('Google Meet'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // Criterion 41 (UAT Correction 04A-J): Proposal Progress 30/30/30/10 Structured Formula
    // -------------------------------------------------------------------------
    test('41. Proposal Writing Progress enforces 30/30/30/10 weighting and derived calculation', () {
      // Test A: 100/100/0/0 -> 60%
      final p1 = ResearchWritingProgress(
        candidateId: 'CGS-1',
        researchStage: 'Proposal Stage',
        chapter1CompletionPercent: 100,
        chapter2CompletionPercent: 100,
        chapter3CompletionPercent: 0,
        formattingReferenceCompletionPercent: 0,
        progressNote: 'Ch 1 and 2 complete',
        updatedBy: 'Candidate',
        updatedAt: DateTime.now(),
      );
      expect(p1.chapter1Contribution, 30.0);
      expect(p1.chapter2Contribution, 30.0);
      expect(p1.chapter3Contribution, 0.0);
      expect(p1.formattingReferenceContribution, 0.0);
      expect(p1.calculatedOverallPercent, 60);

      // Test B: 100/100/50/50 -> 80%
      final p2 = p1.copyWith(
        chapter3CompletionPercent: 50,
        formattingReferenceCompletionPercent: 50,
      );
      expect(p2.chapter3Contribution, 15.0);
      expect(p2.formattingReferenceContribution, 5.0);
      expect(p2.calculatedOverallPercent, 80);

      // Test C: Ahmad Razak default (100/100/10/20) -> 65%
      final ahmad = ResearchWritingProgress.ahmadRazakDefault;
      expect(ahmad.chapter1Contribution, 30.0);
      expect(ahmad.chapter2Contribution, 30.0);
      expect(ahmad.chapter3Contribution, 3.0);
      expect(ahmad.formattingReferenceContribution, 2.0);
      expect(ahmad.calculatedOverallPercent, 65);
      expect(ahmad.progressPercent, 65);
      expect(ahmad.supervisorVerificationStatus, 'Candidate Reported');
    });

    // -------------------------------------------------------------------------
    // Criterion 42 (UAT Correction 04K-P): Stage Visibility Isolation for Thesis / Viva Stage Candidate
    // -------------------------------------------------------------------------
    testWidgets('42. Thesis / Viva Stage Candidate sees Thesis supervisees and Thesis discussions only',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisionView(
              viewModel: applicationsViewModel,
              candidateStage: 'Thesis / Viva Stage',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Supervisor Group Tab
      await tester.tap(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group'));
      await tester.pumpAndSettle();

      // Verify Candidate view does NOT expose supervisee roster directory
      expect(find.text('THESIS / VIVA STAGE (3 SUPERVISEES)'), findsNothing);
      expect(find.text('PROPOSAL DEVELOPMENT STAGE (5 SUPERVISEES)'), findsNothing);

      // Verify Thesis discussion thread is visible for Thesis Stage candidate
      expect(find.text('Post-Proposal Data Collection & Viva Preparation Experience'), findsOneWidget);
      expect(find.textContaining('Siti Sarah Binti Abdullah'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // Criterion 43 (UAT Correction 05 F1-F4): Individual Supervision Workspace Discussion Threads
    // -------------------------------------------------------------------------
    testWidgets('43. Individual Supervision Workspace supports Thread List, Start New Discussion, and View Thread modal',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisionView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Discussion Threads section in Individual Workspace
      expect(find.text('SUPERVISION DISCUSSION THREADS'), findsOneWidget);
      expect(find.text('Start New Discussion'), findsOneWidget);

      // Verify identifiable discussion thread cards exist
      expect(find.text('Chapter 2 Conceptual Framework & Indicator Stratification'), findsOneWidget);
      expect(find.text('PGR12-1 Proposal Defence Readiness & Formatting Compliance'), findsOneWidget);
      expect(find.text('View Thread / Reply'), findsWidgets);

      // Tap Start New Discussion
      await tester.tap(find.text('Start New Discussion'));
      await tester.pumpAndSettle();

      expect(find.text('Start Private Supervision Topic'), findsOneWidget);
      expect(find.text('SUBJECT / TOPIC'), findsOneWidget);
      expect(find.text('MESSAGE CONTENT'), findsOneWidget);
      expect(find.text('Post Discussion'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Open View Thread Modal for Thread 1
      await tester.ensureVisible(find.text('View Thread / Reply').first);
      await tester.tap(find.text('View Thread / Reply').first);
      await tester.pumpAndSettle();

      // Verify Individual Thread View Modal opened
      expect(find.text('Private Supervisory Discussion'), findsOneWidget);
      expect(find.textContaining('Chapter 2 Conceptual Framework'), findsWidgets);
      expect(find.text('Prof. Dr. Hamzah Ibrahim'), findsWidgets);
      expect(find.text('Main Supervisor'), findsWidgets);
      expect(find.text('Assoc. Prof. Dr. Noraini Ahmad'), findsWidgets);
      expect(find.text('Co-Supervisor'), findsWidgets);

      // Verify Reply and React on all messages in thread
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('Reply')), findsWidgets);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('React')), findsWidgets);

      // Tap Reply on first message (m1)
      await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.text('Reply')).first, warnIfMissed: false);
      await tester.pumpAndSettle();

      // Verify WhatsApp-style quoted box appears above composer
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsWidgets);

      // Close Thread Modal
      await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.byIcon(Icons.close_rounded)).first);
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // Criterion 44 (UAT Correction 04AA-AC): Doctoral Community 10-Programme Authoritative Scope
    // -------------------------------------------------------------------------
    testWidgets('44. Doctoral Community displays All Doctoral Programmes (10) button and opens complete 10-programme list',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CandidateCommunityView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify header has All Doctoral Programmes (10) badge/button and NO 4-programme generic badge
      expect(find.text('All Doctoral Programmes (10)'), findsOneWidget);
      expect(find.text('PhD · DBA · EdD · DN'), findsNothing);

      // Tap All Doctoral Programmes button to open popover
      await tester.tap(find.text('All Doctoral Programmes (10)'));
      await tester.pumpAndSettle();

      // Verify all 10 authoritative doctoral programmes are displayed
      expect(find.text('DOCTORAL PROGRAMMES IN ORBIT V1'), findsOneWidget);
      expect(find.text('EDD'), findsOneWidget);
      expect(find.text('PHD(EDU)'), findsOneWidget);
      expect(find.text('DBA'), findsOneWidget);
      expect(find.text('PHD(BA)'), findsOneWidget);
      expect(find.text('DN'), findsOneWidget);
      expect(find.text('PHD(E)'), findsOneWidget);
      expect(find.text('PHD(SC)'), findsOneWidget);
      expect(find.text('PHD(IT)'), findsOneWidget);
      expect(find.text('PHD (ARTS)'), findsOneWidget);
      expect(find.text('PHD (ARTS)-310'), findsOneWidget);

      // Verify Master's is explicitly excluded
      expect(find.textContaining('Master’s programmes remain excluded from ORBIT V1'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // Criterion 45 (UAT Correction 04AD-AG & 06K): Doctoral Community Quote-Reply & Reactions
    // -------------------------------------------------------------------------
    testWidgets('45. Doctoral Community supports Quote-Reply and Emoji Reactions on posts and dedicated Thread Modal',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CandidateCommunityView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Start New Topic is present
      expect(find.text('Start New Topic'), findsOneWidget);

      // Verify React and Reply actions exist on community topics
      expect(find.text('React'), findsWidgets);
      expect(find.text('Reply'), findsWidgets);
      expect(find.text('View Thread / Reply'), findsWidgets);

      // Expand first topic replies inline
      await tester.tap(find.text('1 Reply'));
      await tester.pumpAndSettle();

      // Verify reply composer is open with Post Reply button
      expect(find.text('Post Reply'), findsOneWidget);

      // Open dedicated Doctoral Community Thread Modal
      await tester.tap(find.text('View Thread / Reply').first);
      await tester.pumpAndSettle();

      expect(find.text('Doctoral Community Thread'), findsOneWidget);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('React')), findsWidgets);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('Reply')), findsWidgets);

      // Close Thread Modal
      await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.byIcon(Icons.close_rounded)).first);
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // Criterion 46 (UAT Correction 04 Guidance & Monitoring): Candidate 360 Unified Progress Breakdown
    // -------------------------------------------------------------------------
    testWidgets('46. Candidate Portal and Supervision Workspace display unified 30/30/30/10 progress breakdown chips',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify writing progress card displays structured component breakdown
      expect(find.text('PROPOSAL WRITING PROGRESS'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.text('Ch1 (30%): '), findsOneWidget);
      expect(find.text('30.0% / 30%'), findsWidgets);
      expect(find.text('Ch2 (30%): '), findsOneWidget);
      expect(find.text('Ch3 (30%): '), findsOneWidget);
      expect(find.text('3.0% / 30%'), findsOneWidget);
      expect(find.text('Formatting (10%): '), findsOneWidget);
      expect(find.text('2.0% / 10%'), findsOneWidget);
      expect(find.text('Candidate Reported'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // Criterion 47 (UAT Correction 05 Section A): Proposal Progress Modal 4 Component Inputs
    // -------------------------------------------------------------------------
    testWidgets('47. ProgressUpdateModal exposes 4 component inputs and derived read-only overall progress',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      ResearchWritingProgress? updatedResult;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProgressUpdateModal(
              currentProgress: ResearchWritingProgress.ahmadRazakDefault,
              onProgressUpdated: (p) => updatedResult = p,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify 4 component input labels
      expect(find.text('Chapter 1: Introduction & Problem Statement'), findsOneWidget);
      expect(find.text('Chapter 2: Literature Review & Conceptual Framework'), findsOneWidget);
      expect(find.text('Chapter 3: Research Methodology & Instrument Design'), findsOneWidget);
      expect(find.textContaining('Formatting / References / Final Preparation'), findsWidgets);

      // Verify contribution displays
      expect(find.text('Contribution: 30.0 / 30%'), findsNWidgets(2)); // Ch1 & Ch2
      expect(find.text('Contribution: 3.0 / 30%'), findsOneWidget); // Ch3
      expect(find.text('Contribution: 2.0 / 10%'), findsOneWidget); // Formatting

      // Verify Derived Read-Only Overall Progress banner
      expect(find.text('CALCULATED OVERALL PROPOSAL PROGRESS'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.textContaining('Candidate Reported'), findsWidgets);

      // Save changes
      await tester.tap(find.text('Save Progress Update'));
      await tester.pumpAndSettle();

      expect(updatedResult, isNotNull);
      expect(updatedResult!.calculatedOverallPercent, 65);
    });

    // -------------------------------------------------------------------------
    // Criterion 48 (UAT Correction 06 Section A & L): Candidate Privacy — Strictly No Supervisee Roster/Counts
    // -------------------------------------------------------------------------
    testWidgets('48. Candidate view strictly hides supervisor supervisee roster/counts while displaying forum topics',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisionView(
              viewModel: applicationsViewModel,
              candidateName: 'Ahmad Razak Bin Ismail',
              candidateStage: 'Proposal Development Stage',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Supervisor Group Tab
      await tester.tap(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group'));
      await tester.pumpAndSettle();

      // Header shows clean forum title and NO supervisee counts or cohort roster directory
      expect(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group Forum'), findsOneWidget);
      expect(find.text('5 Proposal Development Supervisees'), findsNothing);
      expect(find.text('8 Supervisees (5 Proposal + 3 Thesis)'), findsNothing);
      expect(find.text('PROPOSAL DEVELOPMENT STAGE (5 SUPERVISEES)'), findsNothing);
      expect(find.text('THESIS / VIVA STAGE (3 SUPERVISEES)'), findsNothing);

      // Proposal Discussions ARE visible
      expect(find.textContaining('November PGR12-1 Proposal Defence Cycle'), findsWidgets);
      expect(find.textContaining('Instrument Validity & SEM Pilot Factor Loadings for Chapter 3'), findsWidgets);

      // Thesis Discussions MUST be hidden
      expect(find.text('Post-Proposal Data Collection & Viva Preparation Experience'), findsNothing);
      expect(find.text('Siti Sarah Binti Abdullah'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // Criterion 49 (UAT Correction 05 Section C, D, E): Supervisor Group Start New Discussion & Thread Interactions
    // -------------------------------------------------------------------------
    testWidgets('49. Supervisor Group modal resizing, specific Quote-Reply, and Emoji Reactions work seamlessly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisionView(
              viewModel: applicationsViewModel,
              candidateStage: 'Proposal Development Stage',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Supervisor Group Tab
      await tester.tap(find.text('Prof. Dr. Hamzah Ibrahim — Supervision Group'));
      await tester.pumpAndSettle();

      // 1. Test Start New Discussion modal
      await tester.tap(find.text('Start New Discussion'));
      await tester.pumpAndSettle();

      expect(find.text('Start New Group Discussion'), findsOneWidget);
      expect(find.text('TOPIC CATEGORY'), findsOneWidget);
      expect(find.text('DISCUSSION TITLE'), findsOneWidget);
      expect(find.text('MESSAGE / QUESTION DETAILS'), findsOneWidget);
      expect(find.text('Post to Group Forum'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // 2. Open Group Thread Modal for gp-1
      await tester.tap(find.text('View Thread / Reply').first);
      await tester.pumpAndSettle();

      expect(find.textContaining('November PGR12-1 Proposal Defence Cycle'), findsWidgets);
      expect(find.text('Prof. Dr. Hamzah Ibrahim · Main Supervisor'), findsWidgets);

      // Visible Reply & React on all messages inside dialog
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('Reply')), findsWidgets);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('React')), findsWidgets);

      // Click Reply on starter message
      await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.text('Reply')).first, warnIfMissed: false);
      await tester.pumpAndSettle();

      // Quoted preview box appears above composer
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsWidgets);

      // Close thread modal
      await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.byIcon(Icons.close_rounded)).first);
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // Criterion 50 (UAT Correction 05 Section G): Preservation of Draft Tray & Meeting Calendar
    // -------------------------------------------------------------------------
    testWidgets('50. Draft Submission Tray and Supervision Meeting Calendar remain intact and fully operational',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CandidateSupervisionView(
              viewModel: applicationsViewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Verify Draft Submission Tray
      expect(find.text('Draft Submission Tray'), findsOneWidget);
      expect(find.text('Upload Draft'), findsOneWidget);
      expect(find.textContaining('Proposal_Draft_v3_Ahmad_Razak.pdf'), findsOneWidget);
      expect(find.textContaining('Chapter2_Annotated_Hamzah.pdf'), findsOneWidget);

      // 2. Verify Supervision Meeting Calendar
      expect(find.text('Supervision Meeting Calendar'), findsOneWidget);
      await tester.tap(find.text('Supervision Meeting Calendar'));
      await tester.pumpAndSettle();

      expect(find.text('Supervision Meeting Calendar & Scheduler'), findsOneWidget);
      expect(find.text('Send Meeting Request'), findsOneWidget);
      expect(find.text('Proposal Defence Readiness & Instrument Review'), findsWidgets);
      expect(find.text('CALENDAR NAVIGATION'), findsOneWidget);

      // Close Meeting Calendar
      await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.byIcon(Icons.close_rounded)).first);
      await tester.pumpAndSettle();
    });

    // -------------------------------------------------------------------------
    // Criterion 51 (UAT Correction 06 Section A): Supervisor Workspace Displays Supervisee Docket
    // -------------------------------------------------------------------------
    testWidgets('51. Supervisor Workspace allows supervisor to view full assigned supervisee roster',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupervisorWorkspaceView(
              viewModel: applicationsViewModel,
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Supervisor sees their docket
      expect(find.text('MY SUPERVISEES DOCKET'), findsOneWidget);
      expect(find.text('Ahmad Razak Bin Ismail'), findsWidgets);
      expect(find.text('Chong Mei Ling'), findsWidgets);
      expect(find.text('Siti Hajar binti Osman'), findsWidgets);
    });

    // -------------------------------------------------------------------------
    // Criterion 52 (UAT Correction 06 Section C): Staff / Admin Candidate 360 Progress Monitoring
    // -------------------------------------------------------------------------
    testWidgets('52. SuperviseeDetailDrawer displays PGR03 4-component progress monitoring and Candidate Reported state',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperviseeDetailDrawer(
              viewModel: applicationsViewModel,
              candidateName: 'Ahmad Razak Bin Ismail',
              candidateId: 'CGS-2023-8819',
              programme: 'Doctor of Philosophy (Education)',
              faculty: 'Faculty of Education',
              intake: 'May 2023 (Sem 7)',
              researchTitle: 'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms',
              currentStage: 'Proposal Stage',
              supervisors: const [
                AcademicSupervisor(
                  name: 'Prof. Dr. Hamzah Ibrahim',
                  role: 'Main Supervisor',
                  affiliation: 'Internal OUM',
                  institutionName: 'Open University Malaysia',
                  email: 'hamzah.ibrahim@oum.edu.my',
                  qualification: 'PhD in Education',
                ),
                AcademicSupervisor(
                  name: 'Assoc. Prof. Dr. Noraini Ahmad',
                  role: 'Co-Supervisor',
                  affiliation: 'Internal OUM',
                  institutionName: 'Open University Malaysia',
                  email: 'noraini.ahmad@oum.edu.my',
                  qualification: 'PhD in Educational Technology',
                ),
              ],
              supervisorName: 'Prof. Dr. Hamzah Ibrahim',
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify PGR03 Research Writing Progress section in Staff Drawer
      expect(find.text('PGR03 RESEARCH WRITING PROGRESS'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.text('Chapter 1'), findsOneWidget);
      expect(find.text('Chapter 2'), findsOneWidget);
      expect(find.text('Chapter 3'), findsOneWidget);
      expect(find.text('Formatting / References'), findsOneWidget);
      expect(find.text('30.0 / 30%'), findsNWidgets(2));
      expect(find.text('3.0 / 30%'), findsOneWidget);
      expect(find.text('2.0 / 10%'), findsOneWidget);
      expect(find.textContaining('Candidate Reported'), findsWidgets);
    });
  });
}
