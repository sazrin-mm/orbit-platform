import 'dart:io';

void main() {
  final dir = Directory('C:/Users/OUM/ORBIT-Development/orbit-platform/lib');
  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      try {
        final text = entity.readAsStringSync();
        if (text.contains('Ahmad Razak') ||
            text.contains('Zabidi') ||
            text.contains('PELANTIKAN PENILAI') ||
            text.contains('Zulkifli Rahman')) {
          print(entity.path);
        }
      } catch (_) {}
    }
  }
}
