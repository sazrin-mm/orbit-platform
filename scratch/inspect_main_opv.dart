import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\main.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('OrbitPresentationView')) {
      print('Line ${i + 1}: ${lines[i]}');
      for (int j = i - 5; j < i + 25 && j < lines.length; j++) {
        print('${j + 1}: ${lines[j]}');
      }
    }
  }
}
