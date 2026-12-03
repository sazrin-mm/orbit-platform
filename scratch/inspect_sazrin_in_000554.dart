import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('scratch/storage_snapshot_20261025/Profile 10/leveldb/000554.ldb');
  final bytes = file.readAsBytesSync();
  final str = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
  int idx = str.indexOf('SAZRIN');
  while (idx != -1) {
    print('Match at $idx:');
    print(str.substring((idx - 50).clamp(0, str.length), (idx + 150).clamp(0, str.length)));
    idx = str.indexOf('SAZRIN', idx + 1);
  }
}
