import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/assessor_appointment_service.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/config/institution_config.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/candidate/views/candidate_portal_view.dart';
import 'package:orbit_platform/features/governance/data/mock_governance_repository.dart';
import 'package:orbit_platform/features/supervision/models/academic_profile_models.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    OrbitNotificationService.instance.resetForTesting();
    MockGovernanceRepository.clearMemoryCache();
    AssessorAppointmentService.clearOutboundEmails();
    AcademicProfileRepository.resetForTesting();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
  });

  void verifySupervisorChecklist(Pgr12_1SupervisorReport rep, ApplicationsViewModel vm) {
    rep.isFormattingChecklistVerifiedBySupervisor = true;
    rep.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';
    rep.formattingChecklistVerifiedAt = DateTime.now();
    for (final it in rep.formattingChecklistItems) {
      it.supervisorStatus = SupervisorItemVerificationStatus.verified;
    }
    rep.normalizeChecklist();
    vm.saveSupervisorPgr12_1Draft(rep);
  }

  group('Sazrin bin Mohd PGR12-1 Full Lifecycle Rebuild Test Suite', () {
    const candidateId = 'CGS-2026-PROP';
    const candidateName = 'Sazrin bin Mohd';
    const candidateEmail = 'sazrin.mohd@oum.edu.my';
    const faculty = 'Faculty of Business and Management';
    const programme = 'Doctor of Business Administration (DBA)';
    const researchTitle = 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA';
    const authenticPdfName = 'Proposal for PD_Sazrin Bin Mohd.pdf';
    const authenticPdfSize = '1.29 MB';

    const zaidiSupervisor = AcademicSupervisor(
      name: 'Prof. Dr. Ahmad Zaidi',
      role: 'Main Supervisor',
      affiliation: 'Faculty of Business & Management',
      institutionName: 'Open University Malaysia',
      email: 'ahmad_zaidi@oum.edu.my',
      canonicalAcademicId: 'ACAD-AHMAD-ZAIDI',
    );

    // -------------------------------------------------------------------------
    // TEST 1: Clean Sazrin reset
    // -------------------------------------------------------------------------
    test('1. Clean Sazrin reset: Purges PGR12-1 simulation data while preserving PGR01 and profile', () {
      final vm = ApplicationsViewModel();

      // Trigger authoritative reset
      vm.resetSazrinPgr12_1Simulation();

      // 1. Candidate stage: Proposal Development (no submitted PGR12-1 active application)
      final pgr12Apps = vm.applications.where(
        (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr12_1ProposalDefence,
      ).toList();
      expect(pgr12Apps, isEmpty, reason: 'PGR12-1 applications must be empty after reset');

      // 2. Completed PGR01 supervisor appointment is preserved
      final pgr01Apps = vm.applications.where(
        (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr01Nomination,
      ).toList();
      expect(pgr01Apps.length, equals(1), reason: 'PGR01 supervisor appointment must be preserved');
      expect(pgr01Apps.first.id, equals('APP-2026-SAZRIN-PGR01'));
      expect(pgr01Apps.first.supervisors.first.name, equals('Prof. Dr. Ahmad Zaidi'));

      // 3. No PGR12-1 notifications across Sazrin, Prof. Ahmad Zaidi, Dr. Nusrah, or Prototype Manager
      final sazrinNotifs = OrbitNotificationService.instance.getNotifications(candidateId);
      final zaidiNotifs = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI');
      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      final mgrNotifs = OrbitNotificationService.instance.getNotifications('manager');

      expect(sazrinNotifs.any((n) => n.title.contains('PGR12-1')), isFalse);
      expect(zaidiNotifs.any((n) => n.title.contains('PGR12-1')), isFalse);
      expect(nusrahNotifs.any((n) => n.title.contains('PGR12-1')), isFalse);
      expect(mgrNotifs.any((n) => n.title.contains('PGR12-1')), isFalse);

      // 4. Initial candidate draft state is cleared
      expect(vm.getCandidateDraftWordCount(candidateId, ApplicationType.pgr12_1ProposalDefence), isNull);
    });

    // -------------------------------------------------------------------------
    // TEST 2: Candidate PGR12-1 submission
    // -------------------------------------------------------------------------
    test('2. Candidate PGR12-1 submission: Creates exactly one active case awaiting supervisor verification', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final checklist = vm.getProposalChecklist(candidateId).map((item) {
        return item.copyWith(isCandidateCompliant: true);
      }).toList();

      final submittedApp = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
        proposalChecklist: checklist,
        documents: [
          VersionedDocument(
            id: 'DOC-PROP-SAZRIN-001',
            name: authenticPdfName,
            version: 'v1.0',
            fileType: 'PDF',
            uploadedBy: '$candidateName (Candidate)',
            uploadedDate: 'Today',
            sizeBytesString: authenticPdfSize,
            status: DocumentStatus.verified,
          ),
          VersionedDocument(
            id: 'DOC-CHK-SAZRIN-001',
            name: 'Proposal_Formatting_Checklist.pdf',
            version: 'v1.0',
            fileType: 'PDF',
            uploadedBy: '$candidateName (Candidate)',
            uploadedDate: 'Today',
            sizeBytesString: '540 KB',
            status: DocumentStatus.verified,
          ),
        ],
      );

      // Assert exactly one active PGR12-1 application exists
      final activeApps = vm.applications.where(
        (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr12_1ProposalDefence,
      ).toList();
      expect(activeApps.length, equals(1));
      expect(submittedApp.stage, equals(ApplicationStage.supervisorVerification));
      expect(submittedApp.waitingWith, equals(WaitingWithParty.supervisor));
      expect(submittedApp.actualWordCount, equals(32500));
    });

    // -------------------------------------------------------------------------
    // TEST 3: Authentic proposal upload
    // -------------------------------------------------------------------------
    test('3. Authentic proposal upload: Preserves authentic proposal filename and payload', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final submittedApp = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
        documents: [
          VersionedDocument(
            id: 'DOC-PROP-SAZRIN-001',
            name: authenticPdfName,
            version: 'v1.0',
            fileType: 'PDF',
            uploadedBy: '$candidateName (Candidate)',
            uploadedDate: 'Today',
            sizeBytesString: authenticPdfSize,
            status: DocumentStatus.verified,
          ),
        ],
      );

      final propDoc = submittedApp.documents.firstWhere((d) => d.name.contains('Proposal'));
      expect(propDoc.name, equals(authenticPdfName));
      expect(propDoc.sizeBytesString, equals(authenticPdfSize));

      // Authentic physical payload fixture validation
      final sazrinFixtureFile = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      if (sazrinFixtureFile.existsSync()) {
        final pdfBytes = sazrinFixtureFile.readAsBytesSync();
        expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytes, 'SAZRIN BIN MOHD'), isTrue);
        expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytes, 'CHAN WEE NEE'), isFalse);
      }
    });

    // -------------------------------------------------------------------------
    // TEST 4: Candidate read-only state
    // -------------------------------------------------------------------------
    testWidgets('4. Candidate read-only state: Shows awaiting verification and blocks duplicate submission', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: CandidatePortalView(
              viewModel: vm,
              candidateId: candidateId,
              candidateName: candidateName,
              candidateEmail: candidateEmail,
              faculty: faculty,
              programme: programme,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PGR12-1 submitted — awaiting supervisor verification.'), findsWidgets);
      expect(find.byKey(const ValueKey('view_submitted_pgr12_1_action_button')), findsOneWidget);
      expect(find.text('Apply for Proposal Defence (PGR12-1)'), findsNothing);

      // Attempting duplicate submission throws StateError
      expect(
        () => vm.submitPgr12_1ProposalDefence(
          candidateId: candidateId,
          candidateName: candidateName,
          candidateEmail: candidateEmail,
          faculty: faculty,
          programme: programme,
          researchTitle: researchTitle,
          supervisors: [zaidiSupervisor],
          actualWordCount: 32500,
        ),
        throwsStateError,
      );
    });

    // -------------------------------------------------------------------------
    // TEST 5: Supervisor notification routing
    // -------------------------------------------------------------------------
    test('5. Supervisor notification routing: Prof. Ahmad Zaidi notified; Dr. Nusrah & Prototype Manager not notified yet', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      final zaidiNotifs = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI');
      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      final mgrNotifs = OrbitNotificationService.instance.getNotifications('manager');

      expect(zaidiNotifs.any((n) => n.title.contains('PGR12-1 Proposal Defence Submission — Supervisor Verification Required')), isTrue);
      expect(nusrahNotifs.any((n) => n.title.contains('PGR12-1')), isFalse);
      expect(mgrNotifs.any((n) => n.title.contains('PGR12-1')), isFalse);
    });

    // -------------------------------------------------------------------------
    // TEST 6: Minimum two external assessors
    // -------------------------------------------------------------------------
    test('6. Minimum two external assessors: DBA requires at least 2 external non-OUM nominees', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      const singleNominee = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD',
        expertise: 'Strategic HRM',
        isExternal: true,
      );

      // Attempting endorsement with 1 nominee fails / is blocked
      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [singleNominee],
      );

      var updated = vm.applications.firstWhere((a) => a.id == app.id);
      expect(updated.stage, equals(ApplicationStage.supervisorVerification), reason: 'Must not advance with 1 nominee');

      // Attempting with an OUM internal affiliation fails / is blocked
      const oumNominee = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Internal OUM',
        role: 'Internal Assessor',
        institution: 'Open University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD',
        expertise: 'Management',
        isExternal: false,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [singleNominee, oumNominee],
      );

      updated = vm.applications.firstWhere((a) => a.id == app.id);
      expect(updated.stage, equals(ApplicationStage.supervisorVerification), reason: 'Must not advance with OUM nominee');
    });

    // -------------------------------------------------------------------------
    // TEST 7: Supervisor checklist completion
    // -------------------------------------------------------------------------
    test('7. Supervisor checklist completion: Enforces all 13 formatting checklist items', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      // Incomplete checklist: only 5 of 13 items verified
      report.isFormattingChecklistVerifiedBySupervisor = false;
      for (var i = 0; i < 5; i++) {
        report.formattingChecklistItems[i].supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      for (var i = 5; i < report.formattingChecklistItems.length; i++) {
        report.formattingChecklistItems[i].supervisorStatus = SupervisorItemVerificationStatus.pendingReview;
      }
      report.normalizeChecklist();
      vm.saveSupervisorPgr12_1Draft(report);

      const kenneth = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD',
        expertise: 'HRM',
        isExternal: true,
      );
      const zabeda = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD',
        expertise: 'Public Sector',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kenneth, zabeda],
      );

      var updated = vm.applications.firstWhere((a) => a.id == app.id);
      expect(updated.stage, equals(ApplicationStage.supervisorVerification), reason: 'Incomplete checklist blocks endorsement');

      // Now verify all 13 items
      verifySupervisorChecklist(report, vm);
      expect(report.verifiedChecklistCount, equals(13));
      expect(report.isFormattingChecklistVerifiedBySupervisor, isTrue);

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kenneth, zabeda],
      );

      updated = vm.applications.firstWhere((a) => a.id == app.id);
      expect(updated.stage, equals(ApplicationStage.facultyReview));
      expect(updated.waitingWith, equals(WaitingWithParty.programmeDirector));
    });

    // -------------------------------------------------------------------------
    // TEST 8: Programme Director endorsement
    // -------------------------------------------------------------------------
    test('8. Programme Director endorsement: Advances case to OUMGC verification and resolves PD notifications', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      const kenneth = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD',
        expertise: 'HRM',
        isExternal: true,
      );
      const zabeda = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD',
        expertise: 'Public Sector',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kenneth, zabeda],
      );

      // Now Dr. Nusrah endorses
      final endorsed = vm.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'Endorsed. Assessor nominations and proposal verified.',
      );
      expect(endorsed, isTrue);

      final updated = vm.applications.firstWhere((a) => a.id == app.id);
      expect(updated.stage, equals(ApplicationStage.oumgcVerification));
      expect(updated.waitingWith, equals(WaitingWithParty.oumgc));
      expect(updated.waitingWith.label, equals('OUMGC Operations'));
      expect(updated.ownership.primaryOwner, equals('Prototype Manager / OUMGC'));

      // Check Dr. Nusrah's notifications: read or cleared
      final nusrahNotifs = OrbitNotificationService.instance.getNotifications('ACAD-NUSRAH-SAMAT');
      final unreadNusrah = nusrahNotifs.where((n) => !n.isRead && n.targetEntityId == candidateId).toList();
      expect(unreadNusrah, isEmpty);
    });

    // -------------------------------------------------------------------------
    // TEST 9: OUMGC notification routing
    // -------------------------------------------------------------------------
    test('9. OUMGC notification routing: Prototype Manager receives OUMGC verification notification', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      const kenneth = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD',
        expertise: 'HRM',
        isExternal: true,
      );
      const zabeda = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD',
        expertise: 'Public Sector',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kenneth, zabeda],
      );

      vm.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'Endorsed.',
      );

      final mgrNotifs = OrbitNotificationService.instance.getNotifications('manager');
      expect(mgrNotifs.any((n) => n.title.contains('Programme Director Endorsed — OUMGC Verification Required')), isTrue);
    });

    // -------------------------------------------------------------------------
    // TEST 10: Programme Director rejection returning the case to the candidate
    // -------------------------------------------------------------------------
    test('10. Programme Director rejection: Returns case to candidate with returnedForAction stage', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      const kenneth = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD',
        expertise: 'HRM',
        isExternal: true,
      );
      const zabeda = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD',
        expertise: 'Public Sector',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kenneth, zabeda],
      );

      // Dr. Nusrah rejects with reason
      vm.rejectByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        reason: 'Proposal requires revision before Proposal Defence consideration.',
      );

      final updated = vm.applications.firstWhere((a) => a.id == app.id);
      expect(updated.stage, equals(ApplicationStage.returnedForAction));
      expect(updated.waitingWith, equals(WaitingWithParty.candidate));
      expect(updated.readiness, equals(ReadinessStatus.actionRequired));
      expect(updated.nextAction, equals('Reapply for Proposal Defence'));
      expect(updated.blockerReason, equals('Proposal requires revision before Proposal Defence consideration.'));

      // Sazrin receives notification explaining reason
      final sazrinNotifs = OrbitNotificationService.instance.getNotifications(candidateId);
      final returnNotif = sazrinNotifs.firstWhere((n) => n.title.contains('PGR12-1 Returned for Action'));
      expect(returnNotif.message.contains('Proposal requires revision before Proposal Defence consideration.'), isTrue);
    });

    // -------------------------------------------------------------------------
    // TEST 11: Mandatory rejection reason
    // -------------------------------------------------------------------------
    test('11. Mandatory rejection reason: Empty rejection reason is rejected with ArgumentError', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      expect(
        () => vm.rejectByProgrammeDirector(
          app.id,
          endorserName: 'Dr. Nusrah binti Samat',
          academicId: 'ACAD-NUSRAH-SAMAT',
          reason: '   ',
        ),
        throwsArgumentError,
      );
    });

    // -------------------------------------------------------------------------
    // TEST 12: Candidate reapplication as a new linked revision
    // -------------------------------------------------------------------------
    test('12. Candidate reapplication: Creates linked Revision 2 while original remains immutable in history', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      const kenneth = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD',
        expertise: 'HRM',
        isExternal: true,
      );
      const zabeda = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD',
        expertise: 'Public Sector',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kenneth, zabeda],
      );

      vm.rejectByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        reason: 'Proposal requires revision before Proposal Defence consideration.',
      );

      // Candidate clicks Reapply for Proposal Defence
      final rev2App = vm.createPgr12_1ResubmissionRevision(candidateId);
      expect(rev2App.id, equals('${app.id}-REV2'));
      expect(rev2App.resubmissionVersion, equals(2));
      expect(rev2App.isReturnedResubmission, isTrue);
      expect(rev2App.stage, equals(ApplicationStage.draft));

      // 2 external assessors are carried forward
      expect(rev2App.nominees.length, equals(2));
      expect(rev2App.nominees.any((n) => n.name.contains('Kenneth Tan')), isTrue);
      expect(rev2App.nominees.any((n) => n.name.contains('Zabeda')), isTrue);

      // Formatting checklist verification is reset to pendingReview
      expect(rev2App.proposalChecklist?.every((i) => i.supervisorStatus == SupervisorItemVerificationStatus.pendingReview), isTrue);

      // Original application remains immutable in history
      final orig = vm.applications.firstWhere((a) => a.id == app.id);
      expect(orig.stage, equals(ApplicationStage.returnedForAction));

      // Candidate submits Revision 2
      final submittedRev2 = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32800,
        resubmissionVersion: 2,
        applicationId: rev2App.id,
      );

      expect(submittedRev2.stage, equals(ApplicationStage.supervisorVerification));
      expect(submittedRev2.waitingWith, equals(WaitingWithParty.supervisor));

      // Prof. Ahmad Zaidi receives supervisor verification notification
      final zaidiNotifs = OrbitNotificationService.instance.getNotifications('ACAD-AHMAD-ZAIDI');
      expect(zaidiNotifs.any((n) => n.title.contains('PGR12-1 Proposal Defence Submission — Supervisor Verification Required')), isTrue);
    });

    // -------------------------------------------------------------------------
    // TEST 13: No duplicate active PGR12-1 records
    // -------------------------------------------------------------------------
    test('13. No duplicate active PGR12-1 records: Only one active in-flight application per stage', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      final pgr12List = vm.applications.where(
        (a) => a.candidateId == candidateId && a.applicationType == ApplicationType.pgr12_1ProposalDefence,
      ).toList();

      expect(pgr12List.length, equals(1));
    });

    // -------------------------------------------------------------------------
    // TEST 14: OUMGC verification and PGC staging
    // -------------------------------------------------------------------------
    test('14. OUMGC verification and PGC staging: Staged to Ready for PGC with read-only supervisor report', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
      );

      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      const kenneth = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD',
        expertise: 'HRM',
        isExternal: true,
        isCvAttached: true,
        cvFileName: 'CV_Prof_Kenneth_Tan.pdf',
        isCoiCleared: true,
        coiStatus: 'COI Cleared',
      );
      const zabeda = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD',
        expertise: 'Public Sector',
        isExternal: true,
        isCvAttached: true,
        cvFileName: 'CV_Assoc_Prof_Zabeda.pdf',
        isCoiCleared: true,
        coiStatus: 'COI Cleared',
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kenneth, zabeda],
      );

      vm.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'Endorsed.',
      );

      // Prototype Manager performs OUMGC verification
      final appToVerify = vm.applications.firstWhere((a) => a.id == app.id);
      for (final item in appToVerify.verification.items) {
        if (!item.isCompleted) {
          vm.toggleChecklistItem(app.id, item.id, true);
        }
      }
      vm.verifyAndMarkReadyForPgc(app.id, pgcCycle: 'PGC Cycle 10/2026', notes: 'Completed admin verification.');

      final updated = vm.applications.firstWhere((a) => a.id == app.id);
      expect(updated.stage, equals(ApplicationStage.readyForPgc));
      expect(updated.waitingWith, equals(WaitingWithParty.pgcCommittee));
      expect(updated.readiness, equals(ReadinessStatus.readyForPgc));

      // Supervisor report is read-only in readyForPgc stage
      expect(ApplicationsViewModel.isSupervisorEditable(updated.stage), isFalse);

      final rep = vm.getPgr12_1Report(app.id)!;
      expect(rep.verifiedChecklistCount, equals(13));
      expect(rep.isFormattingChecklistVerifiedBySupervisor, isTrue);
    });

    // -------------------------------------------------------------------------
    // TEST 15: Proposal and nominee persistence across all stages
    // -------------------------------------------------------------------------
    test('15. Proposal and nominee persistence across all stages: Authentic proposal file and both nominees persist intact', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      // Stage 1: Candidate submission with authentic proposal document
      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: [zaidiSupervisor],
        actualWordCount: 32500,
        documents: [
          VersionedDocument(
            id: 'DOC-PROP-SAZRIN-PERSIST',
            name: authenticPdfName,
            version: 'v1.0',
            fileType: 'PDF',
            uploadedBy: '$candidateName (Candidate)',
            uploadedDate: 'Today',
            sizeBytesString: authenticPdfSize,
            status: DocumentStatus.verified,
          ),
        ],
      );

      expect(app.documents.first.name, equals(authenticPdfName));

      // Stage 2: Supervisor verification & nomination
      final report = vm.getOrCreatePgr12_1Report(app, supervisorName: 'Prof. Dr. Ahmad Zaidi');
      verifySupervisorChecklist(report, vm);

      const kenneth = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD',
        expertise: 'HRM',
        isCvAttached: true,
        cvFileName: 'CV_Prof_Dr_Kenneth_Tan.pdf',
        isExternal: true,
      );
      const zabeda = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD',
        expertise: 'Public Sector',
        isCvAttached: true,
        cvFileName: 'CV_Assoc_Prof_Dr_Zabeda.pdf',
        isExternal: true,
      );

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kenneth, zabeda],
      );

      var curr = vm.applications.firstWhere((a) => a.id == app.id);
      expect(curr.documents.first.name, equals(authenticPdfName));
      expect(curr.nominees.length, equals(2));

      // Stage 3: Programme Director endorsement
      vm.endorseByProgrammeDirector(
        app.id,
        endorserName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
        comments: 'Endorsed.',
      );

      curr = vm.applications.firstWhere((a) => a.id == app.id);
      expect(curr.documents.first.name, equals(authenticPdfName));
      expect(curr.nominees.length, equals(2));
      expect(curr.nominees.any((n) => n.name.contains('Kenneth Tan')), isTrue);
      expect(curr.nominees.any((n) => n.name.contains('Zabeda')), isTrue);

      // Stage 4: OUMGC Verification and Ready for PGC Staging
      vm.verifyAndMarkReadyForPgc(app.id, pgcCycle: 'PGC Cycle 10/2026');

      curr = vm.applications.firstWhere((a) => a.id == app.id);
      expect(curr.documents.first.name, equals(authenticPdfName));
      expect(curr.nominees.length, equals(2));
      expect(curr.nominees.firstWhere((n) => n.name.contains('Kenneth Tan')).isCvAttached, isTrue);
      expect(curr.nominees.firstWhere((n) => n.name.contains('Zabeda')).isCvAttached, isTrue);
    });
  });
}
