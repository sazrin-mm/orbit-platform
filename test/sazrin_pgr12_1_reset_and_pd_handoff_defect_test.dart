import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/widgets/pgr12_1_submission_modal.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/widgets/supervisee_detail_drawer.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    OrbitNotificationService.instance.resetForTesting();
    MockGovernanceRepository.clearMemoryCache();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
  });

  group('Critical Defect Repair Test Suite: Sazrin PGR12-1 Reset & PD Handoff', () {
    const candidateId = 'CGS-2026-PROP';
    const candidateName = 'Sazrin bin Mohd';
    const candidateEmail = 'sazrin.mohd@oum.edu.my';
    const faculty = 'Faculty of Business and Management';
    const programme = 'Doctor of Business Administration (DBA)';
    const researchTitle = 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA';

    const zaidiSupervisor = AcademicSupervisor(
      name: 'Prof. Dr. Ahmad Zaidi',
      role: 'Main Supervisor',
      affiliation: 'Faculty of Business and Management',
      institutionName: 'Open University Malaysia',
      email: 'ahmad_zaidi@oum.edu.my',
      canonicalAcademicId: 'ACAD-AHMAD-ZAIDI',
    );

    const kennethNominee = ExaminerNominee(
      name: 'Prof. Dr. Kenneth Tan',
      role: 'External Assessor',
      institution: 'Universiti Malaya',
      designation: 'Professor',
      qualification: 'PhD in Strategic Human Resource Management & Public Governance',
      expertise: 'Public Sector Workforce Productivity',
      isCvAttached: true,
      cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
      isExternal: true,
    );

    const zabedaNominee = ExaminerNominee(
      name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      role: 'External Assessor',
      institution: 'International Islamic University Malaysia',
      designation: 'Associate Professor',
      qualification: 'PhD in Business Administration / Management',
      expertise: 'Public Sector Management, Job Performance',
      isCvAttached: true,
      cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
      isExternal: true,
    );

    void prepareSupervisorReport(ApplicationsViewModel vm, String appId) {
      final rep = vm.getOrCreatePgr12_1Report(
        vm.applications.firstWhere((a) => a.id == appId),
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
      );
      rep.candidateActualWordCount = 32500;
      rep.isFormattingChecklistVerifiedBySupervisor = true;
      rep.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';
      rep.formattingChecklistVerifiedAt = DateTime.now();
      for (final it in rep.formattingChecklistItems) {
        it.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      rep.normalizeChecklist();
      vm.saveSupervisorPgr12_1Draft(rep);
    }

    ApplicationCase submitValidPgr12_1(
      ApplicationsViewModel vm, {
      int actualWordCount = 32500,
      int resubmissionVersion = 1,
    }) {
      return vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: actualWordCount,
        resubmissionVersion: resubmissionVersion,
        documents: const [
          VersionedDocument(
            id: 'DOC-PROP-001',
            name: 'Sazrin_DBA_Proposal_Final_v1.pdf',
            version: '1.0',
            fileType: 'PDF',
            uploadedBy: 'Sazrin bin Mohd (Candidate)',
            uploadedDate: 'Today',
            sizeBytesString: '3.6 MB',
            status: DocumentStatus.verified,
          ),
        ],
      );
    }

    // -------------------------------------------------------------------------
    // TEST 1: Reset removes Ahmad Razak's attachment
    // -------------------------------------------------------------------------
    testWidgets('1. Reset removes Ahmad Razak attachment and does not substitute synthetic file', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      addTearDown(() => tester.view.resetPhysicalSize());

      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      // Ensure ProposalPayloadRepository has no stored proposal for Sazrin
      final file = ProposalPayloadRepository.getProposalFileForCandidate(candidateId);
      expect(file.bytes, isNull);
      expect(file.size, equals(0));
      expect(file.name.contains('Ahmad_Razak'), isFalse);

      // Verify submission modal initializes with null proposal file (no Ahmad Razak fallback)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr121SubmissionModal(
              viewModel: vm,
              candidateId: candidateId,
              candidateName: candidateName,
              candidateEmail: candidateEmail,
              faculty: faculty,
              programme: programme,
              researchTitle: researchTitle,
              supervisors: const [zaidiSupervisor],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Proposal_Ahmad_Razak.pdf'), findsNothing);
      expect(find.textContaining('Formatting_Checklist_Ahmad_Razak.pdf'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // TEST 2: Reset removes PGR12-1 from Sazrin Candidate 360
    // -------------------------------------------------------------------------
    testWidgets('2. Reset removes PGR12-1 from Sazrin Candidate 360 drawer', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      addTearDown(() => tester.view.resetPhysicalSize());

      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      // Verify no PGR12-1 application exists in view model
      final pgr12Apps = vm.applications.where(
        (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr12_1ProposalDefence,
      ).toList();
      expect(pgr12Apps, isEmpty);

      // Render SuperviseeDetailDrawer
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperviseeDetailDrawer(
              candidateId: candidateId,
              candidateName: candidateName,
              programme: programme,
              faculty: faculty,
              researchTitle: researchTitle,
              currentStage: 'Proposal Development Stage',
              intake: 'September 2024',
              supervisors: const [zaidiSupervisor],
              supervisorName: 'Prof. Dr. Ahmad Zaidi',
              onClose: () {},
              viewModel: vm,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // "View Form PGR12-1" should NOT appear when no PGR12-1 application exists
      expect(find.text('View Form PGR12-1'), findsNothing);
      expect(find.text('Edit Form PGR12-1'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // TEST 3: Reset leaves Prof. Ahmad Zaidi's PGR12-1 queue at 0 cases
    // -------------------------------------------------------------------------
    test('3. Reset leaves Prof. Ahmad Zaidi PGR12-1 queue at 0 cases', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      // Supervisor pending verification queue must be 0 for Sazrin PGR12-1
      final supervisorQueue = vm.applications.where((a) =>
          a.supervisors.any((s) => s.name.contains('Zaidi')) &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
          a.stage == ApplicationStage.supervisorVerification).toList();

      expect(supervisorQueue, isEmpty);

      final sazrinApps = vm.applications.where((a) =>
          a.candidateId == candidateId &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence).toList();
      expect(sazrinApps, isEmpty);
    });

    // -------------------------------------------------------------------------
    // TEST 4: Candidate submission preserves the selected proposal file
    // -------------------------------------------------------------------------
    test('4. Candidate submission preserves the selected proposal file', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final selectedFile = OrbitPlatformFile(
        name: 'Sazrin_DBA_Proposal_Final_v1.pdf',
        size: 3600000,
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
        extension: 'pdf',
      );

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: candidateId,
        file: selectedFile,
      );

      final submitted = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 32500,
        documents: [
          VersionedDocument(
            id: 'DOC-PROP-001',
            name: selectedFile.name,
            version: 'v1.0',
            fileType: 'PDF',
            uploadedBy: '$candidateName (Candidate)',
            uploadedDate: 'Today',
            sizeBytesString: '3.6 MB',
            status: DocumentStatus.verified,
          ),
        ],
      );

      expect(submitted.documents.first.name, equals('Sazrin_DBA_Proposal_Final_v1.pdf'));
      final storedFile = ProposalPayloadRepository.getProposalFileForCandidate(
        candidateId,
        applicationId: submitted.id,
      );
      expect(storedFile.name, equals('Sazrin_DBA_Proposal_Final_v1.pdf'));
    });

    // -------------------------------------------------------------------------
    // TEST 5: Supervisor endorsement creates exactly one Dr Nusrah pending notification
    // -------------------------------------------------------------------------
    test('5. Supervisor endorsement creates exactly one Dr Nusrah pending notification', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = submitValidPgr12_1(vm);

      prepareSupervisorReport(vm, app.id);

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kennethNominee, zabedaNominee],
      );

      final pdNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      expect(pdNotifs.length, equals(1));

      final n = pdNotifs.first;
      expect(n.title, equals('PGR12-1 Supervisor Verification Submitted — Programme Director Review Required'));
      expect(n.message, contains('Sazrin bin Mohd'));
      expect(n.message, contains('CGS-2026-PROP'));
      expect(n.message, contains('APP-2026-SAZRIN-PGR12-1'));
      expect(n.message, contains('Prof. Dr. Ahmad Zaidi'));
    });

    // -------------------------------------------------------------------------
    // TEST 6: Dr Nusrah's Pending My Decision count becomes 1
    // -------------------------------------------------------------------------
    test('6. Dr Nusrah Pending My Decision count becomes 1', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = submitValidPgr12_1(vm);

      prepareSupervisorReport(vm, app.id);

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kennethNominee, zabedaNominee],
      );

      final pendingActions = vm.getPendingPdActions(
        const ['Doctor of Business Administration (DBA)'],
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );

      expect(pendingActions.length, equals(1));
      expect(pendingActions.first.id, equals('APP-2026-SAZRIN-PGR12-1'));
      expect(pendingActions.first.candidateName, equals('Sazrin bin Mohd'));
    });

    // -------------------------------------------------------------------------
    // TEST 7: Supervisor endorsement does not directly create an OUMGC case
    // -------------------------------------------------------------------------
    test('7. Supervisor endorsement does not directly create an OUMGC case', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = submitValidPgr12_1(vm);

      prepareSupervisorReport(vm, app.id);

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kennethNominee, zabedaNominee],
      );

      final endorsedApp = vm.applications.firstWhere((a) => a.id == app.id);
      expect(endorsedApp.stage, equals(ApplicationStage.facultyReview));
      expect(endorsedApp.stage != ApplicationStage.oumgcVerification, isTrue);
      expect(endorsedApp.waitingWith, equals(WaitingWithParty.programmeDirector));
      expect(endorsedApp.ownership.primaryOwner, equals('Dr. Nusrah binti Samat / Programme Director'));

      // Prototype Manager must have 0 notifications at this stage
      final mgrNotifs = OrbitNotificationService.instance.getNotifications('manager');
      expect(mgrNotifs.any((n) => n.title.contains('OUMGC Verification Required')), isFalse);
    });

    // -------------------------------------------------------------------------
    // TEST 8: PD approval creates one OUMGC handoff
    // -------------------------------------------------------------------------
    test('8. PD approval creates one OUMGC handoff and notifies Prototype Manager', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = submitValidPgr12_1(vm);

      prepareSupervisorReport(vm, app.id);

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kennethNominee, zabedaNominee],
      );

      final success = vm.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'Certified academic readiness and approved external assessor nominations.',
      );

      expect(success, isTrue);

      final oumgcApp = vm.applications.firstWhere((a) => a.id == app.id);
      expect(oumgcApp.stage, equals(ApplicationStage.oumgcVerification));
      expect(oumgcApp.waitingWith, equals(WaitingWithParty.oumgc));
      expect(oumgcApp.ownership.primaryOwner, equals('Prototype Manager / OUMGC'));

      final mgrNotifs = OrbitNotificationService.instance.getNotifications('manager');
      expect(mgrNotifs.length, equals(1));
      expect(mgrNotifs.first.title, contains('OUMGC Verification Required'));
    });

    // -------------------------------------------------------------------------
    // TEST 9: PD rejection returns the case to the candidate
    // -------------------------------------------------------------------------
    test('9. PD rejection requires non-empty reason and returns case to candidate without OUMGC routing', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = submitValidPgr12_1(vm);

      prepareSupervisorReport(vm, app.id);

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kennethNominee, zabedaNominee],
      );

      // Rejection with empty reason must throw ArgumentError
      expect(
        () => vm.rejectByProgrammeDirector(
          app.id,
          endorserName: 'Dr. Nusrah binti Samat',
          academicId: 'ACAD-NUSRAH-SAMAT',
          reason: '   ',
        ),
        throwsArgumentError,
      );

      // Rejection with valid reason
      vm.rejectByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        reason: 'Please expand Chapter 2 conceptual framework on public sector employee performance.',
      );

      final returnedApp = vm.applications.firstWhere((a) => a.id == app.id);
      expect(returnedApp.stage, equals(ApplicationStage.returnedForAction));
      expect(returnedApp.waitingWith, equals(WaitingWithParty.candidate));
      expect(returnedApp.blockerReason, contains('conceptual framework'));

      // Never sent to OUMGC
      final mgrNotifs = OrbitNotificationService.instance.getNotifications('manager');
      expect(mgrNotifs, isEmpty);

      // Candidate is notified
      final candNotifs = OrbitNotificationService.instance.getNotifications(candidateId);
      expect(candNotifs.any((n) => n.title.contains('Returned for Action')), isTrue);
    });

    // -------------------------------------------------------------------------
    // TEST 10: Candidate reapplication creates a linked revision without duplicating the original
    // -------------------------------------------------------------------------
    test('10. Candidate reapplication creates a linked revision preserving history', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = submitValidPgr12_1(vm);

      prepareSupervisorReport(vm, app.id);

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kennethNominee, zabedaNominee],
      );

      vm.rejectByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        reason: 'Revise research methodology section.',
      );

      // Reapplication: candidate submits Revision 2
      final rev2App = submitValidPgr12_1(
        vm,
        actualWordCount: 33000,
        resubmissionVersion: 2,
      );

      expect(rev2App.resubmissionVersion, equals(2));
      expect(rev2App.isReturnedResubmission, isTrue);
      expect(rev2App.stage, equals(ApplicationStage.supervisorVerification));

      // Revision 1 remains preserved in history as returnedForAction
      final rev1App = vm.applications.firstWhere((a) => a.id == app.id);
      expect(rev1App.resubmissionVersion, equals(1));
      expect(rev1App.stage, equals(ApplicationStage.returnedForAction));

      // There must be exactly one active in-flight revision awaiting verification
      final activeApps = vm.applications.where((a) =>
          a.candidateId == candidateId &&
          a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
          a.stage == ApplicationStage.supervisorVerification).toList();
      expect(activeApps.length, equals(1));
    });
  });
}
