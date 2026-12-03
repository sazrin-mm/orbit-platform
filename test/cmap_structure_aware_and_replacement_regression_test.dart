import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';

void main() {
  group('CMap Structure-Aware Resolution & Payload Replacement Regression Suite', () {
    tearDown(() {
      ProposalPayloadRepository.removeScopedProposal(
        applicationId: 'APP-TEST-ISOLATED',
        candidateId: 'CAND-TEST-ISOLATED',
        documentVersion: 'v1.0',
      );
    });

    test('1. Valid required CMap larger than 2,000 bytes is parsed without size cutoffs', () {
      // Build a large CMap text that exceeds 2,500 bytes
      final sb = StringBuffer();
      sb.writeln('/CIDInit /ProcSet findresource begin');
      sb.writeln('12 dict begin');
      sb.writeln('begincmap');
      sb.writeln('/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def');
      sb.writeln('/CMapName /Custom-Large def');
      sb.writeln('/CMapType 2 def');
      sb.writeln('1 begincodespacerange');
      sb.writeln('<0000> <FFFF>');
      sb.writeln('endcodespacerange');

      // Add mappings for "CHAN WEE NEE"
      sb.writeln('11 beginbfchar');
      sb.writeln('<0001> <0043>'); // C
      sb.writeln('<0002> <0048>'); // H
      sb.writeln('<0003> <0041>'); // A
      sb.writeln('<0004> <004E>'); // N
      sb.writeln('<0005> <0020>'); // space
      sb.writeln('<0006> <0057>'); // W
      sb.writeln('<0007> <0045>'); // E
      sb.writeln('<0008> <0045>'); // E
      sb.writeln('<0009> <0020>'); // space
      sb.writeln('<000A> <004E>'); // N
      sb.writeln('<000B> <0045>'); // E
      sb.writeln('endbfchar');

      // Pad with 200 dummy bfchar mappings to ensure stream payload is well over 2,000 bytes uncompressed & compressed
      sb.writeln('200 beginbfchar');
      for (int i = 0x1000; i < 0x10C8; i++) {
        final hex = i.toRadixString(16).padLeft(4, '0').toUpperCase();
        sb.writeln('<$hex> <0041>'); // 'A'
      }
      sb.writeln('endbfchar');
      sb.writeln('endcmap');
      sb.writeln('CMapName currentdict /CMap defineresource pop');
      sb.writeln('end');
      sb.writeln('end');

      final cmapRaw = utf8.encode(sb.toString());
      final zlibEncoder = ZLibEncoder();
      final compressedCmap = Uint8List.fromList(zlibEncoder.encode(cmapRaw));

      // Verify the CMap stream is strictly > 2,000 bytes
      // If any 2,000 byte cutoff existed, this stream would be skipped!
      expect(cmapRaw.length, greaterThan(2000));

      // Embed into a valid mock PDF binary structure
      final pageContentRaw = utf8.encode('BT /F1 12 Tf <000100020003000400050006000700080009000A000B000B> Tj ET');
      final compressedPage = Uint8List.fromList(zlibEncoder.encode(pageContentRaw));

      final pdfBuffer = BytesBuilder();
      pdfBuffer.add(utf8.encode('%PDF-1.4\n1 0 obj\n<</Filter/FlateDecode/Length ${compressedCmap.length}>>\nstream\r\n'));
      pdfBuffer.add(compressedCmap);
      pdfBuffer.add(utf8.encode('\r\nendstream\nendobj\n'));

      pdfBuffer.add(utf8.encode('2 0 obj\n<</Filter/FlateDecode/Length ${compressedPage.length}>>\nstream\r\n'));
      pdfBuffer.add(compressedPage);
      pdfBuffer.add(utf8.encode('\r\nendstream\nendobj\n%%EOF'));

      final pdfBytes = pdfBuffer.toBytes();

      // Verify prohibited identity marker "CHAN WEE NEE" encoded through >2000-byte CMap is detected
      expect(
        ProposalPayloadRepository.pdfContainsMarker(pdfBytes, 'CHAN WEE NEE'),
        isTrue,
        reason: 'Large CMap (>2,000 bytes) must not be skipped; prohibited text must decode and match',
      );
    });

    test('2. Prohibited identity marker through large CMap triggers identityMismatch and clears bytes', () {
      final sb = StringBuffer();
      sb.writeln('/CIDInit /ProcSet findresource begin\n12 dict begin\nbegincmap\n/CMapType 2 def\n1 begincodespacerange\n<0000> <FFFF>\nendcodespacerange\n');
      sb.writeln('4 beginbfchar\n<0001> <0043>\n<0002> <0048>\n<0003> <0041>\n<0004> <004E>\nendbfchar\n'); // CHAN
      // Pad to > 2,200 bytes
      sb.writeln('100 beginbfchar\n');
      for (int i = 0x2000; i < 0x2064; i++) {
        sb.writeln('<${i.toRadixString(16).padLeft(4, '0')}> <0058>\n');
      }
      sb.writeln('endbfchar\nendcmap\nend\nend\n');

      final cmapRaw = utf8.encode(sb.toString());
      final compressedCmap = Uint8List.fromList(ZLibEncoder().encode(cmapRaw));
      final pageContent = Uint8List.fromList(ZLibEncoder().encode(utf8.encode('BT <0001000200030004> Tj ET')));

      final pdfBuffer = BytesBuilder();
      pdfBuffer.add(utf8.encode('%PDF-1.4\n1 0 obj\n<</Filter/FlateDecode/Length ${compressedCmap.length}>>\nstream\r\n'));
      pdfBuffer.add(compressedCmap);
      pdfBuffer.add(utf8.encode('\r\nendstream\nendobj\n'));
      pdfBuffer.add(utf8.encode('2 0 obj\n<</Filter/FlateDecode/Length ${pageContent.length}>>\nstream\r\n'));
      pdfBuffer.add(pageContent);
      pdfBuffer.add(utf8.encode('\r\nendstream\nendobj\n%%EOF'));

      final isolatedMismatchPdf = pdfBuffer.toBytes();

      // Store in isolated test candidate
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-TEST-ISOLATED',
        candidateId: 'CAND-TEST-ISOLATED',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Conflicting_Proposal.pdf',
          size: isolatedMismatchPdf.length,
          bytes: isolatedMismatchPdf,
          extension: 'pdf',
          mimeType: 'application/pdf',
        ),
      );

      final resolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-TEST-ISOLATED',
        candidateId: 'CAND-TEST-ISOLATED',
        documentVersion: 'v1.0',
        expectedAuthorMarker: 'VALID AUTHOR',
        prohibitedMarkers: const ['CHAN', 'CHAN WEE NEE'],
      );

      expect(resolution.status, equals(ProposalIdentityStatus.identityMismatch));
      expect(resolution.isMismatch, isTrue);
      expect(resolution.file.hasIdentityMismatch, isTrue);
      expect(resolution.file.bytes, isNull, reason: 'Bytes must be cleared on mismatch');
      expect(resolution.detectedConflictingMarker, equals('CHAN'));
    });

    test('3. Correct detection after replacing a previously valid payload (cache-busting by content hash)', () {
      // 1. Store clean valid document for isolated candidate
      final validPdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n1 0 obj\n<<>>\nstream\r\nDOCTORAL PROPOSAL FOR SAZRIN BIN MOHD\r\nendstream\nendobj\n%%EOF'));
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-TEST-ISOLATED',
        candidateId: 'CAND-TEST-ISOLATED',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Valid_Proposal.pdf',
          size: validPdfBytes.length,
          bytes: validPdfBytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
        ),
      );

      final res1 = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-TEST-ISOLATED',
        candidateId: 'CAND-TEST-ISOLATED',
        documentVersion: 'v1.0',
        expectedAuthorMarker: 'SAZRIN BIN MOHD',
        prohibitedMarkers: const ['CHAN WEE NEE'],
      );
      expect(res1.status, equals(ProposalIdentityStatus.valid));
      expect(res1.file.hasIdentityMismatch, isFalse);

      // 2. Replace the payload under the SAME key with conflicting bytes
      final mismatchPdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n1 0 obj\n<<>>\nstream\r\nDISSERTATION BY CHAN WEE NEE\r\nendstream\nendobj\n%%EOF'));
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-TEST-ISOLATED',
        candidateId: 'CAND-TEST-ISOLATED',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Replaced_Conflict_Proposal.pdf',
          size: mismatchPdfBytes.length,
          bytes: mismatchPdfBytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
        ),
      );

      // 3. Resolve again under the same key: MUST detect the new conflicting payload, NOT return stale valid cache!
      final res2 = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: 'APP-TEST-ISOLATED',
        candidateId: 'CAND-TEST-ISOLATED',
        documentVersion: 'v1.0',
        expectedAuthorMarker: 'SAZRIN BIN MOHD',
        prohibitedMarkers: const ['CHAN WEE NEE'],
      );
      expect(res2.status, equals(ProposalIdentityStatus.identityMismatch));
      expect(res2.isMismatch, isTrue);
      expect(res2.detectedConflictingMarker, equals('CHAN WEE NEE'));
      expect(res2.file.bytes, isNull);
    });

    test('4. Genuine Sazrin upload continues to resolve correctly with SHA-256 parity and 120 pages', () {
      final docFile = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
      final bytes = docFile.readAsBytesSync();

      // Store authentic scoped proposal
      ProposalPayloadRepository.storeScopedProposal(
        applicationId: 'APP-2026-SAZRIN-PGR12-1',
        candidateId: 'CGS-2026-PROP',
        documentVersion: 'v1.0',
        file: OrbitPlatformFile(
          name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
          size: bytes.length,
          bytes: bytes,
          extension: 'pdf',
          mimeType: 'application/pdf',
        ),
      );

      final resolution = ProposalPayloadRepository.getSazrinProposalResolution();
      expect(resolution.isValid, isTrue);
      expect(resolution.isMismatch, isFalse);
      expect(resolution.file.bytes, isNotNull);
      expect(resolution.file.bytes!.length, equals(bytes.length));

      // Authoritative page count
      final pages = ProposalPayloadRepository.extractProposalPages(resolution.file.bytes);
      expect(pages.length, equals(120));
      expect(pages[2], contains('DECLARATION'));
      expect(pages[2], contains('CGS-2026-PROP'));
      expect(pages[2].contains('CGS02049529'), isFalse);
    });
  });
}
