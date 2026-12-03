import 'dart:io';

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib');
  for (final file in dir.listSync(recursive: true)) {
    if (file is File && file.path.endsWith('.dart')) {
      final content = file.readAsStringSync();
      if (content.contains('Edwin Soo')) {
        print('${file.path}');
      }
    }
  }
}
