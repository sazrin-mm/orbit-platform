import 'dart:io';

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib');
  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      try {
        final text = entity.readAsStringSync();
        if (text.contains('David Wong') ||
            text.contains('Roslan bin Samsudin') ||
            text.contains('TIDAK BERKAITAN')) {
          print(entity.path);
        }
      } catch (_) {}
    }
  }
}
