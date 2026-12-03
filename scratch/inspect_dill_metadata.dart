import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/AppData/Local/Temp/flutter_tools.d6512563/flutter_tool.cbdec941/app.dill.metadata');
  final bytes = file.readAsBytesSync();
  print('Metadata length: ${bytes.length}');
  
  // Search for applications_view_model in metadata
  final q = 'applications_view_model'.codeUnits;
  int idx = 0;
  while (true) {
    idx = _indexOf(bytes, q, idx);
    if (idx == -1) break;
    final start = (idx - 100).clamp(0, bytes.length);
    final end = (idx + 150).clamp(0, bytes.length);
    print('Match at $idx:');
    print(String.fromCharCodes(bytes.sublist(start, end).where((b) => b >= 32 && b <= 126)));
    idx += q.length;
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
