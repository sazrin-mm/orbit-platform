import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('scratch/storage_snapshot_20261025/Default/leveldb/002210.ldb');
  final bytes = file.readAsBytesSync();
  final query = 'Sazrin'.codeUnits;
  int idx = 0;
  while (true) {
    idx = _indexOf(bytes, query, idx);
    if (idx == -1) break;
    final start = (idx - 150).clamp(0, bytes.length);
    final end = (idx + 350).clamp(0, bytes.length);
    final snippet = String.fromCharCodes(bytes.sublist(start, end).where((b) => b >= 32 && b <= 126));
    print('Match at $idx:');
    print('  $snippet\n');
    idx += query.length;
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
