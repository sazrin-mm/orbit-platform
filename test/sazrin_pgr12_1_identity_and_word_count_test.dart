import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/notifications/orbit_notification_service.dart';

void main() {
  setUp(() {
    ProposalPayloadRepository.clearSession();
  });

  tearDown(() {
    ProposalPayloadRepository.clearSession();
  });

  group('Sazrin PGR12-1 Proposal Identity Validation Repair', () {
    const applicationId = 'APP-2026-SAZRIN-PGR12-1';
    const candidateId = 'CGS-2026-PROP';
    const filename = 'PROPOSAL FOR PD_SAZRIN BIN MOHD.pdf';

    Uint8List createPdfWithText(String content) {
      final pdfContent = '%PDF-1.4\n'
          '1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n'
          '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n'
          '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R >> endobj\n'
          '4 0 obj << /Length ${content.length + 20} >>\n'
          'stream\n'
          'BT /F1 12 Tf 72 712 Td ($content) Tj ET\n'
          'endstream\n'
          'endobj\n'
          'xref\n0 5\n0000000000 65535 f \n'
          'trailer << /Root 1 0 R >>\n'
          '%%EOF';
      return Uint8List.fromList(utf8.encode(pdfContent));
    }

    Uint8List createImageBasedScannedPdf() {
      // Simulates an image-based scanned PDF page containing an Image XObject and no text stream.
      // The text "Sazrin Bin Mohd" is visibly rendered in the raster image, so ordinary PDF text
      // stream extraction cannot detect the ASCII name.
      const scannedPdf = '%PDF-1.4\n'
          '1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n'
          '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n'
          '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] '
          '/Resources << /XObject << /Im1 4 0 R >> >> /Contents 5 0 R >> endobj\n'
          '4 0 obj << /Type /XObject /Subtype /Image /Width 600 /Height 800 /ColorSpace /DeviceRGB /BitsPerComponent 8 /Length 24 >>\n'
          'stream\n'
          'RAW_SCANNED_IMAGE_BYTES\n'
          'endstream\n'
          'endobj\n'
          '5 0 obj << /Length 12 >>\n'
          'stream\n'
          '/Im1 Do\n'
          'endstream\n'
          'endobj\n'
          'xref\n0 6\n'
          'trailer << /Root 1 0 R >>\n'
          '%%EOF';
      return Uint8List.fromList(utf8.encode(scannedPdf));
    }

    test('1. Normalizes all legitimate Sazrin name variants as valid (case-insensitive & whitespace-tolerant)', () {
      final variants = [
        'Sazrin Bin Mohd',
        'SAZRIN BIN MOHD',
        'Sazrin bin Mohd Mohtar',
        'SAZRIN BIN MOHD MOHTAR',
        'sazrin   bin    mohd',
        'Sazrin  bin  Mohd  Mohtar',
      ];

      for (final variant in variants) {
        ProposalPayloadRepository.clearSession();
        final bytes = createPdfWithText('Declaration: This proposal is submitted by $variant for DBA Proposal Defence.');
        final file = OrbitPlatformFile(
          name: filename,
          size: bytes.length,
          bytes: bytes,
          mimeType: 'application/pdf',
          sha256Hash: ProposalPayloadRepository.computeSha256(bytes),
        );

        ProposalPayloadRepository.storeScopedProposal(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          file: file,
        );

        final resolution = ProposalPayloadRepository.resolveProposalDocument(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          expectedAuthorMarker: ProposalPayloadRepository.sazrinExpectedAuthorMarker,
          expectedAuthorVariants: ProposalPayloadRepository.sazrinLegitimateAuthorVariants,
          prohibitedMarkers: ProposalPayloadRepository.sazrinProhibitedAuthorMarkers,
        );

        expect(resolution.status, equals(ProposalIdentityStatus.valid), reason: 'Variant "$variant" must be accepted as valid');
        expect(resolution.file.hasIdentityMismatch, isFalse);
        expect(resolution.file.bytes, isNotNull);
        expect(resolution.file.bytes!.length, equals(bytes.length));
        expect(resolution.file.effectiveSha256, equals(file.effectiveSha256));
      }
    });

    test('2. Image-based/scanned PDF without machine text is accepted as "notMachineVerified" without blocking', () {
      final scannedBytes = createImageBasedScannedPdf();
      final hash = ProposalPayloadRepository.computeSha256(scannedBytes);
      final file = OrbitPlatformFile(
        name: filename,
        size: scannedBytes.length,
        bytes: scannedBytes,
        mimeType: 'application/pdf',
        sha256Hash: hash,
      );

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: applicationId,
        candidateId: candidateId,
        documentVersion: 'v1.0',
        file: file,
      );

      final resolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: applicationId,
        candidateId: candidateId,
        documentVersion: 'v1.0',
        expectedAuthorMarker: ProposalPayloadRepository.sazrinExpectedAuthorMarker,
        expectedAuthorVariants: ProposalPayloadRepository.sazrinLegitimateAuthorVariants,
        prohibitedMarkers: ProposalPayloadRepository.sazrinProhibitedAuthorMarkers,
      );

      // 1. Must NOT be identityMismatch
      expect(resolution.status, equals(ProposalIdentityStatus.notMachineVerified));
      expect(resolution.file.hasIdentityMismatch, isFalse);
      expect(resolution.file.isIdentityNotMachineVerified, isTrue);

      // 2. Exact bytes, filename, MIME type, size, and SHA-256 hash must be preserved
      expect(resolution.file.name, equals(filename));
      expect(resolution.file.bytes, isNotNull);
      expect(resolution.file.bytes, equals(scannedBytes));
      expect(resolution.file.size, equals(scannedBytes.length));
      expect(resolution.file.mimeType, equals('application/pdf'));
      expect(resolution.file.effectiveSha256, equals(hash));

      // 3. Authoritative fallback notice is present
      expect(
        resolution.identityVerificationNotice,
        equals('Candidate identity is visible in the uploaded document but could not be machine-verified. The authenticated upload record is authoritative.'),
      );

      // 4. Parity across Candidate, Prof. Ahmad Zaidi, Dr. Nusrah, and Prototype Manager
      final candidateFile = ProposalPayloadRepository.getProposalFileForCandidate(candidateId);
      final supervisorFile = ProposalPayloadRepository.getProposalFileForCandidate(
        candidateId,
        applicationId: applicationId,
      );
      final pdFile = ProposalPayloadRepository.getProposalFileForCandidate(
        candidateId,
        applicationId: applicationId,
        documentName: filename,
      );

      expect(candidateFile.bytes, equals(scannedBytes));
      expect(supervisorFile.bytes, equals(scannedBytes));
      expect(pdFile.bytes, equals(scannedBytes));
      expect(candidateFile.hasIdentityMismatch, isFalse);
      expect(supervisorFile.hasIdentityMismatch, isFalse);
      expect(pdFile.hasIdentityMismatch, isFalse);
    });

    test('3. Conflicting candidate identity (e.g. CHAN WEE NEE, Ahmad Razak) triggers Identity Mismatch and blocks endorsement', () {
      final conflictingCandidates = [
        'CHAN WEE NEE',
        'Ahmad Razak',
        'Chong Mei Ling',
        'Kavitha a/p Rajan',
        'Siti Hajar',
      ];

      for (final conflicting in conflictingCandidates) {
        ProposalPayloadRepository.clearSession();
        final bytes = createPdfWithText('Declaration: This proposal belongs to $conflicting. Matric: CGS-2023-1102');
        final file = OrbitPlatformFile(
          name: filename,
          size: bytes.length,
          bytes: bytes,
          mimeType: 'application/pdf',
          sha256Hash: ProposalPayloadRepository.computeSha256(bytes),
        );

        ProposalPayloadRepository.storeScopedProposal(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          file: file,
        );

        final resolution = ProposalPayloadRepository.resolveProposalDocument(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          expectedAuthorMarker: ProposalPayloadRepository.sazrinExpectedAuthorMarker,
          expectedAuthorVariants: ProposalPayloadRepository.sazrinLegitimateAuthorVariants,
          prohibitedMarkers: ProposalPayloadRepository.sazrinProhibitedAuthorMarkers,
        );

        expect(resolution.status, equals(ProposalIdentityStatus.identityMismatch), reason: 'Conflicting author $conflicting must be blocked');
        expect(resolution.file.hasIdentityMismatch, isTrue);
        expect(resolution.file.bytes, isNull);
        expect(resolution.file.size, equals(0));
        expect(resolution.detectedConflictingMarker, equals(conflicting));
        expect(resolution.mismatchReason, contains(conflicting));
        expect(resolution.mismatchReason, contains('OUMGC review is required'));
      }
    });

    test('4. Regression: Sazrin Bin Mohd present without student ID is accepted, SHA-256 parity confirmed, and supervisor endorsement allowed', () {
      ProposalPayloadRepository.clearSession();
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      // 1. PDF contains "Sazrin Bin Mohd" but explicitly NO student ID (no "CGS-2026-PROP" or matric)
      final pdfBytesWithoutStudentId = createPdfWithText(
        'Declaration Page:\n'
        'Candidate Name: Sazrin Bin Mohd\n'
        'Title: Maximizing Job Performance Among Public Sector Employees in Malaysia\n'
        'Faculty: Faculty of Business and Management\n'
        'Programme: Doctor of Business Administration (DBA)\n'
        'Supervisor: Prof. Dr. Ahmad Zaidi\n'
        'Status: Final Submission for PGR12-1 Proposal Defence Examination.',
      );

      // Verify that student ID is indeed absent from the byte content
      expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytesWithoutStudentId, 'CGS-2026-PROP'), isFalse);

      final uploadHash = ProposalPayloadRepository.computeSha256(pdfBytesWithoutStudentId);
      final uploadedFile = OrbitPlatformFile(
        name: filename,
        size: pdfBytesWithoutStudentId.length,
        bytes: pdfBytesWithoutStudentId,
        mimeType: 'application/pdf',
        sha256Hash: uploadHash,
      );

      // 2. Candidate uploads proposal
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: applicationId,
        candidateId: candidateId,
        documentVersion: 'v1.0',
        file: uploadedFile,
      );

      // 3. Resolve proposal: must be accepted as valid, NOT identityMismatch
      final resolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: applicationId,
        candidateId: candidateId,
        documentVersion: 'v1.0',
      );

      expect(resolution.status, equals(ProposalIdentityStatus.valid));
      expect(resolution.file.hasIdentityMismatch, isFalse);
      expect(resolution.file.isIdentityNotMachineVerified, isFalse);
      expect(resolution.file.bytes, isNotNull);
      expect(resolution.file.bytes, equals(pdfBytesWithoutStudentId));
      expect(resolution.file.size, equals(pdfBytesWithoutStudentId.length));

      // 4. Compare candidate-upload SHA-256 with supervisor-resolved SHA-256 to rule out stale bytes
      final supervisorDoc = ProposalPayloadRepository.getProposalFileForCandidate(
        candidateId,
        applicationId: applicationId,
      );
      final supervisorResolvedHash = ProposalPayloadRepository.computeSha256(supervisorDoc.bytes!);
      expect(supervisorResolvedHash, equals(uploadHash));
      expect(resolution.isSha256ParityVerified, isTrue);
      expect(
        ProposalPayloadRepository.verifySha256Parity(
          candidateId: candidateId,
          applicationId: applicationId,
        ),
        isTrue,
      );

      // 5. Candidate submits PGR12-1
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
        qualification: 'PhD in Strategic Human Resource Management',
        expertise: 'Public Sector Productivity',
        isCvAttached: true,
        cvFileName: 'CV_Kenneth_Tan.pdf',
        isExternal: true,
      );

      const zabedaNominee = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD in Business Administration',
        expertise: 'Job Performance',
        isCvAttached: true,
        cvFileName: 'CV_Zabeda.pdf',
        isExternal: true,
      );

      final submittedApp = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: 'Sazrin bin Mohd',
        candidateEmail: 'sazrin@oum.edu.my',
        faculty: 'Faculty of Business and Management',
        programme: 'Doctor of Business Administration (DBA)',
        researchTitle: 'Maximizing Job Performance Among Public Sector Employees In Malaysia',
        supervisors: const [zaidiSupervisor],
        actualWordCount: 35000,
        applicationId: applicationId,
      );

      expect(submittedApp.stage, equals(ApplicationStage.supervisorVerification));

      // 6. Supervisor verifies report and endorses application
      final rep = vm.getOrCreatePgr12_1Report(
        vm.applications.firstWhere((a) => a.id == submittedApp.id),
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
      );
      rep.candidateActualWordCount = 35000;
      rep.proposalDocumentName = uploadedFile.name;
      rep.isFormattingChecklistVerifiedBySupervisor = true;
      rep.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';
      rep.formattingChecklistVerifiedAt = DateTime.now();
      for (final it in rep.formattingChecklistItems) {
        it.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      rep.normalizeChecklist();
      vm.saveSupervisorPgr12_1Draft(rep);

      // Endorsement MUST succeed because no conflicting identity is found
      vm.supervisorEndorsePgr12_1(
        applicationId: submittedApp.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: const [kennethNominee, zabedaNominee],
      );

      final endorsedApp = vm.applications.firstWhere((a) => a.candidateId == candidateId);
      expect(endorsedApp.stage, equals(ApplicationStage.facultyReview));
      expect(endorsedApp.waitingWith, equals(WaitingWithParty.programmeDirector));
      expect(endorsedApp.stage, isNot(equals(ApplicationStage.oumgcVerification)));

      // 7. Verify Dr. Nusrah's queue receives the case
      final pdQueue = vm.getPendingPdActions(
        const ['Doctor of Business Administration (DBA)'],
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );
      expect(pdQueue.length, equals(1));
      expect(pdQueue.first.candidateId, equals(candidateId));
    });

    test('5. Reports exact detected conflicting marker before blocking', () {
      ProposalPayloadRepository.clearSession();
      final bytes = createPdfWithText('This document belongs to candidate CHAN WEE NEE (CGS-2024-3388).');
      final file = OrbitPlatformFile(
        name: 'Proposal_Conflict.pdf',
        size: bytes.length,
        bytes: bytes,
        mimeType: 'application/pdf',
        sha256Hash: ProposalPayloadRepository.computeSha256(bytes),
      );

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: applicationId,
        candidateId: candidateId,
        documentVersion: 'v1.0',
        file: file,
      );

      final resolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: applicationId,
        candidateId: candidateId,
        documentVersion: 'v1.0',
      );

      expect(resolution.status, equals(ProposalIdentityStatus.identityMismatch));
      expect(resolution.file.hasIdentityMismatch, isTrue);
      expect(resolution.detectedConflictingMarker, equals('CHAN WEE NEE'));
      expect(resolution.mismatchReason, contains('Conflicting candidate marker "CHAN WEE NEE" detected'));
    });
  });

  group('DBA Proposal Defence Word-Count Policy Rules', () {
    final req = ResearchLengthPolicy.getRequirement(
      programme: 'Doctor of Business Administration (DBA)',
      stage: AcademicStage.proposal,
    );

    test('Word counts below 30,000 are rejected and non-compliant', () {
      expect(isValidPgr12WordCount(0), isFalse);
      expect(isValidPgr12WordCount(15000), isFalse);
      expect(isValidPgr12WordCount(29999), isFalse);

      expect(req.assess(0), equals(ResearchLengthAssessment.notRecorded));
      expect(req.assess(29999), equals(ResearchLengthAssessment.belowMinimum));
      expect(req.assess(29999).isNonCompliant, isTrue);
      expect(req.assess(29999).isCompliant, isFalse);
    });

    test('Word counts of 30,000 and above (including 35,000, 35,500, 40,000) are compliant and accepted', () {
      // 30,000: minimum boundary
      expect(isValidPgr12WordCount(30000), isTrue);
      expect(req.assess(30000), equals(ResearchLengthAssessment.withinRange));
      expect(req.assess(30000).isCompliant, isTrue);

      // 35,000: reference range upper bound
      expect(isValidPgr12WordCount(35000), isTrue);
      expect(req.assess(35000), equals(ResearchLengthAssessment.withinRange));
      expect(req.assess(35000).isCompliant, isTrue);

      // 35,500: above reference range but accepted
      expect(isValidPgr12WordCount(35500), isTrue);
      expect(req.assess(35500), equals(ResearchLengthAssessment.aboveMaximum));
      expect(req.assess(35500).isCompliant, isTrue);
      expect(req.assess(35500).isNonCompliant, isFalse);

      // 40,000: above reference range but accepted
      expect(isValidPgr12WordCount(40000), isTrue);
      expect(req.assess(40000), equals(ResearchLengthAssessment.aboveMaximum));
      expect(req.assess(40000).isCompliant, isTrue);
      expect(req.assess(40000).isNonCompliant, isFalse);
    });

    test('Reference range is formatted strictly as 30,000–35,000 words', () {
      expect(req.formattedRange, equals('30,000–35,000 words'));
    });
  });

  group('Full Sazrin PGR12-1 Lifecycle: Image-Based PDF Accepted -> Supervisor Endorse -> FacultyReview & Dr. Nusrah Queue', () {
    test('Image-based PDF allows Prof. Ahmad Zaidi endorsement and advances case to Dr. Nusrah with pendingCount = 1', () {
      ProposalPayloadRepository.clearSession();
      final vm = ApplicationsViewModel();
      vm.resetSazrinPgr12_1Simulation();

      const candidateId = 'CGS-2026-PROP';
      const candidateName = 'Sazrin bin Mohd';
      const applicationId = 'APP-2026-SAZRIN-PGR12-1';
      const programme = 'Doctor of Business Administration (DBA)';
      const faculty = 'Faculty of Business and Management';
      const researchTitle = 'Maximizing Job Performance Among Public Sector Employees In Malaysia';

      // 1. Candidate uploads image-based scanned PDF
      final scannedBytes = Uint8List.fromList(utf8.encode(
        '%PDF-1.4\n1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n'
        '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n'
        '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R >> endobj\n'
        '4 0 obj << /Length 20 >>\nstream\n/Im1 Do\nendstream\nendobj\ntrailer << /Root 1 0 R >>\n%%EOF',
      ));
      final hash = ProposalPayloadRepository.computeSha256(scannedBytes);
      final uploadedFile = OrbitPlatformFile(
        name: 'PROPOSAL FOR PD_SAZRIN BIN MOHD.pdf',
        size: scannedBytes.length,
        bytes: scannedBytes,
        mimeType: 'application/pdf',
        sha256Hash: hash,
      );

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: applicationId,
        candidateId: candidateId,
        documentVersion: 'v1.0',
        file: uploadedFile,
      );

      // 2. Candidate submits with 40,000 words
      const zaidiSupervisor = AcademicSupervisor(
        name: 'Prof. Dr. Ahmad Zaidi',
        role: 'Main Supervisor',
        affiliation: faculty,
        institutionName: 'Open University Malaysia',
        email: 'ahmad_zaidi@oum.edu.my',
        canonicalAcademicId: 'ACAD-AHMAD-ZAIDI',
      );

      const kennethNominee = ExaminerNominee(
        name: 'Prof. Dr. Kenneth Tan',
        role: 'External Assessor',
        institution: 'Universiti Malaya',
        designation: 'Professor',
        qualification: 'PhD in Strategic Human Resource Management',
        expertise: 'Public Sector Productivity',
        isCvAttached: true,
        cvFileName: 'CV_Kenneth_Tan.pdf',
        isExternal: true,
      );

      const zabedaNominee = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
        role: 'External Assessor',
        institution: 'International Islamic University Malaysia',
        designation: 'Associate Professor',
        qualification: 'PhD in Business Administration',
        expertise: 'Job Performance',
        isCvAttached: true,
        cvFileName: 'CV_Zabeda.pdf',
        isExternal: true,
      );

      final submittedApp = vm.submitPgr12_1ProposalDefence(
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: 'sazrin@oum.edu.my',
        faculty: faculty,
        programme: programme,
        researchTitle: researchTitle,
        supervisors: const [zaidiSupervisor],
        actualWordCount: 40000,
        applicationId: applicationId,
      );

      expect(submittedApp.stage, equals(ApplicationStage.supervisorVerification));
      expect(submittedApp.actualWordCount, equals(40000));

      // 3. Supervisor resolves proposal: must be notMachineVerified, NOT mismatch
      final supervisorDoc = ProposalPayloadRepository.getProposalFileForCandidate(candidateId, applicationId: applicationId);
      expect(supervisorDoc.hasIdentityMismatch, isFalse);
      expect(supervisorDoc.isIdentityNotMachineVerified, isTrue);
      expect(supervisorDoc.bytes, equals(scannedBytes));

      // 4. Supervisor prepares report and endorses readiness
      final rep = vm.getOrCreatePgr12_1Report(
        vm.applications.firstWhere((a) => a.id == submittedApp.id),
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
      );
      rep.candidateActualWordCount = 40000;
      rep.proposalDocumentName = uploadedFile.name;
      rep.isFormattingChecklistVerifiedBySupervisor = true;
      rep.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';
      rep.formattingChecklistVerifiedAt = DateTime.now();
      for (final it in rep.formattingChecklistItems) {
        it.supervisorStatus = SupervisorItemVerificationStatus.verified;
      }
      rep.normalizeChecklist();
      vm.saveSupervisorPgr12_1Draft(rep);

      vm.supervisorEndorsePgr12_1(
        applicationId: submittedApp.id,
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        nominees: const [kennethNominee, zabedaNominee],
      );

      // 5. Verify transition to facultyReview and Dr. Nusrah's queue
      final endorsedApp = vm.applications.firstWhere((a) => a.candidateId == candidateId);
      expect(endorsedApp.stage, equals(ApplicationStage.facultyReview));
      expect(endorsedApp.waitingWith, equals(WaitingWithParty.programmeDirector));
      expect(endorsedApp.stage, isNot(equals(ApplicationStage.oumgcVerification)));

      // 6. Check Dr. Nusrah's pending count
      final assignedProgrammes = ['Doctor of Business Administration (DBA)'];
      final pendingPdApps = vm.getPendingPdActions(
        assignedProgrammes,
        academicName: 'Dr. Nusrah binti Samat',
        academicId: 'ACAD-NUSRAH-SAMAT',
      );

      expect(pendingPdApps.length, equals(1));
      expect(pendingPdApps.first.candidateId, equals(candidateId));
      expect(pendingPdApps.first.actualWordCount, equals(40000));
    });

    group('PGR12-1 Proposal Upload Live Defect Regression Suite', () {
      const applicationId = 'APP-2026-SAZRIN-PGR12-1';
      const candidateId = 'CGS-2026-PROP';
      const candidateName = 'Sazrin bin Mohd';
      const faculty = 'Faculty of Business and Management';
      const programme = 'Doctor of Business Administration (DBA)';
      const researchTitle = 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA';
      const testFileName = 'PROPOSAL FOR PD_SAZRIN BIN MOHD.pdf';

      const zaidiSupervisor = AcademicSupervisor(
        name: 'Prof. Dr. Ahmad Zaidi',
        canonicalAcademicId: 'supervisor_ahmad_zaidi',
        role: 'Main Supervisor',
        affiliation: 'Internal OUM Academic',
        institutionName: 'Open University Malaysia',
        email: 'ahmad_zaidi@oum.edu.my',
        qualification: 'PhD in Human Resource Management',
        expertiseKeywords: ['Human Resource Management', 'Job Performance'],
      );

      late ApplicationsViewModel vm;
      late Uint8List samplePdfBytes;
      late String sampleSha256;
      late OrbitPlatformFile sampleFile;

      setUp(() {
        ProposalPayloadRepository.clearSession();
        vm = ApplicationsViewModel();
        vm.resetSazrinPgr12_1Simulation();

        final pdfString = '%PDF-1.4\n1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n'
            '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n'
            '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R >> endobj\n'
            '4 0 obj << /Length 50 >>\nstream\nBT /F1 12 Tf 72 712 Td (SAZRIN BIN MOHD - DBA Proposal) Tj ET\nendstream\nendobj\n'
            'xref\n0 5\n0000000000 65535 f \ntrailer << /Root 1 0 R >>\n%%EOF';
        samplePdfBytes = Uint8List.fromList(utf8.encode(pdfString));
        sampleSha256 = ProposalPayloadRepository.computeSha256(samplePdfBytes);

        sampleFile = OrbitPlatformFile(
          name: testFileName,
          size: samplePdfBytes.length,
          bytes: samplePdfBytes,
          mimeType: 'application/pdf',
          extension: 'pdf',
          sha256Hash: sampleSha256,
        );
      });

      test('1. Selecting a PDF persists the attachment before submit', () {
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          file: sampleFile,
        );
        final doc = VersionedDocument(
          id: 'DOC-$candidateId-PROP-01',
          name: sampleFile.name,
          version: 'v1.0',
          fileType: 'PDF',
          uploadedBy: '$candidateName (Candidate)',
          uploadedDate: 'Today',
          sizeBytesString: sampleFile.formattedSize,
          status: DocumentStatus.verified,
        );
        vm.updateCandidatePgr12_1Attachments(candidateId, [doc], applicationId: applicationId);

        final hasBytes = ProposalPayloadRepository.hasProposalBytes(candidateId, applicationId: applicationId);
        expect(hasBytes, isTrue);

        final draftDocs = vm.getCandidateDraftDocuments(candidateId, applicationId: applicationId);
        expect(draftDocs, isNotNull);
        expect(draftDocs!.first.name, equals(testFileName));
      });

      test('2. Reopening the candidate form shows the same filename', () {
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          file: sampleFile,
        );

        final reopenedResolution = ProposalPayloadRepository.resolveProposalDocument(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
        );
        expect(reopenedResolution.file.name, equals(testFileName));
        expect(reopenedResolution.file.bytes, equals(samplePdfBytes));
        expect(reopenedResolution.file.name, isNot(contains('Ahmad Razak')));
        expect(reopenedResolution.file.name, isNot(contains('Chan Wee Nee')));
      });

      test('3. Submission succeeds when the persisted attachment exists', () {
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          file: sampleFile,
        );

        final submitted = vm.submitPgr12_1ProposalDefence(
          candidateId: candidateId,
          candidateName: candidateName,
          candidateEmail: 'sazrin@oum.edu.my',
          faculty: faculty,
          programme: programme,
          researchTitle: researchTitle,
          supervisors: const [zaidiSupervisor],
          actualWordCount: 35000,
          applicationId: applicationId,
        );

        expect(submitted.stage, equals(ApplicationStage.supervisorVerification));
        expect(submitted.waitingWith, equals(WaitingWithParty.supervisor));
        expect(submitted.documents.any((d) => d.name == testFileName), isTrue);
      });

      test('4. Submission is blocked when the persisted attachment is absent', () {
        ProposalPayloadRepository.removeScopedProposal(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
        );
        expect(ProposalPayloadRepository.hasProposalBytes(candidateId, applicationId: applicationId), isFalse);

        expect(
          () => vm.submitPgr12_1ProposalDefence(
            candidateId: candidateId,
            candidateName: candidateName,
            candidateEmail: 'sazrin@oum.edu.my',
            faculty: faculty,
            programme: programme,
            researchTitle: researchTitle,
            supervisors: const [zaidiSupervisor],
            actualWordCount: 35000,
            documents: const [],
            applicationId: applicationId,
          ),
          throwsA(isA<StateError>()),
        );
      });

      test('5. Supervisor resolves identical bytes and SHA-256', () {
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          file: sampleFile,
        );
        vm.submitPgr12_1ProposalDefence(
          candidateId: candidateId,
          candidateName: candidateName,
          candidateEmail: 'sazrin@oum.edu.my',
          faculty: faculty,
          programme: programme,
          researchTitle: researchTitle,
          supervisors: const [zaidiSupervisor],
          actualWordCount: 35000,
          applicationId: applicationId,
        );

        final supervisorFile = ProposalPayloadRepository.getProposalFileForCandidate(
          candidateId,
          applicationId: applicationId,
        );

        expect(supervisorFile.name, equals(sampleFile.name));
        expect(supervisorFile.bytes, equals(sampleFile.bytes));
        expect(supervisorFile.size, equals(sampleFile.size));
        expect(supervisorFile.mimeType, equals(sampleFile.mimeType));
        expect(supervisorFile.effectiveSha256, equals(sampleFile.effectiveSha256));
        expect(
          ProposalPayloadRepository.verifySha256Parity(candidateId: candidateId, applicationId: applicationId),
          isTrue,
        );
      });

      test('6. No Ahmad Razak or synthetic attachment appears after reset', () {
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          file: sampleFile,
        );
        vm.resetSazrinPgr12_1Simulation();

        expect(ProposalPayloadRepository.hasProposalBytes(candidateId, applicationId: applicationId), isFalse);
        expect(vm.getCandidateDraftDocuments(candidateId, applicationId: applicationId), isNull);

        final resolution = ProposalPayloadRepository.resolveProposalDocument(
          applicationId: applicationId,
          candidateId: candidateId,
        );
        expect(resolution.file.bytes, isNull);
        expect(resolution.file.name, isNot(contains('Ahmad Razak')));
        expect(resolution.file.name, isNot(contains('Chan Wee Nee')));
      });

      test('7. A draft does not appear in the supervisor queue before successful submission', () {
        vm.saveCandidatePgr12_1Draft(
          candidateId: candidateId,
          candidateName: candidateName,
          candidateEmail: 'sazrin@oum.edu.my',
          faculty: faculty,
          programme: programme,
          researchTitle: researchTitle,
          supervisors: const [zaidiSupervisor],
          actualWordCount: 35000,
          applicationId: applicationId,
        );

        final draftApp = vm.applications.firstWhere((a) => a.id == applicationId || a.candidateId == candidateId);
        expect(draftApp.stage, equals(ApplicationStage.draft));
        expect(draftApp.waitingWith, equals(WaitingWithParty.candidate));

        final supervisorQueue = vm.getPdEndorsementQueueForSupervisor('Prof. Dr. Ahmad Zaidi');
        expect(supervisorQueue.any((a) => a.candidateId == candidateId), isFalse);
      });

      test('8. Successful supervisor endorsement sends exactly one notification to Dr Nusrah', () {
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: applicationId,
          candidateId: candidateId,
          documentVersion: 'v1.0',
          file: sampleFile,
        );
        final submitted = vm.submitPgr12_1ProposalDefence(
          candidateId: candidateId,
          candidateName: candidateName,
          candidateEmail: 'sazrin@oum.edu.my',
          faculty: faculty,
          programme: programme,
          researchTitle: researchTitle,
          supervisors: const [zaidiSupervisor],
          actualWordCount: 35000,
          applicationId: applicationId,
        );

        OrbitNotificationService.instance.removeNotificationsWhere(
          personaId: 'ACAD-NUSRAH-SAMAT',
          test: (_) => true,
        );

        const kennethNominee = ExaminerNominee(
          name: 'Prof. Dr. Kenneth Tan',
          role: 'External Assessor',
          institution: 'Universiti Malaya',
          designation: 'Professor',
          qualification: 'PhD in Strategic Human Resource Management',
          expertise: 'Public Sector Productivity',
          isCvAttached: true,
          cvFileName: 'CV_Kenneth_Tan.pdf',
          isExternal: true,
        );
        const zabedaNominee = ExaminerNominee(
          name: 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
          role: 'External Assessor',
          institution: 'International Islamic University Malaysia',
          designation: 'Associate Professor',
          qualification: 'PhD in Business Administration',
          expertise: 'Job Performance',
          isCvAttached: true,
          cvFileName: 'CV_Zabeda.pdf',
          isExternal: true,
        );

        final rep = vm.getOrCreatePgr12_1Report(
          vm.applications.firstWhere((a) => a.id == submitted.id),
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
        );
        rep.candidateActualWordCount = 35000;
        rep.proposalDocumentName = testFileName;
        rep.isFormattingChecklistVerifiedBySupervisor = true;
        rep.formattingChecklistVerifiedBy = 'Prof. Dr. Ahmad Zaidi';
        rep.formattingChecklistVerifiedAt = DateTime.now();
        for (final it in rep.formattingChecklistItems) {
          it.supervisorStatus = SupervisorItemVerificationStatus.verified;
        }
        rep.normalizeChecklist();
        vm.saveSupervisorPgr12_1Draft(rep);

        vm.supervisorEndorsePgr12_1(
          applicationId: submitted.id,
          supervisorName: 'Prof. Dr. Ahmad Zaidi',
          nominees: const [kennethNominee, zabedaNominee],
        );

        final notifs = OrbitNotificationService.instance
            .getNotifications('ACAD-NUSRAH-SAMAT')
            .where((n) => n.id.contains('supervisor_verification_to_pd_nusrah'))
            .toList();

        expect(notifs.length, equals(1));
        expect(notifs.first.personaId, equals('ACAD-NUSRAH-SAMAT'));
        expect(notifs.first.title, contains('Programme Director Review Required'));
      });
    });

    group('PGR12-1 PDF Identity Mismatch Autopsy & File Policy Regression Suite', () {
      const appId = 'APP-2026-SAZRIN-PGR12-1';
      const candId = 'CGS-2026-PROP';

      test('1. Correct Sazrin PDF accepted', () {
        final genuineBytes = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf').readAsBytesSync();
        final file = OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: genuineBytes.length,
          bytes: genuineBytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
        );
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: appId,
          candidateId: candId,
          documentVersion: 'v1.0',
          file: file,
        );

        final resolution = ProposalPayloadRepository.getSazrinProposalResolution();
        expect(resolution.status, equals(ProposalIdentityStatus.valid));
        expect(resolution.isValid, isTrue);
        expect(resolution.detectedConflictingMarker, isNull);
        expect(resolution.file.bytes, isNotNull);
        expect(resolution.file.bytes!.length, equals(genuineBytes.length));
      });

      test('2. PDF with a genuine conflicting candidate name rejected', () {
        final chanBytes = File('assets/documents/chan_wee_nee_proposal.pdf').readAsBytesSync();
        final file = OrbitPlatformFile(
          name: 'PROPOSAL FOR PD_SAZRIN BIN MOHD.pdf',
          size: chanBytes.length,
          bytes: chanBytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
        );
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: appId,
          candidateId: candId,
          documentVersion: 'v1.0',
          file: file,
        );

        final resolution = ProposalPayloadRepository.getSazrinProposalResolution();
        expect(resolution.status, equals(ProposalIdentityStatus.identityMismatch));
        expect(resolution.isValid, isFalse);
        expect(resolution.detectedConflictingMarker, equals('CHAN WEE NEE'));
        expect(resolution.file.bytes, isNull);
      });

      test('3. Sazrin PDF with no student ID accepted', () {
        const text = 'DECLARATION: This proposal is submitted by Sazrin Bin Mohd without any matric ID.';
        final pdfStr = '%PDF-1.4\n1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n'
            '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n'
            '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R >> endobj\n'
            '4 0 obj << /Length ${text.length + 20} >>\nstream\n'
            'BT /F1 12 Tf 72 712 Td ($text) Tj ET\nendstream\nendobj\n'
            'xref\n0 5\ntrailer << /Root 1 0 R >>\n%%EOF';
        final bytes = Uint8List.fromList(utf8.encode(pdfStr));

        final file = OrbitPlatformFile(
          name: 'Sazrin_Proposal_No_ID.pdf',
          size: bytes.length,
          bytes: bytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
        );
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: appId,
          candidateId: candId,
          documentVersion: 'v1.0',
          file: file,
        );

        final resolution = ProposalPayloadRepository.getSazrinProposalResolution();
        expect(resolution.isValid, isTrue);
        expect(resolution.detectedConflictingMarker, isNull);
        expect(resolution.status, isNot(equals(ProposalIdentityStatus.identityMismatch)));
      });

      test('4. Hidden irrelevant metadata does not create a false mismatch', () {
        final zlib = ZLibEncoder();
        final contentBytes = Uint8List.fromList(
          zlib.encode(utf8.encode('BT /F1 12 Tf 72 712 Td (Proposal by Sazrin Bin Mohd) Tj ET')),
        );
        final metaBytes = Uint8List.fromList(
          zlib.encode(utf8.encode('<?xpacket begin="" id="W5M0MpCehiHzreSzNTczkc9d"?>\n'
              '<x:xmpmeta xmlns:x="adobe:ns:meta/">\n'
              '  <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
              '    <rdf:Description rdf:about="" xmlns:pdf="http://ns.adobe.com/pdf/1.3/">\n'
              '      <pdf:Author>CHAN WEE NEE</pdf:Author>\n'
              '      <pdf:Producer>Word for Windows (Chan Wee Nee PC)</pdf:Producer>\n'
              '    </rdf:Description>\n'
              '  </rdf:RDF>\n'
              '</x:xmpmeta>\n'
              '<?xpacket end="w"?>')),
        );

        final pdfStr = '%PDF-1.4\n'
            '1 0 obj << /Type /Catalog /Pages 2 0 R /Metadata 5 0 R >> endobj\n'
            '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n'
            '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R >> endobj\n'
            '4 0 obj << /Filter /FlateDecode /Length ${contentBytes.length} >>\nstream\n'
            '${String.fromCharCodes(contentBytes)}\nendstream\nendobj\n'
            '5 0 obj << /Type /Metadata /Subtype /XML /Filter /FlateDecode /Length ${metaBytes.length} >>\nstream\n'
            '${String.fromCharCodes(metaBytes)}\nendstream\nendobj\n'
            'xref\n0 6\ntrailer << /Root 1 0 R >>\n%%EOF';
        final bytes = Uint8List.fromList(pdfStr.codeUnits);

        final file = OrbitPlatformFile(
          name: 'Sazrin_Proposal_With_Xmp.pdf',
          size: bytes.length,
          bytes: bytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
        );
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: appId,
          candidateId: candId,
          documentVersion: 'v1.0',
          file: file,
        );

        final resolution = ProposalPayloadRepository.getSazrinProposalResolution();
        expect(resolution.isValid, isTrue);
        expect(resolution.detectedConflictingMarker, isNull);
        expect(resolution.status, isNot(equals(ProposalIdentityStatus.identityMismatch)));
      });

      test('5. Candidate and supervisor SHA-256 values are identical', () {
        final genuineBytes = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf').readAsBytesSync();
        final file = OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: genuineBytes.length,
          bytes: genuineBytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
        );
        ProposalPayloadRepository.storeScopedProposal(
          applicationId: appId,
          candidateId: candId,
          documentVersion: 'v1.0',
          file: file,
        );

        final candidateSha = ProposalPayloadRepository.getCandidateUploadSha256(
          candidateId: candId,
          applicationId: appId,
        );
        final resolution = ProposalPayloadRepository.resolveProposalDocument(
          applicationId: appId,
          candidateId: candId,
        );
        final supervisorSha = resolution.supervisorResolvedSha256;

        expect(candidateSha, isNotNull);
        expect(supervisorSha, isNotNull);
        expect(candidateSha, equals(supervisorSha));
        expect(resolution.isSha256ParityVerified, isTrue);
        expect(
          ProposalPayloadRepository.verifySha256Parity(candidateId: candId, applicationId: appId),
          isTrue,
        );
      });

      test('6. DOCX is rejected according to the approved file policy', () {
        final vm = ApplicationsViewModel();
        vm.resetSazrinPgr12_1Simulation();
        const zaidiSupervisor = AcademicSupervisor(
          name: 'Prof. Dr. Ahmad Zaidi',
          role: 'Main Supervisor',
          affiliation: 'Open University Malaysia',
        );

        final docxDoc = VersionedDocument(
          id: 'DOC-DOCX-01',
          name: 'Proposal_Draft.docx',
          version: 'v1.0',
          fileType: 'DOCX',
          uploadedBy: 'Sazrin (Candidate)',
          uploadedDate: 'Today',
          sizeBytesString: '1.2 MB',
          status: DocumentStatus.verified,
        );

        expect(
          () => vm.submitPgr12_1ProposalDefence(
            candidateId: candId,
            candidateName: 'Sazrin Bin Mohd',
            candidateEmail: 'sazrin@oum.edu.my',
            faculty: 'Faculty of Business and Management',
            programme: 'Doctor of Business Administration (DBA)',
            researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES',
            supervisors: const [zaidiSupervisor],
            actualWordCount: 35000,
            documents: [docxDoc],
          ),
          throwsA(isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Research Proposal Manuscript must be a PDF document (.pdf)'),
          )),
        );
      });
    });
  });
}
