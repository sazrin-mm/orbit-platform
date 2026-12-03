import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/registries/academic_registry.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/applications/models/application_models.dart';
import 'package:orbit_platform/features/applications/view_models/applications_view_model.dart';
import 'package:orbit_platform/features/supervision/models/academic_report_forms.dart';
import 'package:orbit_platform/features/supervision/views/assessor_workspace_view.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Uint8List pdfBytes;
  late String pdfSha256;
  const String expectedSha256 = 'e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e';
  const int expectedByteSize = 1003170;

  setUpAll(() {
    final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    expect(file.existsSync(), isTrue, reason: 'Authoritative PDF must exist at assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    pdfBytes = file.readAsBytesSync();
    pdfSha256 = ProposalPayloadRepository.computeSha256(pdfBytes);
  });

  setUp(() {
    SharedStorageService.clear();
    ProposalPayloadRepository.clearSession();

    // Store authoritative uploaded PDF bytes under the canonical Sazrin storage key
    ProposalPayloadRepository.storeScopedProposal(
      applicationId: 'APP-2026-SAZRIN-PGR12-1',
      candidateId: 'CGS-2026-PROP',
      documentVersion: 'v1.0',
      file: OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: pdfBytes.length,
        bytes: pdfBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: pdfSha256,
      ),
    );
  });

  group('Post-Correction Data-Integrity & Identity Audit', () {
    test('Audit 1: Recalculate and Verify Actual PDF Bytes (Size, SHA-256, Pages, Filename, MIME)', () {
      expect(pdfBytes.length, equals(expectedByteSize), reason: 'Physical byte size must match exact corrected file');
      expect(pdfSha256, equals(expectedSha256), reason: 'Physical SHA-256 must match authentic corrected hash');

      final pages = ProposalPayloadRepository.extractProposalPages(pdfBytes);
      expect(pages.length, equals(120), reason: 'PDF page count must be exactly 120');

      final stored = ProposalPayloadRepository.getProposalFileForCandidate(
        'CGS-2026-PROP',
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        documentVersion: 'v1.0',
      );
      expect(stored.name, equals('Proposal for PD_Sazrin Bin Mohd.pdf'));
      expect(stored.mimeType, equals('application/pdf'));
      expect(stored.size, equals(expectedByteSize));
      expect(stored.effectiveSha256, equals(expectedSha256));
    });

    test('Audit 2: Runtime Copy Byte & Hash Parity (web/documents/)', () {
      final webFile = File('web/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      expect(webFile.existsSync(), isTrue, reason: 'Runtime copy must exist at web/documents/');
      final webBytes = webFile.readAsBytesSync();
      final webSha256 = ProposalPayloadRepository.computeSha256(webBytes);

      expect(webBytes.length, equals(expectedByteSize), reason: 'Runtime copy size must match assets file exactly');
      expect(webSha256, equals(expectedSha256), reason: 'Runtime copy SHA-256 must match assets file exactly');
      expect(webSha256, equals(pdfSha256), reason: 'Runtime copy hash must match loaded PDF bytes hash');
    });

    test('Audit 3: Identity Verification on Content Streams & Final Rendered Declaration Page', () {
      // 1. Confirm CGS-2026-PROP is present in stream and decoded pages
      expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytes, 'CGS-2026-PROP'), isTrue);

      // 2. Confirm CGS02049529 is completely absent across all streams
      expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytes, 'CGS02049529'), isFalse);
      expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytes, '02049529'), isFalse);

      // 3. Confirm CHAN WEE NEE is absent
      expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytes, 'CHAN WEE NEE'), isFalse);

      // 4. Confirm SAZRIN BIN MOHD is present
      expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytes, 'SAZRIN BIN MOHD'), isTrue);
      expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytes, 'Sazrin Bin Mohd'), isTrue);

      // 5. Confirm no other candidate identity in stream
      for (final otherCand in ['Ahmad Razak', 'Chong Mei Ling', 'Kavitha a/p Rajan', 'Siti Hajar', 'CGS-2023-1102']) {
        expect(ProposalPayloadRepository.pdfContainsMarker(pdfBytes, otherCand), isFalse);
      }

      // 6. Confirm final rendered declaration page (Page 3) contains corrected matric number
      final pages = ProposalPayloadRepository.extractProposalPages(pdfBytes);
      expect(pages.length, equals(120));
      final declarationPage = pages[2];
      expect(declarationPage, contains('DECLARATION'));
      expect(declarationPage, contains('CGS-2026-PROP'), reason: 'Declaration page must contain corrected matric number CGS-2026-PROP');
      expect(declarationPage, contains('Sazrin Bin Mohd'), reason: 'Declaration page must contain candidate name');
      expect(declarationPage, contains('16 Oct 2026'), reason: 'Declaration page must contain declaration date');
      expect(declarationPage, isNot(contains('CGS02049529')), reason: 'Declaration page must NOT contain CGS02049529');
    });

    test('Audit 4: Scoped Storage and 5-Role Resolution Parity (Candidate, Supervisor, PD, OUMGC, Assessor)', () {
      // Storage key validation
      final key = ProposalPayloadRepository.buildStorageKey(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );
      expect(key, equals('APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0'));

      // 1. Candidate View resolution
      final candRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );

      // 2. Supervisor View resolution
      final supRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        expectedAuthorMarker: ProposalPayloadRepository.sazrinExpectedAuthorMarker,
      );

      // 3. Programme Director View resolution
      final pdRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        expectedAuthorMarker: ProposalPayloadRepository.sazrinExpectedAuthorMarker,
      );

      // 4. OUMGC View resolution
      final oumgcRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );

      // 5. Assessor View resolution
      final assessorRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        expectedAuthorMarker: ProposalPayloadRepository.sazrinExpectedAuthorMarker,
      );

      final resolutions = [candRes, supRes, pdRes, oumgcRes, assessorRes];

      for (final res in resolutions) {
        expect(res.status, equals(ProposalIdentityStatus.valid), reason: 'Corrected document must resolve as valid');
        expect(res.isMismatch, isFalse);
        expect(res.file.hasIdentityMismatch, isFalse);
        expect(res.file.name, equals('Proposal for PD_Sazrin Bin Mohd.pdf'));
        expect(res.file.mimeType, equals('application/pdf'));
        expect(res.file.size, equals(expectedByteSize));
        expect(res.file.effectiveSha256, equals(expectedSha256));
        expect(res.file.bytes, isNotNull);
        expect(res.file.bytes!.length, equals(expectedByteSize));
        expect(ProposalPayloadRepository.computeSha256(res.file.bytes!), equals(expectedSha256));
      }
    });

    test('Audit 5: Endorsements are Unblocked for the Corrected File', () {
      final resolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );
      expect(resolution.status, equals(ProposalIdentityStatus.valid));
      expect(resolution.file.hasIdentityMismatch, isFalse);

      final initialVm = ApplicationsViewModel();
      if (!initialVm.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1')) {
        initialVm.submitPgr12_1ProposalDefence(
          candidateId: 'CGS-2026-PROP',
          candidateName: 'Sazrin bin Mohd',
          candidateEmail: 'sazrin.mohd@oum.edu.my',
          faculty: 'Faculty of Business and Management',
          programme: 'Doctor of Business Administration (DBA)',
          researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          supervisors: const [
            AcademicSupervisor(
              name: 'Prof. Dr. Ahmad Zaidi',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              email: 'ahmad_zaidi@oum.edu.my',
            ),
          ],
          actualWordCount: 33500,
        );
      }
      final initialApps = initialVm.applications.map((a) {
        if (a.id == 'APP-2026-SAZRIN-PGR12-1') {
          return a.copyWith(stage: ApplicationStage.supervisorVerification);
        }
        return a;
      }).toList();
      final vm = ApplicationsViewModel(initialData: initialApps);
      final appBefore = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      final report = vm.getOrCreatePgr12_1Report(appBefore);
      report.candidateActualWordCount = 33500;
      report.isFormattingChecklistVerifiedBySupervisor = true;
      report.formattingChecklistItems = authoritativeProposalFormattingChecklist
          .map((i) => i.copyWith(supervisorStatus: SupervisorItemVerificationStatus.verified))
          .toList();
      vm.saveSupervisorPgr12_1Draft(report);

      final nominee1 = ExaminerNominee(
        name: 'Prof. Dr. Aminah binti Razali',
        role: 'External Assessor',
        designation: 'Professor',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Public Administration',
        email: 'aminah.razali@um.edu.my',
        cvFileName: 'Prof_Aminah_CV.pdf',
        expertise: 'Public Sector Governance',
        remarks: 'Nominated for Proposal Defence',
        isExternal: true,
      );
      final nominee2 = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Kamal bin Hassan',
        role: 'External Assessor',
        designation: 'Associate Professor',
        institution: 'Universiti Kebangsaan Malaysia',
        qualification: 'PhD in Human Resource Management',
        email: 'kamal.hassan@ukm.edu.my',
        cvFileName: 'Assoc_Prof_Kamal_CV.pdf',
        expertise: 'Organizational Performance',
        remarks: 'Nominated for Proposal Defence',
        isExternal: true,
      );

      final timelineCountBefore = appBefore.timeline.length;

      // Supervisor endorsement succeeds on valid document
      vm.supervisorEndorsePgr12_1(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Candidate demonstrates strong doctoral readiness.',
        nominees: [nominee1, nominee2],
      );

      final appAfter = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(appAfter.timeline.length, equals(timelineCountBefore + 1), reason: 'Supervisor endorsement must proceed and record timeline event');
    });

    testWidgets('Audit 6: Assessor Workspace Renders Valid Document without Identity Mismatch Banner', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AssessorWorkspaceView(
              academicId: AcademicRegistry.drAbdulMutalib.academicId,
              initialTab: 3, // Proposal Viewer Tab
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No mismatch banner
      expect(find.byKey(const ValueKey('proposal_identity_mismatch_banner')), findsNothing);
      expect(find.text('Document Identity Mismatch Detected'), findsNothing);

      // Proposal viewer renders genuine document details
      expect(find.textContaining('Proposal for PD_Sazrin Bin Mohd.pdf'), findsWidgets);
    });

    test('Audit 7: CGS02049529 is Strictly Rejected if Reintroduced (Regression Guard)', () {
      // Construct a corrupted file reintroducing CGS02049529
      final corruptedContent = 'BT (Matric Number : CGS02049529) Tj (SAZRIN BIN MOHD) Tj ET';
      final corruptedBytes = Uint8List.fromList(corruptedContent.codeUnits);

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: corruptedBytes.length,
          bytes: corruptedBytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
          sha256Hash: ProposalPayloadRepository.computeSha256(corruptedBytes),
        ),
      );

      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );

      expect(res.status, equals(ProposalIdentityStatus.identityMismatch));
      expect(res.isMismatch, isTrue);
      expect(res.detectedConflictingMarker, equals('CGS02049529'));
      expect(res.file.hasIdentityMismatch, isTrue);
      expect(res.file.bytes, isNull, reason: 'Bytes must be cleared on mismatch');

      // Supervisor endorsement must be blocked when mismatched even if other fields are valid
      final initialVm = ApplicationsViewModel();
      if (!initialVm.applications.any((a) => a.id == 'APP-2026-SAZRIN-PGR12-1')) {
        initialVm.submitPgr12_1ProposalDefence(
          candidateId: 'CGS-2026-PROP',
          candidateName: 'Sazrin bin Mohd',
          candidateEmail: 'sazrin.mohd@oum.edu.my',
          faculty: 'Faculty of Business and Management',
          programme: 'Doctor of Business Administration (DBA)',
          researchTitle: 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA',
          supervisors: const [
            AcademicSupervisor(
              name: 'Prof. Dr. Ahmad Zaidi',
              role: 'Main Supervisor',
              affiliation: 'Internal OUM',
              email: 'ahmad_zaidi@oum.edu.my',
            ),
          ],
          documents: const [
            VersionedDocument(
              id: 'DOC-PROP-1',
              name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
              version: 'v1.0',
              fileType: 'PDF',
              uploadedBy: 'Sazrin bin Mohd (Candidate)',
              uploadedDate: 'Today',
              sizeBytesString: '1.0 MB',
              status: DocumentStatus.verified,
            ),
          ],
          actualWordCount: 33500,
        );
      }
      final initialApps = initialVm.applications.map((a) {
        if (a.id == 'APP-2026-SAZRIN-PGR12-1') {
          return a.copyWith(stage: ApplicationStage.supervisorVerification);
        }
        return a;
      }).toList();
      final vm = ApplicationsViewModel(initialData: initialApps);
      final appBefore = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      final report = vm.getOrCreatePgr12_1Report(appBefore);
      report.candidateActualWordCount = 33500;
      report.isFormattingChecklistVerifiedBySupervisor = true;
      report.formattingChecklistItems = authoritativeProposalFormattingChecklist
          .map((i) => i.copyWith(supervisorStatus: SupervisorItemVerificationStatus.verified))
          .toList();
      vm.saveSupervisorPgr12_1Draft(report);

      final nominee1 = ExaminerNominee(
        name: 'Prof. Dr. Aminah binti Razali',
        role: 'External Assessor',
        designation: 'Professor',
        institution: 'Universiti Malaya',
        qualification: 'PhD in Public Administration',
        email: 'aminah.razali@um.edu.my',
        cvFileName: 'Prof_Aminah_CV.pdf',
        expertise: 'Public Sector Governance',
        remarks: 'Nominated for Proposal Defence',
        isExternal: true,
      );
      final nominee2 = ExaminerNominee(
        name: 'Assoc. Prof. Dr. Kamal bin Hassan',
        role: 'External Assessor',
        designation: 'Associate Professor',
        institution: 'Universiti Kebangsaan Malaysia',
        qualification: 'PhD in Human Resource Management',
        email: 'kamal.hassan@ukm.edu.my',
        cvFileName: 'Assoc_Prof_Kamal_CV.pdf',
        expertise: 'Organizational Performance',
        remarks: 'Nominated for Proposal Defence',
        isExternal: true,
      );

      final timelineCountBefore = appBefore.timeline.length;

      vm.supervisorEndorsePgr12_1(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        supervisorName: 'Prof. Dr. Ahmad Zaidi',
        remarks: 'Certified candidate readiness.',
        nominees: [nominee1, nominee2],
      );

      final appAfter = vm.applications.firstWhere((a) => a.id == 'APP-2026-SAZRIN-PGR12-1');
      expect(appAfter.timeline.length, equals(timelineCountBefore), reason: 'Supervisor endorsement must be blocked if CGS02049529 is reintroduced');
    });
  });
}
