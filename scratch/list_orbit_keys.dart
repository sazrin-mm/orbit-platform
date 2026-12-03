import 'dart:convert';
import 'dart:io';

void main() {
  final dir = Directory('scratch/storage_snapshot_20261025/Profile 10/leveldb');
  for (final file in dir.listSync()) {
    if (file is File && (file.path.endsWith('.ldb') || file.path.endsWith('.log'))) {
      final bytes = file.readAsBytesSync();
      final str = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
      final matches = RegExp(r'orbit_[a-zA-Z0-9_]+').allMatches(str);
      for (final m in matches) {
        final matchStr = m.group(0)!;
        final idx = m.start;
        final preview = str.substring(idx, (idx + 150).clamp(0, str.length));
        print('${file.path.split(Platform.pathSeparator).last} -> $matchStr:');
        print('   $preview\n');
      }
    }
  }
}
