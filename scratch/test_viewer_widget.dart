import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/features/supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';

void main() {
  testWidgets('Test Pgr12_1ProposalViewerModal rendering with PO uploaded PDF', (tester) async {
    final file = File(r'C:\Users\OUM\AppData\Local\Google\Chrome\User Data\Profile 10\Local Storage\leveldb\000563.log');
    final rawBytes = file.readAsBytesSync();

    const blockSize = 32768;
    final recordBytes = BytesBuilder();
    int pos = 0;
    while (pos < rawBytes.length) {
      if (pos + 7 > rawBytes.length) break;
      final len = rawBytes[pos + 4] | (rawBytes[pos + 5] << 8);
      final chunkStart = pos + 7;
      final chunkEnd = chunkStart + len;
      if (chunkEnd > rawBytes.length) break;
      recordBytes.add(rawBytes.sublist(chunkStart, chunkEnd));
      pos += blockSize;
    }
    final assembled = recordBytes.toBytes();
    final marker = utf8.encode('orbit_proposal_payload');
    int idx = _indexOf(assembled, marker, 0);

    final b64Key = utf8.encode('"bytesBase64":"');
    final b64Start = _indexOf(assembled, b64Key, idx) + b64Key.length;
    final b64End = _indexOf(assembled, utf8.encode('"'), b64Start);
    final b64Str = utf8.decode(assembled.sublist(b64Start, b64End));
    final pdfBytes = base64Decode(b64Str);

    final propFile = OrbitPlatformFile(
      name: 'Proposal for PD_Sazrin Bin Mohd.pdf',
      size: pdfBytes.length,
      bytes: pdfBytes,
      extension: 'pdf',
      mimeType: 'application/pdf',
    );

    ProposalPayloadRepository.storeScopedProposal(
      applicationId: 'APP-2026-SAZRIN-PGR12-1',
      candidateId: 'CGS-2026-PROP',
      documentVersion: 'v1.0',
      file: propFile,
    );

    await tester.binding.setSurfaceSize(const Size(1280, 900));

    // Pump Pgr12_1ProposalViewerModal AS INVOKED FROM pgr12_1_submission_modal.dart:
    // Notice in pgr12_1_submission_modal.dart:
    // Pgr12_1ProposalViewerModal.show(
    //   context,
    //   candidateName: 'Sazrin bin Mohd',
    //   candidateId: 'CGS-2026-PROP',
    //   programme: 'Doctor of Business Administration (DBA)',
    //   faculty: 'Faculty of Business and Management',
    //   researchTitle: 'Strategic Agility in Malaysian SMEs',
    //   documentName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
    //   documentSize: '1.0 MB',
    // );
    // NOTE: proposalFile is NOT passed! applicationId is NOT passed!

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Pgr12_1ProposalViewerModal(
            candidateName: 'Sazrin bin Mohd',
            candidateId: 'CGS-2026-PROP',
            programme: 'Doctor of Business Administration (DBA)',
            faculty: 'Faculty of Business and Management',
            researchTitle: 'Strategic Agility in Malaysian SMEs',
            documentName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
            documentSize: '1.0 MB',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    print('Looking for widgets in Pgr12_1ProposalViewerModal...');
    final docMissing = find.text('The submitted proposal file content is unavailable.');
    print('Found "content is unavailable"? ${docMissing.evaluate().isNotEmpty}');

    final verifiedHeader = find.textContaining('Verified Doctoral Proposal Submission');
    print('Found verifiedHeader? ${verifiedHeader.evaluate().isNotEmpty}');

    final page1Text = find.textContaining('MAXIMIZING JOB PERFORMANCE');
    print('Found page1Text? ${page1Text.evaluate().isNotEmpty}');
  });
}

int _indexOf(List<int> source, List<int> pattern, int start) {
  for (int i = start; i <= source.length - pattern.length; i++) {
    bool match = true;
    for (int j = 0; j < pattern.length; j++) {
      if (source[i + j] != pattern[j]) {
        match = false;
        break;
      }
    }
    if (match) return i;
  }
  return -1;
}
