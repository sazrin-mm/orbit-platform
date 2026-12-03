import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Sazrin bin Mohd PGR12-1 Authoritative Lifecycle & Defect Repair Test', () {
    late ApplicationsViewModel vm;
    const sazrinCandId = 'CGS-2026-PROP';
    const sazrinAppId = 'APP-2026-SAZRIN-PGR12-1';
    const profZaidi = 'Prof. Dr. Ahmad Zaidi';
    const drNusrah = 'Dr. Nusrah Samat';

    final dummyProposalDoc = [
      const VersionedDocument(
        id: 'DOC-PROP-1',
        name: 'Sazrin_DBA_Proposal_Manuscript.pdf',
        version: 'v1.0',
        fileType: 'PDF',
        uploadedBy: 'Sazrin bin Mohd (Candidate)',
        uploadedDate: 'Today',
        sizeBytesString: '1.2 MB',
        status: DocumentStatus.verified,
      ),
    ];

    setUp(() {
      ProposalPayloadRepository.clearSession();
      vm = ApplicationsViewModel();
      vm.resetSazrinPgr12Workflow();
    });

    test('1. Fresh candidate has null word count and no PGR12-1 application exists before submission', () {
      // No PGR12-1 application
      final pgr12Apps = vm.applications.where((a) =>
          a.id == sazrinAppId ||
          (a.candidateId == sazrinCandId && a.applicationType == ApplicationType.pgr12_1ProposalDefence));
      expect(pgr12Apps.isEmpty, isTrue);

      // Draft word count is null
      final draftWc = vm.getCandidateDraftWordCount(sazrinCandId, ApplicationType.pgr12_1ProposalDefence);
      expect(draftWc, isNull);

      // No supervisor report exists
      final report = vm.getPgr12_1Report(sazrinAppId);
      expect(report, isNull);
    });

    test('2. No supervisor, PD, or OUMGC queue entry exists before submission', () {
      // No supervisor queue entry
      final supActions = vm.getPendingSupervisorActions(profZaidi)
          .where((a) => a.candidateId == sazrinCandId || a.id == sazrinAppId);
      expect(supActions.isEmpty, isTrue);

      // No PD queue entry / eligible action for PGR12-1
      final pdEligible = vm.applications.where((a) =>
          (a.candidateId == sazrinCandId || a.id == sazrinAppId) &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
          vm.isApplicationEligibleForPdActionCentre(
            a,
            academicName: drNusrah,
            academicId: 'ACAD-NUSRAH-SAMAT',
          ));
      expect(pdEligible.isEmpty, isTrue);

      // No OUMGC governance case
      final govCases = MockGovernanceRepository().getCases().where((c) =>
          c.id == sazrinAppId || (c.candidateId == sazrinCandId && c.applicationType == 'PGR12-1'));
      expect(govCases.isEmpty, isTrue);
    });

    test('3. Missing or invalid word count blocks submission without mutating stage or creating records', () {
      final initialCount = vm.applications.length;

      // Null word count must throw ArgumentError
      expect(
        () => vm.submitPgr12_1ProposalDefence(
          candidateId: sazrinCandId,
          candidateName: 'Sazrin bin Mohd',
          candidateEmail: 'sazrin.mohd@oum.edu.my',
          faculty: 'Faculty of Business and Management',
          programme: 'Doctor of Business Administration (DBA)',
          researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          supervisors: [
            const AcademicSupervisor(
              name: profZaidi,
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
            ),
          ],
          actualWordCount: null,
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Under-minimum word count (e.g. 25,000 words < 30,000 min for DBA) must throw ArgumentError
      expect(
        () => vm.submitPgr12_1ProposalDefence(
          candidateId: sazrinCandId,
          candidateName: 'Sazrin bin Mohd',
          candidateEmail: 'sazrin.mohd@oum.edu.my',
          faculty: 'Faculty of Business and Management',
          programme: 'Doctor of Business Administration (DBA)',
          researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          supervisors: [
            const AcademicSupervisor(
              name: profZaidi,
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
            ),
          ],
          actualWordCount: 25000,
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Total applications count unchanged; no records created
      expect(vm.applications.length, equals(initialCount));
      expect(vm.applications.any((a) => a.id == sazrinAppId), isFalse);
    });

    test('4. Candidate submission preserves entered word count exactly and does not inject 33334 fallback', () {
      const enteredWc = 32850;

      final submitted = vm.submitPgr12_1ProposalDefence(
        candidateId: sazrinCandId,
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin.mohd@oum.edu.my',
        faculty: 'Faculty of Business and Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisors: [
          const AcademicSupervisor(
            name: profZaidi,
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
          ),
        ],
        actualWordCount: enteredWc,
        documents: dummyProposalDoc,
      );

      expect(submitted.id, equals(sazrinAppId));
      expect(submitted.actualWordCount, equals(enteredWc));
      expect(submitted.actualWordCount, isNot(equals(33334)));
      expect(submitted.stage, equals(ApplicationStage.supervisorVerification));
      expect(submitted.waitingWith, equals(WaitingWithParty.supervisor));

      // Report created from submission preserves exact word count
      final rep = vm.getPgr12_1Report(sazrinAppId);
      expect(rep, isNotNull);
      expect(rep!.candidateActualWordCount, equals(enteredWc));
      expect(rep.candidateActualWordCount, isNot(equals(33334)));

      // Supervisor has pending action, but PD and OUMGC do not
      final supActions = vm.getPendingSupervisorActions(profZaidi)
          .where((a) => a.id == sazrinAppId);
      expect(supActions.length, equals(1));

      final pdEligible = vm.applications.where((a) =>
          a.id == sazrinAppId &&
          vm.isApplicationEligibleForPdActionCentre(
            a,
            academicName: drNusrah,
            academicId: 'ACAD-NUSRAH-SAMAT',
          ));
      expect(pdEligible.isEmpty, isTrue);
    });

    test('5. Supervisor endorsement transitions to facultyReview (not OUMGC)', () {
      const enteredWc = 31200;

      vm.submitPgr12_1ProposalDefence(
        candidateId: sazrinCandId,
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin.mohd@oum.edu.my',
        faculty: 'Faculty of Business and Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisors: [
          const AcademicSupervisor(
            name: profZaidi,
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
          ),
        ],
        actualWordCount: enteredWc,
        documents: dummyProposalDoc,
      );

      // Supervisor fills in report and completes checklist
      final app = vm.applications.firstWhere((a) => a.id == sazrinAppId);
      final report = vm.getOrCreatePgr12_1Report(app);
      for (final item in report.formattingChecklistItems) {
        item.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      report.isFormattingChecklistVerifiedBySupervisor = true;
      report.candidateActualWordCount = enteredWc;

      final nominees = [
        const ExaminerNominee(
          name: 'Prof. Dr. Kenneth Tan',
          role: 'External Assessor',
          institution: 'Universiti Malaya',
          designation: 'Professor',
          qualification: 'PhD in Strategic Human Resource Management & Public Governance',
          expertise: 'Public Sector Workforce Productivity',
          isCvAttached: true,
          cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
          email: 'kenneth.tan@um.edu.my',
          phone: '+60 12-334 4112',
          isExternal: true,
        ),
        const ExaminerNominee(
          name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          role: 'External Assessor',
          institution: 'International Islamic University Malaysia',
          designation: 'Associate Professor',
          qualification: 'PhD in Business Administration / Management',
          expertise: 'Public Sector Management',
          isCvAttached: true,
          cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
          email: 'zabeda@iium.edu.my',
          phone: '+60 3-6421 6421',
          isExternal: true,
        ),
      ];

      report.proposedAssessorNominees = nominees.map((n) => ExternalAssessorNominee(
        name: n.name,
        institution: n.institution,
        qualification: n.qualification,
        expertise: n.expertise,
        email: n.email ?? '',
        phone: n.phone ?? '',
        source: AssessorNominationSource.orbitDirectory,
        isCvReused: true,
        cvFileName: n.cvFileName,
        governanceStatus: AssessorNominationGovernanceStatus.verifiedForTabling,
      )).toList();

      vm.saveSupervisorPgr12_1Draft(report);

      // Endorse readiness
      vm.endorseSupervisorReadiness(
        sazrinAppId,
        supervisorName: profZaidi,
        remarks: 'Candidate is fully prepared for proposal defence.',
        nominees: nominees,
      );

      final endorsedApp = vm.applications.firstWhere((a) => a.id == sazrinAppId);
      expect(endorsedApp.stage, equals(ApplicationStage.facultyReview));
      expect(endorsedApp.waitingWith, equals(WaitingWithParty.programmeDirector));
      expect(endorsedApp.actualWordCount, equals(enteredWc));

      // Supervisor is now in read-only mode
      expect(ApplicationsViewModel.isSupervisorEditable(endorsedApp.stage), isFalse);

      // Now eligible for PD Action Centre
      final pdEligible = vm.applications.where((a) =>
          a.id == sazrinAppId &&
          vm.isApplicationEligibleForPdActionCentre(
            a,
            academicName: drNusrah,
            academicId: 'ACAD-NUSRAH-SAMAT',
          ));
      expect(pdEligible.length, equals(1));

      // NOT yet in OUMGC verification
      expect(endorsedApp.stage == ApplicationStage.oumgcVerification, isFalse);
    });

    test('6. Only Programme Director approval enters OUMGC verification', () {
      const enteredWc = 34100;

      vm.submitPgr12_1ProposalDefence(
        candidateId: sazrinCandId,
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin.mohd@oum.edu.my',
        faculty: 'Faculty of Business and Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisors: [
          const AcademicSupervisor(
            name: profZaidi,
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
          ),
        ],
        actualWordCount: enteredWc,
        documents: dummyProposalDoc,
      );

      final app = vm.applications.firstWhere((a) => a.id == sazrinAppId);
      final report = vm.getOrCreatePgr12_1Report(app);
      for (final item in report.formattingChecklistItems) {
        item.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      report.isFormattingChecklistVerifiedBySupervisor = true;
      report.candidateActualWordCount = enteredWc;

      final nominees = [
        const ExaminerNominee(
          name: 'Prof. Dr. Kenneth Tan',
          role: 'External Assessor',
          institution: 'Universiti Malaya',
          designation: 'Professor',
          qualification: 'PhD in Strategic Human Resource Management & Public Governance',
          expertise: 'Public Sector Workforce Productivity',
          isCvAttached: true,
          cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
          email: 'kenneth.tan@um.edu.my',
          phone: '+60 12-334 4112',
          isExternal: true,
        ),
        const ExaminerNominee(
          name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          role: 'External Assessor',
          institution: 'International Islamic University Malaysia',
          designation: 'Associate Professor',
          qualification: 'PhD in Business Administration / Management',
          expertise: 'Public Sector Management',
          isCvAttached: true,
          cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          nominationSource: 'Main Supervisor',
          email: 'zabeda@iium.edu.my',
          phone: '+60 3-6421 6421',
          isExternal: true,
        ),
      ];

      vm.saveSupervisorPgr12_1Draft(report);
      vm.endorseSupervisorReadiness(
        sazrinAppId,
        supervisorName: profZaidi,
        remarks: 'Candidate is fully prepared for proposal defence.',
        nominees: nominees,
      );

      // PD endorses the case
      final success = vm.endorseByProgrammeDirector(
        sazrinAppId,
        endorserName: drNusrah,
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'Proposal is rigorous and assessor panel meets faculty standards.',
      );

      expect(success, isTrue);

      final oumgcApp = vm.applications.firstWhere((a) => a.id == sazrinAppId);
      expect(oumgcApp.stage, equals(ApplicationStage.oumgcVerification));
      expect(oumgcApp.waitingWith, equals(WaitingWithParty.oumgc));
      expect(oumgcApp.ownership.team, equals('OUMGC Operations'));
      expect(oumgcApp.actualWordCount, equals(enteredWc));
      expect(oumgcApp.actualWordCount, isNot(equals(33334)));
    });

    test('7. All views read the same canonical record and report key APP-2026-SAZRIN-PGR12-1', () {
      const enteredWc = 33500;

      vm.submitPgr12_1ProposalDefence(
        candidateId: sazrinCandId,
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin.mohd@oum.edu.my',
        faculty: 'Faculty of Business and Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
        supervisors: [
          const AcademicSupervisor(
            name: profZaidi,
            role: 'Main Supervisor',
            affiliation: 'Internal OUM',
          ),
        ],
        actualWordCount: enteredWc,
        documents: dummyProposalDoc,
      );

      // 1. Canonical application lookup
      final app = vm.applications.firstWhere((a) => a.id == sazrinAppId);
      expect(app.actualWordCount, equals(enteredWc));

      // 2. Supervisor report lookup by canonical key
      final report = vm.getPgr12_1Report(sazrinAppId);
      expect(report, isNotNull);
      expect(report!.candidateActualWordCount, equals(enteredWc));

      // 3. Alternate key lookup (candidateId) returns null as report key is canonical appId only
      final legacyLookup = vm.getPgr12_1Report(sazrinCandId);
      expect(legacyLookup, isNull, reason: 'Report must only be keyed by canonical appId');

      // 4. Candidate active app resolution matches canonical record
      final activeApp = vm.getActivePgr12Application(sazrinCandId);
      expect(activeApp, isNotNull);
      expect(activeApp!.id, equals(sazrinAppId));
      expect(activeApp.actualWordCount, equals(enteredWc));
    });
  });
}
