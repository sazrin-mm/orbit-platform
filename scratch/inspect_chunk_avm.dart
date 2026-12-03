import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/AppData/Local/Temp/flutter_tools.d6512563/flutter_tool.cbdec941/app.dill.sources');
  final bytes = file.readAsBytesSync();
  
  final query = 'ApplicationsViewModel'.codeUnits;
  int idx = 101132875;
  
  // Search for clearState or clearSelection near idx
  final chunk = String.fromCharCodes(bytes.sublist(idx, (idx + 100000).clamp(0, bytes.length)));
  print('Contains clearState: ${chunk.contains("clearState")}');
  print('Contains clearSelection: ${chunk.contains("clearSelection")}');
  print('Contains closeCaseWorkspace: ${chunk.contains("closeCaseWorkspace")}');
  
  // Find where closeCaseWorkspace is in chunk
  final closeIdx = chunk.indexOf('closeCaseWorkspace');
  print('closeCaseWorkspace at: $closeIdx');
  if (closeIdx != -1) {
    print(chunk.substring((closeIdx - 100).clamp(0, chunk.length), (closeIdx + 200).clamp(0, chunk.length)));
  }
}
