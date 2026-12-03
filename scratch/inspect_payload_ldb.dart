import 'dart:convert';
import 'dart:io';

void main() {
  final bytes = File('scratch/current_000567.ldb').readAsBytesSync();
  final target = 'orbit_proposal_payload::APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0'.codeUnits;
  int idx = _indexOf(bytes, target, 0);
  print('Target index: $idx');
  if (idx != -1) {
    int start = idx;
    int end = (start + 5000).clamp(0, bytes.length);
    final chunk = bytes.sublist(start, end);
    final ascii = String.fromCharCodes(chunk.where((b) => b >= 32 && b <= 126));
    print('Chunk preview:');
    print(ascii.substring(0, 1000));

    // Look for base64 or json fields
    final jsonStart = ascii.indexOf('{');
    if (jsonStart != -1) {
      print('\nFound JSON start at $jsonStart:');
      print(ascii.substring(jsonStart, (jsonStart + 500).clamp(0, ascii.length)));
    }
  }
}

int _indexOf(List<int> source, List<int> pattern, int start) {
  if (pattern.isEmpty) return 0;
  if (start >= source.length) return -1;
  outer:
  for (int i = start; i <= source.length - pattern.length; i++) {
    for (int j = 0; j < pattern.length; j++) {
      if (source[i + j] != pattern[j]) continue outer;
    }
    return i;
  }
  return -1;
}
