import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/AppData/Local/Temp/flutter_tools.d6512563/flutter_tool.cbdec941/app.dill.sources');
  final bytes = file.readAsBytesSync();
  
  final query = 'ApplicationsViewModel'.codeUnits;
  int idx = 0;
  int count = 0;
  while (true) {
    idx = _indexOf(bytes, query, idx);
    if (idx == -1) break;
    count++;
    final start = (idx - 100).clamp(0, bytes.length);
    final end = (idx + 100).clamp(0, bytes.length);
    final snippet = String.fromCharCodes(bytes.sublist(start, end).where((b) => b >= 32 && b <= 126));
    if (snippet.contains('declareClass') || snippet.contains('class ') || snippet.contains('clearState')) {
      print('Match $count at $idx:');
      print('  $snippet');
    }
    idx += query.length;
  }
  print('Done. Total matches: $count');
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
