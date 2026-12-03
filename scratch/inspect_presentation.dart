import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\presentation\orbit_presentation_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.contains('Ahmad Razak') ||
        line.contains('Tan Wei Ming') ||
        line.contains('_secAbstractKey') ||
        line.contains('Abstract') ||
        line.contains('Zabidi') ||
        line.contains('DIPERAKUKAN PGC') ||
        line.contains('DICADANGKAN OLEH PENYELIA') ||
        line.contains('TIDAK BERKAITAN')) {
      print('${i + 1}: ${line.trim()}');
    }
  }
}
