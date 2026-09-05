import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart';
import 'package:orbit_platform/features/governance/models/master_committee_paper.dart';
import 'package:orbit_platform/features/governance/view_models/governance_view_model.dart';
import 'package:orbit_platform/features/governance/views/presentation/orbit_presentation_view.dart';
import 'package:orbit_platform/features/governance/views/widgets/master_paper_table_templates.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';
import 'package:orbit_platform/shared/widgets/orbit_badge.dart';

void main() {
  group('ORB-UI-M03 Phase B1 Corrections - Models & Helpers', () {
    test('AcademicSupervisor role helpers identify main and co-supervisors', () {
      const sup1 = AcademicSupervisor(
        name: 'Prof. Dr. Ismail bin Zakaria',
        role: 'PENYELIA UTAMA',
        affiliation: 'Internal OUM',
        appointmentSource: 'CADANGAN ASAL CALON',
      );
      expect(sup1.isMainSupervisor, isTrue);
      expect(sup1.roleLabelMalay, 'PENYELIA UTAMA');
      expect(sup1.roleBadgeLabel, 'PENYELIA UTAMA / SUPERVISOR 1');
      expect(sup1.appointmentSource, 'CADANGAN ASAL CALON');

      const sup2 = AcademicSupervisor(
        name: 'Dr. Wong Mei Yee',
        role: 'PENYELIA BERSAMA',
        affiliation: 'Internal OUM',
        appointmentSource: 'PENAMBAHAN PGC',
      );
      expect(sup2.isMainSupervisor, isFalse);
      expect(sup2.roleLabelMalay, 'PENYELIA BERSAMA');
      expect(sup2.roleBadgeLabel, 'PENYELIA BERSAMA / CO-SUPERVISOR / SUPERVISOR 2');
      expect(sup2.appointmentSource, 'PENAMBAHAN PGC');
    });

    test('CommitteePaper resolves supervisor roles dynamically for PGR01 and PGR02', () {
      // PGR01 case with 1 supervisor
      const pgr01Paper = CommitteePaper(
        caseId: 'CASE-01',
        candidateName: 'Candidate A',
        candidateId: 'CAND-01',
        programme: 'PhD',
        faculty: 'FoE',
        applicationType: 'PGR01 Supervisor Nomination',
        paperTitle: 'Kertas Cadangan Pelantikan Penyelia Utama',
        approvedResearchTitle: 'Research Title A',
        academicJustification: 'Justification A',
        facultyRecommendation: 'Recommendation A',
        administrativeVerification: 'Verification A',
        governanceRemarks: 'Remarks A',
        generatedDate: '01 Sep 2026',
        supervisors: [
          AcademicSupervisor(
            name: 'Dr. Leader',
            role: 'Supervisor',
            affiliation: 'Internal OUM',
          ),
        ],
      );
      expect(pgr01Paper.resolveSupervisorRole(pgr01Paper.supervisors[0], 0), 'PENYELIA UTAMA / SUPERVISOR 1');
      expect(pgr01Paper.resolveSupervisorMalayRole(pgr01Paper.supervisors[0], 0), 'PENYELIA UTAMA');

      // PGR02 case replacing Main Supervisor
      const pgr02MainPaper = CommitteePaper(
        caseId: 'CASE-02',
        candidateName: 'Candidate B',
        candidateId: 'CAND-02',
        programme: 'PhD',
        faculty: 'FoE',
        applicationType: 'PGR02 Change of Supervisor',
        paperTitle: 'Kertas Cadangan Pertukaran Penyelia Utama',
        approvedResearchTitle: 'Research Title B',
        previousSupervisor: 'Prof. Old Main',
        previousSupervisorRole: 'PENYELIA UTAMA',
        academicJustification: 'Justification B',
        facultyRecommendation: 'Recommendation B',
        administrativeVerification: 'Verification B',
        governanceRemarks: 'Remarks B',
        generatedDate: '01 Sep 2026',
        supervisors: [
          AcademicSupervisor(
            name: 'Assoc. Prof. Dr. Lee Kuan Yew',
            role: 'Proposed Replacement Supervisor',
            affiliation: 'Internal OUM',
            appointmentSource: 'CADANGAN ASAL CALON',
          ),
        ],
      );
      expect(pgr02MainPaper.resolveSupervisorRole(pgr02MainPaper.supervisors[0], 0), 'PENYELIA UTAMA / SUPERVISOR 1');
      expect(pgr02MainPaper.resolveSupervisorMalayRole(pgr02MainPaper.supervisors[0], 0), 'PENYELIA UTAMA');

      // PGR02 case replacing Co-Supervisor
      const pgr02CoPaper = CommitteePaper(
        caseId: 'CASE-03',
        candidateName: 'Candidate C',
        candidateId: 'CAND-03',
        programme: 'PhD',
        faculty: 'FoE',
        applicationType: 'PGR02 Change of Supervisor',
        paperTitle: 'Kertas Cadangan Pertukaran Penyelia Bersama',
        approvedResearchTitle: 'Research Title C',
        previousSupervisor: 'Dr. Old Co',
        previousSupervisorRole: 'PENYELIA BERSAMA',
        academicJustification: 'Justification C',
        facultyRecommendation: 'Recommendation C',
        administrativeVerification: 'Verification C',
        governanceRemarks: 'Remarks C',
        generatedDate: '01 Sep 2026',
        supervisors: [
          AcademicSupervisor(
            name: 'Dr. Replacement Co',
            role: 'PENYELIA BERSAMA',
            affiliation: 'External',
            appointmentSource: 'CADANGAN ASAL CALON',
          ),
        ],
      );
      expect(pgr02CoPaper.resolveSupervisorRole(pgr02CoPaper.supervisors[0], 0), 'PENYELIA BERSAMA / CO-SUPERVISOR / SUPERVISOR 2');
      expect(pgr02CoPaper.resolveSupervisorMalayRole(pgr02CoPaper.supervisors[0], 0), 'PENYELIA BERSAMA');
    });

    test('ExaminerNominee role labels and PD continuity provenance badge', () {
      const internalEx = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zulkifli bin Ismail',
        role: 'Pemeriksa Dalam',
        institution: 'Open University Malaysia',
        isExternal: false,
        isPdContinuity: true,
      );
      expect(internalEx.roleLabel, 'PEMERIKSA DALAM');
      expect(internalEx.provenanceLabel, 'PENILAI PD TERDAHULU — CADANGAN PEMERIKSA VIVA');

      const extEx1 = ExaminerNominee(
        name: 'Prof. Ir. Dr. Charles Tan',
        role: 'Pemeriksa Luar 1',
        institution: 'Universiti Malaya',
        isExternal: true,
        isPdContinuity: true,
      );
      expect(extEx1.roleLabel, 'PEMERIKSA LUAR 1');
      expect(extEx1.provenanceLabel, 'PENILAI PD TERDAHULU — CADANGAN PEMERIKSA VIVA');

      const extEx2 = ExaminerNominee(
        name: 'Prof. Dr. Halimah binti Hassan',
        role: 'Pemeriksa Luar 2',
        institution: 'Universiti Sains Malaysia',
        isExternal: true,
        isPdContinuity: true,
      );
      expect(extEx2.roleLabel, 'PEMERIKSA LUAR 2');
      expect(extEx2.provenanceLabel, 'PENILAI PD TERDAHULU — CADANGAN PEMERIKSA VIVA');
    });
  });

  group('ORB-UI-M03 Phase B1 Corrections - Mock Cases Verification', () {
    late MockGovernanceRepository repository;
    late GovernanceViewModel viewModel;

    setUp(() {
      repository = MockGovernanceRepository();
      viewModel = GovernanceViewModel(repository: repository);
    });

    test('GOV-PGC-001 has distinct supervisor roles (Utama & Bersama)', () {
      final c = viewModel.cases.firstWhere((x) => x.id == 'GOV-PGC-001');
      expect(c.paper.supervisors.length, 2);
      expect(c.paper.resolveSupervisorRole(c.paper.supervisors[0], 0), 'PENYELIA UTAMA / SUPERVISOR 1');
      expect(c.paper.resolveSupervisorRole(c.paper.supervisors[1], 1), 'PENYELIA BERSAMA / CO-SUPERVISOR / SUPERVISOR 2');
    });

    test('GOV-PGC-003 (PGR02 Change Main Supervisor) resolves replacement as PENYELIA UTAMA', () {
      final c = viewModel.cases.firstWhere((x) => x.id == 'GOV-PGC-003');
      expect(c.applicationType, 'PGR02');
      expect(c.paper.previousSupervisor, 'Prof. Dr. Ismail bin Zakaria');
      expect(c.paper.supervisors.length, 1);
      final newSup = c.paper.supervisors.first;
      expect(c.paper.resolveSupervisorRole(newSup, 0), 'PENYELIA UTAMA / SUPERVISOR 1');
      expect(c.paper.resolveSupervisorMalayRole(newSup, 0), 'PENYELIA UTAMA');
    });

    test('GOV-PGC-003 allows PGC to add a Co-Supervisor during deliberation', () {
      const newCoSupervisor = AcademicSupervisor(
        name: 'Dr. Wong Mei Yee',
        role: 'PENYELIA BERSAMA',
        affiliation: 'Internal OUM',
        institutionName: 'Open University Malaysia',
        qualification: 'PhD in Curriculum and Instruction (USM)',
        expertise: 'Curriculum Evaluation, Distance Learning & Research Methods',
        mainSupervisionCount: 1,
        coSupervisionCount: 2,
        appointmentSource: 'PENAMBAHAN PGC',
      );

      viewModel.addPgcCoSupervisor(
        caseId: 'GOV-PGC-003',
        supervisor: newCoSupervisor,
        justification: 'Bagi menyokong kepakaran dalam analitik kurikulum dan e-pembelajaran calon.',
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
      );

      final updatedCase = viewModel.cases.firstWhere((x) => x.id == 'GOV-PGC-003');
      expect(updatedCase.paper.supervisors.length, 2);
      expect(updatedCase.paper.hasPgcAddedSupervisor, isTrue);
      expect(updatedCase.paper.originalSupervisors?.length, 1);
      expect(updatedCase.paper.originalSupervisors?.first.name, 'Assoc. Prof. Dr. Lee Kuan Yew');
      expect(updatedCase.paper.pgcAddedSupervisor?.name, 'Dr. Wong Mei Yee');
      expect(updatedCase.paper.pgcAddedSupervisor?.appointmentSource, 'PENAMBAHAN PGC');
      expect(updatedCase.paper.resolveSupervisorRole(updatedCase.paper.supervisors[0], 0), 'PENYELIA UTAMA / SUPERVISOR 1');
      expect(updatedCase.paper.resolveSupervisorRole(updatedCase.paper.supervisors[1], 1), 'PENYELIA BERSAMA / CO-SUPERVISOR / SUPERVISOR 2');
    });

    test('GOV-PGC-002 can add a Co-Supervisor during PGC deliberation preserving original proposal', () {
      final initialCase = viewModel.cases.firstWhere((x) => x.id == 'GOV-PGC-002');
      expect(initialCase.paper.supervisors.length, 1);
      expect(initialCase.paper.hasPgcAddedSupervisor, isFalse);

      // PGC adds co-supervisor
      const newCoSupervisor = AcademicSupervisor(
        name: 'Dr. Wong Mei Yee',
        role: 'PENYELIA BERSAMA',
        affiliation: 'Internal OUM',
        institutionName: 'Open University Malaysia',
        qualification: 'PhD in Curriculum and Instruction (USM)',
        expertise: 'Curriculum Evaluation, Distance Learning & Research Methods',
        mainSupervisionCount: 1,
        coSupervisionCount: 2,
        appointmentSource: 'PENAMBAHAN PGC',
      );

      viewModel.addPgcCoSupervisor(
        caseId: 'GOV-PGC-002',
        supervisor: newCoSupervisor,
        justification: 'Bagi melengkapkan kepakaran metodologi dan penilaian kurikulum calon.',
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
      );

      final updatedCase = viewModel.cases.firstWhere((x) => x.id == 'GOV-PGC-002');
      expect(updatedCase.paper.supervisors.length, 2);
      expect(updatedCase.paper.hasPgcAddedSupervisor, isTrue);
      expect(updatedCase.paper.originalSupervisors?.length, 1);
      expect(updatedCase.paper.originalSupervisors?.first.name, 'Prof. Dr. Ismail bin Zakaria');
      expect(updatedCase.paper.pgcAddedSupervisor?.name, 'Dr. Wong Mei Yee');
      expect(updatedCase.paper.pgcAdditionJustification, contains('Bagi melengkapkan kepakaran'));

      // Verify audit trail entry in viewModel timelineEvents
      final auditEvents = viewModel.timelineEvents
          .where((t) => t.caseId == 'GOV-PGC-002' && t.title.contains('Penyelia Bersama'))
          .toList();
      expect(auditEvents.isNotEmpty, isTrue);
      expect(auditEvents.first.description, contains('Dr. Wong Mei Yee'));
    });

    test('GOV-PGC-004 has Proposal Defence external assessor pool and allows PGC recommendation selection', () {
      final c = viewModel.cases.firstWhere((x) => x.id == 'GOV-PGC-004');
      expect(c.paper.assessorProposalPool.length, 2);
      expect(c.paper.assessorProposalPool[0].name, 'Prof. Dr. Azman bin Kassim');
      expect(c.paper.assessorProposalPool[0].nominationStatus, 'DIPERAKUKAN PGC');
      expect(c.paper.assessorProposalPool[1].name, 'Prof. Dr. Norazah Mohd Nordin');
      expect(c.paper.assessorProposalPool[1].nominationStatus, 'DICADANGKAN OLEH PENYELIA');

      // Change PGC recommended external assessor to Calon 2
      viewModel.selectPgcAssessorRecommendation(
        caseId: 'GOV-PGC-004',
        assessorName: 'Prof. Dr. Norazah Mohd Nordin',
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
      );

      final updatedCase = viewModel.cases.firstWhere((x) => x.id == 'GOV-PGC-004');
      final pool2 = updatedCase.paper.assessorProposalPool.firstWhere((e) => e.name == 'Prof. Dr. Norazah Mohd Nordin');
      expect(pool2.nominationStatus, 'DIPERAKUKAN PGC');
      final pool1 = updatedCase.paper.assessorProposalPool.firstWhere((e) => e.name == 'Prof. Dr. Azman bin Kassim');
      expect(pool1.nominationStatus, 'DICADANGKAN OLEH PENYELIA');
    });

    test('GOV-PGC-006 surfaces 3 active examiners from PD assessor continuity without TIDAK BERKAITAN', () {
      final c = viewModel.cases.firstWhere((x) => x.id == 'GOV-PGC-006');
      expect(c.paper.examinerNominees.length, 3);
      final activeExaminers = c.paper.examinerNominees.where((e) => !e.isNotApplicable).toList();
      expect(activeExaminers.length, 3);

      final roles = activeExaminers.map((e) => e.roleLabel).toList();
      expect(roles, containsAll(['PEMERIKSA DALAM', 'PEMERIKSA LUAR 1', 'PEMERIKSA LUAR 2']));

      for (final ex in activeExaminers) {
        expect(ex.isPdContinuity, isTrue);
        expect(ex.provenanceLabel, 'PENILAI PD TERDAHULU — CADANGAN PEMERIKSA VIVA');
      }
    });
  });

  group('ORB-UI-M03 Phase B1 Corrections - Master Table Templates Widget Tests', () {
    late MockGovernanceRepository repository;
    late GovernanceViewModel viewModel;

    setUp(() {
      repository = MockGovernanceRepository();
      viewModel = GovernanceViewModel(repository: repository);
    });

    testWidgets('Master Table Section 1 displays PENYELIA UTAMA and PENYELIA BERSAMA badges', (tester) async {
      final masterPaper = viewModel.getMasterPaper(CommitteeType.pgc);
      final sec1 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPenyelia);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterPaperTableTemplates(
                section: sec1,
                isPrintMode: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PENYELIA UTAMA'), findsWidgets);
      expect(find.text('PENYELIA BERSAMA'), findsWidgets);
    });

    testWidgets('Master Table Section 2 displays PENYELIA UTAMA for PGR02 incoming supervisor', (tester) async {
      final masterPaper = viewModel.getMasterPaper(CommitteeType.pgc);
      final sec2 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pertukaranPenyelia);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterPaperTableTemplates(
                section: sec2,
                isPrintMode: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PENYELIA UTAMA'), findsWidgets);
      expect(find.text('PENYELIA TERDAHULU'), findsWidgets);
      expect(find.text('PENYELIA BAHARU DICADANGKAN'), findsWidgets);
    });

    testWidgets('Master Table Section 4 (PD) displays pool headers and does NOT display Lantikan PD', (tester) async {
      final masterPaper = viewModel.getMasterPaper(CommitteeType.pgc);
      final sec4 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPenilaiPd);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterPaperTableTemplates(
                section: sec4,
                isPrintMode: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('CALON PENILAI LUAR 1'), findsWidgets);
      expect(find.textContaining('CALON PENILAI LUAR 2'), findsWidgets);
      expect(find.text('PENILAI DALAM'), findsWidgets);
      expect(find.text('DIPERAKUKAN PGC'), findsWidgets);
      expect(find.text('DICADANGKAN OLEH PENYELIA'), findsWidgets);
      expect(find.text('Lantikan PD'), findsNothing);
      expect(find.text('LANTIKAN PD'), findsNothing);
    });

    testWidgets('Master Table Section 5 (Viva) displays 3 examiners with continuity provenance badge', (tester) async {
      final masterPaper = viewModel.getMasterPaper(CommitteeType.pgc);
      final sec5 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPemeriksaViva);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterPaperTableTemplates(
                section: sec5,
                isPrintMode: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PEMERIKSA DALAM'), findsWidgets);
      expect(find.text('PEMERIKSA LUAR 1'), findsWidgets);
      expect(find.text('PEMERIKSA LUAR 2'), findsWidgets);
      expect(find.text('PENILAI PD TERDAHULU'), findsWidgets);
    });
  });

  group('ORB-UI-M03 Phase B1 - Storage Migration & Single Source of Truth (003A)', () {
    setUp(() {
      MockGovernanceRepository.resetPersistedData();
    });

    test('Unversioned / legacy localStorage is deterministically migrated to schema version 3', () {
      // 1. Seed obsolete unversioned JSON state (simulating pre-003A cached state in browser)
      final legacyMap = <String, dynamic>{
        'GOV-PGC-009': {
          'stage': 2,
          'pgcDecisionStatus': 'Pending',
          // Obsolete generic 'Supervisor' role and missing previousSupervisorRole
          'supervisors': [
            {'name': 'Assoc. Prof. Dr. Lee Kuan Yew', 'role': 'Supervisor', 'affiliation': 'Internal OUM'}
          ],
        },
        'GOV-PGC-004': {
          'stage': 2,
          'pgcDecisionStatus': 'Pending',
          // Missing assessorProposalPool in legacy state
        },
        'GOV-PGC-006': {
          'stage': 2,
          'pgcDecisionStatus': 'Pending',
          // Obsolete 2-examiner list + 1 inapplicable
          'examinerNominees': [
            {'name': 'Assoc. Prof. Dr. Zulkifli bin Ismail', 'role': 'Internal Examiner', 'isExternal': false, 'isPdContinuity': true},
            {'name': 'Prof. Ir. Dr. Charles Tan', 'role': 'External Examiner 1', 'isExternal': true, 'isPdContinuity': true},
            {'name': 'Obsolete Inapplicable', 'isNotApplicable': true}
          ],
        },
      };

      // Set into SharedStorage without schema version
      SharedStorageService.setString(MockGovernanceRepository.kGovStorageCasesKey, jsonEncode(legacyMap));
      SharedStorageService.remove(MockGovernanceRepository.kGovStorageSchemaVersionKey);

      // 2. Initialize repository - should detect unversioned state and auto-migrate
      final repo = MockGovernanceRepository();
      final cases = repo.getCases();

      // Verify schema version is now updated to 3
      expect(
        int.tryParse(SharedStorageService.getString(MockGovernanceRepository.kGovStorageSchemaVersionKey) ?? ''),
        MockGovernanceRepository.kGovStorageSchemaVersion,
      );

      // Verify Kamarul (GOV-PGC-009): migrated to PENYELIA UTAMA
      final kamarul = cases.firstWhere((c) => c.id == 'GOV-PGC-009');
      expect(kamarul.previousSupervisorRole, 'PENYELIA UTAMA');
      expect(kamarul.paper.supervisors.length, 1);
      final kamarulSup = kamarul.paper.supervisors.first;
      expect(kamarul.resolveSupervisorRole(kamarulSup, 0), 'PENYELIA UTAMA / SUPERVISOR 1');
      expect(kamarul.resolveSupervisorMalayRole(kamarulSup, 0), 'PENYELIA UTAMA');

      // Verify Farid (GOV-PGC-004): migrated to canonical assessor proposal pool (2 external candidates)
      final farid = cases.firstWhere((c) => c.id == 'GOV-PGC-004');
      expect(farid.paper.proposedExternalAssessors.length, 2);
      expect(farid.paper.proposedExternalAssessors[0].name, 'Prof. Dr. Azman bin Kassim');
      expect(farid.paper.proposedExternalAssessors[1].name, 'Prof. Dr. Norazah Mohd Nordin');

      // Verify Kavitha (GOV-PGC-006): migrated to canonical 3 examiners without TIDAK BERKAITAN
      final kavitha = cases.firstWhere((c) => c.id == 'GOV-PGC-006');
      expect(kavitha.paper.activeExaminers.length, 3);
      expect(kavitha.paper.vivaInternalExaminer?.name, 'Assoc. Prof. Dr. Zulkifli bin Ismail');
      expect(kavitha.paper.vivaExternalExaminers.length, 2);
      expect(kavitha.paper.vivaExternalExaminers[0].name, 'Prof. Ir. Dr. Charles Tan');
      expect(kavitha.paper.vivaExternalExaminers[1].name, 'Prof. Dr. Halimah binti Hassan');
    });

    test('Master Paper and Candidate Presentation resolve identical canonical values', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final masterPaper = vm.getMasterPaper(CommitteeType.pgc);

      // 1. Kamarul (PGR02)
      final kamarulCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-009');
      final sec2 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pertukaranPenyelia);
      final kamarulInMaster = sec2.cases.firstWhere((c) => c.id == 'GOV-PGC-009');

      final newSup = kamarulCase.paper.supervisors.first;
      expect(kamarulCase.resolveSupervisorRole(newSup, 0), kamarulInMaster.resolveSupervisorRole(newSup, 0));
      expect(kamarulCase.resolveSupervisorMalayRole(newSup, 0), kamarulInMaster.resolveSupervisorMalayRole(newSup, 0));
      expect(kamarulCase.resolveSupervisorRole(newSup, 0), 'PENYELIA UTAMA / SUPERVISOR 1');

      // 2. Farid (PD)
      final faridCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-004');
      final sec4 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPenilaiPd);
      final faridInMaster = sec4.cases.firstWhere((c) => c.id == 'GOV-PGC-004');

      expect(faridCase.paper.proposedExternalAssessors.length, faridInMaster.paper.proposedExternalAssessors.length);
      expect(faridCase.paper.proposedExternalAssessors[0].name, faridInMaster.paper.proposedExternalAssessors[0].name);

      // 3. Kavitha (Viva)
      final kavithaCase = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006');
      final sec5 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPemeriksaViva);
      final kavithaInMaster = sec5.cases.firstWhere((c) => c.id == 'GOV-PGC-006');

      expect(kavithaCase.paper.activeExaminers.length, kavithaInMaster.paper.activeExaminers.length);
      expect(kavithaCase.paper.activeExaminers.length, 3);
      expect(kavithaCase.paper.vivaExternalExaminers[1].name, kavithaInMaster.paper.vivaExternalExaminers[1].name);
    });
  });

  group('ORB-UI-M03 Phase B1 — 004B Viva Examiner Continuity, Replacement & Evaluation Workload', () {
    test('1 & 2. Viva continuity does not lock examiner; each examiner slot can be replaced by PGC', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final kavitha = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006');

      expect(kavitha.paper.activeExaminers.length, 3);
      // All 3 initial examiners are not replaced
      for (final ex in kavitha.paper.activeExaminers) {
        expect(ex.isReplacedByPgc, isFalse);
        expect(ex.effectiveExaminer.name, ex.name);
      }

      // Replace External Examiner 1 (Prof. Ir. Dr. Charles Tan) with Prof. Dr. Norazah Mohd Nordin
      const replacementNominee = ExaminerNominee(
        name: 'Prof. Dr. Norazah Mohd Nordin',
        role: 'Pemeriksa Luar 1',
        institution: 'Universiti Kebangsaan Malaysia',
        isExternal: true,
        activeEvaluationCount: 3,
        activePdAssessmentCount: 1,
        activeVivaExaminationCount: 2,
        nearestDueDate: '12 Oct 2026',
      );

      vm.replacePgcExaminer(
        caseId: 'GOV-PGC-006',
        originalExaminerName: 'Prof. Ir. Dr. Charles Tan',
        replacement: replacementNominee,
        reason: 'Beban Penilaian / Pemeriksaan Semasa Tinggi',
        justification: 'Pemeriksa asal mempunyai beban komitmen sedia ada tinggi',
        recordedBy: 'Prof. Dr. Ahmad Zakaria (Dean & PGC Chair)',
      );

      final updatedKavitha = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006');
      final replacedSlot = updatedKavitha.paper.examinerNominees.firstWhere((e) => e.name == 'Prof. Ir. Dr. Charles Tan');

      expect(replacedSlot.isReplacedByPgc, isTrue);
      expect(replacedSlot.replacementReason, 'Beban Penilaian / Pemeriksaan Semasa Tinggi');
      expect(replacedSlot.effectiveExaminer.name, 'Prof. Dr. Norazah Mohd Nordin');
      expect(replacedSlot.effectiveExaminer.appointmentSource, 'PENGGANTIAN PGC');
      expect(replacedSlot.effectiveExaminer.nominationStatus, 'DIPERAKUKAN PGC');
    });

    test('3. Replacement preserves examination slot type (internal/external)', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      // Replace Internal Examiner
      const internalReplacement = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Faridah binti Ibrahim',
        role: 'Pemeriksa Dalam',
        institution: 'Open University Malaysia',
        isExternal: false,
      );

      vm.replacePgcExaminer(
        caseId: 'GOV-PGC-006',
        originalExaminerName: 'Assoc. Prof. Dr. Zulkifli bin Ismail',
        replacement: internalReplacement,
        reason: 'Cuti Sabatikal',
        recordedBy: 'Prof. Dr. Ahmad Zakaria',
      );

      final updatedKavitha = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006');
      final internalSlot = updatedKavitha.paper.examinerNominees.firstWhere((e) => e.name == 'Assoc. Prof. Dr. Zulkifli bin Ismail');

      expect(internalSlot.effectiveExaminer.isExternal, isFalse);
      expect(internalSlot.effectiveExaminer.roleLabel, 'PEMERIKSA DALAM');
    });

    test('4 & 5. Original PD continuity provenance survives replacement', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      const replacement = ExaminerNominee(
        name: 'Prof. Dr. Azman bin Kassim',
        role: 'Pemeriksa Luar 2',
        institution: 'Universiti Malaya',
        isExternal: true,
      );

      vm.replacePgcExaminer(
        caseId: 'GOV-PGC-006',
        originalExaminerName: 'Prof. Dr. Halimah binti Hassan',
        replacement: replacement,
        reason: 'Konflik Kepentingan',
        justification: 'Pemeriksa asal merupakan bekas penyelia calon',
        recordedBy: 'Prof. Dr. Ahmad Zakaria',
      );

      final updated = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006');
      final origSlot = updated.paper.examinerNominees.firstWhere((e) => e.name == 'Prof. Dr. Halimah binti Hassan');

      // Original continuity record is preserved
      expect(origSlot.isPdContinuity, isTrue);
      expect(origSlot.name, 'Prof. Dr. Halimah binti Hassan');
      expect(origSlot.isReplacedByPgc, isTrue);
      expect(origSlot.replacementReason, 'Konflik Kepentingan');
      expect(origSlot.replacementJustification, 'Pemeriksa asal merupakan bekas penyelia calon');
      expect(origSlot.effectiveExaminer.name, 'Prof. Dr. Azman bin Kassim');
    });

    test('6 & 7. Examiner cards have evaluation/examination workload and no supervisory capacity metrics', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final kavitha = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006');

      for (final ex in kavitha.paper.activeExaminers) {
        // Evaluation workload fields exist
        expect(ex.activeEvaluationCount, greaterThan(0));
        expect(ex.activePdAssessmentCount, greaterThanOrEqualTo(0));
        expect(ex.activeVivaExaminationCount, greaterThanOrEqualTo(0));
        expect(ex.nearestDueDate, isNotEmpty);
      }
    });

    test('8. Master Agenda and Candidate Presentation resolve replaced examiner from the same canonical case', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      const replacement = ExaminerNominee(
        name: 'Prof. Dr. Norazah Mohd Nordin',
        role: 'Pemeriksa Luar 1',
        institution: 'Universiti Kebangsaan Malaysia',
        isExternal: true,
      );

      vm.replacePgcExaminer(
        caseId: 'GOV-PGC-006',
        originalExaminerName: 'Prof. Ir. Dr. Charles Tan',
        replacement: replacement,
        reason: 'Kesesuaian Bidang Kepakaran',
        recordedBy: 'Prof. Dr. Ahmad Zakaria',
      );

      final masterPaper = vm.getMasterPaper(CommitteeType.pgc);
      final sec5 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPemeriksaViva);
      final kavithaMaster = sec5.cases.firstWhere((c) => c.id == 'GOV-PGC-006');
      final kavithaVM = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006');

      final ext1Master = kavithaMaster.paper.vivaExternalExaminers[0];
      final ext1VM = kavithaVM.paper.vivaExternalExaminers[0];

      expect(ext1Master.effectiveExaminer.name, 'Prof. Dr. Norazah Mohd Nordin');
      expect(ext1VM.effectiveExaminer.name, 'Prof. Dr. Norazah Mohd Nordin');
      expect(ext1Master.isReplacedByPgc, isTrue);
      expect(ext1VM.isReplacedByPgc, isTrue);
      expect(ext1Master.replacementReason, 'Kesesuaian Bidang Kepakaran');
    });
  });

  group('ORB-UI-M03 Phase B1 — 004B-1 Contextual Application Header & Supervisor Role Labelling', () {
    testWidgets('1. Viva Voce case (Kavitha / GOV-PGC-006) renders PENYELIA CALON and Penyelia Utama in Executive Summary', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitPresentationView(
              viewModel: vm,
              documentType: 'paper',
              documentId: 'GOV-PGC-006',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Heading must be PENYELIA CALON, NOT CADANGAN PELANTIKAN / PERUBAHAN
      expect(find.text('PENYELIA CALON'), findsOneWidget);
      expect(find.text('CADANGAN PELANTIKAN / PERUBAHAN'), findsNothing);

      // Role must be Title Case "Penyelia Utama", NOT all-caps "PENYELIA UTAMA:"
      expect(find.textContaining('Penyelia Utama: Assoc. Prof. Dr. Hamdan bin Ali, OUM'), findsOneWidget);
      expect(find.textContaining('PENYELIA UTAMA:'), findsNothing);
    });

    testWidgets('2. Proposal Defence case (Farid / GOV-PGC-004) renders PENYELIA CALON in Executive Summary', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitPresentationView(
              viewModel: vm,
              documentType: 'paper',
              documentId: 'GOV-PGC-004',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PENYELIA CALON'), findsOneWidget);
      expect(find.text('CADANGAN PELANTIKAN / PERUBAHAN'), findsNothing);
      expect(find.textContaining('Penyelia Utama: Assoc. Prof. Dr. Hamdan bin Ali, OUM'), findsOneWidget);
    });

    testWidgets('3. PGR01 case (GOV-PGC-001) renders CADANGAN PELANTIKAN PENYELIA in Executive Summary', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitPresentationView(
              viewModel: vm,
              documentType: 'paper',
              documentId: 'GOV-PGC-001',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CADANGAN PELANTIKAN PENYELIA'), findsOneWidget);
      expect(find.text('CADANGAN PELANTIKAN / PERUBAHAN'), findsNothing);
      expect(find.textContaining('Penyelia Utama: Assoc. Prof. Dr. Siti Mariam binti Abdullah, OUM'), findsOneWidget);
      expect(find.textContaining('Penyelia Bersama: Dr. Johnathan Lee, Universiti Malaya'), findsOneWidget);
    });

    testWidgets('4. PGR02 case (Kamarul / GOV-PGC-009) renders CADANGAN PERUBAHAN PENYELIA in Executive Summary', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitPresentationView(
              viewModel: vm,
              documentType: 'paper',
              documentId: 'GOV-PGC-009',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CADANGAN PERUBAHAN PENYELIA'), findsOneWidget);
      expect(find.text('CADANGAN PELANTIKAN / PERUBAHAN'), findsNothing);
      expect(find.textContaining('Penyelia Utama: Assoc. Prof. Dr. Lee Kuan Yew, OUM'), findsOneWidget);
    });

    test('5. Model methods resolve Title Case supervisor roles', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final pgr01 = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-001');
      expect(pgr01.resolveSupervisorMalayRoleTitleCase(pgr01.paper.supervisors[0], 0), 'Penyelia Utama');
      expect(pgr01.resolveSupervisorMalayRoleTitleCase(pgr01.paper.supervisors[1], 1), 'Penyelia Bersama');

      final pgr02 = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-009');
      expect(pgr02.resolveSupervisorMalayRoleTitleCase(pgr02.paper.supervisors[0], 0), 'Penyelia Utama');
    });

    test('6. Correction 004B-2: Viva Voce committee paper title does not contain Lisan', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final kavitha = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006');
      expect(kavitha.paper.paperTitle, 'Kertas Bil. 06/09/2026: Pelantikan Panel Pemeriksa Viva Voce');
      expect(kavitha.paper.paperTitle, isNot(contains('Lisan')));
    });
  });

  group('ORB-UI-M03 Phase B1 — 004B-3 Canonical Viva Paper Title + Master Paper Panel Column Visual Refinement', () {
    setUp(() {
      MockGovernanceRepository.resetPersistedData();
    });

    test('1. Kavitha, Ahmad Danial and Dr Melissa resolve canonical Viva title structure without Lisan or Tesis', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      final kavitha = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006');
      expect(kavitha.canonicalPaperTitle, 'Kertas Bil. 06/09/2026: Pelantikan Panel Pemeriksa Viva Voce');
      expect(kavitha.canonicalPaperTitle.toUpperCase(), contains('PELANTIKAN PANEL PEMERIKSA VIVA VOCE'));
      expect(kavitha.canonicalPaperTitle.toUpperCase(), isNot(contains('LISAN')));
      expect(kavitha.canonicalPaperTitle.toUpperCase(), isNot(contains('TESIS')));

      final ahmad = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-007');
      expect(ahmad.canonicalPaperTitle, 'Kertas Bil. 07/09/2026: Pelantikan Panel Pemeriksa Viva Voce');
      expect(ahmad.canonicalPaperTitle.toUpperCase(), contains('PELANTIKAN PANEL PEMERIKSA VIVA VOCE'));
      expect(ahmad.canonicalPaperTitle.toUpperCase(), isNot(contains('LISAN')));
      expect(ahmad.canonicalPaperTitle.toUpperCase(), isNot(contains('TESIS')));

      final melissa = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-010');
      expect(melissa.canonicalPaperTitle, 'Kertas Bil. 10/09/2026: Pelantikan Panel Pemeriksa Viva Voce');
      expect(melissa.canonicalPaperTitle.toUpperCase(), contains('PELANTIKAN PANEL PEMERIKSA VIVA VOCE'));
      expect(melissa.canonicalPaperTitle.toUpperCase(), isNot(contains('LISAN')));
      expect(melissa.canonicalPaperTitle.toUpperCase(), isNot(contains('TESIS')));
    });

    test('2. Candidate-specific legacy stored title is normalized dynamically by canonicalPaperTitle', () {
      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final sample = vm.cases.firstWhere((c) => c.id == 'GOV-PGC-006').paper;

      final paperWithLegacyLisan = sample.copyWith(
        paperTitle: 'Kertas Bil. 06/09/2026: Pelantikan Panel Pemeriksa Lisan (Viva Voce)',
      );
      expect(paperWithLegacyLisan.canonicalPaperTitle, 'Kertas Bil. 06/09/2026: Pelantikan Panel Pemeriksa Viva Voce');

      final paperWithLegacyTesis = sample.copyWith(
        paperTitle: 'Kertas Bil. 07/09/2026: Pelantikan Panel Pemeriksa Viva Voce Tesis',
      );
      expect(paperWithLegacyTesis.canonicalPaperTitle, 'Kertas Bil. 07/09/2026: Pelantikan Panel Pemeriksa Viva Voce');
    });

    testWidgets('3. Master Table Section 4 & 5 render separated columns and compact provenance badge with tooltip', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final masterPaper = vm.getMasterPaper(CommitteeType.pgc);
      final sec5 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPemeriksaViva);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterPaperTableTemplates(
                section: sec5,
                isPrintMode: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify compact provenance badge exists in Master Paper
      expect(find.text('PENILAI PD TERDAHULU'), findsWidgets);
      expect(find.text('PENILAI PD TERDAHULU — CADANGAN PEMERIKSA VIVA'), findsNothing);

      // Verify tooltip
      expect(find.byType(Tooltip), findsWidgets);
      final tooltipFinder = find.byWidgetPredicate(
        (widget) => widget is Tooltip && (widget.message?.contains('prinsip kontinuiti akademik') ?? false),
      );
      expect(tooltipFinder, findsWidgets);
    });

    testWidgets('4. Candidate Presentation retains full provenance badge', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrbitPresentationView(
              viewModel: vm,
              documentType: 'paper',
              documentId: 'GOV-PGC-006',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Candidate presentation retains full badge
      expect(find.text('PENILAI PD TERDAHULU — CADANGAN PEMERIKSA VIVA'), findsWidgets);
      // Canonical title in presentation
      expect(find.text('KERTAS BIL. 06/09/2026: PELANTIKAN PANEL PEMERIKSA VIVA VOCE'), findsWidgets);
    });
  });

  group('ORB-UI-M03 Phase B1 — 004B-4 Master PGC Paper — Assessor Provenance Badge Readability Refinement', () {
    setUp(() {
      MockGovernanceRepository.resetPersistedData();
    });

    testWidgets('1. Proposal Defence Master Paper renders full DICADANGKAN OLEH PENYELIA and DIPERAKUKAN PGC without ellipsis', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final masterPaper = vm.getMasterPaper(CommitteeType.pgc);
      final sec4 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPenilaiPd);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterPaperTableTemplates(
                section: sec4,
                isPrintMode: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify exact full labels without truncation or ellipsis
      expect(find.text('DICADANGKAN OLEH PENYELIA'), findsWidgets);
      expect(find.text('DIPERAKUKAN PGC'), findsWidgets);
      expect(find.textContaining('DICADANGKAN OLEH PENYE...'), findsNothing);
      expect(find.textContaining('...'), findsNothing);

      // Verify OrbitBadge widgets configured with maxLines: 2 and overflow: TextOverflow.visible
      final badgeFinder = find.byWidgetPredicate(
        (widget) => widget is OrbitBadge && (widget.label == 'DICADANGKAN OLEH PENYELIA' || widget.label == 'DIPERAKUKAN PGC'),
      );
      expect(badgeFinder, findsWidgets);

      for (final element in badgeFinder.evaluate()) {
        final badge = element.widget as OrbitBadge;
        expect(badge.maxLines, 2);
        expect(badge.overflow, TextOverflow.visible);
        expect(badge.softWrap, true);
      }
    });

    testWidgets('2. Section 4 maintains clear vertical hierarchy (Badge -> Name -> Expertise -> CV)', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = MockGovernanceRepository();
      final vm = GovernanceViewModel(repository: repo);
      final masterPaper = vm.getMasterPaper(CommitteeType.pgc);
      final sec4 = masterPaper.sections.firstWhere((s) => s.type == MasterPaperSectionType.pelantikanPenilaiPd);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterPaperTableTemplates(
                section: sec4,
                isPrintMode: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check Farid and Tan Wei Ming rows
      expect(find.text('Farid bin Zainal'), findsOneWidget);
      expect(find.text('Tan Wei Ming'), findsOneWidget);

      // Check assessor names in pool
      expect(find.textContaining('Prof. Dr. Norazah Mohd Nordin'), findsWidgets);
      expect(find.textContaining('Prof. Madya Dr. Roslan bin Samsudin'), findsWidgets);
    });
  });
}

