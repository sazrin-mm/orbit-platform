import 'dart:convert';
import 'dart:io';

void main() {
  final bytes = File('scratch/current_000567.ldb').readAsBytesSync();
  final origin = '_http://127.0.0.1:8080'.codeUnits;

  int idx = 0;
  while (true) {
    idx = _indexOf(bytes, origin, idx);
    if (idx == -1) break;

    print('\n================ MATCH IN 000567.ldb AT $idx ================');
    int p = idx + origin.length;
    while (p < bytes.length && bytes[p] == 0) p++;
    if (p < bytes.length && bytes[p] == 1) p++;
    
    int keyStart = p;
    while (p < bytes.length && bytes[p] != 0 && bytes[p] != 1) p++;
    final key = String.fromCharCodes(bytes.sublist(keyStart, p));
    print('KEY: $key');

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
    } else {
      valStr = String.fromCharCodes(valBytes.where((b) => b >= 32 && b <= 126));
    }

    print('VALUE LENGTH: ${valStr.length}');
    if (key.contains('payload')) {
      print('PAYLOAD KEY VALUE:');
      print(valStr.length > 500 ? valStr.substring(0, 500) : valStr);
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
