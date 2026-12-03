import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\widgets\master_paper_table_templates.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.contains('TIDAK BERKAITAN') ||
        line.contains('David Wong') ||
        line.contains('PELANTIKAN PENILAI') ||
        line.contains('DIPERAKUKAN PGC') ||
        line.contains('DICADANGKAN OLEH PENYELIA') ||
        line.contains('Ahmad Razak') ||
        line.contains('Zabidi') ||
        line.contains('Bentang')) {
      print('${i + 1}: ${line.trim()}');
    }
  }
}
