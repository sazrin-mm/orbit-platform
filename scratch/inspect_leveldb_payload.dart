import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

void main() {
  final file = File('local_reference/snapshots/sazrin_r4_pre_implementation_snapshot_20261025/raw_leveldb_copy/000567.ldb');
  final bytes = file.readAsBytesSync();
  final content = utf8.decode(bytes, allowMalformed: true);

  final key = 'orbit_proposal_payload::APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0';
  final keyIdx = content.indexOf(key);
  if (keyIdx == -1) {
    print('Key not found in ldb');
    return;
  }

  final jsonStart = content.indexOf('{', keyIdx);
  if (jsonStart == -1) {
    print('JSON start not found');
    return;
  }

  // Find balanced or closing brace
  int depth = 0;
  int jsonEnd = -1;
  for (int i = jsonStart; i < content.length; i++) {
    if (content[i] == '{') depth++;
    if (content[i] == '}') {
      depth--;
      if (depth == 0) {
        jsonEnd = i + 1;
        break;
      }
    }
  }

  if (jsonEnd == -1) {
    print('JSON end not found');
    return;
  }

  final jsonStr = content.substring(jsonStart, jsonEnd);
  final map = jsonDecode(jsonStr) as Map<String, dynamic>;

  print('Stored metadata fields:');
  print('  name: ${map['name']}');
  print('  size: ${map['size']}');
  print('  sha256Hash: ${map['sha256Hash']}');
  print('  candidateUploadSha256: ${map['candidateUploadSha256']}');

  final base64Str = map['bytesBase64'] as String?;
  if (base64Str == null) {
    print('bytesBase64 is null');
    return;
  }

  final decodedBytes = base64Decode(base64Str);
  final actualDecodedLength = decodedBytes.length;
  final actualDecodedSha256 = sha256.convert(decodedBytes).toString();

  print('Decoded buffer calculation:');
  print('  Decoded byte length: $actualDecodedLength');
  print('  Decoded SHA-256:     $actualDecodedSha256');
}
