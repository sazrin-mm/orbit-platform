import 'dart:io';

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance');
  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final lines = entity.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        if (lines[i].contains('Ahmad Razak') || lines[i].contains('CGS-2023-8819')) {
          print('${entity.path}: line ${i+1}: ${lines[i].trim()}');
        }
      }
    }
  }
}
