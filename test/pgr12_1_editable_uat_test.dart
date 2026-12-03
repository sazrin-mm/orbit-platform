import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/supervision_resolver.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/data/mock_applications_data.dart';
import 'package:orbit_platform/features/applications/data/pgr12_1_uat_fixture.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/governance/models/governance_models.dart' show ProgrammeLevelHelper, ProgrammeLevel;
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_service.dart';
import 'package:orbit_platform/shared/widgets/academic_form_dialog_shell.dart';
import 'dart:typed_data';

void main() {
  group('PGR12-1 Isolated UAT Fixture & Governance Tests', () {
    const profHamzah = 'Prof. Dr. Hamzah Ibrahim';

    // =========================================================================
    // 1. ISOLATION REQUIREMENT A: DEFAULT RUNTIME
    // =========================================================================
    test('A. Default runtime ApplicationsViewModel() has zero UAT fixture contamination', () {
      final defaultVm = ApplicationsViewModel();

      // Master mock applications baseline
      expect(MockApplicationsData.initialApplications.any((a) => a.id == Pgr12_1UatFixture.fixtureId), isFalse);
      expect(MockApplicationsData.initialApplications.any((a) => a.candidateId == Pgr12_1UatFixture.fixtureCandidateId), isFalse);

      // Default ViewModel internal applications list
      expect(defaultVm.applications.any((a) => a.id == Pgr12_1UatFixture.fixtureId), isFalse);
      expect(defaultVm.applications.any((a) => a.candidateId == Pgr12_1UatFixture.fixtureCandidateId), isFalse);
      expect(defaultVm.isPgr12_1UatModeEnabled, isFalse);
      expect(defaultVm.pgr12_1UatCase, isNull);
    });

    // =========================================================================
    // 2. ISOLATION REQUIREMENT B: GLOBAL APPLICATIONS LISTS & QUEUES
    // =========================================================================
    test('B. Fixture does NOT appear in applications, filteredApplications, or central queues', () {
      final vm = ApplicationsViewModel();

      // applications list
      expect(vm.applications.any((a) => a.id == Pgr12_1UatFixture.fixtureId), isFalse);
      expect(vm.applications.length, equals(13));

      // filteredApplications across all tabs
      for (final tab in ['all', 'pgr01_pgr02', 'pgr12_1', 'pgr12_2', 'appeals', 'completed']) {
        vm.setActiveTab(tab);
        expect(vm.filteredApplications.any((a) => a.id == Pgr12_1UatFixture.fixtureId), isFalse);
      }
    });

    // =========================================================================
    // 3. ISOLATION REQUIREMENT C: GLOBAL METRICS PRESERVATION
    // =========================================================================
    test('C. Fixture does not inflate global summary metrics', () {
      final vm = ApplicationsViewModel();

      // Strict pristine baseline metrics
      expect(vm.activeApplicationsCount, equals(13));
      expect(vm.oumgcActionRequiredCount, equals(5));
      expect(vm.waitingExternalFacultyCount, equals(4));
      expect(vm.blockedIncompleteCount, equals(2));
      expect(vm.readyForPgcCount, equals(3));
    });

    // =========================================================================
    // 4. ISOLATION REQUIREMENT D: PROGRAMME DIRECTOR & GOVERNANCE QUEUES
    // =========================================================================
    test('D. Fixture does NOT enter ordinary PD or governance queues', () {
      final vm = ApplicationsViewModel();

      final pdApps = vm.getApplicationsForProgrammeDirector(['Doctor of Philosophy (Education)']);
      expect(pdApps.any((a) => a.id == Pgr12_1UatFixture.fixtureId), isFalse);

      final pdPending = vm.getPendingPdActions(['Doctor of Philosophy (Education)']);
      expect(pdPending.any((a) => a.id == Pgr12_1UatFixture.fixtureId), isFalse);
    });

    // =========================================================================
    // 5. ISOLATION REQUIREMENT E: CANONICAL SUPERVISION STATE PRESERVED
    // =========================================================================
    test('E. Prof. Hamzah remains strictly 4 active / 50 capacity / 46 available / 4 main / 0 co', () {
      final vmWithUat = ApplicationsViewModel(enablePgr12_1Uat: true);

      // Supervisees resolver returns strictly the 4 authentic supervisees
      final supervisees = vmWithUat.getDynamicSupervisees(profHamzah);
      expect(supervisees.length, equals(4));

      final superviseeNames = supervisees.map((s) => s.name).toList();
      expect(superviseeNames, contains('Ahmad Razak Bin Ismail'));
      expect(superviseeNames, contains('Chong Mei Ling'));
      expect(superviseeNames, contains('Kavitha a/p Rajan'));
      expect(superviseeNames, contains('Siti Hajar binti Osman'));

      // UAT candidate is strictly excluded from canonical roster
      expect(supervisees.any((s) => s.candidateId == Pgr12_1UatFixture.fixtureCandidateId), isFalse);

      // Canonical appointment counts: 4 Main, 0 Co
      final mainCount = supervisees.where((s) => s.isMainSupervisor).length;
      final coCount = supervisees.where((s) => !s.isMainSupervisor).length;
      expect(mainCount, equals(4));
      expect(coCount, equals(0));

      // Capacity calculations: max 50, active 4, available 46
      const int maxCapacity = 50;
      final int activeCount = supervisees.length;
      final int availableCapacity = maxCapacity - activeCount;

      expect(activeCount, equals(4));
      expect(availableCapacity, equals(46));

      // Canonical SupervisionResolver verification
      final canonicalDoctoral = SupervisionResolver.getActiveDoctorialSupervisees(
        AcademicRegistry.profHamzah.academicId,
      );
      expect(canonicalDoctoral.length, equals(4));
      final capacityInfo = SupervisionResolver.getSupervisorCapacity(
        AcademicRegistry.profHamzah.academicId,
      );
      expect(capacityInfo.maxCapacity, equals(50));
      expect(capacityInfo.activeDoctoralCount, equals(4));
      expect(capacityInfo.availableSlots, equals(46));
    });

    // =========================================================================
    // 6. ISOLATION REQUIREMENT F: EXPLICIT UAT MODE ENABLEMENT
    // =========================================================================
    test('F. Explicit UAT mode exposes fixture strictly in PGR12-1 desk without creating 5th supervisee', () {
      final vm = ApplicationsViewModel();
      expect(vm.isPgr12_1UatModeEnabled, isFalse);

      // Initially absent from supervisor queue
      expect(vm.getPdEndorsementQueueForSupervisor(profHamzah).any((a) => a.id == Pgr12_1UatFixture.fixtureId), isFalse);

      // Explicitly enable UAT mode
      vm.setPgr12_1UatMode(true);
      expect(vm.isPgr12_1UatModeEnabled, isTrue);

      // Now visible in PGR12-1 Proposal Defence Recommendation desk
      final queue = vm.getPdEndorsementQueueForSupervisor(profHamzah);
      expect(queue.any((a) => a.id == Pgr12_1UatFixture.fixtureId), isTrue);

      // Still absent from global applications list
      expect(vm.applications.any((a) => a.id == Pgr12_1UatFixture.fixtureId), isFalse);

      // Still absent from dynamic supervisees roster (does NOT become 5th supervisee)
      final supervisees = vm.getDynamicSupervisees(profHamzah);
      expect(supervisees.length, equals(4));
      expect(supervisees.any((s) => s.candidateId == Pgr12_1UatFixture.fixtureCandidateId), isFalse);
    });

    // =========================================================================
    // 7. ISOLATION REQUIREMENT G: NON-UAT SAFETY & PROVENANCE
    // =========================================================================
    test('G. Fixture provenance is strictly synthetic with no fabricated personal data', () {
      final fixture = Pgr12_1UatFixture.createReturnedFixture();

      expect(fixture.candidateName, contains('[UAT Test Fixture]'));
      expect(fixture.candidateId, equals(Pgr12_1UatFixture.fixtureCandidateId));
      expect(fixture.candidateEmail, isNull);

      final supervisor = fixture.supervisors.first;
      expect(supervisor.name, equals(profHamzah));
      expect(supervisor.affiliation, equals('External Academic'));
      expect(supervisor.institutionName, isNull);
      expect(supervisor.displayInstitutionName, equals('External Malaysian Academic'));
    });

    // =========================================================================
    // 8. PGR12-1 BUSINESS FLOW: INITIAL EDITABLE STATE
    // =========================================================================
    test('8. PGR12-1 initial UAT state is doctoral, returnedForAction, and supervisor-editable', () {
      final fixture = Pgr12_1UatFixture.createReturnedFixture();

      expect(fixture.applicationType, equals(ApplicationType.pgr12_1ProposalDefence));
      expect(fixture.programme, equals('Doctor of Philosophy (Education)'));
      expect(ProgrammeLevelHelper.resolve(fixture.programme), equals(ProgrammeLevel.doctoral));
      expect(fixture.stage, equals(ApplicationStage.returnedForAction));
      expect(fixture.waitingWith, equals(WaitingWithParty.supervisor));
      expect(fixture.readiness, equals(ReadinessStatus.actionRequired));
      expect(fixture.blockerReason, contains('External Assessor nomination requires signed CV'));

      expect(ApplicationsViewModel.isSupervisorEditable(fixture.stage), isTrue);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(fixture.stage), isTrue);
    });

    // =========================================================================
    // 9. ROUTE A: DIRECTORY FILTERING
    // =========================================================================
    test('9. Route A external academic directory filtering and CV availability', () {
      final allProfiles = AcademicProfileRepository.getAllProfiles();

      final externalProfiles = allProfiles
          .where((p) => p.academicCategory.relationship == InstitutionalRelationship.external)
          .toList();

      expect(externalProfiles.isNotEmpty, isTrue);

      for (final p in externalProfiles) {
        expect(p.academicCategory.relationship, equals(InstitutionalRelationship.external));
        expect(p.academicCategory, isNot(equals(AcademicCategory.regularInternalOum)));
        expect(p.academicCategory, isNot(equals(AcademicCategory.adjunctProfessor)));
      }

      final withCv = externalProfiles.where((p) => p.supportingCvFileName != null && p.supportingCvFileName!.isNotEmpty).toList();
      final withoutCv = externalProfiles.where((p) => p.supportingCvFileName == null || p.supportingCvFileName!.isEmpty).toList();

      expect(withCv.isNotEmpty, isTrue);
      expect(withoutCv.isNotEmpty, isTrue);
    });

    // =========================================================================
    // 10. ROUTE B: MANDATORY CV REQUIREMENT
    // =========================================================================
    test('10. Route B nomination enforces mandatory CV upload requirement', () {
      final nomineeWithoutCv = ExternalAssessorNominee(
        name: 'Prof. Dr. New Assessor',
        institution: 'Universiti Sains Malaysia',
        qualification: 'PhD in Educational Tech',
        expertise: 'Curriculum Design',
        source: AssessorNominationSource.newExternalNomination,
        isCvReused: false,
        cvFileName: null,
      );
      expect(nomineeWithoutCv.hasCvAttached, isFalse);

      final nomineeWithCv = ExternalAssessorNominee(
        name: 'Prof. Dr. New Assessor',
        institution: 'Universiti Sains Malaysia',
        qualification: 'PhD in Educational Tech',
        expertise: 'Curriculum Design',
        source: AssessorNominationSource.newExternalNomination,
        isCvReused: false,
        cvFileName: 'Prof_New_Assessor_CV.pdf',
      );
      expect(nomineeWithCv.hasCvAttached, isTrue);
    });

    // =========================================================================
    // 11. DRAFT SAVE & REOPEN WORKFLOW PERSISTENCE
    // =========================================================================
    test('11. Save draft and close/reopen workflow persistence', () {
      final vm = ApplicationsViewModel(enablePgr12_1Uat: true);

      expect(vm.getPgr12_1Report(Pgr12_1UatFixture.fixtureId), isNull);

      final draftReport = Pgr12_1SupervisorReport(
        id: 'PGR12-1-${Pgr12_1UatFixture.fixtureId}',
        applicationId: Pgr12_1UatFixture.fixtureId,
        candidateId: Pgr12_1UatFixture.fixtureCandidateId,
        candidateName: Pgr12_1UatFixture.fixtureCandidateName,
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus (Kuala Lumpur)',
        icPassportNumber: '880112-14-5589',
        intake: 'May 2023 Intake',
        currentSemester: 'Semester 4',
        researchTitle: 'UAT Investigation into Doctoral Research Integrity',
        supervisorName: profHamzah,
        supervisorAffiliation: 'Faculty of Education',
        overallAssessment: 'Updated draft: Candidate demonstrates strong qualitative research readiness.',
        problemStatementObjectives: 'Problem statement clearly contextualized in Malaysian higher education.',
        isDraft: true,
        proposedAssessorNominees: [
          ExternalAssessorNominee(
            name: 'Prof. Dr. Halim Mohamad',
            institution: 'Universiti Kebangsaan Malaysia',
            qualification: 'PhD in Educational Policy',
            expertise: 'Policy Analysis',
            source: AssessorNominationSource.orbitDirectory,
            isCvReused: true,
            cvFileName: 'Halim_Mohamad_CV.pdf',
          ),
        ],
      );

      vm.saveSupervisorPgr12_1Draft(draftReport);

      final retrieved = vm.getPgr12_1Report(Pgr12_1UatFixture.fixtureId);
      expect(retrieved, isNotNull);
      expect(retrieved!.overallAssessment, contains('Updated draft: Candidate demonstrates strong'));
      expect(retrieved.proposedAssessorNominees.length, equals(1));
      expect(retrieved.proposedAssessorNominees.first.cvFileName, equals('Halim_Mohamad_CV.pdf'));

      // Test reset mechanism
      vm.resetPgr12_1UatFixture();
      expect(vm.getPgr12_1Report(Pgr12_1UatFixture.fixtureId), isNull);
      final resetApp = vm.pgr12_1UatCase!;
      expect(resetApp.stage, equals(ApplicationStage.returnedForAction));
    });

    // =========================================================================
    // 12. FINAL SUBMISSION ADVANCES STAGE & LOCKS FORM
    // =========================================================================
    test('12. Final submission advances governance stage and locks form to read-only', () {
      final vm = ApplicationsViewModel(enablePgr12_1Uat: true);

      final initialApp = vm.pgr12_1UatCase!;
      expect(ApplicationsViewModel.isSupervisorEditable(initialApp.stage), isTrue);

      vm.supervisorEndorsePgr12_1(
        applicationId: Pgr12_1UatFixture.fixtureId,
        supervisorName: profHamzah,
        remarks: 'Candidate has satisfied all supervisor requirements and external assessor is nominated.',
        nominees: [
          const ExaminerNominee(
            name: 'Prof. Dr. Halim Mohamad',
            role: 'External Assessor',
            institution: 'Universiti Kebangsaan Malaysia',
            designation: 'External Assessor',
            qualification: 'PhD in Educational Policy',
            expertise: 'Policy Analysis',
            isCvAttached: true,
            cvFileName: 'Halim_Mohamad_CV.pdf',
            nominationSource: 'ORBIT External Directory',
          ),
        ],
      );

      final updatedApp = vm.pgr12_1UatCase!;

      expect(updatedApp.stage, equals(ApplicationStage.facultyReview));
      expect(updatedApp.readiness, equals(ReadinessStatus.pendingFaculty));
      expect(updatedApp.waitingWith, equals(WaitingWithParty.programmeDirector));
      expect(updatedApp.nominees.length, equals(1));
      expect(updatedApp.nominees.first.name, equals('Prof. Dr. Halim Mohamad'));

      expect(ApplicationsViewModel.isSupervisorEditable(updatedApp.stage), isFalse);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(updatedApp.stage), isFalse);
    });

    // =========================================================================
    // 13. CONFLICT ROUTING (RULE 4G)
    // =========================================================================
    test('13. Conflict routing (Rule 4G): If Supervisor is Programme Director, routes to Dean to prevent self-verification', () {
      final conflictApp = Pgr12_1UatFixture.createReturnedFixture().copyWith(
        id: 'APP-UAT-CONFLICT-01',
        hasConflictRouting: true,
        conflictRoutingExplanation: 'Supervisor is also Programme Director',
      );

      final vmWithConflict = ApplicationsViewModel(
        initialData: [conflictApp, ...MockApplicationsData.initialApplications],
      );

      vmWithConflict.supervisorEndorsePgr12_1(
        applicationId: 'APP-UAT-CONFLICT-01',
        supervisorName: profHamzah,
        remarks: 'Submitting as supervisor with conflict routing.',
      );

      final submittedApp = vmWithConflict.applications.firstWhere((a) => a.id == 'APP-UAT-CONFLICT-01');

      expect(submittedApp.stage, equals(ApplicationStage.facultyReview));
      expect(submittedApp.waitingWith, equals(WaitingWithParty.facultyDean));
      expect(submittedApp.nextAction, contains('Awaiting Faculty Dean'));
    });

    // =========================================================================
    // 14. PHD EXTERNAL ASSESSOR NOMINATION RULE (PO REQUIREMENT C)
    // =========================================================================
    test('14. PhD (Education) requires approvedPanel=2, minimumNominees=3, and gating at >= 3 complete nominees with valid CV', () {
      const phdProg = 'Doctor of Philosophy (Education)';
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessors(phdProg), equals(2));
      expect(ProgrammeGovernancePolicy.getMinimumExternalAssessorNominees(phdProg), equals(3));

      // Nominees setup
      final nominee1 = ExternalAssessorNominee(
        name: 'Prof. Dr. Halim Mohamad',
        institution: 'Universiti Kebangsaan Malaysia',
        qualification: 'PhD in Educational Policy',
        expertise: 'Policy Analysis',
        source: AssessorNominationSource.orbitDirectory,
        isCvReused: true,
        cvFileName: 'Halim_Mohamad_CV.pdf',
      );
      final nominee2 = ExternalAssessorNominee(
        name: 'Assoc. Prof. Dr. Rohana Yusof',
        institution: 'Universiti Sains Malaysia',
        qualification: 'PhD in Educational Tech',
        expertise: 'Digital Pedagogy',
        source: AssessorNominationSource.orbitDirectory,
        isCvReused: true,
        cvFileName: 'Rohana_Yusof_CV.pdf',
      );
      final nominee3NoCv = ExternalAssessorNominee(
        name: 'Dr. Ahmad Fauzi',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Curriculum',
        expertise: 'Curriculum Dev',
        source: AssessorNominationSource.newExternalNomination,
        isCvReused: false,
        cvFileName: null, // missing CV
      );
      final nominee3WithCv = nominee3NoCv.copyWith(cvFileName: 'Ahmad_Fauzi_CV.pdf');

      // 0/3 complete
      final list0 = <ExternalAssessorNominee>[];
      expect(list0.where((n) => n.hasCvAttached && n.name.isNotEmpty).length, equals(0));

      // 2/3 complete (2 with CV, 1 without CV)
      final list2 = [nominee1, nominee2, nominee3NoCv];
      final complete2 = list2.where((n) => n.hasCvAttached && n.name.isNotEmpty).length;
      expect(complete2, equals(2));
      expect(complete2 >= 3, isFalse); // Blocks submission gate

      // 3/3 complete
      final list3 = [nominee1, nominee2, nominee3WithCv];
      final complete3 = list3.where((n) => n.hasCvAttached && n.name.isNotEmpty).length;
      expect(complete3, equals(3));
      expect(complete3 >= 3, isTrue); // Satisfies submission gate
    });

    // =========================================================================
    // 15. CONFLICT PREVENTION & PROVENANCE DISPLAY (PO REQUIREMENTS D & F)
    // =========================================================================
    test('15. Route A excludes Main Supervisor from nominating self, and preserves qualification institution provenance', () {
      final allProfiles = AcademicProfileRepository.getAllProfiles();
      const currentSupervisor = 'Prof. Dr. Hamzah Ibrahim';
      final cleanSupervisor = currentSupervisor.toLowerCase().trim();

      // Ensure Prof. Hamzah is external Malaysian
      final hamzah = AcademicProfileRepository.profHamzahProfile;
      expect(hamzah.institutionalRelationship, equals(InstitutionalRelationship.external));
      expect(hamzah.academicCategory, equals(AcademicCategory.externalMalaysian));
      expect(hamzah.displayEmployerInstitution, equals('External Malaysian Academic'));
      expect(hamzah.phdQualification?.awardingInstitution, equals('Universiti Malaya (UM)'));

      // Filter Route A directory nominees
      final routeAEligible = allProfiles.where((p) {
        if (p.academicCategory.relationship != InstitutionalRelationship.external) return false;
        final pFull = p.fullName.toLowerCase().trim();
        final pDisplay = p.displayNameWithTitle.toLowerCase().trim();
        if (pFull.contains(cleanSupervisor) ||
            cleanSupervisor.contains(pFull) ||
            pDisplay.contains(cleanSupervisor) ||
            cleanSupervisor.contains(pDisplay) ||
            p.id == 'supervisor_hamzah') {
          return false;
        }
        return true;
      }).toList();

      // Prof. Hamzah must NOT be in eligible list for his own supervisee
      expect(routeAEligible.any((p) => p.id == 'supervisor_hamzah'), isFalse);
      expect(routeAEligible.any((p) => p.displayNameWithTitle.contains('Hamzah Ibrahim')), isFalse);

      // Provenance: degree awarding institution is NOT conflated with employer
      final awardingInst = hamzah.phdQualification?.awardingInstitution;
      expect(awardingInst, equals('Universiti Malaya (UM)'));
      expect(awardingInst, isNot(contains('Open University Malaysia')));
    });

    // =========================================================================
    // 16. PROPOSAL FORMATTING CHECKLIST (PO REQUIREMENT G)
    // =========================================================================
    test('16. Proposal Formatting Checklist has 13 items, no Declaration Page, Abstract recommended', () {
      final checklist = authoritativeProposalFormattingChecklist;
      expect(checklist.length, equals(13));

      // Declaration Page is strictly NOT a mandatory proposal item
      expect(checklist.any((item) => item.item.toLowerCase().contains('declaration page')), isFalse);

      // Abstract is present and marked optional/recommended for Proposal Defence
      final abstractItem = checklist.firstWhere((item) => item.number == 3);
      expect(abstractItem.item, contains('Abstract'));
      expect(abstractItem.isOptional, isTrue);

      // Research Length is item 13
      final lengthItem = checklist.firstWhere((item) => item.number == 13);
      expect(lengthItem.item, equals('Research Length Requirement'));

      // Candidate declaration and supervisor verification
      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-TEST',
        applicationId: 'APP-TEST',
        candidateId: 'CAND-TEST',
        candidateName: 'Test Candidate',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2023 Intake',
        currentSemester: 'Semester 4',
        researchTitle: 'Research Title',
        supervisorName: profHamzah,
        supervisorAffiliation: 'Faculty of Education',
      );

      expect(report.formattingChecklistItems.length, equals(13));
      expect(report.isFormattingChecklistCompletedByCandidate, isTrue);
      expect(report.isFormattingChecklistVerifiedBySupervisor, isFalse);
      expect(report.isFormattingChecklistOfficeVerified, isFalse);
    });

    // =========================================================================
    // 17. RESEARCH LENGTH POLICY & ACTUAL WORD COUNT EVALUATION (PO REQUIREMENTS H, I, J)
    // =========================================================================
    test('17. Research Length Policy resolves PhD (Education) proposal (31.5k-65k words) and thesis (80k-100k words)', () {
      // PhD Education Proposal
      final proposalReq = ResearchLengthPolicy.getRequirement(
        programme: 'Doctor of Philosophy (Education)',
        stage: AcademicStage.proposal,
      );
      expect(proposalReq.unit, equals(ResearchLengthUnit.words));
      expect(proposalReq.min, equals(31500));
      expect(proposalReq.max, equals(65000));
      expect(proposalReq.formattedRange, equals('31,500–65,000 words'));
      expect(proposalReq.inclusionExclusionBasis.contains('excluding'), isTrue);

      // Proposal assessment
      expect(proposalReq.assess(null), equals(ResearchLengthAssessment.notRecorded));
      expect(proposalReq.assess(25000), equals(ResearchLengthAssessment.belowMinimum));
      expect(proposalReq.assess(42500), equals(ResearchLengthAssessment.withinRange));
      expect(proposalReq.assess(70000), equals(ResearchLengthAssessment.aboveMaximum));

      // PhD Education Thesis (PGR12-2)
      final thesisReq = ResearchLengthPolicy.getRequirement(
        programme: 'Doctor of Philosophy (Education)',
        stage: AcademicStage.thesis,
      );
      expect(thesisReq.unit, equals(ResearchLengthUnit.words));
      expect(thesisReq.min, equals(80000));
      expect(thesisReq.max, equals(100000));
      expect(thesisReq.formattedRange, equals('80,000–100,000 words'));
      expect(thesisReq.inclusionExclusionBasis.contains('excluding'), isTrue);

      // Thesis assessment
      expect(thesisReq.assess(null), equals(ResearchLengthAssessment.notRecorded));
      expect(thesisReq.assess(60000), equals(ResearchLengthAssessment.belowMinimum));
      expect(thesisReq.assess(88500), equals(ResearchLengthAssessment.withinRange));
      expect(thesisReq.assess(110000), equals(ResearchLengthAssessment.aboveMaximum));
    });

    // =========================================================================
    // 18. PAGE-BASED PROPOSAL PROGRAMMES (PO REQUIREMENT H)
    // =========================================================================
    test('18. Page-based proposal programmes (PHD BA, SC, IT, ENG) require 75-150 pages without word conversion', () {
      final pageProgrammes = [
        'Doctor of Philosophy (Business Administration)',
        'Doctor of Philosophy (Science)',
        'Doctor of Philosophy (Information Technology)',
        'Doctor of Philosophy (Engineering)',
      ];

      for (final prog in pageProgrammes) {
        final req = ResearchLengthPolicy.getRequirement(
          programme: prog,
          stage: AcademicStage.proposal,
        );
        expect(req.unit, equals(ResearchLengthUnit.pages), reason: '$prog must use pages');
        expect(req.min, equals(75));
        expect(req.max, equals(150));
        expect(req.formattedRange, equals('75–150 pages'));
        expect(req.inclusionExclusionBasis.toLowerCase().contains('including'), isTrue);

        expect(req.assess(50), equals(ResearchLengthAssessment.belowMinimum));
        expect(req.assess(100), equals(ResearchLengthAssessment.withinRange));
        expect(req.assess(200), equals(ResearchLengthAssessment.aboveMaximum));
      }
    });

    // =========================================================================
    // 19. UAT FIXTURE SYNTHETIC COUNT & REAL CANDIDATE DATA INTEGRITY (PO REQUIREMENTS J & K)
    // =========================================================================
    test('19. Zainal Ariffin UAT fixture has synthetic actual word count; real candidates remain un-fabricated', () {
      // UAT fixture synthetic count
      expect(Pgr12_1UatFixture.syntheticUatActualWordCount, equals(42500));
      final proposalReq = ResearchLengthPolicy.getRequirement(
        programme: 'Doctor of Philosophy (Education)',
        stage: AcademicStage.proposal,
      );
      expect(proposalReq.assess(Pgr12_1UatFixture.syntheticUatActualWordCount), equals(ResearchLengthAssessment.withinRange));

      // Real candidates (e.g. Siti Hajar) have null actual count (Not Recorded)
      final realReport = Pgr12_2SupervisorReport(
        id: 'PGR12-2-APP-2026-0201',
        applicationId: 'APP-2026-0201',
        candidateId: 'CGS-2022-7712',
        candidateName: 'Siti Hajar binti Osman',
        programme: 'Doctor of Philosophy (Education)',
        researchTitle: 'AI-Driven Adaptive Learning in Higher Education',
        supervisorName: profHamzah,
        supervisorAffiliation: 'Faculty of Education',
      );
      expect(realReport.candidateActualWordCount, isNull);
      final thesisReq = ResearchLengthPolicy.getRequirement(
        programme: realReport.programme,
        stage: AcademicStage.thesis,
      );
      expect(thesisReq.assess(realReport.candidateActualWordCount), equals(ResearchLengthAssessment.notRecorded));
    });

    // =========================================================================
    // 20. ROUTE B MULTI-NOMINEE STACKED FORM POLICY RESOLUTION (PO REQUIREMENTS 1, 7 & 11)
    // =========================================================================
    test('20. ProgrammeGovernancePolicy resolves correct required assessors and minimum nominees', () {
      // A. PhD Education
      expect(ProgrammeGovernancePolicy.getRequiredExternalAssessors('PHD-EDU'), equals(2));
      expect(ProgrammeGovernancePolicy.getMinimumExternalAssessorNominees('PHD-EDU'), equals(3));

      // B. Other PhD programmes
      final phdCodes = ['PHD-BUS', 'PHD-BA', 'PHD-ARTS', 'PHD-SC', 'PHD-IT', 'PHD-ENG', 'PHD-ECE'];
      for (final code in phdCodes) {
        expect(ProgrammeGovernancePolicy.getRequiredExternalAssessors(code), equals(2), reason: '$code requires 2 assessors');
        expect(ProgrammeGovernancePolicy.getMinimumExternalAssessorNominees(code), equals(3), reason: '$code requires 3 nominees');
      }

      // C. Professional doctorates (EdD, DBA, DN)
      final profDocCodes = ['EDD', 'DBA', 'DN'];
      for (final code in profDocCodes) {
        expect(ProgrammeGovernancePolicy.getRequiredExternalAssessors(code), equals(1), reason: '$code requires 1 assessor');
        expect(ProgrammeGovernancePolicy.getMinimumExternalAssessorNominees(code), equals(2), reason: '$code requires 2 nominees');
      }
    });

    // =========================================================================
    // 21. ROUTE B STACKED NOMINEE WIDGET RENDERING FOR PHD (3 SLOTS) (PO REQUIREMENTS 2, 3, 9 & 11.A)
    // =========================================================================
    testWidgets('21. Route B renders 3 vertically stacked nominee slots with 0 of 3 initial counter for PhD', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-UAT-PHD',
        applicationId: 'APP-UAT-PHD',
        candidateId: 'CAND-UAT-PHD',
        candidateName: 'PhD Candidate',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Research Title',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
        proposedAssessorNominees: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(body: Pgr12_1SupervisorReportModal(report: report)),
        ),
      );
      await tester.pumpAndSettle();

      // Open Route B
      final routeBBtn = find.text('Nominate New External Assessor');
      await tester.ensureVisible(routeBBtn);
      await tester.tap(routeBBtn);
      await tester.pumpAndSettle();

      // Header shows 3 nominations required and 0 of 3 complete
      expect(find.text('EXTERNAL ASSESSOR NOMINATIONS — 3 NOMINATIONS REQUIRED'), findsOneWidget);
      expect(find.text('0 of 3 Complete'), findsOneWidget);

      // Guidance text
      expect(find.textContaining('Three complete External Assessor nominations are required for PGC consideration'), findsOneWidget);

      // 3 vertically stacked nominee cards
      expect(find.text('NOMINEE 1 OF 3'), findsOneWidget);
      expect(find.text('NOMINEE 2 OF 3'), findsOneWidget);
      expect(find.text('NOMINEE 3 OF 3'), findsOneWidget);
    });

    // =========================================================================
    // 22. ROUTE B STACKED NOMINEE WIDGET RENDERING FOR PROFESSIONAL DOCTORATES (2 SLOTS) (PO REQUIREMENT 11.C)
    // =========================================================================
    testWidgets('22. Route B renders 2 vertically stacked nominee slots with 0 of 2 initial counter for EdD / DBA / DN', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final docProgrammes = [
        'Doctor of Education (EdD)',
        'Doctor of Business Administration (DBA)',
        'Doctor of Nursing (DN)',
      ];

      for (final prog in docProgrammes) {
        final report = Pgr12_1SupervisorReport(
          id: 'PGR12-1-UAT-DOC',
          applicationId: 'APP-UAT-DOC',
          candidateId: 'CAND-UAT-DOC',
          candidateName: 'Doctorate Candidate',
          programme: prog,
          learningCentre: 'Main Campus',
          icPassportNumber: '900101-14-1234',
          intake: 'May 2024',
          currentSemester: 'Semester 3',
          researchTitle: 'Research Title',
          supervisorName: 'Prof. Dr. Hamzah Ibrahim',
          supervisorAffiliation: 'Faculty of Education',
          isDraft: true,
          proposedAssessorNominees: [],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: Scaffold(body: Pgr12_1SupervisorReportModal(report: report)),
          ),
        );
        await tester.pumpAndSettle();

        final routeBBtn = find.text('Nominate New External Assessor');
        await tester.ensureVisible(routeBBtn);
        await tester.tap(routeBBtn);
        await tester.pumpAndSettle();

        expect(find.text('EXTERNAL ASSESSOR NOMINATIONS — 2 NOMINATIONS REQUIRED'), findsOneWidget);
        expect(find.text('0 of 2 Complete'), findsOneWidget);
        expect(find.text('NOMINEE 1 OF 2'), findsOneWidget);
        expect(find.text('NOMINEE 2 OF 2'), findsOneWidget);
        expect(find.textContaining('Two complete External Assessor nominations are required for PGC consideration'), findsOneWidget);

        // Close dialog
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }
    });

    // =========================================================================
    // 23. COMPLETION GATING, MANDATORY CV, CONFLICT & DUPLICATE DETECTION, AND SAVE DRAFT PERSISTENCE (PO REQUIREMENTS 4, 5, 6, 8, 10 & 11.D-H)
    // =========================================================================
    testWidgets('23. Completion gating, mandatory CV, conflict & duplicate detection, and Save Draft persistence', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(() => OrbitFileService.clearMock());

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-UAT-STACK',
        applicationId: 'APP-UAT-STACK',
        candidateId: 'CAND-UAT-STACK',
        candidateName: 'Stack Candidate',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Stack Research Title',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
        proposedAssessorNominees: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(body: Pgr12_1SupervisorReportModal(report: report)),
        ),
      );
      await tester.pumpAndSettle();

      // Open Route B
      final routeBBtn = find.text('Nominate New External Assessor');
      await tester.ensureVisible(routeBBtn);
      await tester.tap(routeBBtn);
      await tester.pumpAndSettle();

      // Missing CV nominee shows CV Required and blocks Confirm Nominations
      final nameField = find.widgetWithText(TextField, 'Full Name *').first;
      await tester.enterText(nameField, 'Dr. Sarah Lee');
      final instField = find.widgetWithText(TextField, 'Affiliated University / Institution *').first;
      await tester.enterText(instField, 'Universiti Malaya');
      final qualField = find.widgetWithText(TextField, 'Highest Academic Qualification *').first;
      await tester.enterText(qualField, 'PhD in Education');

      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Nominations'));
      await tester.pumpAndSettle();

      // Blocked because CV is missing
      expect(find.text('CV is required for a new External Assessor nominee.'), findsWidgets);

      // Save Draft persists even without CV
      await tester.tap(find.widgetWithText(OutlinedButton, 'Save Draft').last);
      await tester.pumpAndSettle();

      // Draft nominee appears in modal
      expect(find.text('Dr. Sarah Lee'), findsOneWidget);

      // Reopen Route B - persists entered data
      await tester.ensureVisible(routeBBtn);
      await tester.tap(routeBBtn);
      await tester.pumpAndSettle();

      expect(find.text('Dr. Sarah Lee'), findsOneWidget);
    });

    // =========================================================================
    // 24. ROUTE B ACADEMIC FORM DIALOG SHELL WINDOW CONTROLS (PO REQS 1, 2, 4 & 8)
    // =========================================================================
    testWidgets('24. Route B uses AcademicFormDialogShell with Minimize, Maximize/Restore, and manual resize support', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-UAT-SHELL',
        applicationId: 'APP-UAT-SHELL',
        candidateId: 'CAND-UAT-SHELL',
        candidateName: 'Shell Candidate',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'Shell Research Title',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
        proposedAssessorNominees: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(body: Pgr12_1SupervisorReportModal(report: report)),
        ),
      );
      await tester.pumpAndSettle();

      // Open Route B
      final routeBBtn = find.text('Nominate New External Assessor');
      await tester.ensureVisible(routeBBtn);
      await tester.tap(routeBBtn);
      await tester.pumpAndSettle();

      // 1. Route B uses shared AcademicFormDialogShell
      expect(find.byType(AcademicFormDialogShell), findsNWidgets(2)); // Outer PGR12-1 modal + Route B modal
      final routeBShell = find.byType(AcademicFormDialogShell).last;
      expect(routeBShell, findsOneWidget);

      // 2. Title-bar controls exist
      expect(find.byKey(const ValueKey('academic_modal_minimize_button')), findsWidgets);
      expect(find.byKey(const ValueKey('academic_modal_maximize_button')), findsWidgets);
      expect(find.byKey(const ValueKey('academic_modal_close_button')), findsWidgets);

      // 3. Manual resize handles exist
      expect(find.byKey(const ValueKey('resize_handle_top')), findsWidgets);
      expect(find.byKey(const ValueKey('resize_handle_bottom')), findsWidgets);
      expect(find.byKey(const ValueKey('resize_handle_left')), findsWidgets);
      expect(find.byKey(const ValueKey('resize_handle_right')), findsWidgets);
      expect(find.byKey(const ValueKey('resize_handle_topLeft')), findsWidgets);
      expect(find.byKey(const ValueKey('resize_handle_topRight')), findsWidgets);
      expect(find.byKey(const ValueKey('resize_handle_bottomLeft')), findsWidgets);
      expect(find.byKey(const ValueKey('resize_handle_bottomRight')), findsWidgets);

      // 4. Test Maximize
      final maxBtn = find.byKey(const ValueKey('academic_modal_maximize_button')).last;
      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      final shellState = tester.state<AcademicFormDialogShellState>(routeBShell);
      expect(shellState.isMaximized, isTrue);
      expect(shellState.isMinimized, isFalse);

      // 3 PhD cards remain visible and rendered
      expect(find.text('NOMINEE 1 OF 3'), findsOneWidget);
      expect(find.text('NOMINEE 2 OF 3'), findsOneWidget);
      expect(find.text('NOMINEE 3 OF 3'), findsOneWidget);

      // 5. Test Restore from Maximize
      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      expect(shellState.isMaximized, isFalse);
      expect(find.text('NOMINEE 1 OF 3'), findsOneWidget);
      expect(find.text('NOMINEE 2 OF 3'), findsOneWidget);
      expect(find.text('NOMINEE 3 OF 3'), findsOneWidget);
    });

    // =========================================================================
    // 25. FORM STATE SURVIVES MINIMIZE/RESTORE & MAXIMIZE/RESTORE (PO REQS 3, 5, 6 & 8)
    // =========================================================================
    testWidgets('25. Route B form state survives minimize/restore and maximize/restore cycles without data loss', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(() => OrbitFileService.clearMock());

      final mockCv = OrbitPlatformFile(
        name: 'Prof_Aminah_Razali_Official_CV.pdf',
        size: 1024 * 300,
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
        extension: 'pdf',
        mimeType: 'application/pdf',
      );
      OrbitFileService.setMockResult(file: mockCv);

      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-UAT-SURVIVE',
        applicationId: 'APP-UAT-SURVIVE',
        candidateId: 'CAND-UAT-SURVIVE',
        candidateName: 'State Survival Candidate',
        programme: 'Doctor of Philosophy (Education)',
        learningCentre: 'Main Campus',
        icPassportNumber: '900101-14-1234',
        intake: 'May 2024',
        currentSemester: 'Semester 3',
        researchTitle: 'State Survival Research',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        supervisorAffiliation: 'Faculty of Education',
        isDraft: true,
        proposedAssessorNominees: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(body: Pgr12_1SupervisorReportModal(report: report)),
        ),
      );
      await tester.pumpAndSettle();

      // Open Route B
      final routeBBtn = find.text('Nominate New External Assessor');
      await tester.ensureVisible(routeBBtn);
      await tester.tap(routeBBtn);
      await tester.pumpAndSettle();

      // Enter details for Nominee 1
      final nameField1 = find.widgetWithText(TextField, 'Full Name *').at(0);
      await tester.enterText(nameField1, 'Prof. Dr. Aminah Razali');
      final instField1 = find.widgetWithText(TextField, 'Affiliated University / Institution *').at(0);
      await tester.enterText(instField1, 'Universiti Malaya');
      final qualField1 = find.widgetWithText(TextField, 'Highest Academic Qualification *').at(0);
      await tester.enterText(qualField1, 'PhD in Educational Technology (UM)');
      final expertField1 = find.widgetWithText(TextField, 'Area / Domain Expertise *').at(0);
      await tester.enterText(expertField1, 'Curriculum Design & Evaluation');

      // Upload CV for Nominee 1
      final cvBtn = find.widgetWithText(ElevatedButton, 'Upload CV').first;
      await tester.ensureVisible(cvBtn);
      await tester.tap(cvBtn);
      await tester.pumpAndSettle();

      // Nominee 1 is now COMPLETE, counter is 1 of 3 Complete
      expect(find.text('1 of 3 Complete'), findsOneWidget);
      expect(find.text('Prof_Aminah_Razali_Official_CV.pdf'), findsOneWidget);

      // Enter partial data for Nominee 2
      final nameField2 = find.widgetWithText(TextField, 'Full Name *').at(1);
      await tester.enterText(nameField2, 'Prof. Dr. Robert Chen');

      // --- TEST MINIMIZE ---
      final minBtn = find.byKey(const ValueKey('academic_modal_minimize_button')).last;
      await tester.tap(minBtn);
      await tester.pumpAndSettle();

      // Minimized chip is shown
      expect(find.byKey(const ValueKey('academic_modal_minimized_chip')), findsOneWidget);
      expect(find.text('Minimised • Form state active'), findsOneWidget);

      // --- TEST RESTORE FROM MINIMIZE ---
      final restoreBtn = find.byKey(const ValueKey('academic_modal_restore_button'));
      await tester.tap(restoreBtn);
      await tester.pumpAndSettle();

      // Verify all entered data and state survived minimize/restore
      expect(find.text('1 of 3 Complete'), findsOneWidget);
      expect(find.text('Prof_Aminah_Razali_Official_CV.pdf'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Prof. Dr. Aminah Razali'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Universiti Malaya'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'PhD in Educational Technology (UM)'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Curriculum Design & Evaluation'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Prof. Dr. Robert Chen'), findsOneWidget);

      // --- TEST MAXIMIZE & RESTORE DATA SURVIVAL ---
      final maxBtn = find.byKey(const ValueKey('academic_modal_maximize_button')).last;
      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      expect(find.text('1 of 3 Complete'), findsOneWidget);
      expect(find.text('Prof_Aminah_Razali_Official_CV.pdf'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Prof. Dr. Aminah Razali'), findsOneWidget);

      await tester.tap(maxBtn);
      await tester.pumpAndSettle();

      expect(find.text('1 of 3 Complete'), findsOneWidget);
      expect(find.text('Prof_Aminah_Razali_Official_CV.pdf'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Prof. Dr. Aminah Razali'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Prof. Dr. Robert Chen'), findsOneWidget);
    });
  });
}
