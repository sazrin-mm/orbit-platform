import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/candidate/data/academic_directory_repository.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/widgets/faculty_pgc_workspace_view.dart';
import 'package:orbit_platform/features/supervision/models/supervision_capacity_policy.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PGC Proposal Defence Assessor Rules & Single Academic Directory', () {
    test('AcademicRank institutional limits strictly follow OUM policy (AP=45, Prof=50)', () {
      expect(AcademicRank.professor.maxActiveSupervision, equals(50));
      expect(AcademicRank.associateProfessor.maxActiveSupervision, equals(45));
      expect(AcademicRank.seniorLecturer.maxActiveSupervision, equals(40));
      expect(AcademicRank.lecturer.maxActiveSupervision, equals(20));

      final hamdanProfile = AcademicDirectoryRepository.staffProfiles.firstWhere(
        (p) => p.name.contains('Hamdan'),
      );
      expect(hamdanProfile.capacityLimit, equals(45));
    });

    test('AcademicDirectoryRepository provides single unified source with affiliation filtering', () {
      final allProfiles = AcademicDirectoryRepository.search(affiliationType: 'All');
      final internalProfiles = AcademicDirectoryRepository.search(affiliationType: 'Internal');
      final externalProfiles = AcademicDirectoryRepository.search(affiliationType: 'External');

      expect(allProfiles.length, greaterThanOrEqualTo(internalProfiles.length));
      expect(allProfiles.length, greaterThanOrEqualTo(externalProfiles.length));

      for (final profile in internalProfiles) {
        expect(profile.isExternal, isFalse);
      }

      for (final profile in externalProfiles) {
        expect(profile.isExternal, isTrue);
      }
    });

    test('Tan Wei Ming GOV-PGC-005 conforms to all PGR12-1 proposal defence rules', () {
      final repo = MockGovernanceRepository();
      final caseItem = repo.getCases().firstWhere((c) => c.id == 'GOV-PGC-005');

      expect(caseItem.candidateName, equals('Tan Wei Ming'));
      expect(caseItem.faculty, contains('Education'));
      expect(caseItem.paper.researchAbstract, isNotNull);
      expect(caseItem.paper.researchAbstract!.length, greaterThan(20));

      // Initial internal assessors must be empty until proposed during PGC meeting
      expect(caseItem.paper.examinerNominees, isEmpty);

      // External assessor nominee pool starts as DICADANGKAN OLEH PENYELIA
      expect(caseItem.paper.assessorProposalPool, isNotEmpty);
      for (final nominee in caseItem.paper.assessorProposalPool) {
        expect(nominee.nominationStatus, equals('DICADANGKAN OLEH PENYELIA'));
      }
    });

    test('All academic staff profiles have Master degree qualification listed', () {
      final profiles = AcademicDirectoryRepository.staffProfiles;
      expect(profiles, isNotEmpty);
      for (final p in profiles) {
        final q = p.qualification.toLowerCase();
        final hasMaster = q.contains('master') || q.contains('m.') || q.contains('mba') || q.contains('msc') || q.contains('med');
        expect(hasMaster, isTrue, reason: '${p.name} should have Master qualification listed');
      }
    });

    test('Farid bin Zainal GOV-PGC-004 has research abstract and pre-deliberation pool', () {
      final repo = MockGovernanceRepository();
      final caseItem = repo.getCases().firstWhere((c) => c.id == 'GOV-PGC-004');

      expect(caseItem.paper.researchAbstract, isNotNull);
      expect(caseItem.paper.researchAbstract!.length, greaterThan(20));

      // Pre-meeting: internal assessor not yet appointed by PGC
      final internalAssessor = caseItem.paper.examinerNominees
          .where((e) => e.isExternal == false && e.nominationStatus == 'DIPERAKUKAN PGC')
          .toList();
      expect(internalAssessor, isEmpty);

      // Supervisor pool contains external candidates
      expect(caseItem.paper.assessorProposalPool.length, greaterThanOrEqualTo(2));
      for (final nominee in caseItem.paper.assessorProposalPool) {
        expect(nominee.isExternal, isTrue);
        expect(nominee.nominationStatus, equals('DICADANGKAN OLEH PENYELIA'));
      }
    });

    test('GovernanceViewModel: PGC nominates Penilai Dalam during deliberation', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final internalStaff = AcademicDirectoryRepository.staffProfiles.firstWhere(
        (p) => !p.isExternal && p.name.contains('Salimah'),
      );

      vm.nominatePgcInternalAssessor(
        caseId: 'GOV-PGC-004',
        staffProfile: internalStaff,
        recordedBy: 'PGC Deliberation Panel',
      );

      final updatedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-004');
      final internalAssessor = updatedCase.paper.examinerNominees.firstWhere(
        (e) => !e.isExternal,
      );

      expect(internalAssessor.name, equals(internalStaff.name));
      expect(internalAssessor.nominationStatus, equals('DIPERAKUKAN PGC'));
    });

    test('GovernanceViewModel: Decision archival preserves V01 in PGC repository and advances to V02 for MJPAU', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final initialCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-004');
      expect(initialCase.paper.version, equals('V01'));
      expect(initialCase.paper.status, equals('Draft'));

      vm.recordPgcDecision(
        caseId: 'GOV-PGC-004',
        outcome: 'Diperakukan',
        deliberationNotes: 'Panel bersetuju memperakukan cadangan penyelidikan dan perlantikan penilai.',
        recordedBy: 'Setiausaha PGC Fakulti',
      );

      final decidedCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-004');
      expect(decidedCase.paper.version, equals('V02'));
      expect(decidedCase.paper.status, equals('Diperakukan'));

      // Check archival trail in versionHistory for record keeping in faculty repository
      expect(decidedCase.paper.versionHistory, isNotEmpty);
      final draftV01 = decidedCase.paper.versionHistory.firstWhere(
        (h) => h.version == 'V01',
      );
      expect(draftV01.version, equals('V01'));
      expect(draftV01.summaryChanges, contains('repositori fakulti'));
      expect(draftV01.contentSummary, contains('Draf Pra-Mesyuarat'));
    });

    testWidgets('FacultyPgcWorkspaceView renders Ready for Staging tab without errors', (tester) async {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FacultyPgcWorkspaceView(
              faculty: 'Faculty of Education (FoE)',
              viewModel: vm,
              onBackToLanding: () {},
              onNavigateToApplications: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final stagingTabFinder = find.textContaining('Ready for Staging');
      expect(stagingTabFinder, findsOneWidget);

      await tester.tap(stagingTabFinder);
      await tester.pumpAndSettle();

      final foeStagingCases = vm.getFacultyCases('Faculty of Education (FoE)', subTab: 'Ready for Staging');
      debugPrint('FOE STAGING CASES: ${foeStagingCases.map((c) => "${c.id}: ${c.candidateName}").toList()}');

      for (final c in foeStagingCases) {
        expect(find.text(c.candidateName), findsWidgets);
      }

      final ex = tester.takeException();
      if (ex != null) {
        debugPrint('CAUGHT EXCEPTION: $ex');
      }
      expect(ex, isNull);
    });
  });
}
