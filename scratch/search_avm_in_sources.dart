import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/AppData/Local/Temp/flutter_tools.d6512563/flutter_tool.cbdec941/app.dill.sources');
  final bytes = file.readAsBytesSync();
  print('Sources length: ${bytes.length}');
  
  final query = 'ApplicationsViewModel'.codeUnits;
  int idx = 0;
  int foundCount = 0;
  while (true) {
    idx = _indexOf(bytes, query, idx);
    if (idx == -1) break;
    foundCount++;
    // Look backwards to find the library/module name
    final start = (idx - 300).clamp(0, bytes.length);
    final end = (idx + 200).clamp(0, bytes.length);
    final snippet = String.fromCharCodes(bytes.sublist(start, end).where((b) => b >= 32 && b <= 126));
    print('Match $foundCount at $idx:');
    print('  $snippet');
    idx += query.length;
    if (foundCount >= 3) break;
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
