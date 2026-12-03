import 'dart:io';

void main() {
  final logFile = File(r'C:\Users\OUM\.gemini\antigravity-ide\brain\c0e7e75b-7f50-425b-a7f1-a109aa533df1\.system_generated\tasks\task-3576.log');
  if (!logFile.existsSync()) {
    print('Log file not found');
    return;
  }
  final lines = logFile.readAsLinesSync();
  final failingFiles = <String>{};
  final regex = RegExp(r'test[/\\]([a-zA-Z0-9_\-]+)\.dart.*\[E\]');

  for (final line in lines) {
    final match = regex.firstMatch(line);
    if (match != null) {
      failingFiles.add('test/${match.group(1)}.dart');
    }
  }

  print('Total failing test files: ${failingFiles.length}');
  for (final f in failingFiles.toList()..sort()) {
    print('  - $f');
  }
}
