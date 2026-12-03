import 'dart:convert';
import 'dart:io';

void main() {
  final baseDir = Directory('scratch/storage_snapshot_20261025');
  for (final profile in baseDir.listSync()) {
    if (profile is Directory) {
      final ldbDir = Directory('${profile.path}/leveldb');
      if (ldbDir.existsSync()) {
        for (final file in ldbDir.listSync()) {
          if (file is File && (file.path.endsWith('.ldb') || file.path.endsWith('.log'))) {
            try {
              final bytes = file.readAsBytesSync();
              final query16 = 'Sazrin'.codeUnits.expand((c) => [c, 0]).toList();
              final query8 = 'Sazrin'.codeUnits;
              final idx8 = _indexOf(bytes, query8, 0);
              final idx16 = _indexOf(bytes, query16, 0);
              if (idx8 != -1 || idx16 != -1) {
                print('Found Sazrin in ${profile.path.split(Platform.pathSeparator).last} / ${file.path.split(Platform.pathSeparator).last} (utf8: $idx8, utf16: $idx16)');
              }
            } catch (e) {}
          }
        }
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
