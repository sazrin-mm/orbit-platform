import 'dart:io';
import 'dart:typed_data';

int findSublist(Uint8List list, List<int> pattern, int start) {
  for (int i = start; i <= list.length - pattern.length; i++) {
    bool match = true;
    for (int j = 0; j < pattern.length; j++) {
      if (list[i + j] != pattern[j]) {
        match = false;
        break;
      }
    }
    if (match) return i;
  }
  return -1;
}

void main() {
  final f = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\Letter and acceptance template\262_APP LETTER_ASSESSOR_DR NUSRAH BINTI SAMAT_HASANAH BINTI YUSOF.pdf');
  final bytes = f.readAsBytesSync();
  final streamPattern = [115, 116, 114, 101, 97, 109]; // 'stream'
  final endPattern = [101, 110, 100, 115, 116, 114, 101, 97, 109]; // 'endstream'
  var idx = 0;
  while (true) {
    idx = findSublist(bytes, streamPattern, idx);
    if (idx == -1) break;
    idx += 6;
    if (bytes[idx] == 13) idx++;
    if (bytes[idx] == 10) idx++;
    final endIdx = findSublist(bytes, endPattern, idx);
    if (endIdx == -1) break;
    final streamData = bytes.sublist(idx, endIdx);
    try {
      final decompressed = zlib.decode(streamData);
      final text = String.fromCharCodes(decompressed.where((b) => b >= 32 && b <= 126));
      if (text.contains('NUSRAH') || text.contains('APPOINTMENT') || text.contains('ASSESSOR')) {
        print('=== DECOMPRESSED STREAM ===');
        print(text);
      }
    } catch (_) {}
    idx = endIdx + 9;
  }
}
