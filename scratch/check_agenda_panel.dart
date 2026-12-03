import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/schedule_deadlines/views/schedule_deadlines_view.dart');
  final lines = file.readAsLinesSync();
  for (var i = 500; i < 650 && i < lines.length; i++) {
    print('${i + 1}: ${lines[i]}');
  }
}
