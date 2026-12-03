import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';

void main() {
  test('Measure timings of cold and warm path PDF operations', () {
    final file = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf');
    final bytes = file.readAsBytesSync();
    print('PDF length: ${bytes.length} bytes');

    // Test 1: computeSha256
    final swSha = Stopwatch()..start();
    final sha = ProposalPayloadRepository.computeSha256(bytes);
    swSha.stop();
    print('TIMING computeSha256: ${swSha.elapsedMilliseconds} ms (SHA: $sha)');

    // Test 2: derivePageCount
    final swPages = Stopwatch()..start();
    final pages = ProposalPayloadRepository.derivePageCount(bytes);
    swPages.stop();
    print('TIMING derivePageCount: ${swPages.elapsedMilliseconds} ms (Pages: $pages)');

    // Test 3: pdfContainsMarker cold (with CMap and zlib decompressions of all streams)
    ProposalPayloadRepository.clearSession(clearPersistent: false);
    final swMarkerCold = Stopwatch()..start();
    final hasMarker = ProposalPayloadRepository.pdfContainsMarker(bytes, 'CGS-2026-PROP');
    swMarkerCold.stop();
    print('TIMING pdfContainsMarker (COLD): ${swMarkerCold.elapsedMilliseconds} ms (Found: $hasMarker)');

    // Test 4: pdfContainsMarker warm
    final swMarkerWarm = Stopwatch()..start();
    final hasMarkerWarm = ProposalPayloadRepository.pdfContainsMarker(bytes, 'Sazrin Bin Mohd');
    swMarkerWarm.stop();
    print('TIMING pdfContainsMarker (WARM): ${swMarkerWarm.elapsedMilliseconds} ms (Found: $hasMarkerWarm)');

    // Test 5: extractProposalPages
    final swPagesExtract = Stopwatch()..start();
    final extracted = ProposalPayloadRepository.extractProposalPages(bytes);
    swPagesExtract.stop();
    print('TIMING extractProposalPages: ${swPagesExtract.elapsedMilliseconds} ms (Count: ${extracted.length})');
  });
}
