import 'dart:convert';
import 'dart:io';

void main() {
  final dir = Directory('scratch/storage_snapshot_20261025/Profile 10/leveldb');
  for (final file in dir.listSync()) {
    if (file is File && (file.path.endsWith('.ldb') || file.path.endsWith('.log'))) {
      try {
        final bytes = file.readAsBytesSync();
        final origin = '_http://127.0.0.1:8080'.codeUnits;
        int idx = 0;
        while (true) {
          idx = _indexOf(bytes, origin, idx);
          if (idx == -1) break;
          // Find key and value
          final end = (idx + 1000).clamp(0, bytes.length);
          final rawChunk = bytes.sublist(idx, end);
          final asciiStr = String.fromCharCodes(rawChunk.where((b) => b >= 32 && b <= 126));
          print('--- Match in ${file.path.split(Platform.pathSeparator).last} at offset $idx ---');
          print(asciiStr);
          idx += origin.length;
        }
      } catch (e) {
        print('Error reading ${file.path}: $e');
      }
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
