import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  group('ApplicationsViewModel Unit Tests (ORB-UI-M02)', () {
    late ApplicationsViewModel viewModel;

    setUp(() {
      SharedStorageService.clear();
      viewModel = ApplicationsViewModel();
    });

    test('Initializes with 15 mock applications spanning 5 faculties', () {
      expect(viewModel.applications.length, equals(15));
      expect(viewModel.filteredApplications.length, equals(14));
      expect(viewModel.selectedCase, isNull);
    });

    test('Calculates summary metric counters accurately', () {
      expect(viewModel.activeApplicationsCount, equals(14));
      expect(viewModel.oumgcActionRequiredCount, equals(5));
      expect(viewModel.waitingExternalFacultyCount, equals(4));
      expect(viewModel.blockedIncompleteCount, equals(2));
      expect(viewModel.readyForPgcCount, equals(4));
    });

    test('Filters by application tabs correctly', () {
      // 1. All
      viewModel.setActiveTab('all');
      expect(viewModel.filteredApplications.length, equals(14));

      // 2. Supervisor Nomination / Change (PGR01 / PGR02)
      viewModel.setActiveTab('pgr01_pgr02');
      expect(
        viewModel.filteredApplications.every(
          (a) =>
              a.applicationType == ApplicationType.pgr01Nomination ||
              a.applicationType == ApplicationType.pgr02Change,
        ),
        isTrue,
      );
      expect(viewModel.filteredApplications.length, equals(6));

      // 3. Proposal Defence (PGR12-1)
      viewModel.setActiveTab('pgr12_1');
      expect(
        viewModel.filteredApplications.every(
          (a) => a.applicationType == ApplicationType.pgr12_1ProposalDefence,
        ),
        isTrue,
      );
      expect(viewModel.filteredApplications.length, equals(5));

      // 4. Viva Voce (PGR12-2)
      viewModel.setActiveTab('pgr12_2');
      expect(
        viewModel.filteredApplications.every(
          (a) => a.applicationType == ApplicationType.pgr12_2VivaVoce,
        ),
        isTrue,
      );
      expect(viewModel.filteredApplications.length, equals(3));

      // 5. Returned / Incomplete
      viewModel.setActiveTab('returned_incomplete');
      expect(
        viewModel.filteredApplications.every(
          (a) =>
              a.stage == ApplicationStage.returnedForAction ||
              a.stage == ApplicationStage.blockedAdditionalInfo ||
              a.isReturnedResubmission,
        ),
        isTrue,
      );
      expect(viewModel.filteredApplications.length, equals(2));

      // 6. Ready for PGC
      viewModel.setActiveTab('ready_for_pgc');
      expect(
        viewModel.filteredApplications.every(
          (a) => a.stage == ApplicationStage.readyForPgc,
        ),
        isTrue,
      );
      expect(viewModel.filteredApplications.length, equals(4));
    });

    test('Filters by quick filter chips correctly', () {
      // Action Required
      viewModel.setActiveQuickFilter('Action Required');
      expect(
        viewModel.filteredApplications.every(
          (a) =>
              a.waitingWith == WaitingWithParty.oumgc ||
              a.readiness == ReadinessStatus.actionRequired,
        ),
        isTrue,
      );

      // Blocked
      viewModel.setActiveQuickFilter('Blocked');
      expect(
        viewModel.filteredApplications.every(
          (a) =>
              a.stage == ApplicationStage.blockedAdditionalInfo ||
              a.stage == ApplicationStage.returnedForAction ||
              a.readiness == ReadinessStatus.blocked,
        ),
        isTrue,
      );

      // Unassigned
      viewModel.setActiveQuickFilter('Unassigned');
      expect(
        viewModel.filteredApplications.every((a) => a.ownership.isUnassigned),
        isTrue,
      );
    });

    test('Searches by candidate name, candidate ID, and ORBIT Case Ref', () {
      // By Candidate Name
      viewModel.setSearchQuery('Ahmad Razak');
      expect(viewModel.filteredApplications.length, equals(1));
      expect(viewModel.filteredApplications.first.candidateName, equals('Ahmad Razak Bin Ismail'));

      // By Candidate ID
      viewModel.setSearchQuery('CGS-2023-8819');
      expect(viewModel.filteredApplications.length, equals(1));

      // By ORBIT Case Ref
      viewModel.setSearchQuery('ORB-PGR12-2026-088');
      expect(viewModel.filteredApplications.length, equals(1));
      expect(viewModel.filteredApplications.first.candidateName, equals('Siti Sarah Binti Mansor'));

      // Clear search
      viewModel.setSearchQuery('');
      expect(viewModel.filteredApplications.length, equals(14));
    });

    test('TitleControlData enforces 16-word limit calculation (DEC-403)', () {
      const compliantTitle = 'A Framework for Assessing Cloud Architecture in Open and Distance Learning';
      const controlCompliant = TitleControlData(
        approvedTitle: compliantTitle,
        proposedTitle: compliantTitle,
      );
      expect(controlCompliant.wordCount, equals(11));
      expect(controlCompliant.isWithinLimit, isTrue);

      const excessTitle = 'A Comprehensive Study of Multi-Cloud Architecture Frameworks and Their Operational Financial Efficiency Impact on Open and Distance Learning Institutions in Southeast Asia';
      const controlExcess = TitleControlData(
        approvedTitle: compliantTitle,
        proposedTitle: excessTitle,
      );
      expect(controlExcess.wordCount, greaterThan(16));
      expect(controlExcess.isWithinLimit, isFalse);
    });

    test('Continuous autosave updates proposed title and maintains lastSavedAt (DEC-403)', () {
      const caseId = 'APP-2026-0101';
      const newTitle = 'New Amended Research Title With Under 16 Counted Words';

      viewModel.updateProposedTitle(caseId, newTitle);

      final updated = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(updated.titleControl.proposedTitle, equals(newTitle));
      expect(updated.titleControl.isWithinLimit, isTrue);
      expect(updated.isAutosaved, isTrue);
      expect(updated.lastSavedAt, isNotNull);
    });

    test('Updates verification checklist checkpoints and maintains audit state', () {
      const caseId = 'APP-2026-0104'; // Starts with 4 completed items
      final initialCase = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(initialCase.verification.completedCount, equals(4));

      final firstIncompleteItem = initialCase.verification.items.firstWhere((i) => !i.isCompleted);
      viewModel.toggleChecklistItem(caseId, firstIncompleteItem.id, true);
      viewModel.updateVerificationNotes(caseId, 'Updated external assessor CV received and vetted.');

      final updatedCase = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(updatedCase.verification.completedCount, equals(5));
      expect(updatedCase.verification.verificationNotes, contains('Updated external assessor CV'));
      expect(updatedCase.isAutosaved, isTrue);
    });

    test('Formal Action: verifyAndMarkReadyForPgc stages case and updates audit timeline', () {
      const caseId = 'APP-2026-0102';
      final app = viewModel.applications.firstWhere((a) => a.id == caseId);
      for (final item in app.verification.items) {
        viewModel.toggleChecklistItem(caseId, item.id, true);
      }
      viewModel.verifyAndMarkReadyForPgc(caseId, pgcCycle: 'PGC Cycle 10/2026');

      final updated = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(updated.stage, equals(ApplicationStage.readyForPgc));
      expect(updated.readiness, equals(ReadinessStatus.readyForPgc));
      expect(updated.targetPgcCycle, equals('PGC Cycle 10/2026'));
      expect(updated.committeePaperStatus, equals('Ready for Committee Paper'));
      expect(updated.waitingWith, equals(WaitingWithParty.pgcCommittee));
      expect(updated.timeline.last.title, contains('Verified & Marked Ready for PGC'));
    });

    test('Formal Action: returnForAction updates stage to returned and creates timeline entry', () {
      const caseId = 'APP-2026-0101';
      viewModel.returnForAction(
        caseId,
        reason: 'Missing signed supervisory acceptance endorsement from Co-Supervisor.',
        responsibleParty: 'Candidate',
      );

      final updated = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(updated.stage, equals(ApplicationStage.returnedForAction));
      expect(updated.readiness, equals(ReadinessStatus.blocked));
      expect(updated.waitingWith, equals(WaitingWithParty.candidate));
      expect(updated.blockerReason, contains('Missing signed supervisory acceptance'));
      expect(updated.timeline.last.title, contains('Application Returned for Action'));
    });

    test('Formal Action: markBlocked flags blocker reason and logs timeline event', () {
      const caseId = 'APP-2026-0101';
      viewModel.markBlocked(
        caseId,
        blockerReason: 'External Assessor nomination pending MQA equivalence letter.',
        responsibleParty: 'Main Supervisor',
      );

      final updated = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(updated.stage, equals(ApplicationStage.blockedAdditionalInfo));
      expect(updated.readiness, equals(ReadinessStatus.blocked));
      expect(updated.waitingWith, equals(WaitingWithParty.supervisor));
      expect(updated.timeline.last.title, contains('Application Blocked'));
    });

    test('Formal Action: sendFollowUpReminder adds message to communication thread', () {
      const caseId = 'APP-2026-0104';
      final initialCommCount = viewModel.applications.firstWhere((a) => a.id == caseId).communications.length;

      viewModel.sendFollowUpReminder(
        caseId,
        recipient: 'Main Supervisor',
        message: 'Please expedite the submission of Dr Tan Assessor CV.',
      );

      final updated = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(updated.communications.length, equals(initialCommCount + 1));
      expect(updated.communications.last.body, contains('Please expedite'));
      expect(updated.communications.last.isAutomaticReminder, isFalse);
    });

    test('Reassigns case ownership using 4-tier model (DEC-403)', () {
      const caseId = 'APP-2026-0110'; // Unassigned case
      final initial = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(initial.ownership.isUnassigned, isTrue);

      viewModel.reassignCase(
        caseId,
        primaryOwner: 'Prototype Staff A',
        backupOwner: 'Prototype Staff B',
        reason: 'Assigned during daily intake triage.',
      );

      final updated = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(updated.ownership.primaryOwner, equals('Prototype Staff A'));
      expect(updated.ownership.backupOwner, equals('Prototype Staff B'));
      expect(updated.ownership.isUnassigned, isFalse);
      expect(updated.timeline.last.title, contains('Ownership Reassigned'));
    });

    test('Preserves historical supervision for PGR02 without overwrite', () {
      final pgr02Case = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0102');
      expect(pgr02Case.previousSupervisors.length, equals(1));
      expect(pgr02Case.previousSupervisors.first.name, equals('Assoc. Prof. Dr. Richard Goh'));
      expect(pgr02Case.supervisors.first.name, equals('Prof. Dr. Zainal Abidin'));
      expect(pgr02Case.changeReason, contains('retiring on 31 October 2026'));
    });

    test('Conflict Routing identifies Main Supervisor who is Programme Director and routes to Dean', () {
      final conflictCase = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0108');
      expect(conflictCase.hasConflictRouting, isTrue);
      expect(conflictCase.conflictRoutingExplanation, contains('Programme Director'));
      expect(conflictCase.waitingWith, equals(WaitingWithParty.facultyDean));
    });

    // -------------------------------------------------------------------------
    // Final Business Rule & State Integrity Tests
    // -------------------------------------------------------------------------
    test('State Integrity: Single Authoritative State prevents Ready for PGC with incomplete mandatory item', () {
      const readyCaseId = 'APP-2026-0101'; // Initially Ready for PGC with 8/8
      final initialCase = viewModel.applications.firstWhere((a) => a.id == readyCaseId);
      expect(initialCase.stage, equals(ApplicationStage.readyForPgc));
      expect(initialCase.verification.isMandatoryComplete, isTrue);

      // Uncheck a mandatory checkpoint
      final mandatoryItem = initialCase.verification.items.firstWhere((i) => i.isGating);
      viewModel.toggleChecklistItem(readyCaseId, mandatoryItem.id, false);

      final updatedCase = viewModel.applications.firstWhere((a) => a.id == readyCaseId);
      expect(updatedCase.verification.isMandatoryComplete, isFalse);
      // Automatically demoted to OUMGC Verification / Action Required
      expect(updatedCase.stage, equals(ApplicationStage.oumgcVerification));
      expect(updatedCase.readiness, equals(ReadinessStatus.actionRequired));
      expect(updatedCase.waitingWith, equals(WaitingWithParty.oumgc));
    });

    test('State Integrity: Checkpoint completion count reflects exact checklist items in Case 2 and 4', () {
      // Case 2 (David Tan PGR02): 5/8 completed, COI incomplete
      final case2 = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0102');
      expect(case2.verification.completedCount, equals(5));
      expect(case2.verification.totalCount, equals(8));
      expect(case2.verification.isItemCompleted('pgr02_coi'), isFalse);
      expect(case2.readiness, equals(ReadinessStatus.actionRequired));

      // Case 4 (Grace Wong PGR12-1): 4/8 completed, Assessor CV incomplete
      final case4 = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0104');
      expect(case4.verification.completedCount, equals(4));
      expect(case4.verification.totalCount, equals(8));
      expect(case4.verification.isItemCompleted('pgr12_1_assessor_cv'), isFalse);
      expect(case4.readiness, equals(ReadinessStatus.blocked));
      expect(case4.blockerReason, contains('Missing signed External Assessor CV'));
      expect(case4.blockerResponsibleParty, equals('Main Supervisor'));
      expect(case4.blockerReason, isNot(contains('MQA subject-matter accreditation statement')));
    });

    test('Stage Invariant: isSupervisorEndorsementAllowed defines strict editable vs locked gates', () {
      // Canonical Editable stages for Supervisor Form: ONLY draft, returnedForAction, returnedForAmendment
      expect(ApplicationsViewModel.isSupervisorEditable(ApplicationStage.draft), isTrue);
      expect(ApplicationsViewModel.isSupervisorEditable(ApplicationStage.returnedForAction), isTrue);
      expect(ApplicationsViewModel.isSupervisorEditable(ApplicationStage.returnedForAmendment), isTrue);
      expect(ApplicationsViewModel.isSupervisorEditable(ApplicationStage.submitted), isFalse);
      expect(ApplicationsViewModel.isSupervisorEditable(ApplicationStage.supervisorVerification), isFalse);
      expect(ApplicationsViewModel.isSupervisorEditable(ApplicationStage.blockedAdditionalInfo), isFalse);

      // Endorsement allowed: draft, returnedForAction, returnedForAmendment, and supervisorVerification (demonstrable Wave 1 upstream alias)
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.draft), isTrue);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.returnedForAction), isTrue);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.returnedForAmendment), isTrue);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.supervisorVerification), isTrue);

      // Non-actionable / mutation permission removed:
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.submitted), isFalse);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.blockedAdditionalInfo), isFalse);

      // Strictly Locked governance stages for Supervisor:
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.facultyReview), isFalse);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.oumgcVerification), isFalse);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.readyForPgc), isFalse);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.submittedToPgc), isFalse);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.approved), isFalse);
      expect(ApplicationsViewModel.isSupervisorEndorsementAllowed(ApplicationStage.rejected), isFalse);
    });

    test('Stage Protection: Siti Sarah (Ready for PGC) strictly rejects Supervisor endorsement and backward regression', () {
      final initialSitiSarah = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0103');
      expect(initialSitiSarah.stage, equals(ApplicationStage.readyForPgc));
      expect(initialSitiSarah.readiness, equals(ReadinessStatus.readyForPgc));
      expect(initialSitiSarah.waitingWith, equals(WaitingWithParty.pgcCommittee));
      final initialTimelineLength = initialSitiSarah.timeline.length;

      // Attempt supervisor endorsement on locked Ready for PGC case
      viewModel.supervisorEndorsePgr12_1(
        applicationId: 'APP-2026-0103',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
      );

      final updatedSitiSarah = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0103');
      // Invariant: MUST NOT regress to Faculty Review or change state
      expect(updatedSitiSarah.stage, equals(ApplicationStage.readyForPgc));
      expect(updatedSitiSarah.readiness, equals(ReadinessStatus.readyForPgc));
      expect(updatedSitiSarah.waitingWith, equals(WaitingWithParty.pgcCommittee));
      expect(updatedSitiSarah.timeline.length, equals(initialTimelineLength));

      // Attempt supervisor return on locked Ready for PGC case
      viewModel.returnBySupervisor(
        'APP-2026-0103',
        supervisorName: 'Prof. Dr. Hamzah Ibrahim',
        reason: 'Attempted return',
      );

      final afterReturnAttempt = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0103');
      expect(afterReturnAttempt.stage, equals(ApplicationStage.readyForPgc));
      expect(afterReturnAttempt.timeline.length, equals(initialTimelineLength));
    });

    test('Stage Protection: Editable application permits endorsement and moves to facultyReview', () {
      const caseId = 'APP-2026-0104';
      viewModel.returnForAction(
        caseId,
        reason: 'Missing external assessor details.',
        responsibleParty: 'Supervisor',
      );
      final editableCase = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(editableCase.stage, equals(ApplicationStage.returnedForAction));

      final report = viewModel.getOrCreatePgr12_1Report(
        editableCase,
        supervisorName: 'Assoc. Prof. Dr. Faridah Yusof',
      );
      report.candidateActualWordCount = 31500;
      report.isFormattingChecklistVerifiedBySupervisor = true;
      for (final item in report.formattingChecklistItems) {
        item.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      report.normalizeChecklist();
      viewModel.saveSupervisorPgr12_1Draft(report);

      final validNominees = [
        const ExaminerNominee(
          name: 'Dr. Tan Mei Ling',
          role: 'External Assessor',
          institution: 'Universiti Malaysia Sabah (UMS)',
          designation: 'Senior Lecturer',
          qualification: 'PhD in Clinical Nursing (Monash)',
          expertise: 'Rural Health Delivery & Remote Monitoring',
          isCvAttached: true,
          cvFileName: 'CV_Dr_Tan.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          isExternal: true,
        ),
        const ExaminerNominee(
          name: 'Prof. Dr. Kenneth Tan',
          role: 'External Assessor',
          institution: 'Universiti Malaya (UM)',
          designation: 'Professor',
          qualification: 'PhD in Nursing',
          expertise: 'Clinical Protocols',
          isCvAttached: true,
          cvFileName: 'CV_Prof_Kenneth.pdf',
          coiStatus: 'COI Declaration Complete',
          isCoiCleared: true,
          isExternal: true,
        ),
      ];

      viewModel.supervisorEndorsePgr12_1(
        applicationId: caseId,
        supervisorName: 'Assoc. Prof. Dr. Faridah Yusof',
        remarks: 'CV attached and candidate readiness confirmed.',
        nominees: validNominees,
      );

      final updatedCase = viewModel.applications.firstWhere((a) => a.id == caseId);
      expect(updatedCase.stage, equals(ApplicationStage.facultyReview));
      expect(updatedCase.readiness, equals(ReadinessStatus.actionRequired));
      expect(updatedCase.waitingWith, equals(WaitingWithParty.programmeDirector));
    });

    test('Business Rule: Publication status is non-blocking conditional by default', () {
      final vivaTemplate = VerificationChecklist.createTemplate(ApplicationType.pgr12_2VivaVoce);
      final pubItem = vivaTemplate.items.firstWhere((i) => i.id == 'pgr12_2_publication');
      expect(pubItem.requirementType, equals(CheckpointRequirementType.conditional));
      expect(pubItem.isRequired, isFalse);
      expect(pubItem.isGating, isFalse);

      // Verify template text avoids unapproved Scopus Q2 mandatory rule
      expect(pubItem.description, contains('non-blocking for Viva PGC staging'));
      expect(pubItem.description, isNot(contains('1 Scopus Q2')));
    });

    test('Business Rule: Supervisory workload does not hard-code maximum 5 candidates', () {
      final pgr01Template = VerificationChecklist.createTemplate(ApplicationType.pgr01Nomination);
      final workloadItem = pgr01Template.items.firstWhere((i) => i.id == 'pgr01_workload');
      expect(workloadItem.description, contains('applicable configured institutional/programme workload threshold'));
      expect(workloadItem.description, isNot(contains('maximum 5')));
    });

    test('Business Rule: PGR02 handover uses non-mandatory "where applicable" phrasing', () {
      final pgr02Template = VerificationChecklist.createTemplate(ApplicationType.pgr02Change);
      final justItem = pgr02Template.items.firstWhere((i) => i.id == 'pgr02_justification');
      expect(justItem.description, contains('handover / transition evidence where applicable'));
      expect(justItem.description, contains('absence of outgoing supervisor statement does not block'));
    });

    test('Business Rule: Turnitin remediation replaces "filtering" wording with institutional process', () {
      final returnedVivaCase = viewModel.applications.firstWhere((a) => a.id == 'APP-2026-0111');
      expect(returnedVivaCase.blockerReason, contains('Revised thesis body / re-check required through the applicable Turnitin process'));
      expect(returnedVivaCase.blockerReason, isNot(contains('filter references')));
    });
  });
}
