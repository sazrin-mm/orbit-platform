import 'dart:io';

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib');
  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final text = entity.readAsStringSync();
      if (text.contains('class AdminTemplateRepository') || text.contains('createPrototypeDemonstrationSample')) {
        print('${entity.path}');
      }
    }
  }
}
