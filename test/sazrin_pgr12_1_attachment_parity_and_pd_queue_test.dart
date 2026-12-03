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
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_supervisor_report_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedStorageService.clear();
    OrbitNotificationService.instance.resetForTesting();
    MockGovernanceRepository.clearMemoryCache();
    ProposalPayloadRepository.clearSession();
    InstitutionConfig.activeProfileNotifier.value = InstitutionConfig.managerProfile;
  });

  group('Authoritative Sazrin PGR12-1 Attachment-Parity & PD Queue Suite', () {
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

    void uploadSazrinProposal({String filename = 'Sazrin_DBA_Proposal_Final_v1.pdf'}) {
      final bytes = Uint8List.fromList([
        ...('%PDF-1.4 Author: SAZRIN BIN MOHD Title: Doctoral Research Proposal'.codeUnits),
        ...List<int>.filled(500, 0x20),
      ]);
      final uploadedFile = OrbitPlatformFile(
        name: filename,
        size: bytes.length,
        bytes: bytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: candidateId,
        documentVersion: 'v1.0',
        file: uploadedFile,
      );
    }

    void prepareSupervisorReport(ApplicationsViewModel vm, String appId, {String proposalDoc = 'Sazrin_DBA_Proposal_Final_v1.pdf'}) {
      final rep = vm.getOrCreatePgr12_1Report(
        vm.applications.firstWhere((a) => a.id == appId),
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
      );
      rep.candidateActualWordCount = 32500;
      rep.proposalDocumentName = proposalDoc;
      rep.isFormattingChecklistVerifiedBySupervisor = true;
      rep.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';
      rep.formattingChecklistVerifiedAt = DateTime.now();
      for (final it in rep.formattingChecklistItems) {
        it.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      rep.normalizeChecklist();
      vm.saveSupervisorPgr12_1Draft(rep);
    }

    // -------------------------------------------------------------------------
    // TEST 1: No proposal filename is shown before candidate upload
    // -------------------------------------------------------------------------
    testWidgets('1. No proposal filename is shown before candidate upload', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      addTearDown(() => tester.view.resetPhysicalSize());

      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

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

      await tester.scrollUntilVisible(
        find.text('No proposal file uploaded'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      // Displays "No proposal file uploaded"
      expect(find.text('No proposal file uploaded'), findsOneWidget);
      // Displays "Upload Proposal (PDF)"
      expect(find.text('Upload Proposal (PDF)'), findsOneWidget);
      // Displays "Required" badge
      expect(find.text('Required'), findsWidgets);
      // Instructional text only
      expect(find.text('Complete Chapters 1-3 with References formatted to APA 7th edition.'), findsOneWidget);
      // No proposal filename is shown
      expect(find.textContaining('Proposal_Ahmad_Razak'), findsNothing);
      expect(find.textContaining('Proposal for PD_Sazrin'), findsNothing);
      expect(find.textContaining('.pdf'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // TEST 2: Ahmad Razak's file is absent after reset
    // -------------------------------------------------------------------------
    test('2. Ahmad Razak file is absent after reset', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final res = ProposalPayloadRepository.getProposalFileForCandidate(candidateId);
      expect(res.bytes, isNull);
      expect(res.size, equals(0));
      expect(res.name.contains('Ahmad_Razak'), isFalse);

      expect(ProposalPayloadRepository.getSazrinProposalResolution().isUnavailable, isTrue);
    });

    // -------------------------------------------------------------------------
    // TEST 3: Candidate upload creates one authoritative attachment
    // -------------------------------------------------------------------------
    test('3. Candidate upload creates one authoritative attachment', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final candidateBytes = Uint8List.fromList([
        ...('%PDF-1.4 Author: SAZRIN BIN MOHD Title: Doctoral Research Proposal'.codeUnits),
        ...List<int>.filled(500, 0x20),
      ]);
      final expectedSha = ProposalPayloadRepository.computeSha256(candidateBytes);

      final uploadedFile = OrbitPlatformFile(
        name: 'Sazrin_DBA_Research_Proposal_2026.pdf',
        size: candidateBytes.length,
        bytes: candidateBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: candidateId,
        documentVersion: 'v1.0',
        file: uploadedFile,
      );

      final resolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: candidateId,
        documentVersion: 'v1.0',
      );

      expect(resolution.isValid, isTrue);
      expect(resolution.file.name, equals('Sazrin_DBA_Research_Proposal_2026.pdf'));
      expect(resolution.file.size, equals(candidateBytes.length));
      expect(resolution.file.mimeType, equals('application/pdf'));
      expect(resolution.file.effectiveSha256, equals(expectedSha));
      expect(resolution.file.bytes, equals(candidateBytes));
    });

    // -------------------------------------------------------------------------
    // TEST 4: Candidate, supervisor, Programme Director, and Prototype Manager resolve identical bytes and checksum
    // -------------------------------------------------------------------------
    test('4. Candidate, supervisor, Programme Director, and Prototype Manager resolve identical bytes and checksum', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      final bytes = Uint8List.fromList([
        ...('%PDF-1.5 % Author: SAZRIN BIN MOHD Chapters 1 to 3'.codeUnits),
        ...List<int>.filled(1200, 0x41),
      ]);
      final sha = ProposalPayloadRepository.computeSha256(bytes);
      const filename = 'Sazrin_Mohd_DBA_Proposal_Chapters_1_3.pdf';

      final file = OrbitPlatformFile(
        name: filename,
        size: bytes.length,
        bytes: bytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: candidateId,
        documentVersion: 'v1.0',
        file: file,
      );

      // Viewer 1: Candidate Sazrin
      final candidateFile = ProposalPayloadRepository.getSazrinProposalFile();

      // Viewer 2: Prof. Dr. Ahmad Zaidi (Main Supervisor)
      final supervisorFile = ProposalPayloadRepository.getProposalFileForCandidate(
        candidateId,
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        documentName: filename,
      );

      // Viewer 3: Dr. Nusrah binti Samat (Programme Director)
      final pdFile = ProposalPayloadRepository.getProposalFileForCandidate(
        candidateId,
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        documentVersion: 'v1.0',
      );

      // Viewer 4: Prototype Manager / OUMGC
      final managerFile = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: candidateId,
        documentVersion: 'v1.0',
      ).file;

      // Assert identical filename
      expect(candidateFile.name, equals(filename));
      expect(supervisorFile.name, equals(filename));
      expect(pdFile.name, equals(filename));
      expect(managerFile.name, equals(filename));

      // Assert identical byte size
      expect(candidateFile.size, equals(bytes.length));
      expect(supervisorFile.size, equals(bytes.length));
      expect(pdFile.size, equals(bytes.length));
      expect(managerFile.size, equals(bytes.length));

      // Assert identical MIME type
      expect(candidateFile.mimeType, equals('application/pdf'));
      expect(supervisorFile.mimeType, equals('application/pdf'));
      expect(pdFile.mimeType, equals('application/pdf'));
      expect(managerFile.mimeType, equals('application/pdf'));

      // Assert identical SHA-256 checksum
      expect(candidateFile.effectiveSha256, equals(sha));
      expect(supervisorFile.effectiveSha256, equals(sha));
      expect(pdFile.effectiveSha256, equals(sha));
      expect(managerFile.effectiveSha256, equals(sha));

      // Assert identical byte content
      expect(candidateFile.bytes, equals(bytes));
      expect(supervisorFile.bytes, equals(bytes));
      expect(pdFile.bytes, equals(bytes));
      expect(managerFile.bytes, equals(bytes));
    });

    // -------------------------------------------------------------------------
    // TEST 5: Supervisor view displays the submitted filename
    // -------------------------------------------------------------------------
    testWidgets('5. Supervisor view displays the submitted filename under Part A', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      addTearDown(() => tester.view.resetPhysicalSize());

      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      const submittedFileName = 'Sazrin_DBA_Authoritative_Proposal.pdf';
      final report = Pgr12_1SupervisorReport(
        id: 'PGR12-1-APP-2026-SAZRIN-PGR12-1',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: candidateId,
        candidateName: candidateName,
        programme: programme,
        learningCentre: 'Batu Pahat Learning Centre',
        icPassportNumber: '880112-01-5543',
        intake: 'January 2026 Intake',
        currentSemester: 'Semester 2',
        researchTitle: researchTitle,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        supervisorAffiliation: 'Faculty of Business and Management',
        candidateActualWordCount: 32500,
        proposalDocumentName: submittedFileName,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Pgr12_1SupervisorReportModal(
              report: report,
              isReadOnly: false,
              onSaveDraft: (_) {},
              onSubmit: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Submitted Proposal File'), findsOneWidget);
      expect(find.text(submittedFileName), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // TEST 6: Supervisor submission creates exactly one Dr Nusrah pending notification
    // -------------------------------------------------------------------------
    test('6. Supervisor submission creates exactly one Dr Nusrah pending notification', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      uploadSazrinProposal();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 32500,
      );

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
    // TEST 7: Dr Nusrah Pending My Decision becomes 1
    // -------------------------------------------------------------------------
    test('7. Dr Nusrah Pending My Decision becomes 1', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      uploadSazrinProposal();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 32500,
      );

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
    });

    // -------------------------------------------------------------------------
    // TEST 8: The case appears in Dr Nusrah’s Pending Decision list
    // -------------------------------------------------------------------------
    test('8. The case appears in Dr Nusrah Pending Decision list', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      uploadSazrinProposal();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 32500,
      );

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

      expect(pendingActions.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1'), isTrue);
      final item = pendingActions.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(item.candidateName, equals('Sazrin bin Mohd'));
      expect(item.candidateId, equals('CGS-2026-PROP'));
      expect(item.programme, equals('Doctor of Business Administration (DBA)'));
      expect(item.stage, equals(ApplicationStage.facultyReview));
      expect(item.waitingWith, equals(WaitingWithParty.programmeDirector));
      expect(item.readiness, equals(ReadinessStatus.actionRequired));
      expect(item.ownership.primaryOwner, equals('Dr. Nusrah binti Samat / Programme Director'));
    });

    // -------------------------------------------------------------------------
    // TEST 9: Supervisor submission does not directly create an OUMGC case
    // -------------------------------------------------------------------------
    test('9. Supervisor submission does not directly create an OUMGC case', () {
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      uploadSazrinProposal();

      final app = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 32500,
      );

      prepareSupervisorReport(vm, app.id);

      vm.supervisorEndorsePgr12_1(
        applicationId: app.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kennethNominee, zabedaNominee],
      );

      final endorsedApp = vm.applications.firstWhere((a) => a.id == app.id);
      expect(endorsedApp.stage, equals(ApplicationStage.facultyReview));
      expect(endorsedApp.stage != ApplicationStage.oumgcVerification, isTrue);
      expect(endorsedApp.stage != ApplicationStage.readyForPgc, isTrue);
      expect(endorsedApp.waitingWith, equals(WaitingWithParty.programmeDirector));

      // Prototype Manager must have 0 notifications
      final mgrNotifs = OrbitNotificationService.instance.getNotifications('manager');
      expect(mgrNotifs.any((n) => n.title.contains('OUMGC Verification Required')), isFalse);
    });

    // -------------------------------------------------------------------------
    // TEST 10: PGR12-1 and PGR12-2 queues remain separate
    // -------------------------------------------------------------------------
    test('10. PGR12-1 and PGR12-2 queues remain separate', () {
      // 1. Verify ApplicationType.pgr12_2Viva alias resolves cleanly to pgr12_2VivaVoce
      expect(ApplicationType.pgr12_2Viva, equals(ApplicationType.pgr12_2VivaVoce));
      expect(ApplicationType.pgr12_2Viva.formCode, equals('PGR12-2'));
      expect(ApplicationType.pgr12_1ProposalDefence.formCode, equals('PGR12-1'));

      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();
      uploadSazrinProposal();

      // Submit PGR12-1 for Sazrin
      final pgr12_1App = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 32500,
      );

      // Verify PGR12-1 is not in PGR12-2 queues
      final pgr12_2Apps = vm.applications.where((a) => a.applicationType == ApplicationType.pgr12_2Viva).toList();
      expect(pgr12_2Apps.any((a) => a.id == pgr12_1App.id), isFalse);

      // Verify supervisor endorsement for PGR12-1 only affects PGR12-1
      prepareSupervisorReport(vm, pgr12_1App.id);
      vm.supervisorEndorsePgr12_1(
        applicationId: pgr12_1App.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: [kennethNominee, zabedaNominee],
      );

      final pgr12_1PdList = vm.getPendingPdActions(
        const ['Doctor of Business Administration (DBA)'],
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      ).where((a) => a.applicationType == ApplicationType.pgr12_1ProposalDefence).toList();

      final pgr12_2PdList = vm.getPendingPdActions(
        const ['Doctor of Business Administration (DBA)'],
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      ).where((a) => a.applicationType == ApplicationType.pgr12_2Viva).toList();

      expect(pgr12_1PdList.any((a) => a.id == pgr12_1App.id), isTrue);
      expect(pgr12_2PdList.any((a) => a.id == pgr12_1App.id), isFalse);
    });
  });
}
