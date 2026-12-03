import 'dart:convert';
import 'dart:io';

void main() {
  final bytes = File('scratch/current_000565.log').readAsBytesSync();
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
        // find start of object
        final objStart = valStr.lastIndexOf('{', sIdx);
        // find end of object (match braces or look for next id)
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
        final objJson = valStr.substring(objStart, objEnd);
        print('FOUND FULL SAZRIN CASE JSON:');
        File('local_reference/snapshots/sazrin_r4_pre_implementation_snapshot_20261025/sazrin_draft_state.json').writeAsStringSync(objJson);
        print('Saved sazrin_draft_state.json');
        try {
          final decoded = jsonDecode(objJson) as Map<String, dynamic>;
          print(const JsonEncoder.withIndent('  ').convert(decoded));
        } catch (e) {
          print('Decode error: $e');
          print(objJson);
        }
      }
    }

    idx += origin.length;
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
