import 'dart:convert';
import 'dart:io';

void main() {
  final dir = Directory('scratch/storage_snapshot_20261025/Profile 10/leveldb');
  for (final file in dir.listSync()) {
    if (file is File && (file.path.endsWith('.ldb') || file.path.endsWith('.log'))) {
      try {
        final bytes = file.readAsBytesSync();
        final content = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
        
        if (content.contains('APP-2026-SAZRIN-PGR12-1') || content.contains('CGS-2026-PROP')) {
          print('Found in ${file.path.split(Platform.pathSeparator).last}:');
          
          // Look for occurrences of Sazrin
          int idx = 0;
          while (true) {
            idx = content.indexOf('APP-2026-SAZRIN-PGR12-1', idx);
            if (idx == -1) break;
            final start = (idx - 100).clamp(0, content.length);
            final end = (idx + 400).clamp(0, content.length);
            print('  [Snippet @ $idx]: ${content.substring(start, end)}\n');
            idx += 'APP-2026-SAZRIN-PGR12-1'.length;
          }
        }
      } catch (e) {
        print('Error reading ${file.path}: $e');
      }
    }
  }
}
