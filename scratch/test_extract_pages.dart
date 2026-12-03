import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_platform/canonical/services/proposal_payload_repository.dart';

void main() {
  test('Inspect extracted page texts', () {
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

    final pages = ProposalPayloadRepository.extractProposalPages(pdfBytes);
    print('Total pages: ${pages.length}');
    for (int i = 0; i < 5; i++) {
      print('=== PAGE ${i + 1} (length: ${pages[i].length}) ===');
      print(pages[i]);
    }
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
