import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('scratch/storage_snapshot_20261025/Profile 10/leveldb/000554.ldb');
  final bytes = file.readAsBytesSync();
  final str = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
  print('000554.ldb length: ${bytes.length}');
  print('Contains SAZRIN: ${str.contains("SAZRIN")}');
  print('Contains Sazrin: ${str.contains("Sazrin")}');
  print('Contains CGS-2026-PROP: ${str.contains("CGS-2026-PROP")}');
  print('Contains PGR12: ${str.contains("PGR12")}');
  print('Contains PGR12-1: ${str.contains("PGR12-1")}');

  final matches = RegExp(r'APP-2026-[A-Z0-9\-]+').allMatches(str);
  for (final m in matches) {
    print('Found app id: ${m.group(0)}');
  }
}
