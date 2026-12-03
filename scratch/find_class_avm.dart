import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/AppData/Local/Temp/flutter_tools.d6512563/flutter_tool.cbdec941/app.dill.sources');
  final bytes = file.readAsBytesSync();
  
  final query = 'class ApplicationsViewModel'.codeUnits;
  int idx = _indexOf(bytes, query, 0);
  print('class ApplicationsViewModel at: $idx');
  if (idx != -1) {
    // Find enclosing module name
    final start = (idx - 500).clamp(0, bytes.length);
    final end = (idx + 500).clamp(0, bytes.length);
    print(String.fromCharCodes(bytes.sublist(start, end).where((b) => b >= 32 && b <= 126)));
    
    // Check if clearStateForPersonaSwitch is in the next 10,000 bytes
    final checkChunk = String.fromCharCodes(bytes.sublist(idx, (idx + 15000).clamp(0, bytes.length)));
    print('Contains clearStateForPersonaSwitch: ${checkChunk.contains("clearStateForPersonaSwitch")}');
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
