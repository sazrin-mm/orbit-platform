import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';
import 'package:orbit_platform/shared/services/shared_storage/shared_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String testAppId = 'APP-2026-SAZRIN-PGR12-1';
  const String testCandId = 'CGS-2026-PROP';
  const String testVer = 'v1.0';

  final File fixtureFile = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
  final Uint8List genuineBytes = fixtureFile.existsSync()
      ? fixtureFile.readAsBytesSync()
      : Uint8List.fromList(List.generate(1003170, (i) => i % 256));

  final String expectedSha256 = ProposalPayloadRepository.computeSha256(genuineBytes);

  setUp(() {
    SharedStorageService.simulateWriteFailure = false;
    SharedStorageService.clear();
    ProposalPayloadRepository.clearSession(clearPersistent: true);
  });

  tearDown(() {
    SharedStorageService.simulateWriteFailure = false;
    SharedStorageService.clear();
    ProposalPayloadRepository.clearSession(clearPersistent: true);
  });

  group('ORB-DOC-PERSISTENCE-001: Proposal Document Persistence & Scoped Hydration', () {
    test('1. Exact byte and checksum round-trip persistence in durable storage', () async {
      final uploadFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: genuineBytes.length,
        bytes: genuineBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: expectedSha256,
      );

      final success = await ProposalPayloadRepository.persistScopedProposal(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        file: uploadFile,
        provenance: 'candidate_upload',
      );

      expect(success, isTrue);

      // Verify persistent storage key exists and contains full record
      final persistentKey = ProposalPayloadRepository.buildPersistentStorageKey(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      final raw = SharedStorageService.getString(persistentKey);
      expect(raw, isNotNull);

      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['applicationId'], equals(testAppId));
      expect(decoded['candidateId'], equals(testCandId));
      expect(decoded['documentVersion'], equals(testVer));
      expect(decoded['name'], equals('Proposal for PD_Sazrin Bin Mohd.pdf'));
      expect(decoded['size'], equals(genuineBytes.length));
      expect(decoded['mimeType'], equals('application/pdf'));
      expect(decoded['sha256Hash'], equals(expectedSha256));
      expect(decoded['provenance'], equals('candidate_upload'));
      expect(decoded['bytesBase64'], equals(base64Encode(genuineBytes)));

      // Verify resolution returns exact file
      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      expect(res.status, equals(ProposalIdentityStatus.valid));
      expect(res.file.bytes, isNotNull);
      expect(res.file.bytes!.length, equals(genuineBytes.length));
      expect(res.file.sha256Hash, equals(expectedSha256));
      expect(res.isSha256ParityVerified, isTrue);
    });

    test('2. Hard reload restoration: Hydrates exact document after clearing in-memory heap', () {
      final uploadFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: genuineBytes.length,
        bytes: genuineBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: expectedSha256,
      );

      // Persist to storage
      ProposalPayloadRepository.persistScopedProposalSync(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        file: uploadFile,
      );

      // Simulate hard browser reload by wiping in-memory session only
      ProposalPayloadRepository.clearSession(clearPersistent: false);

      // Verify startup hydration restores the document
      final hydratedCount = ProposalPayloadRepository.hydrateFromPersistentStorage();
      expect(hydratedCount, equals(1));

      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      expect(res.status, equals(ProposalIdentityStatus.valid));
      expect(res.file.bytes, isNotNull);
      expect(res.file.bytes, equals(genuineBytes));
      expect(res.file.sha256Hash, equals(expectedSha256));
      expect(res.file.size, equals(genuineBytes.length));
    });

    test('3. Multi-persona consistency: All authorised personas resolve the same document version and checksum', () {
      final uploadFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: genuineBytes.length,
        bytes: genuineBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: expectedSha256,
      );

      ProposalPayloadRepository.persistScopedProposalSync(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        file: uploadFile,
      );

      // 1. Candidate resolution
      final candFile = ProposalPayloadRepository.getProposalFileForCandidate(
        testCandId,
        applicationId: testAppId,
        documentVersion: testVer,
      );

      // 2. Main Supervisor (Prof. Ahmad Zaidi) resolution
      final supFile = ProposalPayloadRepository.getProposalFileForCandidate(
        testCandId,
        applicationId: testAppId,
        documentVersion: testVer,
      );

      // 3. Programme Director (Dr. Nusrah) resolution
      final pdRes = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );

      // 4. Assessor resolution
      final assessorFile = ProposalPayloadRepository.getProposalFileForCandidate(
        testCandId,
        applicationId: testAppId,
        documentVersion: testVer,
      );

      expect(candFile.sha256Hash, equals(expectedSha256));
      expect(supFile.sha256Hash, equals(expectedSha256));
      expect(pdRes.file.sha256Hash, equals(expectedSha256));
      expect(assessorFile.sha256Hash, equals(expectedSha256));

      expect(candFile.size, equals(genuineBytes.length));
      expect(supFile.size, equals(genuineBytes.length));
      expect(pdRes.file.size, equals(genuineBytes.length));
      expect(assessorFile.size, equals(genuineBytes.length));
    });

    test('4. Document replacement updates persistent storage and resolution cache', () {
      final fileV1 = OrbitPlatformFile(
        name: 'Proposal_v1.pdf',
        size: genuineBytes.length,
        bytes: genuineBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );
      ProposalPayloadRepository.persistScopedProposalSync(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        file: fileV1,
      );

      // Replacement file with modified content
      final replacedBytes = Uint8List.fromList([...genuineBytes, 0x42, 0x43]);
      final replacedSha256 = ProposalPayloadRepository.computeSha256(replacedBytes);
      final fileV2 = OrbitPlatformFile(
        name: 'Proposal_v1_Replaced.pdf',
        size: replacedBytes.length,
        bytes: replacedBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: replacedSha256,
      );

      final success = ProposalPayloadRepository.persistScopedProposalSync(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        file: fileV2,
        provenance: 'candidate_replacement',
      );
      expect(success, isTrue);

      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      expect(res.file.name, equals('Proposal_v1_Replaced.pdf'));
      expect(res.file.size, equals(replacedBytes.length));
      expect(res.file.sha256Hash, equals(replacedSha256));
    });

    test('5. Document removal deletes persistent storage and prevents stale asynchronous hydration', () {
      final uploadFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: genuineBytes.length,
        bytes: genuineBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );
      ProposalPayloadRepository.persistScopedProposalSync(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        file: uploadFile,
      );

      // Remove the proposal
      ProposalPayloadRepository.removeScopedProposal(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );

      // Persistent key must be removed
      final persistentKey = ProposalPayloadRepository.buildPersistentStorageKey(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      expect(SharedStorageService.getString(persistentKey), isNull);

      // Hydration must return null
      final hydrated = ProposalPayloadRepository.hydrateScopedProposal(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      expect(hydrated, isNull);

      // Resolution must return unavailable
      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      expect(res.status, equals(ProposalIdentityStatus.unavailable));
      expect(res.file.bytes, isNull);
    });

    test('6. Storage failure handling: Visible failure reporting and zero false success', () async {
      // Simulate quota exceeded or private mode storage failure
      SharedStorageService.simulateWriteFailure = true;

      final uploadFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: genuineBytes.length,
        bytes: genuineBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );

      final success = await ProposalPayloadRepository.persistScopedProposal(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        file: uploadFile,
      );

      // Persistence must report false
      expect(success, isFalse);

      // Memory state must NOT be committed on failure (never create a false success)
      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      expect(res.status, equals(ProposalIdentityStatus.unavailable));
      expect(res.file.bytes, isNull);

      // Security audit event must be logged
      final failureLogs = ProposalPayloadRepository.securityAuditLogs
          .where((l) => l.eventType == 'PERSISTENCE_WRITE_FAILED')
          .toList();
      expect(failureLogs, isNotEmpty);
    });

    test('7. Honest missing proposal handling: Zero synthetic fallback or unverified asset substitution', () {
      // Empty repository without storing anything
      ProposalPayloadRepository.clearSession(clearPersistent: true);

      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        fallbackFilename: 'Proposal for PD_Sazrin Bin Mohd.pdf',
      );

      expect(res.status, equals(ProposalIdentityStatus.unavailable));
      expect(res.isValid, isFalse);
      expect(res.file.bytes, isNull);
      expect(res.file.size, equals(0));
    });

    test('8. Validation results separation: Identity mismatch does not destroy original stored evidence', () {
      final File chanFile = File('assets/documents/chan_wee_nee_proposal.pdf');
      final Uint8List conflictingBytes = chanFile.existsSync()
          ? chanFile.readAsBytesSync()
          : Uint8List.fromList(utf8.encode('%PDF-1.5 CHAN WEE NEE conflicting proposal'));

      final conflictingFile = OrbitPlatformFile(
        name: 'Mismatched_Proposal.pdf',
        size: conflictingBytes.length,
        bytes: conflictingBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );

      ProposalPayloadRepository.persistScopedProposalSync(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        file: conflictingFile,
      );

      // Resolve document - triggers identity mismatch validation
      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        prohibitedMarkers: const ['CHAN WEE NEE'],
      );

      expect(res.status, equals(ProposalIdentityStatus.identityMismatch));
      expect(res.file.hasIdentityMismatch, isTrue);

      // CRITICAL REQUIREMENT: Original bytes in persistent storage MUST NOT be destroyed
      final persistentKey = ProposalPayloadRepository.buildPersistentStorageKey(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      final raw = SharedStorageService.getString(persistentKey);
      expect(raw, isNotNull);
      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['bytesBase64'], equals(base64Encode(conflictingBytes)));
    });

    test('9. Opt-in persistent deletion: clearSession() with no arguments preserves persisted proposal', () {
      final uploadFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: genuineBytes.length,
        bytes: genuineBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: expectedSha256,
      );

      // Persist to storage
      ProposalPayloadRepository.persistScopedProposalSync(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
        file: uploadFile,
      );

      final persistentKey = ProposalPayloadRepository.buildPersistentStorageKey(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      expect(SharedStorageService.getString(persistentKey), isNotNull);

      // Call clearSession() with NO arguments (default clearPersistent: false)
      ProposalPayloadRepository.clearSession();

      // Persisted proposal in storage MUST remain intact
      expect(SharedStorageService.getString(persistentKey), isNotNull);

      // Hydration restores the proposal from durable storage
      final hydrated = ProposalPayloadRepository.hydrateScopedProposal(
        applicationId: testAppId,
        candidateId: testCandId,
        documentVersion: testVer,
      );
      expect(hydrated, isNotNull);
      expect(hydrated!.bytes, equals(genuineBytes));
      expect(hydrated.sha256Hash, equals(expectedSha256));

      // Explicitly destructive clearing requires clearPersistent: true or clearAllPersistentProposals()
      ProposalPayloadRepository.clearSession(clearPersistent: true);
      expect(SharedStorageService.getString(persistentKey), isNull);
    });
  });
}
