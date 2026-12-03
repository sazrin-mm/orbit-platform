import 'dart:convert';
import 'dart:io';

void main() {
  final targetDir = Directory('local_reference/snapshots/sazrin_r4_pre_implementation_snapshot_20261025');
  if (!targetDir.existsSync()) {
    targetDir.createSync(recursive: true);
  }

  // 1. Copy LevelDB current files from Profile 10
  final rawCopyDir = Directory('${targetDir.path}/raw_leveldb_copy');
  rawCopyDir.createSync(recursive: true);

  final leveldbDir = Directory('C:/Users/OUM/AppData/Local/Google/Chrome/User Data/Profile 10/Local Storage/leveldb');
  if (leveldbDir.existsSync()) {
    for (final f in leveldbDir.listSync()) {
      if (f is File && (f.path.endsWith('.log') || f.path.endsWith('.ldb') || f.path.endsWith('CURRENT') || f.path.contains('MANIFEST'))) {
        try {
          f.copySync('${rawCopyDir.path}/${f.path.split(Platform.pathSeparator).last}');
        } catch (e) {
          print('Could not copy ${f.path}: $e');
        }
      }
    }
  }

  // 2. Extract Sazrin draft state and payload metadata from the copied files
  final logFile = File('${rawCopyDir.path}/000565.log');
  String? sazrinAppJson;
  if (logFile.existsSync()) {
    final bytes = logFile.readAsBytesSync();
    final origin = '_http://127.0.0.1:8080'.codeUnits;
    int idx = 0;
    while (true) {
      idx = _indexOf(bytes, origin, idx);
      if (idx == -1) break;
      int p = idx + origin.length;
      while (p < bytes.length && bytes[p] == 0) p++;
      if (p < bytes.length && bytes[p] == 1) p++;
      int keyStart = p;
      while (p < bytes.length && bytes[p] != 0 && bytes[p] != 1) p++;
      final key = String.fromCharCodes(bytes.sublist(keyStart, p));

      int valEncoding = (p < bytes.length) ? bytes[p] : -1;
      p++;
      final valBytes = bytes.sublist(p);
      String valStr = '';
      if (valEncoding == 1 || valEncoding == 0) {
        final chars = <int>[];
        for (int i = 0; i < valBytes.length - 1; i += 2) {
          final code = valBytes[i] | (valBytes[i + 1] << 8);
          if (code == 0) break;
          chars.add(code);
        }
        valStr = String.fromCharCodes(chars);
      }
      if (key.contains('applications_state')) {
        final sIdx = valStr.indexOf('APP-2026-SAZRIN-PGR12-1');
        if (sIdx != -1) {
          final objStart = valStr.lastIndexOf('{', sIdx);
          int depth = 0;
          int objEnd = objStart;
          for (int i = objStart; i < valStr.length; i++) {
            if (valStr[i] == '{') depth++;
            if (valStr[i] == '}') {
              depth--;
              if (depth == 0) {
                objEnd = i + 1;
                break;
              }
            }
          }
          sazrinAppJson = valStr.substring(objStart, objEnd);
          break;
        }
      }
      idx += origin.length;
    }
  }

  if (sazrinAppJson != null) {
    File('${targetDir.path}/sazrin_draft_state.json').writeAsStringSync(sazrinAppJson);
    print('Wrote sazrin_draft_state.json');
  }

  // 3. Extract proposal payload metadata from 000567.ldb
  final ldbFile = File('${rawCopyDir.path}/000567.ldb');
  Map<String, dynamic> payloadMeta = {};
  if (ldbFile.existsSync()) {
    final bytes = ldbFile.readAsBytesSync();
    final target = 'orbit_proposal_payload::APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0'.codeUnits;
    int idx = _indexOf(bytes, target, 0);
    if (idx != -1) {
      int start = idx;
      int end = (start + 5000).clamp(0, bytes.length);
      final ascii = String.fromCharCodes(bytes.sublist(start, end).where((b) => b >= 32 && b <= 126));
      final jsonStart = ascii.indexOf('{');
      if (jsonStart != -1) {
        final jsonEnd = ascii.indexOf('bytesBase64');
        String snippet = ascii.substring(jsonStart, jsonEnd != -1 ? jsonEnd : ascii.length);
        if (jsonEnd != -1) {
          snippet = snippet + 'bytesBase64":"[BASE64_BYTES_PRESERVED]"}';
        }
        File('${targetDir.path}/sazrin_proposal_payload_metadata.json').writeAsStringSync(snippet);
        print('Wrote sazrin_proposal_payload_metadata.json');
      }
    }
  }

  // 4. Manifest
  final manifest = {
    'snapshotName': 'sazrin_r4_pre_implementation_snapshot_20261025',
    'timestamp': DateTime.now().toIso8601String(),
    'purpose': 'Pre-implementation preservation snapshot for ORB-DOC-PERSISTENCE-001 R4',
    'applicationId': 'APP-2026-SAZRIN-PGR12-1',
    'candidateId': 'CGS-2026-PROP',
    'stage': 'draft',
    'actualWordCount': 32045,
    'genuineProposal': {
      'filename': 'Proposal for PD_Sazrin Bin Mohd.pdf',
      'byteLength': 1003441,
      'documentVersion': 'v1.0',
      'sha256': '63bfc44258d7310e1af0f0e6ac5503c0960cf303921fde8c93ebe2ab2c746f22',
    },
    'restoreInstructions': 'DO NOT automatically restore. This snapshot captures the effective draft state and authentic uploaded proposal bytes prior to Defect A (checklist/declaration persistence) and Defect B (in-app PDF rendering) fixes.'
  };

  File('${targetDir.path}/manifest.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(manifest));
  print('Wrote manifest.json');
  print('Snapshot creation complete in ${targetDir.path}');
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
