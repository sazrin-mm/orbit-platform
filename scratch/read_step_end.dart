import 'dart:io';
import 'dart:convert';

void main() {
  final file = File(r'C:\Users\OUM\.gemini\antigravity\brain\2db4ae76-b4bb-466a-afdb-7553ea3e1cf3\.system_generated\logs\transcript_full.jsonl');
  final lines = file.readAsLinesSync();
  for (final line in lines) {
    if (line.contains('"step_index":11834')) {
      final obj = jsonDecode(line);
      final content = obj['content'] as String;
      // print the last 2000 chars of content
      if (content.length > 2500) {
        print(content.substring(content.length - 2500));
      } else {
        print(content);
      }
      break;
    }
  }
}
