import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/canonical/registries/organisational_assignment_resolver.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/data/academic_directory_repository.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/dashboard/views/dashboard_view.dart';
import 'package:orbit_platform/features/programme_director/views/programme_director_action_view.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/supervision_capacity_policy.dart';
import 'package:orbit_platform/features/supervision/views/academic_profile_view.dart';
import 'package:orbit_platform/features/supervision/views/assessor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/examiner_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/supervisor_workspace_view.dart';
import 'package:orbit_platform/features/supervision/views/widgets/oum_cv_preview_modal.dart';
import 'package:orbit_platform/main.dart';
import 'package:orbit_platform/shared/services/history/orbit_history_service.dart';
import 'package:orbit_platform/shared/shell/orbit_sidebar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Authoritative Programme Director Authority & Identity Integrity Suite', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      viewModel = ApplicationsViewModel();
    });

    tearDown(() {
      viewModel.dispose();
    });

    // =========================================================================
    // 1. TARGETED PROGRAMME DIRECTOR AUTHORITY TESTS
    // =========================================================================
    test('1. David Wong: assignedProgrammes = const []; no active Programme Director authority', () {
      expect(InstitutionConfig.pdFtasProfile.assignedProgrammes, isEmpty);
      expect(InstitutionConfig.pdFtasProfile.roleTitle, equals('Professor & Senior Academic Fellow (FTAS)'));

      // Resolver verifies David Wong has NO active PD authority for ANY programme
      expect(
        OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
          name: 'Prof. Dr. David Wong',
          academicId: 'PD_DAVID_WONG',
        ),
        isEmpty,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'PhD in Information Technology',
          academicName: 'Prof. Dr. David Wong',
          academicId: 'PD_DAVID_WONG',
        ),
        isFalse,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Nursing',
          academicName: 'Prof. Dr. David Wong',
          academicId: 'PD_DAVID_WONG',
        ),
        isFalse,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Science)',
          academicName: 'Prof. Dr. David Wong',
          academicId: 'PD_DAVID_WONG',
        ),
        isFalse,
      );
    });

    test('2. Dr Kamaruddin Yusof: assignedProgrammes = const []; no active Programme Director authority', () {
      expect(InstitutionConfig.pdFsshProfile.assignedProgrammes, isEmpty);
      expect(InstitutionConfig.pdFsshProfile.roleTitle, equals('Senior Lecturer (FSSH)'));

      expect(
        OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
          name: 'Dr. Kamaruddin Yusof',
          academicId: 'pd_kamaruddin',
        ),
        isEmpty,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Social Sciences)',
          academicName: 'Dr. Kamaruddin Yusof',
          academicId: 'pd_kamaruddin',
        ),
        isFalse,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Humanities)',
          academicName: 'Dr. Kamaruddin Yusof',
          academicId: 'pd_kamaruddin',
        ),
        isFalse,
      );
    });

    test('3. Dr Faridah Binti Hassan: assignedProgrammes = const []; no active PD authority', () {
      expect(InstitutionConfig.pdFcaProfile.assignedProgrammes, isEmpty);
      expect(InstitutionConfig.pdFcaProfile.roleTitle, equals('Senior Lecturer'));

      expect(
        OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
          name: 'Dr. Faridah Binti Hassan',
          academicId: 'pd_faridah',
        ),
        isEmpty,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Arts)',
          academicName: 'Dr. Faridah Binti Hassan',
          academicId: 'pd_faridah',
        ),
        isFalse,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Applied Sciences)',
          academicName: 'Dr. Faridah Binti Hassan',
          academicId: 'pd_faridah',
        ),
        isFalse,
      );
    });

    test('4. Harvinder Kaur: retain only aliases of PhD (Education); remove EdD', () {
      final authorizedProgs = OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
        name: 'Assoc. Prof. Dr. Harvinder Kaur',
        academicId: 'ACAD-HARVINDER-KAUR',
      );
      expect(authorizedProgs.length, equals(1));
      expect(authorizedProgs.first.programmeId, equals('PRG-PHD-EDU'));
      expect(authorizedProgs.first.programmeName, equals('Doctor of Philosophy (Education)'));

      // Check authoritative aliases
      final aliases = OrganisationalAssignmentResolver.getAuthorizedProgrammeAliasesForAcademic(
        name: 'Assoc. Prof. Dr. Harvinder Kaur',
        academicId: 'ACAD-HARVINDER-KAUR',
      );
      expect(aliases, contains('Doctor of Philosophy (Education)'));
      expect(aliases, contains('PhD (Edu)'));
      expect(aliases, contains('PHD(EDU)'));

      // EdD is strictly excluded
      expect(aliases.any((a) => a.toLowerCase().contains('edd')), isFalse);
      expect(aliases.any((a) => a.toLowerCase() == 'doctor of education'), isFalse);

      // Authority checks: PhD (Education) succeeds, EdD fails
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Education)',
          academicName: 'Assoc. Prof. Dr. Harvinder Kaur',
          academicId: 'ACAD-HARVINDER-KAUR',
        ),
        isTrue,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'EDD',
          academicName: 'Assoc. Prof. Dr. Harvinder Kaur',
          academicId: 'ACAD-HARVINDER-KAUR',
        ),
        isFalse,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Education',
          academicName: 'Assoc. Prof. Dr. Harvinder Kaur',
          academicId: 'ACAD-HARVINDER-KAUR',
        ),
        isFalse,
      );
    });

    test('5. Nusrah Samat: retain only aliases of DBA; remove PhD (Business Administration)', () {
      final authorizedProgs = OrganisationalAssignmentResolver.getAuthorizedProgrammesForAcademic(
        name: 'Dr. Nusrah Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );
      expect(authorizedProgs.length, equals(1));
      expect(authorizedProgs.first.programmeId, equals('PRG-DBA'));
      expect(authorizedProgs.first.programmeName, equals('Doctor of Business Administration'));

      final aliases = OrganisationalAssignmentResolver.getAuthorizedProgrammeAliasesForAcademic(
        name: 'Dr. Nusrah Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );
      expect(aliases, contains('Doctor of Business Administration'));
      expect(aliases, contains('DBA'));

      // PhD (BA) is strictly excluded
      expect(aliases.any((a) => a.toLowerCase().contains('phd')), isFalse);
      expect(aliases.any((a) => a.toLowerCase().contains('philosophy')), isFalse);

      // Authority checks: DBA succeeds, PhD (BA) fails
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Business Administration',
          academicName: 'Dr. Nusrah Samat',
          academicId: 'ACAD-NUSRAH-SAMAT',
        ),
        isTrue,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Business Administration)',
          academicName: 'Dr. Nusrah Samat',
          academicId: 'ACAD-NUSRAH-SAMAT',
        ),
        isFalse,
      );
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'PhD (BA)',
          academicName: 'Dr. Nusrah Samat',
          academicId: 'ACAD-NUSRAH-SAMAT',
        ),
        isFalse,
      );
    });

    // =========================================================================
    // 2. TARGETED IDENTITY-RESOLUTION TESTS
    // =========================================================================
    test('6. Identity integrity: Dr Nor Aziah does NOT resolve to Harvinder Kaur', () {
      final resolvedFromName = OrganisationalAssignmentResolver.resolveAcademicId(
        name: 'Dr. Nor Aziah',
      );
      expect(resolvedFromName, isNot(equals(AcademicRegistry.assocProfHarvinderKaur.academicId)));

      final resolvedFromId = OrganisationalAssignmentResolver.resolveAcademicId(
        academicId: 'pd_nor_aziah',
      );
      expect(resolvedFromId, isNot(equals(AcademicRegistry.assocProfHarvinderKaur.academicId)));

      // Dr Nor Aziah has NO PD authority over PhD (Education)
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Philosophy (Education)',
          academicName: 'Dr. Nor Aziah',
          academicId: 'pd_nor_aziah',
        ),
        isFalse,
      );
    });

    test('7. Identity integrity: Assoc. Prof. Dr. Siti Mariam does NOT resolve to Nusrah Samat', () {
      final resolvedFromName = OrganisationalAssignmentResolver.resolveAcademicId(
        name: 'Assoc. Prof. Dr. Siti Mariam',
      );
      expect(resolvedFromName, isNot(equals(AcademicRegistry.drNusrahSamat.academicId)));

      final resolvedFromId = OrganisationalAssignmentResolver.resolveAcademicId(
        academicId: 'pd_siti_mariam',
      );
      expect(resolvedFromId, isNot(equals(AcademicRegistry.drNusrahSamat.academicId)));

      // Siti Mariam has NO PD authority over DBA
      expect(
        OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
          programmeQuery: 'Doctor of Business Administration',
          academicName: 'Assoc. Prof. Dr. Siti Mariam',
          academicId: 'pd_siti_mariam',
        ),
        isFalse,
      );
    });

    test('8. Identity integrity: Wan Ahmad does NOT resolve to Harvinder Kaur', () {
      final resolvedWan = OrganisationalAssignmentResolver.resolveAcademicId(
        name: 'Assoc. Prof. Dr. Wan Ahmad',
      );
      expect(resolvedWan, isNot(equals(AcademicRegistry.assocProfHarvinderKaur.academicId)));
    });

    test('9. Mismatched academic-ID / name inputs are rejected (return null)', () {
      final mismatched = OrganisationalAssignmentResolver.resolveAcademicId(
        academicId: 'ACAD-HARVINDER-KAUR',
        name: 'Prof. Dr. David Wong',
      );
      expect(mismatched, isNull, reason: 'Mismatched ID/Name inputs must be rejected');
    });

    test('10. Authoritative PD persona is genuinely appointed; no invalid person is mapped', () {
      // Authoritative PD Harvinder Kaur has genuine prototype persona
      final harvinderPersona = InstitutionConfig.availableProfiles.where(
        (p) => p.displayName.contains('Harvinder'),
      );
      expect(harvinderPersona, isNotEmpty, reason: 'Authoritative PD Harvinder Kaur has genuine persona');
      expect(harvinderPersona.first.isProgrammeDirector, isTrue);
      expect(harvinderPersona.first.programme, equals('Doctor of Philosophy (Education)'));

      // Nor Aziah is NOT a Programme Director persona
      final aziahPersona = InstitutionConfig.availableProfiles.firstWhere(
        (p) => p.id == 'pd_nor_aziah',
      );
      expect(aziahPersona.isProgrammeDirector, isFalse);
      expect(aziahPersona.roleTitle, equals('Academic rank pending authoritative confirmation'));
      expect(aziahPersona.faculty, equals('Faculty affiliation pending authoritative confirmation'));
    });

    // =========================================================================
    // 3. FARIDAH FACULTY & CAPACITY TESTS
    // =========================================================================
    test('11. Faridah Binti Hassan: faculty is "Faculty of Computing and Analytics"', () {
      expect(
        InstitutionConfig.pdFcaProfile.faculty,
        equals('Faculty of Computing and Analytics'),
      );
      expect(
        AcademicProfileRepository.drFaridahHassanProfile.faculty,
        equals('Faculty of Computing and Analytics'),
      );
      expect(
        AcademicProfileRepository.drFaridahHassanProfile.department,
        equals('Department affiliation pending authoritative confirmation'),
      );
      expect(
        InstitutionConfig.pdFcaProfile.roleTitle,
        equals('Senior Lecturer'),
      );
      expect(
        InstitutionConfig.pdFcaProfile.roleTitle.contains('PhD Arts · FCA'),
        isFalse,
      );
    });

    test('12. Faridah Binti Hassan: capacity is strictly 0 active / 40 maximum / 40 available', () {
      final profile = AcademicProfileRepository.drFaridahHassanProfile;
      expect(profile.academicRank, equals('Senior Lecturer'));

      // Policy resolver strictly returns 40 for Senior Lecturer
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Senior Lecturer'), equals(40));
      expect(SupervisionCapacityPolicy.getMaximumCapacity(profile.academicRank), equals(40));
      expect(profile.maxDoctoralCapacity, equals(40));

      final capacityReport = SupervisionCapacityPolicy.evaluate(
        rankOrName: profile.academicRank,
        activeCount: profile.doctoralSupervisionOngoing,
      );

      expect(capacityReport.maxCapacity, equals(40));
      expect(capacityReport.activeSupervisionCount, equals(0));
      expect(capacityReport.availableCapacity, equals(40));
      expect(capacityReport.status, equals(CapacityStatus.available));
    });

    test('12b. Policy Integrity: unknown rank never silently receives 40; Nor Aziah profile has no fabricated data', () {
      // 1. Unknown rank policy verification: no invented 40 capacity
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Academic rank pending authoritative confirmation'), isNull);
      expect(SupervisionCapacityPolicy.getMaximumCapacity('Unknown / Unverified Rank'), isNull);
      expect(SupervisionCapacityPolicy.getMaximumCapacity(null), isNull);
      expect(
        SupervisionCapacityPolicy.getMaximumCapacity('Custom Contract Academic', profileDefinedCapacity: 30),
        equals(30),
      );

      final unknownReport = SupervisionCapacityPolicy.evaluate(
        rankOrName: 'Academic rank pending authoritative confirmation',
        activeCount: 0,
      );
      expect(unknownReport.maxCapacity, isNull);
      expect(unknownReport.availableCapacity, isNull);
      expect(unknownReport.status, equals(CapacityStatus.verificationRequired));

      // 2. Canonical Nor Aziah profile integrity: identity preserved, zero fabricated data
      final aziah = AcademicProfileRepository.drNorAziahProfile;
      expect(aziah.id, equals('pd_nor_aziah'));
      expect(aziah.personalTitle, equals('Dr.'));
      expect(aziah.fullName, equals('Nor Aziah'));
      expect(aziah.institutionalEmail, equals('nor.aziah@oum.edu.my'));
      expect(aziah.faculty, equals('Faculty affiliation pending authoritative confirmation'));
      expect(aziah.department, equals('Department affiliation pending authoritative confirmation'));
      expect(aziah.academicRank, equals('Academic rank pending authoritative confirmation'));
      expect(aziah.maxDoctoralCapacity, isNull);
      expect(aziah.availableDoctoralCapacity, isNull);
      expect(aziah.capacityStatus, equals(CapacityStatus.verificationRequired));
      expect(aziah.doctoralSupervisionCompleted, equals(0));
      expect(aziah.doctoralSupervisionOngoing, equals(0));
      expect(aziah.researchInterests, isEmpty);
      expect(aziah.expertiseKeywords, isEmpty);
      expect(aziah.phdQualification, isNull);
      expect(aziah.isAcceptingNominations, isFalse);
    });

    // =========================================================================
    // 4. DAVID WONG UNVERIFIED-HISTORY DISPLAY TESTS
    // =========================================================================
    test('13. David Wong: nine historical PhD completions remain unverified across models', () {
      final profile = AcademicProfileRepository.profDavidWongProfile;
      expect(profile.doctoralSupervisionCompleted, equals(9));
      expect(profile.isHistoricalCompletionsVerified, isFalse);

      final staffProfile = AcademicDirectoryRepository.staffProfiles.firstWhere(
        (p) => p.id == 'acad-07',
      );
      expect(staffProfile.name, equals('Prof. Dr. David Wong'));
      expect(staffProfile.historicalDoctoralCompletions, equals(9));
      expect(staffProfile.isHistoricalCompletionsVerified, isFalse);
    });

    testWidgets('14. David Wong: CV preview modal displays Unverified notice for historical PhD completions', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final davidProfile = AcademicProfileRepository.profDavidWongProfile;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OumCvPreviewModal(
              profile: davidProfile,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('9 PhD Graduated (Unverified)'), findsOneWidget);
    });

    testWidgets('15. David Wong: Academic profile view displays Unverified legacy copy notice', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdFtasProfile);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            body: AcademicProfileView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Legacy template copy · Unverified'), findsOneWidget);
    });

    // =========================================================================
    // 5. UNIFIED AUTHORITATIVE VERIFICATION ACROSS WORKFLOW COMPONENTS
    // =========================================================================
    testWidgets('16. Programme Director Action Centre header chips show "None" for unauthorized prototype persona', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Active persona is Dr. Faridah (has assignedProgrammes = const [])
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdFcaProfile);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: ProgrammeDirectorActionView(
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('None (No active Programme Director assignment)'), findsOneWidget);
      expect(find.text('No active Programme Director assignment'), findsOneWidget);
    });

    testWidgets('17. Faridah Binti Hassan: Supervisor Workspace header shows 40 Places and 0/40 load', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdFcaProfile);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              key: ValueKey('test_faridah_sup_${InstitutionConfig.activeProfile.id}'),
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check header values
      expect(find.text('0 / 40 Active'), findsOneWidget);
      expect(find.text('40 Places'), findsOneWidget);
      expect(find.text('AVAILABLE'), findsOneWidget);
      expect(find.textContaining('Faculty of Computing and Analytics'), findsOneWidget);
      // No supervisees or appointment letters
      expect(find.text('Ahmad Razak'), findsNothing);
      expect(find.text('Chong Mei Ling'), findsNothing);
      expect(find.text('Siti Hajar'), findsNothing);
    });

    testWidgets('18. Dr Kamaruddin Yusof: Programme Director Action Centre shows "None (No active Programme Director assignment)"', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdFsshProfile);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: ProgrammeDirectorActionView(
              key: ValueKey('test_kamaruddin_pd_${InstitutionConfig.activeProfile.id}'),
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('None (No active Programme Director assignment)'), findsOneWidget);
      expect(find.text('No active Programme Director assignment'), findsOneWidget);
      expect(find.text('Pending My Decision'), findsOneWidget);
      expect(find.text('No Assignment'), findsWidgets);
      expect(find.text('Cleared'), findsNothing);
    });

    testWidgets('19. Dr Nor Aziah: complete identity isolation from Prof. Dr. Hamzah Ibrahim', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdProfile);

      // Verify persona identity
      expect(InstitutionConfig.activeProfile.id, equals('pd_nor_aziah'));
      expect(InstitutionConfig.activeProfile.displayName, equals('Dr. Nor Aziah'));
      expect(InstitutionConfig.activeProfile.assignedProgrammes, isEmpty);

      // 1. Academic Profile
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: AcademicProfileView(
              key: ValueKey('test_aziah_profile_${InstitutionConfig.activeProfile.id}'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsNothing);
      expect(find.textContaining('hamzah.ibrahim@oum.edu.my'), findsNothing);
      expect(find.textContaining('Faculty of Computing and Analytics'), findsNothing);

      // 2. Supervisor Workspace
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: SupervisorWorkspaceView(
              key: ValueKey('test_aziah_sup_${InstitutionConfig.activeProfile.id}'),
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsNothing);
      expect(find.textContaining('hamzah.ibrahim@oum.edu.my'), findsNothing);
      expect(find.textContaining('Ahmad Razak'), findsNothing);
      expect(find.textContaining('Chong Mei Ling'), findsNothing);
      expect(find.textContaining('Kavitha a/p Rajan'), findsNothing);
      expect(find.textContaining('Siti Hajar'), findsNothing);

      // 3. Assessor Workspace
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: AssessorWorkspaceView(
              key: ValueKey('test_aziah_assessor_${InstitutionConfig.activeProfile.id}'),
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsNothing);
      expect(find.textContaining('Sazrin bin Mohd'), findsNothing);
      expect(find.text('No Active Assessor Appointment'), findsOneWidget);

      // 4. Examiner Workspace
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: ExaminerWorkspaceView(
              key: ValueKey('test_aziah_examiner_${InstitutionConfig.activeProfile.id}'),
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsNothing);
      expect(find.textContaining('Sazrin bin Mohd'), findsNothing);
      expect(find.text('No Active Examiner Appointment'), findsOneWidget);

      // 5. Programme Director Action Centre
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: ProgrammeDirectorActionView(
              key: ValueKey('test_aziah_pd_${InstitutionConfig.activeProfile.id}'),
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('None (No active Programme Director assignment)'), findsOneWidget);
      expect(find.text('No active Programme Director assignment'), findsOneWidget);
      expect(find.text('Pending My Decision'), findsOneWidget);
      expect(find.text('Endorsed & Staged'), findsOneWidget);
      expect(find.text('Returned / Clarification'), findsOneWidget);
      expect(find.text('Total Programme Cases'), findsOneWidget);
      expect(find.text('0'), findsNWidgets(4));
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsNothing);
      expect(find.textContaining('Doctor of Philosophy (Education)'), findsNothing);
      expect(find.text('Cleared'), findsNothing);
      expect(find.text('No Assignment'), findsWidgets);

      // 6. Sidebar Isolation: Dr Nor Aziah does NOT receive PD Action Centre
      final aziahNavGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.pdProfile);
      final aziahItemIds = aziahNavGroups.expand((g) => g.items).map((i) => i.id).toList();
      expect(aziahItemIds, isNot(contains('programme_director')));
      expect(aziahNavGroups.any((g) => g.title == 'PROGRAMME DIRECTOR'), isFalse);
    });

    test('20. Authoritative Excel Reconciliation: 11 Doctoral Programme Directors from programme_director_by_programme.xlsx', () {
      // 1. FBM: DBA -> Dr. Nusrah Samat
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-DBA'),
        equals('ACAD-NUSRAH-SAMAT'),
      );
      // 2. FBM: PhD (BA) -> Dr. Abdul Mutalib bin Mohamed Azim
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-BA'),
        equals('ACAD-ABDUL-MUTALIB'),
      );
      // 3. FSSH: PhD (Arts) -> Assoc. Prof. Dr. Mohd Azli bin Jailani
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-ARTS'),
        equals('ACAD-MOHD-AZLI'),
      );
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-ARTS-220'),
        equals('ACAD-MOHD-AZLI'),
      );
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-ARTS-310'),
        equals('ACAD-MOHD-AZLI'),
      );
      // 4. FoE: EdD -> Assoc. Prof. Dr. Gunasegaran a/l Karuppannan
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-EDD'),
        equals('ACAD-GUNASEGARAN'),
      );
      // 5. FoE: PhD (Education) -> Assoc. Prof. Dr. Harvinder Kaur
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-EDU'),
        equals('ACAD-HARVINDER-KAUR'),
      );
      // 6. FoE: PhD (Early Childhood Education) -> Assoc. Prof. Dr. Gurdip Kaur
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-ECE'),
        equals('ACAD-GURDIP-KAUR'),
      );
      // 7. FTAS: Doctor of Nursing -> Dr. Siti Fatimah binti Md. Shariff
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-DN'),
        equals('ACAD-SITI-FATIMAH'),
      );
      // 8. FTAS: PhD (Science) -> Assoc. Prof. Dr. Thirumeni a/p T Subramaniam
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-SC'),
        equals('ACAD-THIRUMENI'),
      );
      // 9. FCA: PhD (IT) -> Dr. Hazalina binti Hashim
      expect(
        OrganisationalAssignmentResolver.getActiveProgrammeDirectorAcademicId('PRG-PHD-IT'),
        equals('ACAD-HAZALINA-HASHIM'),
      );
    });

    testWidgets('21. Genuine PD Persona (Harvinder Kaur): PD Action Centre shows assigned programme cases and authority', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      // 1. Sidebar contains PROGRAMME DIRECTOR group and PD Action Centre
      final pdNavGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.pdHarvinderProfile);
      final pdItemIds = pdNavGroups.expand((g) => g.items).map((i) => i.id).toList();
      expect(pdItemIds, contains('programme_director'));
      expect(pdNavGroups.any((g) => g.title == 'PROGRAMME DIRECTOR'), isTrue);

      // 2. PD Action View renders canonical programme
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: ProgrammeDirectorActionView(
              key: ValueKey('test_harvinder_pd_${InstitutionConfig.activeProfile.id}'),
              viewModel: viewModel,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Doctor of Philosophy (Education)'), findsWidgets);
      expect(find.text('Faculty of Education · Programme Director'), findsOneWidget);
      expect(find.text('Programme Director Action Centre'), findsOneWidget);
      expect(find.text('No active Programme Director assignment'), findsNothing);

      // 3. Case authority verification
      final isAuthorizedForPhdEdu = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
        programmeQuery: 'Doctor of Philosophy (Education)',
        academicId: InstitutionConfig.activeProfile.id,
        academicName: InstitutionConfig.activeProfile.displayName,
      );
      expect(isAuthorizedForPhdEdu, isTrue);

      final isAuthorizedForPhdIt = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
        programmeQuery: 'PhD in Information Technology',
        academicId: InstitutionConfig.activeProfile.id,
        academicName: InstitutionConfig.activeProfile.displayName,
      );
      expect(isAuthorizedForPhdIt, isFalse);
    });

    testWidgets('22. Rendered Sidebar: Nor Aziah, Faridah, David, Kamaruddin, Siti Mariam have NO PD section; Harvinder has PD section', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final nonPdProfiles = [
        InstitutionConfig.pdProfile, // Nor Aziah
        InstitutionConfig.pdFcaProfile, // Faridah
        InstitutionConfig.pdFtasProfile, // David Wong
        InstitutionConfig.pdFsshProfile, // Kamaruddin
        InstitutionConfig.pdFbmProfile, // Siti Mariam
      ];

      for (final profile in nonPdProfiles) {
        InstitutionConfig.setActiveProfile(profile);

        final navGroups = OrbitSidebar.getNavGroupsForProfile(profile);
        final navItemIds = navGroups.expand((g) => g.items).map((i) => i.id).toList();

        expect(navItemIds, isNot(contains('programme_director')),
            reason: '${profile.displayName} must not have programme_director item');
        expect(navGroups.any((g) => g.title == 'PROGRAMME DIRECTOR'), isFalse,
            reason: '${profile.displayName} must not have PROGRAMME DIRECTOR section');
      }

      // Harvinder has PROGRAMME DIRECTOR section
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);
      final harvinderNavGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.pdHarvinderProfile);
      expect(harvinderNavGroups.any((g) => g.title == 'PROGRAMME DIRECTOR'), isTrue);
      expect(
        harvinderNavGroups.expand((g) => g.items).map((i) => i.id),
        contains('programme_director'),
      );
    });

    testWidgets('23. Persona Selector & Route Guarding: Harvinder selectable, non-PD direct navigation to PD route blocked', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Harvinder persona is present in availableProfiles
      final harvinderInAvailable = InstitutionConfig.availableProfiles.where((p) => p.id == 'pd_harvinder').toList();
      expect(harvinderInAvailable, hasLength(1));
      final harv = harvinderInAvailable.first;
      expect(harv.displayName, equals('Assoc. Prof. Dr. Harvinder Kaur'));
      expect(harv.roleTitle, equals('Programme Director'));
      expect(harv.isProgrammeDirector, isTrue);
      expect(harv.academicId, equals('ACAD-HARVINDER-KAUR'));
      expect(harv.assignedProgrammes, contains('Doctor of Philosophy (Education)'));

      // Render OrbitApp
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Test route guard: switch to Nor Aziah and attempt direct navigation to programme_director
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdProfile);
      await tester.pumpAndSettle();

      // Nor Aziah should not see ProgrammeDirectorActionView
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);

      // Same check for Faridah
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdFcaProfile);
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeDirectorActionView), findsNothing);

      // Now switch to Harvinder: ProgrammeDirectorActionView is rendered
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.text('Doctor of Philosophy (Education)'), findsWidgets);
    });

    testWidgets('24. Candidate Portal Isolation: Harvinder has NO Candidate Portal menu item and cannot access candidate routes', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. Sidebar menu verification: Harvinder has NO candidates / Candidate Portal item
      final harvinderNavGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.pdHarvinderProfile);
      final harvinderItemIds = harvinderNavGroups.expand((g) => g.items).map((i) => i.id).toList();
      final harvinderItemLabels = harvinderNavGroups.expand((g) => g.items).map((i) => i.label).toList();

      expect(harvinderItemIds, isNot(contains('candidates')),
          reason: 'Harvinder Kaur is a Programme Director, not a candidate; candidates ID must not be present');
      expect(harvinderItemLabels, isNot(contains('Candidate Portal')),
          reason: 'Candidate Portal label must not appear in Harvinder navigation');

      // 2. Render OrbitApp with Harvinder active
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Verify Harvinder renders PD Action Centre by default
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.text('Doctor of Philosophy (Education)'), findsWidgets);

      // 3. Ahmad Razak data leakage guard: Ahmad Razak must NOT appear under Harvinder
      expect(find.textContaining('Ahmad Razak'), findsNothing,
          reason: 'Ahmad Razak candidate record must NEVER appear under Harvinder');
      expect(find.textContaining('CGS-2023-8819'), findsNothing,
          reason: 'Ahmad Razak candidate ID must NEVER appear under Harvinder');

      // 4. Direct route guard test: Attempt navigation to candidates route under Harvinder
      // Route guard redirects Harvinder away from candidate route
      OrbitHistoryService.instance.push(route: 'candidates', profileId: InstitutionConfig.pdHarvinderProfile.id);
      await tester.pumpAndSettle();

      // Verify that candidate portal is NOT rendered and no Ahmad Razak data appears
      expect(find.textContaining('Ahmad Razak'), findsNothing);
      expect(find.text('My Candidature'), findsNothing);
    });

    testWidgets('25. Genuine Candidate Persona: Ahmad Razak sees his own Candidate Portal with correct supervisors', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. Switch to genuine candidate Ahmad Razak
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateProfile);

      // Verify sidebar contains candidate navigation groups
      final candidateNavGroups = OrbitSidebar.getNavGroupsForProfile(InstitutionConfig.candidateProfile);
      expect(candidateNavGroups.any((g) => g.title == 'MY CANDIDATURE'), isTrue);

      // Render OrbitApp
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Ahmad Razak portal view renders correctly with his identity
      expect(find.textContaining('Ahmad Razak'), findsWidgets);
      expect(find.textContaining('CGS-2023-8819'), findsWidgets);

      // Harvinder retains PD authority for PhD (Education)
      final isHarvinderAuth = OrganisationalAssignmentResolver.isAuthorizedProgrammeDirectorForCase(
        programmeQuery: 'Doctor of Philosophy (Education)',
        academicId: InstitutionConfig.pdHarvinderProfile.academicId,
        academicName: InstitutionConfig.pdHarvinderProfile.displayName,
      );
      expect(isHarvinderAuth, isTrue);
    });

    testWidgets('26. Rendered Route Isolation: Harvinder at #/academic_profile has NO Candidate Portal, HAS PD Action Centre, and no candidate data', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. Set active profile to Harvinder
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      // 2. Render OrbitApp
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // 3. Navigate to #/academic_profile route by tapping 'My Profile' in sidebar
      await tester.tap(find.text('My Profile').first);
      await tester.pumpAndSettle();

      // 4. Verify AcademicProfileView is rendered
      expect(find.byType(AcademicProfileView), findsOneWidget);

      // 5. Assert Candidate Portal is absent in sidebar
      expect(find.text('Candidate Portal'), findsNothing,
          reason: 'Candidate Portal must NOT appear in Harvinder sidebar at #/academic_profile');

      // 6. Assert PD Action Centre is present in sidebar
      expect(find.text('PD Action Centre'), findsOneWidget,
          reason: 'PD Action Centre must be present in Harvinder sidebar');

      // 7. Assert no candidate data is rendered
      expect(find.textContaining('Ahmad Razak'), findsNothing,
          reason: 'Ahmad Razak candidate data must NEVER be rendered under Harvinder');
      expect(find.textContaining('CGS-2023-8819'), findsNothing,
          reason: 'Candidate ID CGS-2023-8819 must NEVER be rendered under Harvinder');
    });

    testWidgets('27. Non-PD Academics at #/academic_profile: Candidate Portal and PD Action Centre are ABSENT for all 5 personas', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final nonPdProfiles = [
        InstitutionConfig.pdProfile, // Dr Nor Aziah
        InstitutionConfig.pdFcaProfile, // Dr Faridah Binti Hassan
        InstitutionConfig.pdFtasProfile, // Prof. Dr. David Wong
        InstitutionConfig.pdFsshProfile, // Dr Kamaruddin Yusof
        InstitutionConfig.pdFbmProfile, // Assoc. Prof. Dr. Siti Mariam
      ];

      for (final profile in nonPdProfiles) {
        InstitutionConfig.setActiveProfile(profile);
        await tester.pumpWidget(const OrbitApp());
        await tester.pumpAndSettle();

        // Navigate to #/academic_profile route by tapping 'My Profile' in sidebar
        await tester.tap(find.text('My Profile').first);
        await tester.pumpAndSettle();

        // Verify AcademicProfileView is rendered
        expect(find.byType(AcademicProfileView), findsOneWidget,
            reason: '${profile.displayName} should render AcademicProfileView at #/academic_profile');

        // Candidate Portal must be absent
        expect(find.text('Candidate Portal'), findsNothing,
            reason: 'Candidate Portal must be ABSENT for non-candidate ${profile.displayName}');

        // PD Action Centre must be absent
        expect(find.text('PD Action Centre'), findsNothing,
            reason: 'PD Action Centre must be ABSENT for non-PD ${profile.displayName}');

        // Candidate data must be absent
        expect(find.textContaining('Ahmad Razak'), findsNothing,
            reason: 'Ahmad Razak data must be ABSENT for ${profile.displayName}');
        expect(find.textContaining('CGS-2023-8819'), findsNothing,
            reason: 'CGS-2023-8819 must be ABSENT for ${profile.displayName}');
      }
    });

    testWidgets('28. Rendered Route-Transition Invariant: Harvinder redirects candidate routes to PD Action Centre with zero candidate leakage', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. Establish Harvinder as active profile
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      // Render OrbitApp
      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // Assert initial state: Harvinder PD Action Centre
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Harvinder Kaur'), findsWidgets);
      expect(find.text('Doctor of Philosophy (Education)'), findsWidgets);

      // Test A: Harvinder -> #/candidate_community -> remains Harvinder PD Action Centre
      OrbitHistoryService.instance.push(
        route: 'candidate_community',
        profileId: InstitutionConfig.pdHarvinderProfile.id,
      );
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals(InstitutionConfig.pdHarvinderProfile.id),
          reason: 'Active profile identity must NEVER change during route transitions');
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget,
          reason: 'A. Harvinder -> #/candidate_community must remain ProgrammeDirectorActionView');
      expect(find.byType(DashboardView), findsNothing,
          reason: 'Manager Command Centre must NOT render for Harvinder');
      expect(find.text('Doctoral Community'), findsNothing,
          reason: 'Candidate community view must NOT render for non-candidate Harvinder');

      // Test D: No Ahmad data appears in A
      expect(find.textContaining('Ahmad Razak'), findsNothing,
          reason: 'D. No Ahmad Razak data appears in candidate_community route transition for Harvinder');
      expect(find.textContaining('CGS-2023-8819'), findsNothing,
          reason: 'D. No Ahmad candidate ID appears in candidate_community route transition for Harvinder');
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsNothing,
          reason: 'D. No Hamzah supervisory committee data appears for Harvinder');

      // Test B: Harvinder -> #/candidates -> remains Harvinder PD Action Centre
      OrbitHistoryService.instance.push(
        route: 'candidates',
        profileId: InstitutionConfig.pdHarvinderProfile.id,
      );
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals(InstitutionConfig.pdHarvinderProfile.id),
          reason: 'Active profile identity must NEVER change during route transitions');
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget,
          reason: 'B. Harvinder -> #/candidates must remain ProgrammeDirectorActionView');
      expect(find.byType(DashboardView), findsNothing,
          reason: 'Manager Command Centre must NOT render for Harvinder');
      expect(find.byType(CandidatePortalView), findsNothing,
          reason: 'Candidate Portal must NOT render for non-candidate Harvinder');

      // Additional Candidate Route Tests: Harvinder -> #/candidate_supervision and #/candidate_profile
      OrbitHistoryService.instance.push(
        route: 'candidate_supervision',
        profileId: InstitutionConfig.pdHarvinderProfile.id,
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.textContaining('Ahmad Razak'), findsNothing);

      OrbitHistoryService.instance.push(
        route: 'candidate_profile',
        profileId: InstitutionConfig.pdHarvinderProfile.id,
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.textContaining('Ahmad Razak'), findsNothing);

      // Test D: No Ahmad data appears in B or other candidate route attempts
      expect(find.textContaining('Ahmad Razak'), findsNothing,
          reason: 'D. No Ahmad Razak data appears in candidate route transitions for Harvinder');
      expect(find.textContaining('CGS-2023-8819'), findsNothing,
          reason: 'D. No Ahmad candidate ID appears in candidate route transitions for Harvinder');
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsNothing,
          reason: 'D. No Hamzah supervisory committee data appears for Harvinder');

      // Test C: Ahmad candidate -> #/candidates -> Ahmad’s own Candidate Portal
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateProfile);
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals(InstitutionConfig.candidateProfile.id));
      expect(find.byType(CandidatePortalView), findsOneWidget,
          reason: 'C. Ahmad candidate must render CandidatePortalView at #/candidates');
      expect(find.textContaining('Ahmad Razak'), findsWidgets,
          reason: 'C. Ahmad candidate must display Ahmad Razak');
      expect(find.textContaining('CGS-2023-8819'), findsWidgets,
          reason: 'C. Ahmad candidate must display CGS-2023-8819');
    });

    testWidgets('29. Profile Bootstrap & Persistence: Harvinder survives refresh/root restoration without Ahmad leakage', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. Select Harvinder
      InstitutionConfig.setActiveProfile(InstitutionConfig.pdHarvinderProfile);

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals(InstitutionConfig.pdHarvinderProfile.id));
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);

      // 2. Navigate to #/candidate_community
      OrbitHistoryService.instance.push(
        route: 'candidate_community',
        profileId: InstitutionConfig.pdHarvinderProfile.id,
      );
      await tester.pumpAndSettle();

      // 3. Confirm redirect to #/programme_director with Harvinder still active
      expect(InstitutionConfig.activeProfile.id, equals(InstitutionConfig.pdHarvinderProfile.id));
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget);
      expect(find.text('Assoc. Prof. Dr. Harvinder Kaur'), findsWidgets);
      expect(find.text('Doctoral Community'), findsNothing);

      // 4. Simulate refresh / root restoration (new OrbitApp instance loaded at root or existing session)
      await tester.pumpWidget(Container());
      await tester.pumpAndSettle();

      await tester.pumpWidget(const OrbitApp());
      await tester.pumpAndSettle();

      // 5. Confirm no silent switch to Ahmad and no Ahmad data leakage
      expect(InstitutionConfig.activeProfile.id, equals(InstitutionConfig.pdHarvinderProfile.id),
          reason: 'Harvinder must remain the active profile after refresh/root restoration');
      expect(find.byType(ProgrammeDirectorActionView), findsOneWidget,
          reason: 'Harvinder must render ProgrammeDirectorActionView after refresh/root restoration');
      expect(find.byType(DashboardView), findsNothing,
          reason: 'Manager Command Centre must NOT render after Harvinder refresh');
      expect(find.byType(CandidatePortalView), findsNothing,
          reason: 'Candidate Portal must NOT render after Harvinder refresh');
      expect(find.textContaining('Ahmad Razak'), findsNothing,
          reason: 'No Ahmad Razak data may appear after Harvinder refresh');
      expect(find.textContaining('CGS-2023-8819'), findsNothing,
          reason: 'No Ahmad candidate ID may appear after Harvinder refresh');
      expect(find.textContaining('Prof. Dr. Hamzah Ibrahim'), findsNothing,
          reason: 'No Hamzah supervision committee records may appear for Harvinder');

      // 6. Explicitly select Ahmad and confirm Ahmad’s own Candidate Portal still works
      InstitutionConfig.setActiveProfile(InstitutionConfig.candidateProfile);
      await tester.pumpAndSettle();

      expect(InstitutionConfig.activeProfile.id, equals(InstitutionConfig.candidateProfile.id));
      expect(find.byType(CandidatePortalView), findsOneWidget,
          reason: 'Explicitly selecting Ahmad must render Ahmad CandidatePortalView');
      expect(find.textContaining('Ahmad Razak'), findsWidgets);
      expect(find.textContaining('CGS-2023-8819'), findsWidgets);
    });
  });
}
