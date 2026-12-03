import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\presentation\orbit_presentation_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('PENILAI 2') || lines[i].contains('PENILAI 3') || lines[i].contains('Tukar') || lines[i].contains('Swap') || lines[i].contains('Interchange')) {
      print('Line ${i + 1}: ${lines[i]}');
    }
  }
}
