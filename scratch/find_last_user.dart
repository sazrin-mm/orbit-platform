import 'dart:io';
import 'dart:convert';

void main() {
  final file = File(r'C:\Users\OUM\.gemini\antigravity\brain\2db4ae76-b4bb-466a-afdb-7553ea3e1cf3\.system_generated\logs\transcript_full.jsonl');
  final lines = file.readAsLinesSync();
  for (int i = lines.length - 1; i >= 0; i--) {
    final line = lines[i];
    if (line.contains('"source":"USER_EXPLICIT"')) {
      final obj = jsonDecode(line);
      print("Step ${obj['step_index']}:");
      print(obj['content']);
      print("---------------------------------");
      break;
    }
  }
}
