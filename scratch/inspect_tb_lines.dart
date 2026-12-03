import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\widgets\master_paper_table_templates.dart');
  final lines = file.readAsLinesSync();
  final targets = [508, 556, 675, 810];
  for (final t in targets) {
    print('--- AROUND LINE $t ---');
    final start = (t - 25).clamp(0, lines.length);
    final end = (t + 10).clamp(0, lines.length);
    for (int i = start; i < end; i++) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
