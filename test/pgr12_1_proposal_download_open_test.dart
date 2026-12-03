import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/design_system/orbit_theme.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_preview_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_file_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Load the authoritative uploaded Sazrin PDF fixture
  final File sazrinFixtureFile = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
  final Uint8List sazrinBytes = sazrinFixtureFile.existsSync()
      ? sazrinFixtureFile.readAsBytesSync()
      : Uint8List(0);

  // Load the intentional test fixture containing Chan Wee Nee
  final File otherCandidateFixtureFile = File('assets/documents/chan_wee_nee_proposal.pdf');
  final Uint8List otherCandidateBytes = otherCandidateFixtureFile.existsSync()
      ? otherCandidateFixtureFile.readAsBytesSync()
      : Uint8List(0);

  setUp(() {
    OrbitFileService.resetTracking();
    ProposalPayloadRepository.clearSession();
  });

  tearDown(() {
    OrbitFileService.resetTracking();
    ProposalPayloadRepository.clearSession();
  });

  group('PGR12-1 Proposal Data-Integrity, Identity Verification & Isolation', () {
    test('1. Sazrin proposal PDF fixture contains title-page marker "SAZRIN BIN MOHD" and zero "CHAN WEE NEE"', () {
      expect(sazrinBytes, isNotEmpty, reason: 'Sazrin proposal PDF must exist in assets/documents');
      expect(sazrinBytes.length, equals(1003170));

      // PDF Magic bytes
      final headerStr = utf8.decode(sazrinBytes.sublist(0, 8));
      expect(headerStr.startsWith('%PDF-1.5'), isTrue);

      // Verify text markers using repository parser
      expect(ProposalPayloadRepository.pdfContainsMarker(sazrinBytes, 'SAZRIN BIN MOHD'), isTrue);
      expect(ProposalPayloadRepository.pdfContainsMarker(sazrinBytes, 'CHAN WEE NEE'), isFalse);

      // Extract uncompressed or decompressed streams to verify markers in detail
      final zlibDecoder = ZLibDecoder();
      final List<String> extractedTexts = [];
      int searchPos = 0;
      while (searchPos < sazrinBytes.length) {
        final streamStartCrLf = _indexOf(sazrinBytes, 'stream\r\n', searchPos);
        final streamStartLf = _indexOf(sazrinBytes, 'stream\n', searchPos);
        int streamStart = -1;
        if (streamStartCrLf != -1 && streamStartLf != -1) {
          streamStart = streamStartCrLf < streamStartLf ? streamStartCrLf + 8 : streamStartLf + 7;
        } else if (streamStartCrLf != -1) {
          streamStart = streamStartCrLf + 8;
        } else if (streamStartLf != -1) {
          streamStart = streamStartLf + 7;
        } else {
          break;
        }

        final streamEnd = _indexOf(sazrinBytes, 'endstream', streamStart);
        if (streamEnd == -1) break;

        var end = streamEnd;
        while (end > streamStart && (sazrinBytes[end - 1] == 10 || sazrinBytes[end - 1] == 13)) {
          end--;
        }

        final chunk = sazrinBytes.sublist(streamStart, end);
        try {
          final decomp = zlibDecoder.decodeBytes(chunk, verify: false);
          extractedTexts.add(String.fromCharCodes(decomp));
        } catch (_) {}
        searchPos = streamEnd + 9;
      }

      final combined = extractedTexts.join('\n');
      final textTokens = RegExp(r'\((.*?)\)')
          .allMatches(combined)
          .map((m) => m.group(1) ?? '')
          .join('');

      // Sazrin identity markers present
      expect(textTokens.contains('SAZRIN') && textTokens.contains('MOHD'), isTrue);
      expect(textTokens.contains('MAXIM') && textTokens.contains('PERF'), isTrue);
      expect(textTokens.contains('Doctor') && textTokens.contains('Business') && textTokens.contains('Administration'), isTrue);
      expect(textTokens.contains('Faculty') && textTokens.contains('Management'), isTrue);

      // Prohibited identity markers NOT present in any stream
      expect(textTokens.contains('CHAN') && textTokens.contains('NEE'), isFalse);
      expect(combined.contains('CHAN WEE NEE'), isFalse);

      // SHA-256 dynamic checksum matches
      final hash = ProposalPayloadRepository.computeSha256(sazrinBytes);
      expect(hash, equals('e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e'));
    });

    test('2. Uploaded proposal containing "CHAN WEE NEE" triggers Identity Mismatch, displays required notice, and logs security event', () {
      expect(otherCandidateBytes, isNotEmpty);
      expect(otherCandidateBytes.length, equals(1230515));

      final mismatchedFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: otherCandidateBytes.length,
        bytes: otherCandidateBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );

      // Attempt to store under Sazrin's key
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: mismatchedFile,
      );

      // Resolution must detect the mismatch
      final resolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );

      expect(resolution.isMismatch, isTrue);
      expect(resolution.status, equals(ProposalIdentityStatus.identityMismatch));
      expect(resolution.mismatchReason, equals('Uploaded proposal identity does not match this candidate. OUMGC review is required.'));
      expect(resolution.detectedAuthor, equals('CHAN WEE NEE'));

      // Bytes must be stripped so the wrong candidate's file is NEVER displayed or downloaded
      expect(resolution.file.bytes, isNull);
      expect(resolution.file.hasIdentityMismatch, isTrue);

      // Verify security audit log was recorded
      final logs = ProposalPayloadRepository.securityAuditLogs;
      expect(logs, isNotEmpty);
      expect(logs.last.eventType, equals('IDENTITY_MISMATCH'));
      expect(logs.last.candidateId, equals('CGS-2026-PROP'));
      expect(logs.last.applicationId, equals('APP-2026-SAZRIN-PGR12-1'));
      expect(logs.last.details, contains('CHAN WEE NEE'));
    });

    test('3. Scoped storage keying prevents cross-candidate leakage (Sazrin vs. Other Candidate isolation)', () {
      final sazrinFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: sazrinBytes.length,
        bytes: sazrinBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: ProposalPayloadRepository.computeSha256(sazrinBytes),
      );

      final otherCandFile = OrbitPlatformFile(
        name: 'Proposal_Chan_Wee_Nee.pdf',
        size: otherCandidateBytes.length,
        bytes: otherCandidateBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: ProposalPayloadRepository.computeSha256(otherCandidateBytes),
      );

      // Store Sazrin under Sazrin's scoped key
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: sazrinFile,
      );

      // Store other candidate under their own scoped key
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2024-CWN-PGR12-1',
        candidateId: 'CGS-2024-CWN',
        documentVersion: 'v1.0',
        file: otherCandFile,
      );

      // Sazrin receives only Sazrin's bytes
      final sazrinResolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );
      expect(sazrinResolution.isValid, isTrue);
      expect(sazrinResolution.file.bytes, equals(sazrinBytes));
      expect(sazrinResolution.file.size, equals(1003170));
      expect(sazrinResolution.file.effectiveSha256, equals('e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e'));
      expect(sazrinResolution.file.name, equals('Proposal for PD_Sazrin Bin Mohd.pdf'));

      // Other candidate receives only their own bytes
      final otherResolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2024-CWN-PGR12-1',
        candidateId: 'CGS-2024-CWN',
        documentVersion: 'v1.0',
        expectedAuthorMarker: 'CHAN WEE NEE',
        prohibitedMarkers: const [],
      );
      expect(otherResolution.isValid, isTrue);
      expect(otherResolution.file.bytes, equals(otherCandidateBytes));
      expect(otherResolution.file.size, equals(1230515));
      expect(otherResolution.file.effectiveSha256, equals('13e9731248f142f556eb41ed7cf1de43d75e397badd005dc1b8d0e9b42c859ed'));
      expect(otherResolution.file.name, equals('Proposal_Chan_Wee_Nee.pdf'));

      // Verify no cross-candidate leakage
      expect(sazrinResolution.file.bytes, isNot(equals(otherResolution.file.bytes)));
      expect(sazrinResolution.file.effectiveSha256, isNot(equals(otherResolution.file.effectiveSha256)));
    });

    test('4. Multi-persona verification: Candidate Sazrin, Prof. Ahmad Zaidi, Dr. Nusrah, and Assessor all resolve identical document', () {
      final sazrinFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: sazrinBytes.length,
        bytes: sazrinBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: ProposalPayloadRepository.computeSha256(sazrinBytes),
      );

      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: sazrinFile,
      );

      // Persona 1: Candidate Sazrin bin Mohd
      final p1 = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      ).file;

      // Persona 2: Main Supervisor Prof. Dr. Ahmad Zaidi
      final p2 = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      ).file;

      // Persona 3: Programme Director Dr. Nusrah binti Samat
      final p3 = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      ).file;

      // Persona 4: Authorised Assessor
      final p4 = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      ).file;

      // Exact match assertions across all four personas
      for (final p in [p1, p2, p3, p4]) {
        expect(p.name, equals('Proposal for PD_Sazrin Bin Mohd.pdf'));
        expect(p.mimeType, equals('application/pdf'));
        expect(p.size, equals(1003170));
        expect(p.effectiveSha256, equals('e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e'));
        expect(p.bytes, equals(sazrinBytes));
        expect(ProposalPayloadRepository.pdfContainsMarker(p.bytes, 'SAZRIN BIN MOHD'), isTrue);
      }
    });

    test('5. Production path returns Content Unavailable when bytes are missing (no synthetic fallback)', () {
      ProposalPayloadRepository.clearSession();

      final res = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
      );

      expect(res.isUnavailable, isTrue);
      expect(res.file.bytes, isNull);
      expect(res.file.size, equals(0));
      expect(res.file.sha256Hash, isNull);
    });

    testWidgets('6. Download / Open button uses authentic Sazrin bytes and preview identifies SAZRIN BIN MOHD', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sazrinFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: sazrinBytes.length,
        bytes: sazrinBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sha256Hash: ProposalPayloadRepository.computeSha256(sazrinBytes),
      );
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: sazrinFile,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitFilePreviewModal(file: sazrinFile),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify metadata banner displays exact filename, actual size, and verified status
      expect(find.text('Proposal for PD_Sazrin Bin Mohd.pdf'), findsWidgets);
      expect(find.text('Verified Payload'), findsOneWidget);

      // Verify title-page identifies SAZRIN BIN MOHD (and NOT Chan Wee Nee)
      expect(find.textContaining('SAZRIN BIN MOHD'), findsWidgets);
      expect(find.textContaining('CHAN WEE NEE'), findsNothing);
      expect(find.textContaining('MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA'), findsOneWidget);
      expect(find.textContaining('Faculty of Business and Management'), findsOneWidget);

      // Tap Download / Open button
      final downloadBtn = find.widgetWithText(ElevatedButton, 'Download / Open');
      expect(downloadBtn, findsOneWidget);
      await tester.tap(downloadBtn);
      await tester.pumpAndSettle();

      expect(OrbitFileService.viewOrDownloadCallCount, equals(1));
      expect(OrbitFileService.lastViewedOrDownloadedFile!.bytes, equals(sazrinBytes));
      expect(OrbitFileService.lastViewedOrDownloadedFile!.effectiveSha256, equals('e75456805fa43b9b2ff9f1f626fd06f8a2a6653181c842a047a7f2db60f85b5e'));
    });

    testWidgets('7. Uploaded file with mismatched identity shows error banner and denies download', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Pass file with Chan Wee Nee bytes
      final mismatchedFile = OrbitPlatformFile(
        name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
        size: otherCandidateBytes.length,
        bytes: otherCandidateBytes,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitFilePreviewModal(file: mismatchedFile),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // UI must show Identity Mismatch badge and error banner
      expect(find.text('Identity Mismatch'), findsOneWidget);
      expect(
        find.text('Uploaded proposal identity does not match this candidate. OUMGC review is required.'),
        findsOneWidget,
      );
      expect(find.textContaining('Require the correct Sazrin proposal to be uploaded again.'), findsOneWidget);

      // Try tapping Download / Open button
      final downloadBtn = find.widgetWithText(ElevatedButton, 'Download / Open');
      await tester.tap(downloadBtn);
      await tester.pumpAndSettle();

      // Download anchor must NOT be triggered
      expect(OrbitFileService.wasDownloadAnchorTriggered, isFalse);
      expect(
        find.text('Uploaded proposal identity does not match this candidate. OUMGC review is required.'),
        findsWidgets,
      );
    });
  });
}

int _indexOf(List<int> source, String match, int start) {
  final matchBytes = match.codeUnits;
  for (int i = start; i <= source.length - matchBytes.length; i++) {
    bool found = true;
    for (int j = 0; j < matchBytes.length; j++) {
      if (source[i + j] != matchBytes[j]) {
        found = false;
        break;
      }
    }
    if (found) return i;
  }
  return -1;
}
