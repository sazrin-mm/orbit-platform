import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\presentation\orbit_presentation_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('Panggil Undian') || lines[i].contains('Diperakukan dengan Pindaan')) {
      print('Line ${i + 1}: ${lines[i]}');
    }
  }
}
