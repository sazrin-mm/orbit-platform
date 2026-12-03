import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';
import 'package:orbit_platform/shared/services/file_service/orbit_platform_file.dart';

void main() {
  test('Test resolveProposalDocument on PO uploaded PDF', () {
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
      ),
    );

    final resolved = ProposalPayloadRepository.getProposalFileForCandidate(
      'CGS-2026-PROP',
      applicationId: 'APP-2026-SAZRIN-PGR12-1',
      documentVersion: 'v1.0',
      documentName: 'Proposal for PD_Sazrin Bin Mohd.pdf',
    );

    print('Resolved status:');
    print('  hasIdentityMismatch: ${resolved.hasIdentityMismatch}');
    print('  isIdentityNotMachineVerified: ${resolved.isIdentityNotMachineVerified}');
    print('  bytes is null? ${resolved.bytes == null}');
    print('  bytes length: ${resolved.bytes?.length}');
    print('  sha256Hash: ${resolved.sha256Hash}');
    print('  isSha256ParityVerified: ${resolved.isSha256ParityVerified}');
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
