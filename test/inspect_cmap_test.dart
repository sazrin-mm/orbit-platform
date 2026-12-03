import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:archive/archive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Decode ToUnicode for C2_0 and C2_1', () {
    final bytes = File('assets/documents/Proposal for PD_Sazrin Bin Mohd.pdf').readAsBytesSync();
    final rawStr = String.fromCharCodes(bytes);

    // Find all streams that contain /CIDInit or beginbfrange or beginbfchar
    int pos = 0;
    while (pos < bytes.length) {
      final sIdx = _indexOf(bytes, [115, 116, 114, 101, 97, 109], pos);
      if (sIdx == -1) break;
      var streamStart = sIdx + 6;
      if (streamStart < bytes.length && bytes[streamStart] == 13) streamStart++;
      if (streamStart < bytes.length && bytes[streamStart] == 10) streamStart++;
      final eIdx = _indexOf(bytes, [101, 110, 100, 115, 116, 114, 101, 97, 109], streamStart);
      if (eIdx == -1) break;

      final streamBytes = bytes.sublist(streamStart, eIdx);
      try {
        final decomp = ZLibDecoder().decodeBytes(streamBytes);
        final str = String.fromCharCodes(decomp);
        if (str.contains('beginbfchar') || str.contains('beginbfrange')) {
          print('=== TOUNICODE CMAP STREAM ===');
          print(str);
        }
      } catch (_) {}

      pos = eIdx + 9;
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
