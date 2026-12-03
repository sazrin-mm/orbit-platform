import 'dart:io';

void main() {
  final dir = Directory('C:/Users/OUM/ORBIT-Development/orbit-platform/lib');
  for (final file in dir.listSync(recursive: true, followLinks: false)) {
    if (file is File && file.path.endsWith('.dart')) {
      try {
        final content = file.readAsStringSync();
        if (content.contains('Candidate 360 Monitoring Profile') || content.contains('admin_candidate_360_view.dart')) {
          print('${file.path}:');
          final lines = content.split('\n');
          for (var i = 0; i < lines.length; i++) {
            if (lines[i].contains('Candidate 360 Monitoring Profile') || lines[i].contains('showDialog')) {
              print('  ${i + 1}: ${lines[i].trim()}');
            }
          }
        }
      } catch (e) {}
    }
  }
}
